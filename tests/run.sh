#!/usr/bin/env bash
# Minimal test runner (no external deps). Runs *.spec.sh files.
set -euo pipefail
cd -- "$(dirname -- "$0")"

failures=0
for f in *.spec.sh; do
	[ -f "$f" ] || continue
	echo "[TEST] $f"
	bash "$f" || failures=$((failures+1))
	echo
	done

if (( failures > 0 )); then
	echo "Failures: $failures"; exit 1
else
	echo "All tests passed"; exit 0
fi
