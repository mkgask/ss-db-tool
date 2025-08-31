#!/usr/bin/env bash

# Infrastructure: package manager integration (detect, package names, versions, install/update)

# Define managed tools centrally
# Core database tools are the primary focus for version management
# Compression and system tools are checked but may not always be installable via package manager
getManagedTools() {
	local category="${1:-all}"
	case "$category" in
		core)
			printf '%s\n' pg_dump pg_restore mysqldump mysql psql
			;;
		compression)
			printf '%s\n' gzip bzip2 xz
			;;
		system)
			printf '%s\n' timeout
			;;
		all|*)
			printf '%s\n' pg_dump pg_restore mysqldump mysql psql gzip bzip2 xz timeout
			;;
	 esac
}

# Detect the system package manager
detect_package_manager() {
	if command -v apt-get >/dev/null 2>&1; then echo apt; return 0; fi
	if command -v yum >/dev/null 2>&1 || command -v dnf >/dev/null 2>&1; then echo yum; return 0; fi
	echo none; return 1
}

# Map a tool binary name to a package name for the detected package manager
# For apt, prefer meta packages where appropriate to maximize availability.
# Returns the package that is actually installed, if any, otherwise the preferred candidate.
getPackageName() {
	local tool="$1"
	local pm="$2"
	case "$pm" in
		apt)
			case "$tool" in
				pg_dump|pg_restore)
					echo "postgresql-client" ;;
				psql)
					echo "postgresql-client" ;;
				mysqldump|mysql)
					# Check what's actually installed first
					local candidates=("default-mysql-client" "mysql-client" "mariadb-client")
					for pkg in "${candidates[@]}"; do
						local installed
						installed="$(apt-cache policy "$pkg" 2>/dev/null | sed -n 's/^\s\{2,\}Installed: \(.*\)$/\1/p' | head -n1)"
						if [[ -n "$installed" && "$installed" != "(none)" ]]; then
							echo "$pkg"
							return 0
						fi
					done
					# If none installed, return preferred candidate
					echo "default-mysql-client" ;;
				gzip|bzip2)
					echo "$tool" ;;
				xz)
					echo "xz-utils" ;;
				timeout)
					echo "coreutils" ;;
				*) echo "$tool" ;;
			esac
			;;
		yum)
			case "$tool" in
				pg_dump|pg_restore|psql) echo "postgresql" ;;
				mysqldump|mysql) echo "mysql" ;;
				gzip|bzip2|xz) echo "$tool" ;;
				timeout) echo "coreutils" ;;
				*) echo "$tool" ;;
			esac
			;;
		*) echo "$tool" ;;
	esac
}

# Get installed (current) version from package manager, if available
get_current_version() {
	local tool="$1"
	local pm
	pm="$(detect_package_manager || echo none)"
	local pkg_name
	pkg_name="$(getPackageName "$tool" "$pm")"
	
	case "$pm" in
		apt)
			checkVersionApt "$pkg_name" 2>/dev/null || echo ""
			;;
		yum)
			checkVersionYum "$pkg_name" 2>/dev/null || echo ""
			;;
		*)
			# Fallback: if package manager detection fails, try direct tool version
			if command -v "$tool" >/dev/null 2>&1; then
				"$tool" --version 2>/dev/null | head -n1 | sed 's/.*\([0-9][0-9.\-]*\).*/\1/' || echo ""
			else
				echo ""
			fi
			;;
	esac
}

# Get latest available version from the package manager, mapping tool->package
get_latest_version() {
	local tool="$1"
	local pm
	pm="$(detect_package_manager || echo none)"
	local pkg_name
	pkg_name="$(getPackageName "$tool" "$pm")"
	case "$pm" in
		apt)
			getLatestVersionApt "$pkg_name" 2>/dev/null || true
			;;
		yum)
			getLatestVersionYum "$pkg_name" 2>/dev/null || true
			;;
		*)
			return 0
			;;
	esac
}

