#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-$HOME/.cache/lumeswarm-tools/Godot_v4.7.2-stable_linux.x86_64}"
KEYDIR="${LUMESWARM_KEYDIR:-$HOME/.local/share/lumeswarm/signing}"
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$KEYDIR/lumeswarm.keystore"
export GODOT_ANDROID_KEYSTORE_RELEASE_USER=lumeswarm
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="$(cat "$KEYDIR/password")"
mkdir -p build
"$GODOT" --headless --path . --editor --import
"$GODOT" --headless --path . --export-release Android "$PWD/build/Lumeswarm-0.1.0.apk"
test -s build/Lumeswarm-0.1.0.apk
