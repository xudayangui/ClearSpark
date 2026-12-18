#!/bin/bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
APP_NAME="ClearSpark"
APP_BUNDLE="$ROOT_DIR/$APP_NAME.app"
CONTENTS="$APP_BUNDLE/Contents"
MACOS_DIR="$CONTENTS/MacOS"
RESOURCES_DIR="$CONTENTS/Resources"

echo "==> 清理旧构建产物..."
rm -rf "$APP_BUNDLE" "$ROOT_DIR/.AppIcon.iconset" "$ROOT_DIR/AppIcon.iconset"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"

echo "==> 编译原生 SwiftUI 应用..."
mkdir -p /tmp/clearspark-module-cache
swiftc \
  -O \
  -parse-as-library \
  -module-cache-path /tmp/clearspark-module-cache \
  -framework SwiftUI \
  -framework AppKit \
  "$ROOT_DIR/Sources/"*.swift \
  -o "$MACOS_DIR/$APP_NAME"

echo "==> 生成应用图标 (AppIcon.icns)..."
rm -rf "$ROOT_DIR/AppIcon.iconset"

swift -module-cache-path /tmp/clearspark-module-cache - "$RESOURCES_DIR/AppIcon.icns" <<'SWIFT'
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
        starting: NSColor(calibratedRed: 0.09, green: 0.28, blue: 0.56, alpha: 1.0),
        ending: NSColor(calibratedRed: 0.08, green: 0.62, blue: 0.72, alpha: 1.0)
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
cat > "$CONTENTS/Info.plist" <<'PLIST'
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
    <string>com.dayangui.clearspark</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>ClearSpark</string>
    <key>CFBundleDisplayName</key>
    <string>ClearSpark</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSHumanReadableCopyright</key>
    <string>Copyright © 2026 ClearSpark. All rights reserved.</string>
</dict>
</plist>
PLIST

echo "==> 本地 ad-hoc 签名..."
codesign --force --deep --sign - "$APP_BUNDLE"

echo "==> 构建完成: $APP_BUNDLE"
ls -lh "$MACOS_DIR/$APP_NAME"
