#!/usr/bin/env bash

# apt-backed version and install/update helpers

check_version_apt() { checkVersionApt "$@"; }
install_with_apt() { installWithApt "$@"; }
update_with_apt() { updateWithApt "$@"; }

checkVersionApt() {
	local tool="$1"
	local version
	version="$(apt-cache policy "$tool" 2>/dev/null | sed -n 's/^\s\{2,\}Installed: \(.*\)$/\1/p' | head -n1)"
	if [[ -n "$version" && "$version" != "(none)" ]]; then
		echo "$version"
	else
		echo ""
	fi
}

installWithApt() {
	local tool="$1"
	sudo apt-get update -y && sudo apt-get install -y "$tool"
}

updateWithApt() {
	local tool="$1"
	sudo apt-get update -y && sudo apt-get install --only-upgrade -y "$tool"
}

# Latest available (Candidate) version from apt-cache policy
getLatestVersionApt() {
	local tool="$1"
	apt-cache policy "$tool" 2>/dev/null | sed -n 's/^\s\{2,\}Candidate: \(.*\)$/\1/p' | head -n1
}

# Resolve an apt package name for a given tool binary name, preferring meta-packages
# Returns the first package name that has a Candidate version according to apt-cache policy.
resolveAptPackageForTool() {
	local tool="$1"
	# Candidate package list by tool
	local candidates=()
	case "$tool" in
		pg_dump|pg_restore)
			candidates=("postgresql-client" "postgresql-client-common")
			;;
		mysql|mysqldump)
			# Prefer distro default, then MySQL, then MariaDB client
			candidates=("default-mysql-client" "mysql-client" "mariadb-client")
			;;
		*)
			# Fallback: try the tool name as-is
			candidates=("$tool")
			;;
	esac

	for pkg in "${candidates[@]}"; do
		local cand
		cand="$(apt-cache policy "$pkg" 2>/dev/null | sed -n 's/^\s\{2,\}Candidate: \(.*\)$/\1/p' | head -n1)"
		if [[ -n "$cand" && "$cand" != "(none)" ]]; then
			echo "$pkg"
			return 0
		fi
	done

	# Nothing resolved with a candidate; return original tool name
	echo "$tool"
}

# Get latest available version for a tool by resolving to an apt package
getLatestVersionForToolApt() {
	local tool="$1"
	local pkg
	pkg="$(resolveAptPackageForTool "$tool")"
	getLatestVersionApt "$pkg"
}
