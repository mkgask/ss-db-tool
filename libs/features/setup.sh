#!/usr/bin/env bash

# Feature: setup

setupFeature() {
	local -n _opts_ref="$1"
	
	logInfo "Checking managed tools versions (current vs latest if available)"
	local -a tools
	mapfile -t tools < <(getManagedTools all)
	displayVersionList "${tools[@]}"

	# Check if any tool needs install; if none, exit early
	local -a need_install
	mapfile -t need_install < <(listToolsNeedingInstall "${tools[@]}")
	if (( ${#need_install[@]} == 0 )); then
		logSuccess "No tools need installation"
		return 0
	fi
	
	# Dry-run: show what would be installed
	if [[ "${_opts_ref[dry_run]:-}" == "1" ]]; then
		logInfo "[DRY-RUN] Would install missing database client tools via system package manager"
		return 0
	fi
	
	if ! promptConfirmation "Proceed with installing missing tools via system package manager?"; then
		logWarn "Setup cancelled by user"
		return 0
	fi
	install_missing_tools
}
