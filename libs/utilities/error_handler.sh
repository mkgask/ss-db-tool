#!/usr/bin/env bash

# Centralized error handling, retry & timeout helpers (pure where possible)

# Retry with exponential backoff
# Usage: retryWithBackoff max_attempts initial_delay_seconds command...
retryWithBackoff() {
	local max_attempts="$1"; shift
	local delay="$1"; shift
	local attempt=1
	while :; do
		"$@" && return 0
		local exit_code=$?
		if (( attempt >= max_attempts )); then
			return "$exit_code"
		fi
		sleep "$delay"
		delay=$(( delay * 2 ))
		attempt=$(( attempt + 1 ))
	done
}

# Handle timeout exit code 124 (GNU timeout convention)
handleTimeout() {
	local code="$1"
	if [[ "$code" -eq 124 ]]; then
		logError "Operation timed out (exit 124). Consider increasing --timeout."
	fi
	return "$code"
}

# Enhanced DB error classification and recovery strategies
handleDbError() {
	local message="$1"; local code="${2:-1}"
	
	# Classify common database errors and provide actionable guidance
	case "$message" in
		*"authentication failed"*|*"Access denied"*)
			logError "Database authentication failed. Check username/password and user permissions."
			;;
		*"Connection refused"*|*"could not connect"*)
			logError "Database connection refused. Check host, port, and database service status."
			;;
		*"database does not exist"*|*"Unknown database"*)
			logError "Target database does not exist. Verify database name or create it first."
			;;
		*"timeout"*|*"timed out"*)
			logError "Database operation timed out. Consider increasing --timeout value."
			;;
		*"permission denied"*|*"insufficient privileges"*)
			logError "Insufficient database privileges. Check user permissions for the operation."
			;;
		*)
			logError "Database error: $message"
			;;
	esac
	
	return "$code"
}

# Validate required external tools exist
validatePrerequisites() {
	local missing=()
	for tool in "$@"; do
		if ! command -v "$tool" >/dev/null 2>&1; then
			missing+=("$tool")
		fi
	done
	if (( ${#missing[@]} > 0 )); then
		logError "Missing required tools: ${missing[*]}"
		return 127
	fi
	return 0
}
