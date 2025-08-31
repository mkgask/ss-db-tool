#!/usr/bin/env bash

#===============================================================================
# SS DB Tool - Main entrypoint
#
# Responsibilities:
# - Parse CLI arguments and a single subcommand
# - Apply priority rules (help/version first, then env merge, etc.)
# - Dispatch to feature modules
# - Enforce lock, setup signal handlers, centralize error handling hooks
#
# Notes:
# - Short option -p conflicts in requirements (port/password). This script
#   uses -P for port and -p for password to avoid ambiguity. Long options
#   --port and --password are supported as specified.
# - Indentation uses tabs as policy requires.
#===============================================================================

#===============================================================================
# Bash detection and fallback mechanism
#
# Ensures the script runs under Bash regardless of the invoking shell.
# This handles cases where:
# - WSL Ubuntu defaults to Dash when invoked with 'sh'
# - macOS defaults to Zsh
# - Other systems may use different shells
#===============================================================================

# Check if we're running under Bash
if [ -z "${BASH_VERSION:-}" ]; then
	# Not running under Bash - attempt to re-execute with Bash
	# Check if we're already in a fallback attempt to prevent infinite loops
	if [ "${SSDB_BASH_FALLBACK:-}" = "1" ]; then
		echo "Error: Unable to execute with Bash. Bash may not be available on this system." >&2
		exit 1
	fi
	
	# Set environment variable to mark this as a fallback attempt
	export SSDB_BASH_FALLBACK=1
	
	# Try to find and execute with Bash (in order of preference)
	# Priority: PATH bash > /usr/local > /usr/bin > /bin
	for bash_path in bash /usr/local/bin/bash /usr/bin/bash /bin/bash; do
		if command -v "$bash_path" >/dev/null 2>&1; then
			exec "$bash_path" "$0" "$@"
		fi
	done
	
	# If we reach here, Bash was not found
	echo "Error: Bash not found. This script requires Bash to run properly." >&2
	echo "Please install Bash or ensure it's in your PATH." >&2
	exit 1
fi

# Unset the fallback marker now that we're running under Bash
unset SSDB_BASH_FALLBACK

set -Eeuo pipefail
IFS=$'\n\t'

SSDB_TOOL_VERSION="0.1.0"

# Project root resolution (works when called via symlink)
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$SCRIPT_DIR"

# Load utilities first (logging, error handling, config, lock, temp, signals)
# shellcheck source=libs/utilities/log.sh
source "$ROOT_DIR/libs/utilities/log.sh"
# shellcheck source=libs/utilities/error_handler.sh
source "$ROOT_DIR/libs/utilities/error_handler.sh"
# shellcheck source=libs/utilities/config.sh
source "$ROOT_DIR/libs/utilities/config.sh"
# shellcheck source=libs/utilities/lockfile.sh
source "$ROOT_DIR/libs/utilities/lockfile.sh"
# shellcheck source=libs/utilities/tempfile.sh
source "$ROOT_DIR/libs/utilities/tempfile.sh"
# shellcheck source=libs/utilities/signal_handler.sh
source "$ROOT_DIR/libs/utilities/signal_handler.sh"

# Load infrastructure and service/feature layers
# shellcheck source=libs/infrastructure/env.sh
source "$ROOT_DIR/libs/infrastructure/env.sh"
# shellcheck source=libs/infrastructure/package.sh
source "$ROOT_DIR/libs/infrastructure/package.sh"
# shellcheck source=libs/infrastructure/package_apt.sh
source "$ROOT_DIR/libs/infrastructure/package_apt.sh"
# shellcheck source=libs/infrastructure/package_yum.sh
source "$ROOT_DIR/libs/infrastructure/package_yum.sh"
# shellcheck source=libs/infrastructure/db_pg.sh
source "$ROOT_DIR/libs/infrastructure/db_pg.sh"
# shellcheck source=libs/infrastructure/db_mysql_mariadb.sh
source "$ROOT_DIR/libs/infrastructure/db_mysql_mariadb.sh"

