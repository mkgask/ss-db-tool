#!/usr/bin/env bash

# Low-level restore logic

# Decompression helper; can be overridden in tests by redefining function
decompress_file() {
	local path="$1"
	case "$path" in
		*.gz) gunzip -c "$path" ;;
		*.bz2) bunzip2 -c "$path" ;;
		*.xz) xz -dc "$path" ;;
		*) cat "$path" ;;
	esac
}

perform_restore() {
	# $1: db_type (pg|mysql)
	# $2: assoc map name with options; expects input_file
	local db_type="$1"; local -n _o="$2"
	
	# Input file validation - always perform (even in test mode)
	if [[ ! -f "${_o[input_file]}" ]] ; then
		logError "Input file not found: ${_o[input_file]}"
		return 2
	fi
	
	local tmp
	tmp="$(createTempFile)"

	# Ensure decompression binaries exist when needed - always check
	case "${_o[input_file]}" in
		*.gz) validatePrerequisites gunzip || return $? ;;
		*.bz2) validatePrerequisites bunzip2 || return $? ;;
		*.xz) validatePrerequisites xz || return $? ;;
		*) : ;;
	esac

	# Basic disk space check - always perform
	if command -v df >/dev/null 2>&1; then
		local avail_kb
		avail_kb=$(df -Pk "$(dirname "$tmp")" | awk 'NR==2{print $4}')
		if [[ -n "$avail_kb" && "$avail_kb" -lt 1024 ]]; then
			logError "Insufficient disk space in temp directory"
			return 1
		fi
	fi
	
	# Decompress input file (or mock it in test mode)
	if [[ "${SSDB_TEST_MODE:-}" == "1" ]]; then
		echo "-- Mock restore data" > "$tmp"
	else
		decompress_file "${_o[input_file]}" > "$tmp"
	fi
	
	case "$db_type" in
		pg)
			validatePrerequisites psql timeout || return $?
			_o[input_file]="$tmp"
			if ! executePgRestore _o 2>"${tmp}.err"; then
				local code=$?
				local error_msg=""
				[[ -f "${tmp}.err" ]] && error_msg="$(cat "${tmp}.err")"
				handleDbError "${error_msg:-psql restore failed}" "$code"
				handleTimeout "$code"
				return "$code"
			fi
			;;
		mysql)
			validatePrerequisites mysql timeout || return $?
			_o[input_file]="$tmp"
			if ! executeMysqlRestore _o 2>"${tmp}.err"; then
				local code=$?
				local error_msg=""
				[[ -f "${tmp}.err" ]] && error_msg="$(cat "${tmp}.err")"
				handleDbError "${error_msg:-mysql restore failed}" "$code"
				handleTimeout "$code"
				return "$code"
			fi
			;;
		*) logError "Unknown db_type: $db_type"; return 2 ;;
	esac
	
	# Test mode: report completion without actually doing anything
	if [[ "${SSDB_TEST_MODE:-}" == "1" ]]; then
		logInfo "[TEST MODE] Mock restore completed from: ${_o[input_file]:-unknown}"
		rm -f "$tmp" "${tmp}.err"
		return 0
	fi
	
	# Dry-run: report what would have been done
	if [[ "${_o[dry_run]:-}" == "1" ]]; then
		logInfo "[DRY-RUN] Would have completed restore from: ${_o[input_file]}"
		rm -f "$tmp" "${tmp}.err"
		return 0
	fi
	
	logSuccess "Restore completed"
}
