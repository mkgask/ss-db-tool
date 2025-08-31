#!/usr/bin/env bash

# Low-level setup logic

install_missing_tools() {
	# Test mode: simulate installation without actual operations
	if [[ "${SSDB_TEST_MODE:-}" == "1" ]]; then
		logInfo "[TEST MODE] Would install missing database client tools"
		return 0
	fi

	# Load managed tools list safely as an array
	local -a tools
	mapfile -t tools < <(getManagedTools all)
	local to_install=()
	for t in "${tools[@]}"; do
		check_tool_installed "$t" || to_install+=("$t")
	done
	if (( ${#to_install[@]} == 0 )); then
		logSuccess "All tools already installed"
		return 0
	fi
	for t in "${to_install[@]}"; do
		logInfo "Installing: $t"
		install_tool "$t"
	done
}