# shellcheck source=libs/services/help.sh
source "$ROOT_DIR/libs/services/help.sh"
# shellcheck source=libs/services/version.sh
source "$ROOT_DIR/libs/services/version.sh"
# shellcheck source=libs/services/backup.sh
source "$ROOT_DIR/libs/services/backup.sh"
# shellcheck source=libs/services/restore.sh
source "$ROOT_DIR/libs/services/restore.sh"
# shellcheck source=libs/services/setup.sh
source "$ROOT_DIR/libs/services/setup.sh"
# shellcheck source=libs/services/update.sh
source "$ROOT_DIR/libs/services/update.sh"

# shellcheck source=libs/features/help.sh
source "$ROOT_DIR/libs/features/help.sh"
# shellcheck source=libs/features/version.sh
source "$ROOT_DIR/libs/features/version.sh"
# shellcheck source=libs/features/backup.sh
source "$ROOT_DIR/libs/features/backup.sh"
# shellcheck source=libs/features/restore.sh
source "$ROOT_DIR/libs/features/restore.sh"
# shellcheck source=libs/features/setup.sh
source "$ROOT_DIR/libs/features/setup.sh"
# shellcheck source=libs/features/update.sh
source "$ROOT_DIR/libs/features/update.sh"


printToolVersion() {
	versionFeature "${SSDB_TOOL_VERSION}"
}

printAllVersions() {
	versionAllFeature "${SSDB_TOOL_VERSION}"
}

usageAndExit() {
	helpFeature "${SSDB_TOOL_VERSION}"
	exit 0
}

# parseArgs: robust long/short parsing without external getopt
# Contracts:
# - Accepts at most one subcommand after options: setup|update|backup|restore|help|version
# - Supports: --host, --port, --user, --password, --database, --table,
#             --output-dir, --output-file, --compress, --env, --timeout,
#             --dry-run, --help, --version, --version-all
# - Short aliases: -h, -P, -u, -p, -d, -t, -o, -f, -c, -e
# - Returns via globals: g_subcommand, and associative array g_opts[]
declare -A g_opts
g_subcommand=""

parseArgs() {
	local argv=()
	# Normalize long options with --key=value into two tokens
	for arg in "$@"; do
		if [[ "$arg" == --*=* ]]; then
			argv+=("${arg%%=*}" "${arg#*=}")
		else
			argv+=("$arg")
		fi
	done

	local i=0
	while (( i < ${#argv[@]} )); do
		local token="${argv[$i]}"
		case "$token" in
			--help)
				g_opts[help]="1"; i=$((i+1)); ;;
			--version|-v)
				g_opts[version]="1"; i=$((i+1)); ;;
			--version-all)
				g_opts[version_all]="1"; i=$((i+1)); ;;
			--dry-run)
				g_opts[dry_run]="1"; i=$((i+1)); ;;
			-h|--host)
				g_opts[host]="${argv[$((i+1))]:-}"; i=$((i+2)); ;;
			-P|--port)
				g_opts[port]="${argv[$((i+1))]:-}"; i=$((i+2)); ;;
			-u|--user)
				g_opts[user]="${argv[$((i+1))]:-}"; i=$((i+2)); ;;
			-p|--password)
				g_opts[password]="${argv[$((i+1))]:-}"; i=$((i+2)); ;;
			-d|--database)
				g_opts[database]="${argv[$((i+1))]:-}"; i=$((i+2)); ;;
			-D|--db-type)
				g_opts[db_type]="${argv[$((i+1))]:-}"; i=$((i+2)); ;;
			-t|--table)
				g_opts[table]="${argv[$((i+1))]:-}"; i=$((i+2)); ;;
			-o|--output-dir)
				g_opts[output_dir]="${argv[$((i+1))]:-}"; i=$((i+2)); ;;
			-f|--output-file)
				g_opts[output_file]="${argv[$((i+1))]:-}"; i=$((i+2)); ;;
			-c|--compress)
				g_opts[compress]="${argv[$((i+1))]:-}"; i=$((i+2)); ;;
			-e|--env)
				g_opts[env_file]="${argv[$((i+1))]:-}"; i=$((i+2)); ;;
			--timeout)
				g_opts[timeout]="${argv[$((i+1))]:-}"; i=$((i+2)); ;;
			setup|update|backup|restore|help|version)
				if [[ -n "$g_subcommand" ]]; then
					logError "Multiple subcommands specified: '$g_subcommand' and '$token'"
					# On parse error, leave no subcommand selected to keep state consistent
					g_subcommand=""
					g_opts[parse_error]="multiple_subcommands"
					return 2
				fi
				g_subcommand="$token"; i=$((i+1)); ;;
			*)
				logWarn "Unknown argument: $token"
				i=$((i+1)); ;;
		esac
	done

	# Ensure successful return when parsing completes without fatal errors
	return 0
}

