#!/bin/zsh
set -eu
cd -- "${0:A:h}"
out="${1:-$PWD}/AutoCAD 2027 RU.app"
mkdir -p "$out/Contents/MacOS"
cp Info.plist "$out/Contents/"
xcrun clang -fobjc-arc -O2 -Wall -arch arm64 -mmacosx-version-min=14.0 -framework AppKit Start.m -o "$out/Contents/MacOS/Start"
tempdir=$(mktemp -d)
trap 'rm -rf -- "$tempdir"' EXIT
mkdir -p "$out/Contents/Resources" "$tempdir/Start.iconset"
xcrun clang++ -fobjc-arc -std=c++17 -O2 -Wall -arch arm64 -mmacosx-version-min=14.0 -framework AppKit Icon.mm -o "$tempdir/icon"
"$tempdir/icon" "$tempdir/Start.iconset"
iconutil -c icns "$tempdir/Start.iconset" -o "$out/Contents/Resources/Start.icns"
codesign --force --sign - "$out"
codesign --verify --strict "$out"
