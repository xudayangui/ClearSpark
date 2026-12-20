#!/bin/bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
APP_NAME="ClearSpark"
APP_VERSION="${APP_VERSION:-1.0.0}"
BUNDLE_ID="${BUNDLE_ID:-io.clearspark.app}"
ARCH="$(uname -m)"
APP_BUNDLE="$ROOT_DIR/$APP_NAME.app"
CONTENTS="$APP_BUNDLE/Contents"
MACOS_DIR="$CONTENTS/MacOS"
RESOURCES_DIR="$CONTENTS/Resources"
DIST_DIR="$ROOT_DIR/dist"
BUILD_DMG="${BUILD_DMG:-0}"

if [[ "${1:-}" == "--dmg" ]]; then
  BUILD_DMG=1
fi

MODULE_CACHE_DIR="$(mktemp -d "${TMPDIR:-/tmp}/clearspark-cache.XXXXXX")"
DMG_STAGING_DIR=""
cleanup() {
  rm -rf "$MODULE_CACHE_DIR"
  if [[ -n "$DMG_STAGING_DIR" && -d "$DMG_STAGING_DIR" ]]; then
    rm -rf "$DMG_STAGING_DIR"
  fi
}
trap cleanup EXIT

echo "==> 清理旧构建产物..."
rm -rf "$APP_BUNDLE" "$ROOT_DIR/.AppIcon.iconset" "$ROOT_DIR/AppIcon.iconset"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"

echo "==> 编译原生 SwiftUI 应用 ($ARCH)..."
swiftc \
  -O \
  -parse-as-library \
  -module-cache-path "$MODULE_CACHE_DIR" \
  -framework SwiftUI \
  -framework AppKit \
  -framework Security \
  "$ROOT_DIR/Sources/"*.swift \
  -o "$MACOS_DIR/$APP_NAME"

echo "==> 生成应用图标 (AppIcon.icns)..."
rm -rf "$ROOT_DIR/AppIcon.iconset"

swift -module-cache-path "$MODULE_CACHE_DIR" - "$RESOURCES_DIR/AppIcon.icns" <<'SWIFT'
import AppKit
import Foundation

let outPath = CommandLine.arguments[1]
let entries: [(Int, String)] = [
    (16, "icp4"),
    (32, "icp5"),
    (64, "icp6"),
    (128, "ic07"),
    (256, "ic08"),
    (512, "ic09"),
    (1024, "ic10"),
]

var body = Data()

