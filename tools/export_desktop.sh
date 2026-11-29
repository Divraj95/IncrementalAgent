#!/usr/bin/env bash
# Build two standalone ZIPs. The optional TPZ argument provisions release
# templates into an isolated cache after verifying the official release hash.
set -euo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd)
cd "$repo"
godot_bin=${GODOT_BIN:-godot}
if (( $# > 1 )); then
    echo "Usage: tools/export_desktop.sh [Godot_v4.7.2-stable_export_templates.tpz]" >&2
    exit 1
fi
if (( $# == 1 )); then
    # Supplying an archive selects a private editor data directory. The
    # developer's installed templates and settings stay available to their editor.
    archive=$1
    checksum=ca4d71c4d7b81dfc15d1a98baa07534aa95b03fdda78a0075b06672e1648d2e5f40980c9adc28d23e1b92e732ee7bf3461997aa804af74ec2fcd7a93ccb84079
    printf '%s  %s\n' "$checksum" "$archive" | sha512sum --check --status
    export XDG_DATA_HOME="$repo/.godot/release-tools/data"
    export XDG_CACHE_HOME="$repo/.godot/release-tools/cache"
    export XDG_CONFIG_HOME="$repo/.godot/release-tools/config"
    template_dir="$XDG_DATA_HOME/godot/export_templates/4.7.2.stable"
    mkdir -p "$template_dir" "$XDG_CACHE_HOME" "$XDG_CONFIG_HOME"
    unzip -joq "$archive" templates/version.txt templates/linux_release.x86_64 \
        templates/windows_release_x86_64.exe -d "$template_dir"
    chmod +x "$template_dir/linux_release.x86_64"
fi
version=$("$godot_bin" --version)
if [[ "$version" != 4.7.2.stable* ]]; then
    echo "This release configuration needs Godot 4.7.2 stable, found $version" >&2
    exit 1
fi
mkdir -p "$repo/build"
# Stage files outside the project so an editor rescan cannot import the builds.
stage=$(mktemp -d)
trap 'rm -rf -- "$stage"' EXIT
mkdir -p "$stage/linux" "$stage/windows"
# Godot can emit script or export errors with a zero process exit status.
# Reject these before publishing either bundle.
run_checked() {
    if ! "$@" > "$stage/step.log" 2>&1; then
        cat "$stage/step.log" >&2
        return 1
    fi
    if grep -Eq 'SCRIPT ERROR:|(^|[[:space:]])ERROR:' "$stage/step.log"; then
        cat "$stage/step.log" >&2
        return 1
    fi
}
run_checked "$godot_bin" --headless --path "$repo" --import
run_checked "$godot_bin" --headless --path "$repo" --export-release 'Linux x86_64' "$stage/linux/CloverDowns.x86_64"
run_checked "$godot_bin" --headless --path "$repo" --export-release 'Windows x86_64' "$stage/windows/CloverDowns.exe"
run_checked "$godot_bin" --headless --path "$repo" --script tools/release/write_engine_notices.gd -- "$stage/Godot-notices.txt"
# Launch the release itself with fresh user data; local campaigns are safe.
run_checked env XDG_DATA_HOME="$stage/smoke-data" "$stage/linux/CloverDowns.x86_64" --headless --quit-after 45
for platform in linux windows; do
    cp "$stage/Godot-notices.txt" "$stage/$platform/"
    # A build can be run directly after extracting this directory.
    (cd "$stage/$platform" && zip -q "$stage/CloverDowns-$platform-x86_64.zip" ./*)
    unzip -tq "$stage/CloverDowns-$platform-x86_64.zip"
    mv -f "$stage/CloverDowns-$platform-x86_64.zip" "$repo/build/"
done
echo "Built CloverDowns-{linux,windows}-x86_64.zip under $repo/build"
