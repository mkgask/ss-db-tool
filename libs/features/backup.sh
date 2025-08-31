#!/usr/bin/env bash

# Feature: backup

backupFeature() {
	# $1: assoc map name from main parser
	local -n _opts_ref="$1"
	validateOptions _opts_ref || return $?
	if [[ -z "${_opts_ref[database]:-}" ]]; then
		logError "--database is required for backup"
		return 2
	fi

	# Secure password prompt if user/host present but no password and tool requires it
	if [[ -n "${_opts_ref[user]:-}" && -z "${_opts_ref[password]:-}" ]]; then
		_opts_ref[password]="$(prompt_password "Password for ${_opts_ref[user]}:")"
	fi

	# Smart database type detection
	local db_type
	if ! db_type="$(detectDbType _opts_ref)"; then
		return $?
	fi
	logInfo "Detected database type: $db_type"

	# Test database connection before proceeding (always check, even in dry-run)
	logInfo "Testing database connection..."
	case "$db_type" in
		pg)
			if ! connectPg _opts_ref; then
				handleDbError "Failed to connect to PostgreSQL database"
				return 1
			fi
			;;
		mysql)
			if ! connectMysql _opts_ref; then
				handleDbError "Failed to connect to MySQL/MariaDB database"
				return 1
			fi
			;;
	esac

	# Call perform_backup (which will handle dry-run internally with proper checks)
	perform_backup "$db_type" _opts_ref
}
