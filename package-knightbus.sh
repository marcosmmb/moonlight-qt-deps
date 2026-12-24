#!/usr/bin/env bash
# Stage the SDK only. Services and drivers are installed separately.
set -euo pipefail

platform=${1:?expected windows-x64 or macos-universal}
output=${2:-output}
version=v0.2.0-rc.1
base="https://github.com/marcosmmb/knightbus/releases/download/$version"

mkdir -p "$output"
if [[ -e "$output/knightbus" ]]; then
    echo "KnightBus is already staged in $output" >&2
    exit 1
fi
work=$(mktemp -d "$output/.knightbus.XXXXXX")
trap 'rm -rf "$work"' EXIT
dest="$work/knightbus"
mkdir -p "$dest/include" "$dest/lib"

stage_sdk() {
    local name=$1 target=$2 digest=$3
    local sdk="$work/$name" notices="$dest/KnightBus/$name"
    local archive="$work/$name.zip" header

    curl -fsSL --retry 3 "$base/knightbus-sdk-$name.zip" -o "$archive"
    # Authenticate the entire archive before extracting any files.
    if [[ $(openssl dgst -sha256 -r "$archive" | cut -d' ' -f1) != "$digest" ]]; then
        echo "KnightBus checksum mismatch for $name" >&2
        exit 1
    fi
    unzip -q "$archive" -d "$sdk"
    grep -Fq '"component": "sdk"' "$sdk/release.json"
    grep -Fq "\"target\": \"$target\"" "$sdk/release.json"
    grep -Fq "\"version\": \"$version\"" "$sdk/release.json"

    for header in knightbus.h knightbus.hpp; do
        if [[ -f "$dest/include/$header" ]]; then
            cmp "$sdk/include/$header" "$dest/include/$header"
        else
            cp "$sdk/include/$header" "$dest/include/"
        fi
    done
    mkdir -p "$notices"
    cp -R "$sdk"/{LICENSE,THIRD-PARTY-NOTICES.txt,dependency-licenses.json,release.json,licenses} "$notices/"
    if [[ -d "$sdk/sources" ]]; then
        cp -R "$sdk/sources" "$notices/"
    fi
}

case "$platform" in
    windows-x64)
        stage_sdk windows-x64 x86_64-pc-windows-msvc 36492e6c161cb630a80134401162ddde62ed18730e88c7cc9275603091388e24
        cp "$work/windows-x64/lib/knightbus.dll" "$dest/lib/"
        ;;
    macos-universal)
        stage_sdk macos-arm64 aarch64-apple-darwin 59a17a515ba737711fcb5d6e65f28edaa753dc7e230702071dde01827f515ab9
        stage_sdk macos-x64 x86_64-apple-darwin a61ddea5a4dc8ee4046a4957e9fea6f4060b15a5a906b67cac1cf8e96b13f60d
        library="$dest/lib/libknightbus.dylib"
        lipo -create "$work"/macos-{arm64,x64}/lib/libknightbus.dylib -output "$library"
        lipo -info "$library"
        codesign --verify --all-architectures "$library"
        ;;
    *)
        echo "Unsupported KnightBus platform: $platform" >&2
        exit 1
        ;;
esac

mv "$dest" "$output/knightbus"
