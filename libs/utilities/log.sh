#!/usr/bin/env bash

# Utilities: color logging, formatting, timestamps, prompts, basic validation.
# Indent style: tabs. Pure functions where possible.

# Color constants
readonly COLOR_RED='\033[1;31m'
readonly COLOR_YELLOW='\033[0;33m'
readonly COLOR_GREEN='\033[0;32m'
readonly COLOR_RESET='\033[0m'

# Timestamp in ISO8601-like format
getTimestamp() {
	date +"%Y-%m-%dT%H:%M:%S%z"
}

# Colorize text
colorize() {
	local text="$1"; local color="$2"
	echo -e "${color}${text}${COLOR_RESET}"
}

# Log info with optional indent level (default color)
logInfo() {
	local msg="$1"; local indent_level="${2:-0}"
	local indent=""
	for ((i=0; i<indent_level; i++)); do indent+="  "; done
	echo "[INFO] $(getTimestamp) ${indent}${msg}"
}

# Log success with green color
logSuccess() {
	local msg="$1"; local indent_level="${2:-0}"
	local indent=""
	for ((i=0; i<indent_level; i++)); do indent+="  "; done
	echo -e "$(colorize "[SUCCESS] $(getTimestamp) ${indent}${msg}" "$COLOR_GREEN")"
}

logWarn() {
	local msg="$1"; local indent_level="${2:-0}"
	local indent=""
	for ((i=0; i<indent_level; i++)); do indent+="  "; done
	echo -e "$(colorize "[WARN] $(getTimestamp) ${indent}${msg}" "$COLOR_YELLOW")"
}

logError() {
	local msg="$1"; local indent_level="${2:-0}"
	local indent=""
	for ((i=0; i<indent_level; i++)); do indent+="  "; done
	echo -e "$(colorize "[ERROR] $(getTimestamp) ${indent}${msg}" "$COLOR_RED")" 1>&2
}

 

# Prompt yes/no, returns 0 for yes, 1 for no
promptConfirmation() {
	local message="$1"
	read -r -p "${message} [y/N]: " answer
	case "$answer" in
		[Yy]|[Yy][Ee][Ss]) return 0 ;;
		*) return 1 ;;
	esac
}

# Options validation (minimal; features add deeper checks)
validateOptions() {
	# $1: name of assoc array variable containing options
	local -n _opts="$1"
	if [[ -n "${_opts[compress]:-}" ]]; then
		case "${_opts[compress]}" in
			none|gzip|bzip2|xz) : ;;
			*) logError "Invalid --compress value: ${_opts[compress]}"; return 2 ;;
		esac
	fi
	return 0
}