dispatchSubcommand() {
	local sub="$1"; shift || true
	case "$sub" in
		setup)
			setupFeature g_opts
			;;
		update)
			updateFeature g_opts
			;;
		backup)
			backupFeature g_opts
			;;
		restore)
			restoreFeature g_opts
			;;
		help|"")
			helpFeature "${SSDB_TOOL_VERSION}"
			;;
		version)
			versionFeature "${SSDB_TOOL_VERSION}"
			;;
		*)
			logError "Invalid subcommand: $sub"
			helpFeature "${SSDB_TOOL_VERSION}"
			exit 2
			;;
	esac
}

main() {
	# Test mode: skip system operations (locks, signals, actual execution)
	if [[ "${SSDB_TEST_MODE:-}" == "1" ]]; then
		local original_argc=$#
		if ! parseArgs "$@"; then
			usageAndExit
			return 2
		fi
		
		# Priority Rules (test mode - just return status)
		if [[ "${g_opts[version]:-}" == "1" ]]; then
			printToolVersion
			return 0
		fi
		if [[ "${g_opts[help]:-}" == "1" ]]; then
			usageAndExit
		fi
		if [[ "${g_opts[version_all]:-}" == "1" ]]; then
			printAllVersions
			return 0
		fi
		
		# Load configuration without side effects
		local env_file="${g_opts[env_file]:-.env}"
		loadConfigDefaults g_opts
		if [[ -f "$env_file" ]]; then
			loadEnvAllowedIntoMap "$env_file" g_opts
		fi
		mergeEnvironmentOverrides g_opts
		
		# In test mode, treat everything as dry-run
		g_opts[dry_run]="1"
		logInfo "Test mode enabled (all operations are dry-run)"
		
		# No CLI args at all => help
		if [[ $original_argc -eq 0 ]]; then
			usageAndExit
		fi
		
		dispatchSubcommand "$g_subcommand"
		return $?
	fi
	
	# Normal mode: full system operations
	setupSignalHandlers
	acquireLock || {
		logError "Another ssdb instance is running (lock present)."
		exit 1
	}
	trap 'releaseLock' EXIT

	local original_argc=$#
	if ! parseArgs "$@"; then
		usageAndExit
		return 2
	fi

	# Priority Rules
	if [[ "${g_opts[version]:-}" == "1" ]]; then
		printToolVersion
		exit 0
	fi
	if [[ "${g_opts[help]:-}" == "1" ]]; then
		usageAndExit
	fi
	if [[ "${g_opts[version_all]:-}" == "1" ]]; then
		printAllVersions
		exit 0
	fi

	# Load .env with allowed keys only; merge with CLI following Env > CLI > .env
	local env_file="${g_opts[env_file]:-.env}"
	loadConfigDefaults g_opts
	loadEnvAllowedIntoMap "$env_file" g_opts
	mergeEnvironmentOverrides g_opts

	# Dry-run flag propagates to services via config map
	if [[ "${g_opts[dry_run]:-}" == "1" ]]; then
		logInfo "Dry-run mode enabled"
	fi

	# No CLI args at all => help (takes precedence over any .env content)
	if [[ $original_argc -eq 0 ]]; then
		usageAndExit
	fi

	# Only dispatch if we have a subcommand
	if [[ -n "$g_subcommand" ]]; then
		dispatchSubcommand "$g_subcommand"
	fi
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
	main "$@"
fi
