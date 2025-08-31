#!/usr/bin/env bash

# Feature: update

updateFeature() {
	local -n _opts_ref="$1"
	
	logInfo "Checking managed tools versions (current vs latest if available)"
	local -a tools
	mapfile -t tools < <(getManagedTools all)
	displayVersionList "${tools[@]}"

	# Check if any tool has updates; if none, exit early
	local -a need_update
	mapfile -t need_update < <(listToolsNeedingUpdate "${tools[@]}")
	if (( ${#need_update[@]} == 0 )); then
		logSuccess "No tools need updates"
		return 0
	fi
	
	# Dry-run: show what would be updated
	if [[ "${_opts_ref[dry_run]:-}" == "1" ]]; then
		logInfo "[DRY-RUN] Would update installed database client tools via system package manager"
		return 0
	fi
	
	if ! promptConfirmation "Proceed with updating installed tools via system package manager?"; then
		logWarn "Update cancelled by user"
		return 0
	fi
	update_tools
}
