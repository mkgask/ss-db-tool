#!/usr/bin/env bash

# Low-level version display

get_tool_version() {
	local tool="$1"
	get_current_version "$tool"
}

get_latest_tool_version() {
	local tool="$1"
	get_latest_version "$tool"
}

display_versions() {
	# Safely read newline-separated tools into an array
	local -a tools
	# Use mapfile (readarray) to split on newlines robustly
	mapfile -t tools < <(getManagedTools all)
	displayVersionList "${tools[@]}"
}
