#!/usr/bin/env bash
set -eu
umask 077
runner=${1:?Supply the current Cloud skill preview.py path}
app=$(python3 -IS "$(dirname "$0")/adapt.py")
echo "Preview sources in $app" >&2
build=$(python3 -IS "$runner" build "$app")
[[ "$build" =~ ^[a-f0-9]{64}$ ]] || exit 1
echo "$build"
