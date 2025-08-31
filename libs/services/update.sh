#!/usr/bin/env bash

# Low-level update logic

update_tools() {
	# Test mode: simulate update without actual operations
	if [[ "${SSDB_TEST_MODE:-}" == "1" ]]; then
		logInfo "[TEST MODE] Would update installed database client tools"
		return 0
	fi

	# Load managed tools list safely as an array
	local -a tools
	mapfile -t tools < <(getManagedTools all)
	for t in "${tools[@]}"; do
		if check_tool_installed "$t"; then
			logInfo "Updating: $t"
			update_tool "$t"
		else
			logWarn "Skipping not-installed tool: $t"
		fi
	done
}
