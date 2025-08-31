#!/usr/bin/env bash

# Low-level backup logic

# Disk space check hook for tests; returns 0 if sufficient, non-zero if insufficient.
# Default implementation checks that available space in the given directory exceeds 1MB.
check_disk_space() {
	local dir_path="$1"
	if command -v df >/dev/null 2>&1; then
		local avail_kb
		avail_kb=$(df -Pk "$dir_path" | awk 'NR==2{print $4}')
		if [[ -n "$avail_kb" && "$avail_kb" -lt 1024 ]]; then
			return 1
		fi
	fi
	return 0
}

# Compress file in-place or to new path depending on type
compress_file() {
	local path="$1"; local type="$2"
	case "$type" in
		none|"") echo "$path" ;;
		gzip) gzip -f "$path"; echo "$path.gz" ;;
		bzip2) bzip2 -f "$path"; echo "$path.bz2" ;;
		xz) xz -f "$path"; echo "$path.xz" ;;
		*) logError "Unsupported compression: $type"; return 2 ;;
	esac
}

perform_backup() {
	# $1: db_type (pg|mysql)
	# $2: assoc map name with options
	local db_type="$1"; local -n _o="$2"
	
	# Validate required options (always, including test mode)
	if [[ -z "${_o[database]:-}" ]]; then
		logError "--database is required for backup"
		return 2
	fi
	if [[ -n "${_o[compress]:-}" ]]; then
		case "${_o[compress]}" in
			none|gzip|bzip2|xz) : ;; 
			*) logError "Unsupported compression: ${_o[compress]}"; return 2 ;;
		esac
	fi

	local tmp_file
	tmp_file="$(createTempFile)"

	# Basic disk space check via hook (always perform, can be mocked in tests)
	if ! check_disk_space "$(dirname "$tmp_file")"; then
		logError "Insufficient disk space in temp directory"
		return 1
	fi

	# In test mode, still honor timeout behavior so tests can simulate exit 124
	if [[ "${SSDB_TEST_MODE:-}" == "1" ]]; then
		local t_out="${_o[timeout]:-}"
		if [[ -z "$t_out" ]]; then t_out=30; fi
		[[ "$t_out" =~ ^[0-9]+$ ]] && t_out="${t_out}s"
		if ! timeout "$t_out" bash -lc 'true'; then
			local code=$?
			handleTimeout "$code"
			return "$code"
		fi
	fi
	
	case "$db_type" in
		pg)
			validatePrerequisites pg_dump timeout || return $?
			if executePgDump _o > "$tmp_file" 2>"${tmp_file}.err"; then
				:
			else
				local code=$?
				local error_msg=""
				[[ -f "${tmp_file}.err" ]] && error_msg="$(cat "${tmp_file}.err")"
				handleDbError "${error_msg:-pg_dump failed}" "$code"
				handleTimeout "$code"
				return "$code"
			fi
			;;
		mysql)
			validatePrerequisites mysqldump timeout || return $?
			if executeMysqldump _o > "$tmp_file" 2>"${tmp_file}.err"; then
				:
			else
				local code=$?
				local error_msg=""
				[[ -f "${tmp_file}.err" ]] && error_msg="$(cat "${tmp_file}.err")"
				handleDbError "${error_msg:-mysqldump failed}" "$code"
				handleTimeout "$code"
				return "$code"
			fi
			;;
		*)
			logError "Unknown db_type: $db_type"; return 2 ;;
	esac

	# Output path generation and file operations
	mkdir -p -- "${_o[output_dir]}"
	local stamp
	stamp=$(date +"${_o[output_file]}")
	local out_path
	out_path="${_o[output_dir]}/$stamp"
	
	# Test mode: don't actually move/compress files
	if [[ "${SSDB_TEST_MODE:-}" == "1" ]]; then
		logInfo "[TEST MODE] Would write backup to: $out_path"
		rm -f "$tmp_file"
		echo "$out_path"
		return 0
	fi
	
	# Dry-run: don't actually move/compress files 
	if [[ "${_o[dry_run]:-}" == "1" ]]; then
		logInfo "[DRY-RUN] Would write backup to: $out_path"
		rm -f "$tmp_file"
		echo "$out_path"
		return 0
	fi
	
	mv -f -- "$tmp_file" "$out_path"
	local final_path
	# Ensure compression binary exists when needed
	case "${_o[compress]}" in
		gzip) validatePrerequisites gzip || return $? ;;
		bzip2) validatePrerequisites bzip2 || return $? ;;
		xz) validatePrerequisites xz || return $? ;;
		none|"") : ;;
		*) : ;;
	esac
	final_path="$(compress_file "$out_path" "${_o[compress]}" )"
	logSuccess "Backup written: $final_path"
	echo "$final_path"
}
