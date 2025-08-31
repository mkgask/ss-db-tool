#!/usr/bin/env bash

# Simple temporary file creation utilities

readonly TEMP_ROOT="/tmp"

# Create a temporary file with secure permissions and return the path
createTempFile() {
	umask 077
	local file
	file="$(mktemp "${TEMP_ROOT}/ssdb-$$-${RANDOM}.XXXXXX")"
	chmod 600 "$file"
	echo "$file"
}
