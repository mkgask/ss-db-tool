#!/usr/bin/env bash

# Simple lockfile-based mutual exclusion for ssdb.

readonly LOCK_DIR="/tmp"
readonly LOCK_FILE_NAME="ssdb.lock"

acquireLock() {
	local lock_path="${LOCK_DIR}/${LOCK_FILE_NAME}"
	if ( set -o noclobber; echo "$$" > "$lock_path" ) 2>/dev/null; then
		trap "rm -f \"${LOCK_DIR}/${LOCK_FILE_NAME}\"" EXIT
		return 0
	else
		return 1
	fi
}

releaseLock() {
	rm -f "${LOCK_DIR}/${LOCK_FILE_NAME}" || true
}

checkLockExists() {
	[[ -f "${LOCK_DIR}/${LOCK_FILE_NAME}" ]]
}

cleanupLock() {
	releaseLock
}
