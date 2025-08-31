#!/usr/bin/env bash

# Configuration loader and env file parsing utilities.

# Set defaults into provided assoc map variable
loadConfigDefaults() {
	local -n _opts="$1"
	_opts[output_dir]="${_opts[output_dir]:-./backups}"
	_opts[output_file]="${_opts[output_file]:-%Y%m%d-%H%M%S-${HOSTNAME:-host}-${_opts[database]:-db}.sql}"
	_opts[compress]="${_opts[compress]:-gzip}"
	_opts[env_file]="${_opts[env_file]:-.env}"
	_opts[timeout]="${_opts[timeout]:-10}"
}

# Parse simple KEY=VALUE lines, ignoring comments and exporting variables temporarily.
# Only allowed keys are imported into the provided assoc map variable.
loadEnvAllowedIntoMap() {
	local file_path="$1"; local -n _opts="$2"
	local allowed_keys=(host port user password database table db_type output_dir output_file compress timeout)
	[[ -f "$file_path" ]] || return 0
	while IFS= read -r line; do
		# ignore empty lines and full-line comments
		[[ -z "$line" || "$line" =~ ^[[:space:]]*# ]] && continue
		if [[ "$line" =~ ^([A-Za-z_][A-Za-z0-9_]*)=(.*)$ ]]; then
			local k="${BASH_REMATCH[1]}"; local v="${BASH_REMATCH[2]}"
			# normalize key to lowercase so .env can use any case
			local lk
			lk="$(echo "$k" | tr '[:upper:]' '[:lower:]')"
			# First: is this key allowed? if not, skip further value processing
			local allowed=0
			for ak in "${allowed_keys[@]}"; do
				if [[ "$lk" == "$ak" ]]; then
					allowed=1
					break
				fi
			done
			[[ "$allowed" -ne 1 ]] && continue
			# If value contains a space followed by # (inline comment), strip from that point
			if [[ "$v" == *' #'* ]]; then
				v="${v%% #*}"
			fi
			# Trim leading and trailing whitespace from value
			v="${v#${v%%[![:space:]]*}}"    # ltrim
			v="${v%${v##*[![:space:]]}}"    # rtrim
			# strip surrounding quotes if present
			v="${v%\"}"; v="${v#\"}"
			v="${v%\'}"; v="${v#\'}"
			_opts[$lk]="${_opts[$lk]:-$v}"
		fi
	done < "$file_path"
}

# Merge environment variables (highest precedence) over opts
mergeEnvironmentOverrides() {
	local -n _opts="$1"
	local keys=(host port user password database table db_type output_dir output_file compress timeout)
	for k in "${keys[@]}"; do
		local env_name="SSDB_$(echo "$k" | tr '[:lower:]' '[:upper:]')"
		if [[ -n "${!env_name:-}" ]]; then
			_opts[$k]="${!env_name}"
		fi
	done
}


# Smart database type detection
# Priority: explicit db_type > port-based inference > tool availability > connection test
detectDbType() {
	local -n _opts="$1"
	
	# 1. Explicit db_type specified via -D option
	if [[ -n "${_opts[db_type]:-}" ]]; then
		case "${_opts[db_type]}" in
			pg|postgres|postgresql) echo "pg"; return 0 ;;
			mysql|mariadb) echo "mysql"; return 0 ;;
			*) 
				logError "Invalid db-type: ${_opts[db_type]}. Valid options: pg, mysql, mariadb"
				return 2
				;;
		esac
	fi
	
	# 2. Port-based inference (common defaults)
	local port="${_opts[port]:-}"
	if [[ -n "$port" ]]; then
		case "$port" in
			5432) echo "pg"; return 0 ;;
			3306) echo "mysql"; return 0 ;;
		esac
	fi
	
	# 3. Tool availability check (existing logic)
	local db_type=""
	if command -v pg_dump >/dev/null 2>&1; then db_type="pg"; fi
	if command -v mysqldump >/dev/null 2>&1; then 
		[[ -z "$db_type" ]] && db_type="mysql"
	fi
	
	if [[ -n "$db_type" ]]; then
		echo "$db_type"
		return 0
	fi
	
	# 4. No detection method worked
	logError "Unable to detect database type. Please specify with -D/--db-type or install database client tools."
	return 1
}
