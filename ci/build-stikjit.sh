#!/usr/bin/env bash
# Rebuild StikJIT 1.9.0 with full-width debugserver addresses. Its shipped
# nine-digit packet format truncates JIT mappings above 0xfffffffff on iPads.
set -euo pipefail

HENGE_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
STIKJIT_ROOT="${1:?StikJIT checkout path required}"
STIKJIT_REV=32287268fa5824f9edce4cb359f5833ce0cf7b00

git clone --depth 1 --branch 1.9.0 https://github.com/StikDebug/StikJIT.git "$STIKJIT_ROOT"
test "$(git -C "$STIKJIT_ROOT" rev-parse HEAD)" = "$STIKJIT_REV"
git -C "$STIKJIT_ROOT" apply "$HENGE_ROOT/ci/stikjit-high-address.patch"

cd "$STIKJIT_ROOT"
xcodegen generate
# 不做 library-evolution 构建：只产出二进制 .swiftmodule，避免 .swiftinterface 与本机 Swift 版本不一致导致解析报错
xcodebuild archive -project StikJIT.xcodeproj -scheme StikJIT -configuration Release \
    -sdk iphoneos -destination 'generic/platform=iOS' -archivePath build/StikJIT \
    BUILD_LIBRARY_FOR_DISTRIBUTION=NO CODE_SIGNING_ALLOWED=NO -quiet
# 手工组装 xcframework：只放二进制 .swiftmodule（create-xcframework 要求 library evolution，此处不适用）
FW="$STIKJIT_ROOT/build/StikJIT.xcarchive/Products/Library/Frameworks/StikJIT.framework"
OUT="$STIKJIT_ROOT/StikJIT.xcframework"
rm -rf "$OUT"
mkdir -p "$OUT/ios-arm64"
ditto "$FW" "$OUT/ios-arm64/StikJIT.framework"
cat > "$OUT/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>AvailableLibraries</key>
  <array>
    <dict>
      <key>LibraryIdentifier</key><string>ios-arm64</string>
      <key>LibraryPath</key><string>StikJIT.framework</string>
      <key>SupportedArchitectures</key><array><string>arm64</string></array>
      <key>SupportedPlatform</key><string>ios</string>
    </dict>
  </array>
  <key>CFBundlePackageType</key><string>XFWK</string>
  <key>XCFrameworkFormatVersion</key><string>1.0</string>
</dict>
</plist>
PLIST
echo "StikJIT.xcframework assembled:"; find "$OUT" -maxdepth 3 | head -20