# CamelCase wrappers
getCurrentVersion() { get_current_version "$1"; }
getLatestVersion() { get_latest_version "$1"; }

# Install/update helpers
check_tool_installed() { command -v "$1" >/dev/null 2>&1; }

install_tool() {
	local tool="$1"
	local pm; pm="$(detect_package_manager || echo none)"
	local package_name; package_name="$(getPackageName "$tool" "$pm")"
	case "$pm" in
		apt) install_with_apt "$package_name" ;;
		yum) install_with_yum "$package_name" ;;
		*) logError "Unsupported package manager for install."; return 1 ;;
	esac
}

update_tool() {
	local tool="$1"
	local pm; pm="$(detect_package_manager || echo none)"
	local package_name; package_name="$(getPackageName "$tool" "$pm")"
	case "$pm" in
		apt) update_with_apt "$package_name" ;;
		yum) update_with_yum "$package_name" ;;
		*) logError "Unsupported package manager for update."; return 1 ;;
	esac
}

# Compare two version strings to see if they are equal
# This handles different version formats from different sources
compareVersions() {
	local current="$1"
	local latest="$2"
	
	# If either is empty, they can't be equal
	if [[ -z "$current" || -z "$latest" ]]; then
		return 1
	fi
	
	# Direct string comparison first
	if [[ "$current" == "$latest" ]]; then
		return 0
	fi
	
	# For apt packages, strip epoch if present in latest but not current
	if [[ "$latest" == *:* ]] && [[ "$current" != *:* ]]; then
		local latest_no_epoch="${latest#*:}"
		if [[ "$current" == "$latest_no_epoch" ]]; then
			return 0
		fi
	fi
	
	# Extract version numbers and compare
	local current_ver latest_ver
	current_ver="$(echo "$current" | sed 's/.*\([0-9][0-9.]*\).*/\1/')"
	latest_ver="$(echo "$latest" | sed 's/.*\([0-9][0-9.]*\).*/\1/')"
	
	if [[ "$current_ver" == "$latest_ver" ]]; then
		return 0
	fi
	
	return 1
}

# List tools that are not installed (one per line)
listToolsNeedingInstall() {
	local tools=("$@")
	for tool in "${tools[@]}"; do
		local current
		current="$(getCurrentVersion "$tool" 2>/dev/null || echo "")"
		if [[ -z "$current" ]]; then
			printf '%s\n' "$tool"
		fi
	done
}

# List tools that have an update available (one per line)
listToolsNeedingUpdate() {
	local tools=("$@")
	for tool in "${tools[@]}"; do
		local current latest
		current="$(getCurrentVersion "$tool" 2>/dev/null || echo "")"
		latest="$(getLatestVersion "$tool" 2>/dev/null || echo "")"
		# Only consider update when both versions are known and differ
		if [[ -n "$current" && -n "$latest" ]] && ! compareVersions "$current" "$latest"; then
			printf '%s\n' "$tool"
		fi
	done
}

# Display versions list with highlighting for tools needing install/update
displayVersionList() {
	local tools=("$@")
	for tool in "${tools[@]}"; do
		local current="$(getCurrentVersion "$tool" 2>/dev/null || echo "")"
		local latest="$(getLatestVersion "$tool" 2>/dev/null || echo "")"
		local status=""
		local color="${COLOR_GREEN:-}"

		if [[ -z "$current" ]]; then
			status=" [NEEDS INSTALL]"
			color="${COLOR_RED:-}"
		elif [[ -n "$latest" ]] && ! compareVersions "$current" "$latest"; then
			status=" [UPDATE AVAILABLE]"
			color="${COLOR_YELLOW:-}"
		else
			status=" [UP TO DATE]"
		fi

		if [[ -n "$color" && -n "${COLOR_RESET:-}" ]]; then
			echo -e "${color}  ${tool}: current='${current:-not installed}', latest='${latest:-unknown}'${status}${COLOR_RESET}"
		else
			echo "  ${tool}: current='${current:-not installed}', latest='${latest:-unknown}'${status}"
		fi
	done
}
