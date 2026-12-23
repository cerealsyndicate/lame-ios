#!/bin/bash
# Builds LAME.xcframework from the official source next to this script.
# To update: replace the tarball, version and checksum, then run this.
# https://sourceforge.net/projects/lame/files/lame/
set -euo pipefail

version=4.1
sha256=9e429838b6f7d222c1c8b13aba22adf51a3dbb5e85ef835a1a9dc3d17967bb11
minimum=27.0

here=$(cd "$(dirname "$0")" && pwd)
tarball="$here/lame-$version.tar.gz"
echo "$sha256  $tarball" | shasum -a 256 -c -
work=$(mktemp -d)
echo "Building in $work"

# name, SDK, target triple suffix, plist platform
slice() {
    local name=$1 sdk=$2 target="arm64-apple-$3" platform=$4
    local root="$work/$name" sysroot cc
    sysroot=$(xcrun --sdk "$sdk" --show-sdk-path)
    cc="$(xcrun --sdk "$sdk" --find clang) -target $target -isysroot $sysroot"
    mkdir -p "$root"
    tar xzf "$tarball" -C "$root"
    (
        cd "$root/lame-$version"
        # Only the encoder library: no decoder, command line tools or translations.
        ./configure --host=aarch64-apple-darwin CC="$cc" CFLAGS="-O3" \
            --disable-shared --enable-static --with-pic \
            --disable-decoder --disable-frontend --disable-analyzer-hooks --disable-dependency-tracking
        make -j4 -C libmp3lame
    ) > "$root/build.log" 2>&1 || { tail -30 "$root/build.log"; exit 1; }

    local framework="$root/LAME.framework" contents="$root/LAME.framework" resources="$root/LAME.framework"
    local install_name="@rpath/LAME.framework/LAME"
    if [ "$sdk" = macosx ]; then
        contents="$framework/Versions/A"
        resources="$contents/Resources"
        install_name="@rpath/LAME.framework/Versions/A/LAME"
    fi
    mkdir -p "$contents/Headers" "$contents/Modules" "$resources"
    $cc -dynamiclib -Wl,-force_load,"$root/lame-$version/libmp3lame/.libs/libmp3lame.a" \
        -install_name "$install_name" -current_version "$version" -compatibility_version 1.0 -o "$contents/LAME"
    cp "$root/lame-$version/include/lame.h" "$contents/Headers/"
    cat > "$contents/Modules/module.modulemap" <<'MAP'
framework module LAME {
  umbrella header "lame.h"
  export *
}
MAP
    local minimum_key=MinimumOSVersion
    [ "$sdk" = macosx ] && minimum_key=LSMinimumSystemVersion
    cat > "$resources/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key><string>en</string>
    <key>CFBundleExecutable</key><string>LAME</string>
    <key>CFBundleIdentifier</key><string>io.sourceforge.lame</string>
    <key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
    <key>CFBundleName</key><string>LAME</string>
    <key>CFBundlePackageType</key><string>FMWK</string>
    <key>CFBundleShortVersionString</key><string>$version</string>
    <key>CFBundleSupportedPlatforms</key><array><string>$platform</string></array>
    <key>CFBundleVersion</key><string>$version</string>
    <key>$minimum_key</key><string>$minimum</string>
</dict>
</plist>
PLIST
    if [ "$sdk" = macosx ]; then
        ln -s A "$framework/Versions/Current"
        for item in LAME Headers Modules Resources; do ln -s "Versions/Current/$item" "$framework/$item"; done
    fi
    codesign --force --sign - "$framework"
}

slice ios iphoneos "ios$minimum" iPhoneOS &
ios=$!
slice simulator iphonesimulator "ios$minimum-simulator" iPhoneSimulator &
simulator=$!
# Only for running the engine tests with `swift test`.
slice macos macosx "macos$minimum" MacOSX &
macos=$!
wait $ios; wait $simulator; wait $macos

rm -rf "$here/LAME.xcframework"
xcodebuild -create-xcframework \
    -framework "$work/ios/LAME.framework" \
    -framework "$work/simulator/LAME.framework" \
    -framework "$work/macos/LAME.framework" \
    -output "$here/LAME.xcframework"
