#!/usr/bin/env bash
# Stage the SDK runtime, headers and redistribution notices.
set -euo pipefail

platform=${1:?expected windows-x64 or macos-universal}
output=${2:-output}
version=v0.2.0-rc.2
base="https://github.com/marcosmmb/knightbus/releases/download/$version"

mkdir -p "$output"
output=$(cd "$output" && pwd)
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
    # Git Bash on the Windows runners does not include unzip.
    mkdir -p "$sdk"
    (cd "$sdk" && cmake -E tar xf "$archive")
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
        stage_sdk windows-x64 x86_64-pc-windows-msvc b3f3526f00764b5cb8e41a1b80f61216fd16424176f520809e79d5a8ce20ffd5
        cp "$work/windows-x64/lib/knightbus.dll" "$dest/lib/"
        ;;
    macos-universal)
        # Temporary source pin until the next published SDK includes storage approval.
        revision=8cab41b45c1796da9996bf6484f07fe2d664b7f2
        git init -q "$work/source"
        pushd "$work/source" >/dev/null
        git fetch --depth 1 https://github.com/marcosmmb/knightbus.git "$revision"
        git checkout -q --detach FETCH_HEAD
        [[ $(git rev-parse HEAD) == "$revision" ]]
        cp crates/knightbus-ffi/include/knightbus.{h,hpp} "$dest/include/"
        # Match the release tool's deployment target and Mach-O strip settings.
        export MACOSX_DEPLOYMENT_TARGET=13.0 CARGO_PROFILE_RELEASE_STRIP=none
        export CARGO_PROFILE_RELEASE_BUILD_OVERRIDE_STRIP=none
        rustup component add rust-docs
        rustup target add x86_64-apple-darwin aarch64-apple-darwin
        for target in x86_64-apple-darwin aarch64-apple-darwin; do
            cargo build --locked --release -p knightbus-ffi --features knightbus-sdk/mdns \
                --target "$target" --target-dir "$work/target"
            notices="$dest/KnightBus/$target"
            mkdir -p "$notices"
            cp LICENSE "$notices/"
            # Each architecture has its own dependency closure.
            PYTHONPATH=tools python3 - "$notices" "$target" "$revision" "$(git log -1 --format=%ct)" <<'PYTHON'
from pathlib import Path
import sys
from release_inventory import inventory
path, target, revision, epoch = sys.argv[1:]
inventory(Path(path), "Cargo.toml", target, ["knightbus-ffi"], revision,
          int(epoch), ("knightbus-sdk/mdns",))
PYTHON
        done
        popd >/dev/null
        library="$dest/lib/libknightbus.dylib"
        lipo -create "$work"/target/{aarch64,x86_64}-apple-darwin/release/libknightbus.dylib -output "$library"
        codesign --force --sign - "$library"
        archs=$(lipo -archs "$library")
        [[ " $archs " == *" arm64 "* && " $archs " == *" x86_64 "* ]]
        codesign --verify --all-architectures "$library"
        ;;
    *)
        echo "Unsupported KnightBus platform: $platform" >&2
        exit 1
        ;;
esac

mv "$dest" "$output/knightbus"
