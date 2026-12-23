#!/bin/bash
set -euo pipefail
export TMPDIR=/tmp

PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$PROJECT_DIR"

echo "1. Building release binary with swiftc..."
mkdir -p "$PROJECT_DIR/.build/release"
swiftc -O \
  -target arm64-apple-macosx14.0 \
  -framework AppKit \
  -framework PDFKit \
  -framework UniformTypeIdentifiers \
  "$PROJECT_DIR/Sources/HafeziQuranReader/Models/QuranData.swift" \
  "$PROJECT_DIR/Sources/HafeziQuranReader/Models/QuranReaderStore.swift" \
  "$PROJECT_DIR/Sources/HafeziQuranReader/Views/MushafViewController.swift" \
  "$PROJECT_DIR/Sources/HafeziQuranReader/Views/SidebarViewController.swift" \
  "$PROJECT_DIR/Sources/HafeziQuranReader/Views/ParaPagePopoverController.swift" \
  "$PROJECT_DIR/Sources/HafeziQuranReader/MainWindowController.swift" \
  "$PROJECT_DIR/Sources/HafeziQuranReader/main.swift" \
  -o "$PROJECT_DIR/.build/release/HafeziQuranReader"

APP_NAME="HafeziQuran.app"
APP_DIR="$PROJECT_DIR/$APP_NAME"
rm -rf "$APP_DIR"
mkdir -p "$APP_DIR/Contents/MacOS"
mkdir -p "$APP_DIR/Contents/Resources"

echo "2. Copying executable and Hafezi Quran PDF..."
cp "$PROJECT_DIR/.build/release/HafeziQuranReader" "$APP_DIR/Contents/MacOS/HafeziQuranReader"
cp "$PROJECT_DIR/Resources/HafeziQuran.pdf" "$APP_DIR/Contents/Resources/HafeziQuran.pdf"

echo "3. Generating app icon..."
ICONSET_DIR="$PROJECT_DIR/.build/AppIcon.iconset"
rm -rf "$ICONSET_DIR"
mkdir -p "$ICONSET_DIR"

swift - "$ICONSET_DIR" <<'SWIFT'
import Foundation
import AppKit

let outDir = CommandLine.arguments[1]
let sizes: [(String, Int)] = [
    ("icon_16x16.png", 16),
    ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32),
    ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128),
    ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256),
    ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512),
    ("icon_512x512@2x.png", 1024)
]

func drawIcon(size: Int) -> Data? {
    let s = CGFloat(size)
    guard let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: size,
        pixelsHigh: size,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .calibratedRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    ) else { return nil }
    rep.size = NSSize(width: s, height: s)

    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

    let rect = NSRect(x: s * 0.06, y: s * 0.06, width: s * 0.88, height: s * 0.88)
    let path = NSBezierPath(roundedRect: rect, xRadius: s * 0.20, yRadius: s * 0.20)

    let gradient = NSGradient(
        starting: NSColor(red: 0.07, green: 0.36, blue: 0.24, alpha: 1.0),
        ending: NSColor(red: 0.03, green: 0.20, blue: 0.14, alpha: 1.0)
    )
    gradient?.draw(in: path, angle: -90)

    // Subtle gold inner border
    let innerRect = rect.insetBy(dx: s * 0.055, dy: s * 0.055)
    let innerPath = NSBezierPath(roundedRect: innerRect, xRadius: s * 0.15, yRadius: s * 0.15)
    NSColor(red: 0.86, green: 0.72, blue: 0.36, alpha: 0.85).setStroke()
    innerPath.lineWidth = max(1.0, s * 0.018)
    innerPath.stroke()

    // Open book pages silhouette in center
    let bookW = s * 0.50
    let bookH = s * 0.34
    let bx = (s - bookW) / 2
    let by = (s - bookH) / 2 - s * 0.02

    let leftPage = NSBezierPath(roundedRect: NSRect(x: bx, y: by, width: bookW * 0.48, height: bookH), xRadius: s * 0.025, yRadius: s * 0.025)
    let rightPage = NSBezierPath(roundedRect: NSRect(x: bx + bookW * 0.52, y: by, width: bookW * 0.48, height: bookH), xRadius: s * 0.025, yRadius: s * 0.025)
    NSColor(red: 0.98, green: 0.95, blue: 0.87, alpha: 0.96).setFill()
    leftPage.fill()
    rightPage.fill()

    // Gold decorative lines on pages
    NSColor(red: 0.72, green: 0.56, blue: 0.22, alpha: 0.75).setStroke()
    for i in 1...4 {
        let ly = by + bookH * CGFloat(i) / 5.0
        let l1 = NSBezierPath()
        l1.move(to: NSPoint(x: bx + bookW * 0.08, y: ly))
        l1.line(to: NSPoint(x: bx + bookW * 0.40, y: ly))
        l1.lineWidth = max(1.0, s * 0.014)
        l1.stroke()

        let l2 = NSBezierPath()
        l2.move(to: NSPoint(x: bx + bookW * 0.60, y: ly))
        l2.line(to: NSPoint(x: bx + bookW * 0.92, y: ly))
        l2.lineWidth = max(1.0, s * 0.014)
        l2.stroke()
    }

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])
}

let icnsTypes: [(String, Int)] = [
    ("ic07", 128),
    ("ic08", 256),
    ("ic09", 512),
    ("ic10", 1024)
]

var body = Data()
for (fourCC, px) in icnsTypes {
    if let png = drawIcon(size: px) {
        body.append(contentsOf: fourCC.utf8)
        var chunkLen = UInt32(8 + png.count).bigEndian
        body.append(Data(bytes: &chunkLen, count: 4))
        body.append(png)
    }
}

var icns = Data("icns".utf8)
var totalLen = UInt32(8 + body.count).bigEndian
icns.append(Data(bytes: &totalLen, count: 4))
icns.append(body)
try icns.write(to: URL(fileURLWithPath: "\(outDir)/AppIcon.icns"))
SWIFT

cp "$ICONSET_DIR/AppIcon.icns" "$APP_DIR/Contents/Resources/AppIcon.icns"

echo "4. Writing Info.plist..."
cat > "$APP_DIR/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleExecutable</key>
    <string>HafeziQuranReader</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>com.islambangla.HafeziQuranReader</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>হাফেজী কুরআন</string>
    <key>CFBundleDisplayName</key>
    <string>হাফেজী কুরআন</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSPrincipalClass</key>
    <string>NSApplication</string>
</dict>
</plist>
PLIST

echo "5. Signing bundle (ad-hoc)..."
codesign --force --deep --sign - "$APP_DIR"

echo "Done! Built: $APP_DIR"
ls -lh "$APP_DIR/Contents/MacOS/HafeziQuranReader" "$APP_DIR/Contents/Resources/HafeziQuran.pdf"
