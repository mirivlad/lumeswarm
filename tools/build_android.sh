#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-$HOME/.cache/lumeswarm-tools/Godot_v4.7.2-stable_linux.x86_64}"
KEYDIR="${LUMESWARM_KEYDIR:-$HOME/.local/share/lumeswarm/signing}"
SDK="${ANDROID_SDK_ROOT:-$HOME/.cache/lumeswarm-tools/android-sdk}"
BT="${ANDROID_BUILD_TOOLS:-$SDK/build-tools/35.0.1}"
TEMPLATE="${GODOT_ANDROID_TEMPLATE:-$HOME/.local/share/godot/export_templates/4.7.2.stable/android_release.apk}"
VERSION=$(sed -n 's/^config\/version="\([^"]*\)"/\1/p' project.godot)
test -n "$VERSION"
sha256sum --check assets/sprites/bosses.sha256
mkdir -p build
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
out="$PWD/build/Lumeswarm-$VERSION.apk"
"$GODOT" --headless --path . --editor --import
"$GODOT" --headless --path . --export-release Android "$work/raw.apk"
python3 tools/fix_android_export.py "$work/raw.apk" "$TEMPLATE" "$work/repaired.apk"
"$BT/zipalign" -f -P 16 4 "$work/repaired.apk" "$work/aligned.apk"
"$BT/apksigner" sign --ks "$KEYDIR/lumeswarm.keystore" --ks-key-alias lumeswarm --ks-pass "file:$KEYDIR/password" --v1-signing-enabled true --v2-signing-enabled true --v3-signing-enabled true --v4-signing-enabled false --out "$out" "$work/aligned.apk"
"$BT/apksigner" verify --verbose "$out"
"$BT/zipalign" -c -P 16 4 "$out"
test -s "$out"
