#!/usr/bin/env bash
# Run from any directory. Tests receive a disposable user://, including saves
# and sound settings; a local player's records are never opened.
set -euo pipefail
cd "$(dirname "$0")/.."
engine=${GODOT_BIN:-godot}
scratch_dir=$(mktemp -d /tmp/clover-dashboard-XXXXXX)
trap 'rm -rf -- "$scratch_dir"' EXIT
export XDG_DATA_HOME="$scratch_dir/data"
export XDG_CACHE_HOME="$scratch_dir/cache"
export XDG_CONFIG_HOME="$scratch_dir/config"
mkdir -p "$XDG_DATA_HOME" "$XDG_CACHE_HOME" "$XDG_CONFIG_HOME"

# Godot can print a resource/script error and still return success. Surface
# either kind of failure and retain the specific failing command's output.
run_engine() {
    if ! "$engine" --headless "$@" >"$scratch_dir/output" 2>&1; then
        cat "$scratch_dir/output" >&2
        return 1
    fi
    if grep -Eq 'SCRIPT ERROR:|(^|[[:space:]])ERROR:' "$scratch_dir/output"; then
        cat "$scratch_dir/output" >&2
        return 1
    fi
    tail -n 5 "$scratch_dir/output"
}

run_engine --import
for test_file in tests/*.gd; do
    echo "Running $test_file"
    run_engine --fixed-fps 60 --script "$test_file"
done
run_engine --quit-after 5
