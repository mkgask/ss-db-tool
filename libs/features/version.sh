#!/usr/bin/env bash

# Feature: version

versionFeature() {
	local tool_version="$1"
	echo "$tool_version"
}

versionAllFeature() {
	local tool_version="$1"
	versionFeature "$tool_version"
	display_versions
}
