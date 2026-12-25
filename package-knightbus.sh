#!/usr/bin/env bash
# Build the in-process SDK until a release includes kb_embedded_host_open.
set -euo pipefail

platform=${1:?expected windows-x64 or macos-universal}
output=${2:-output}
revision=2436e7b378ed44127c6750aeec3c1c4a7fc5774d
case "$platform" in
    windows-x64) python=python ;;
    macos-universal) python=python3 ;;
    *) echo "Unsupported KnightBus platform: $platform" >&2; exit 1 ;;
esac

mkdir -p "$output"
output=$(cd "$output" && pwd)
if [[ -e "$output/knightbus" ]]; then
    echo "KnightBus is already staged in $output" >&2
    exit 1
fi
work=$(mktemp -d "$output/.knightbus.XXXXXX")
trap 'rm -rf "$work"' EXIT
dest="$work/knightbus"
mkdir -p "$dest/lib" "$dest/KnightBus"
git init -q "$work/source"
cd "$work/source"
git fetch --depth 1 https://github.com/marcosmmb/knightbus.git "$revision"
git checkout -q --detach FETCH_HEAD
[[ $(git rev-parse HEAD) == "$revision" ]]

"$python" tools/release.py --component sdk --target-dir ../target --output ../sdk
sdk="$work/sdk"
grep -Fq "\"source_commit\": \"$revision\"" "$sdk/release.json"
cp -R "$sdk/include" "$dest/"
cp -R "$sdk"/{LICENSE,THIRD-PARTY-NOTICES.txt,dependency-licenses.json,release.json,licenses} "$dest/KnightBus/"
if [[ -d "$sdk/sources" ]]; then
    cp -R "$sdk/sources" "$dest/KnightBus/"
fi

if [[ $platform == windows-x64 ]]; then
    grep -Fq '"target": "x86_64-pc-windows-msvc"' "$sdk/release.json"
    cp "$sdk/lib/knightbus.dll" "$dest/lib/"
else
    case $(uname -m) in
        arm64) other=x86_64-apple-darwin ;;
        x86_64) other=aarch64-apple-darwin ;;
        *) exit 1 ;;
    esac
    # Match the native package's toolchain, minimum macOS and Cargo features.
    rustup target add "$other"
    export MACOSX_DEPLOYMENT_TARGET=13.0 CARGO_PROFILE_RELEASE_STRIP=none CARGO_PROFILE_RELEASE_BUILD_OVERRIDE_STRIP=none
    cargo build --locked --release -p knightbus-ffi --features knightbus-sdk/mdns \
        --target "$other" --target-dir ../target
    library="$dest/lib/libknightbus.dylib"
    lipo -create "$sdk/lib/libknightbus.dylib" "../target/$other/release/libknightbus.dylib" -output "$library"
    archs=$(lipo -archs "$library")
    [[ " $archs " == *" arm64 "* && " $archs " == *" x86_64 "* ]]
    codesign --force --sign - "$library"
    codesign --verify --all-architectures "$library"
fi
cd "$output"
mv "$dest" "$output/knightbus"