for (px, ostype) in entries {
    let size = NSSize(width: px, height: px)
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: px,
        pixelsHigh: px,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

    let rect = NSRect(origin: .zero, size: size)
    let inset = CGFloat(px) * 0.06
    let card = rect.insetBy(dx: inset, dy: inset)
    let radius = card.width * 0.22
    let path = NSBezierPath(roundedRect: card, xRadius: radius, yRadius: radius)

    let gradient = NSGradient(
        starting: NSColor(calibratedRed: 0.0, green: 0.478, blue: 1.0, alpha: 1.0),
        ending: NSColor(calibratedRed: 0.22, green: 0.74, blue: 0.97, alpha: 1.0)
    )!
    gradient.draw(in: path, angle: -45)

    let cx = CGFloat(px) * 0.5
    let cy = CGFloat(px) * 0.5
    let rOuter = CGFloat(px) * 0.30
    let rInner = CGFloat(px) * 0.085
    let star = NSBezierPath()
    star.move(to: NSPoint(x: cx, y: cy + rOuter))
    star.curve(to: NSPoint(x: cx + rOuter, y: cy), controlPoint1: NSPoint(x: cx + rInner, y: cy + rInner), controlPoint2: NSPoint(x: cx + rInner, y: cy + rInner))
    star.curve(to: NSPoint(x: cx, y: cy - rOuter), controlPoint1: NSPoint(x: cx + rInner, y: cy - rInner), controlPoint2: NSPoint(x: cx + rInner, y: cy - rInner))
    star.curve(to: NSPoint(x: cx - rOuter, y: cy), controlPoint1: NSPoint(x: cx - rInner, y: cy - rInner), controlPoint2: NSPoint(x: cx - rInner, y: cy - rInner))
    star.curve(to: NSPoint(x: cx, y: cy + rOuter), controlPoint1: NSPoint(x: cx - rInner, y: cy + rInner), controlPoint2: NSPoint(x: cx - rInner, y: cy + rInner))
    star.close()
    NSColor.white.withAlphaComponent(0.95).setFill()
    star.fill()

    let sCx = CGFloat(px) * 0.72
    let sCy = CGFloat(px) * 0.72
    let sR = CGFloat(px) * 0.08
    let sIn = CGFloat(px) * 0.025
    let smallStar = NSBezierPath()
    smallStar.move(to: NSPoint(x: sCx, y: sCy + sR))
    smallStar.curve(to: NSPoint(x: sCx + sR, y: sCy), controlPoint1: NSPoint(x: sCx + sIn, y: sCy + sIn), controlPoint2: NSPoint(x: sCx + sIn, y: sCy + sIn))
    smallStar.curve(to: NSPoint(x: sCx, y: sCy - sR), controlPoint1: NSPoint(x: sCx + sIn, y: sCy - sIn), controlPoint2: NSPoint(x: sCx + sIn, y: sCy - sIn))
    smallStar.curve(to: NSPoint(x: sCx - sR, y: sCy), controlPoint1: NSPoint(x: sCx - sIn, y: sCy - sIn), controlPoint2: NSPoint(x: sCx - sIn, y: sCy - sIn))
    smallStar.curve(to: NSPoint(x: sCx, y: sCy + sR), controlPoint1: NSPoint(x: sCx - sIn, y: sCy + sIn), controlPoint2: NSPoint(x: sCx - sIn, y: sCy + sIn))
    smallStar.close()
    NSColor.white.withAlphaComponent(0.85).setFill()
    smallStar.fill()

    NSGraphicsContext.restoreGraphicsState()

    let png = rep.representation(using: .png, properties: [:])!
    var chunkLen = UInt32(8 + png.count).bigEndian
    body.append(contentsOf: ostype.utf8)
    withUnsafeBytes(of: &chunkLen) { body.append(contentsOf: $0) }
    body.append(png)
}

var icns = Data("icns".utf8)
var totalLen = UInt32(8 + body.count).bigEndian
withUnsafeBytes(of: &totalLen) { icns.append(contentsOf: $0) }
icns.append(body)
try icns.write(to: URL(fileURLWithPath: outPath))
SWIFT

echo "==> 写入 Info.plist..."
cat > "$CONTENTS/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>zh_CN</string>
    <key>CFBundleExecutable</key>
    <string>ClearSpark</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>${BUNDLE_ID}</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>ClearSpark</string>
    <key>CFBundleDisplayName</key>
    <string>ClearSpark</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>${APP_VERSION}</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSHumanReadableCopyright</key>
    <string>Copyright © 2026 ClearSpark Contributors. Licensed under MIT.</string>
</dict>
</plist>
PLIST

echo "==> 本地 ad-hoc 签名..."
codesign --force --deep --sign - "$APP_BUNDLE"

echo "==> 构建完成: $APP_BUNDLE"
ls -lh "$MACOS_DIR/$APP_NAME"

if [[ "$BUILD_DMG" == "1" ]]; then
  echo "==> 打包分发安装包 (DMG & ZIP)..."
  mkdir -p "$DIST_DIR"
  DMG_NAME="${APP_NAME}-v${APP_VERSION}-macOS-${ARCH}.dmg"
  ZIP_NAME="${APP_NAME}-v${APP_VERSION}-macOS-${ARCH}.zip"
  rm -f "$DIST_DIR/$DMG_NAME" "$DIST_DIR/$ZIP_NAME"

  DMG_STAGING_DIR="$(mktemp -d "${TMPDIR:-/tmp}/clearspark-dmg.XXXXXX")"
  cp -R "$APP_BUNDLE" "$DMG_STAGING_DIR/"
  ln -s /Applications "$DMG_STAGING_DIR/Applications"

  hdiutil create \
    -volname "$APP_NAME $APP_VERSION" \
    -srcfolder "$DMG_STAGING_DIR" \
    -ov \
    -format UDZO \
    "$DIST_DIR/$DMG_NAME" >/dev/null

  ditto -c -k --sequesterRsrc --keepParent "$APP_BUNDLE" "$DIST_DIR/$ZIP_NAME"

  echo "==> 分发包已生成:"
  ls -lh "$DIST_DIR/$DMG_NAME" "$DIST_DIR/$ZIP_NAME"
fi
