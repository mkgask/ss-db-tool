#!/usr/bin/env bash

# Feature: help

helpFeature() {
	local tool_version="$1"
	if [[ -n "$tool_version" ]]; then
		logInfo "SS DB Tool version: $tool_version"
	fi
	display_help
}
