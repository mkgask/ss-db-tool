#!/usr/bin/env bash

# Secure env interactions and password prompts

prompt_password() {
	local prompt_msg="${1:-Password: }"
	read -r -s -p "$prompt_msg" pw
	echo
	echo "$pw"
}

secure_password_input() {
	prompt_password "$@"
}

load_env_vars() {
	# Deprecated: we explicitly control keys via utilities/config.sh
	return 0
}
