#!/usr/bin/env bash

# Signal handling for graceful shutdown and cleanup

setupSignalHandlers() {
	trap 'handleInterrupt' INT
	trap 'handleTermination' TERM
	trap 'handleHangup' HUP
	trap 'handleError' ERR
	trap 'cleanupOnExit' EXIT
}

cleanupOnExit() {
	# Note: Temporary file cleanup is now responsibility of calling code
	# using cleanupPath() or cleanupPaths() functions from tempfile.sh
	releaseLock || true
}

handleInterrupt() {
	logWarn "Interrupted by user (SIGINT). Cleaning up..."
	cleanupOnExit
	exit 130
}

handleTermination() {
	logError "Terminated (SIGTERM). Cleaning up..."
	cleanupOnExit
	exit 143
}

handleHangup() {
	logWarn "Received SIGHUP. No config reload implemented; ignoring."
}

handleError() {
	local line="${BASH_LINENO[0]:-?}"
	local cmd="${BASH_COMMAND:-?}"
	logError "Unexpected error at line ${line}: ${cmd}"
}
