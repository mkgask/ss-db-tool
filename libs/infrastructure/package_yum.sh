#!/usr/bin/env bash

# yum/dnf-backed version and install/update helpers

check_version_yum() { checkVersionYum "$@"; }
install_with_yum() { installWithYum "$@"; }
update_with_yum() { updateWithYum "$@"; }

checkVersionYum() {
	local tool="$1"
	local version
	if command -v rpm >/dev/null 2>&1; then
		# Use rpm to check installed version
		version="$(rpm -q "$tool" --qf '%{VERSION}-%{RELEASE}' 2>/dev/null)" 
		if [[ "$version" != *"not installed"* && -n "$version" ]]; then
			echo "$version"
		else
			echo ""
		fi
	else
		# Fallback to yum info for installed packages
		version="$(yum list installed "$tool" 2>/dev/null | awk 'NR>1{print $2; exit}')"
		if [[ -n "$version" ]]; then
			echo "$version"
		else
			echo ""
		fi
	fi
}

installWithYum() {
	local tool="$1"
	if command -v dnf >/dev/null 2>&1; then
		sudo dnf install -y "$tool"
	else
		sudo yum install -y "$tool"
	fi
}

updateWithYum() {
	local tool="$1"
	if command -v dnf >/dev/null 2>&1; then
		sudo dnf upgrade -y "$tool"
	else
		sudo yum update -y "$tool"
	fi
}

# Latest available version for yum/dnf
getLatestVersionYum() {
	local tool="$1"
	if command -v repoquery >/dev/null 2>&1; then
		repoquery --qf '%{VERSION}-%{RELEASE}' "$tool" 2>/dev/null | head -n1
		return 0
	fi
	if command -v dnf >/dev/null 2>&1; then
		dnf --quiet list available "$tool" 2>/dev/null | awk 'NR>1{print $2; exit}'
		return 0
	fi
	yum --quiet list available "$tool" 2>/dev/null | awk 'NR>1{print $2; exit}'
}
