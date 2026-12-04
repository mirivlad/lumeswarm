#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-$HOME/.cache/lumeswarm-tools/Godot_v4.7.2-stable_linux.x86_64}"
VERSION=$(sed -n 's/^config\/version="\([^"]*\)"/\1/p' project.godot)
test -n "$VERSION"
sha256sum --check assets/sprites/bosses.sha256
mkdir -p build/linux build/windows
"$GODOT" --headless --path . --editor --import
"$GODOT" --headless --path . --export-release Linux "$PWD/build/linux/Lumeswarm"
"$GODOT" --headless --path . --export-release "Windows Desktop" "$PWD/build/windows/Lumeswarm.exe"
test -x build/linux/Lumeswarm
test -s build/windows/Lumeswarm.exe
for platform in linux windows; do
  cp tools/DESKTOP_README.txt "build/$platform/README.txt"
  (cd "build/$platform" && zip -q -9 "../Lumeswarm-$VERSION-$platform-x86_64.zip" Lumeswarm* README.txt)
done
(cd build && sha256sum "Lumeswarm-$VERSION-linux-x86_64.zip" "Lumeswarm-$VERSION-windows-x86_64.zip" > "Lumeswarm-$VERSION-desktop.sha256")
