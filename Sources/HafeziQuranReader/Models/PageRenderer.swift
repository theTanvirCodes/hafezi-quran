import Accelerate
import AppKit
import PDFKit

/// Turns the 1-bit mushaf scan into smooth page images.
///
/// Nothing here edits the script itself: the scan is read at its own resolution, its stair-stepped
/// edges are smoothed, and the result is resampled to the exact pixels the page covers on screen.
enum PageRenderer {
    struct GrayPage {
        let width: Int
        let height: Int
        let pixels: Data

        var image: CGImage? {
            guard let provider = CGDataProvider(data: pixels as CFData) else { return nil }
            return CGImage(
                width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 8, bytesPerRow: width,
                space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.none.rawValue),
                provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent
            )
        }
    }

    // MARK: - Opening the PDF

    /// Opens the PDF without the website address that was stamped under every page.
    /// The stamp is a separate layer (`Fm0`), so its name is changed in memory and the layer is not
    /// drawn. The file on disk and the scanned page are left alone.
    static func openDocument(at url: URL) -> PDFDocument? {
        guard let document = PDFDocument(url: url) else { return nil }
        guard document.page(at: min(1, document.pageCount - 1))?.string?.contains("e-ilm.weebly.com") == true,
              var data = try? Data(contentsOf: url) else { return document }

        let stamp = Data("/XObject<</Fm0 ".utf8)
        let disabled = Data("/XObject<</FmX ".utf8) // same length: PDF byte offsets stay valid
        var from = data.startIndex
        while let hit = data.range(of: stamp, in: from..<data.endIndex) {
            data.replaceSubrange(hit, with: disabled)
            from = hit.upperBound
        }
        guard let clean = PDFDocument(data: data), clean.pageCount == document.pageCount else { return document }
        return clean
    }

    // MARK: - Scan

    /// The scan exactly as stored, one gray byte per scanned dot.
    static func scan(of page: PDFPage) -> GrayPage? {
        let bounds = page.bounds(for: .mediaBox)
        let size = scanSize(of: page) ?? CGSize(width: bounds.width * 300 / 72, height: bounds.height * 300 / 72)
        return drawGray(width: Int(size.width.rounded()), height: Int(size.height.rounded())) { ctx in
            ctx.interpolationQuality = .none
            ctx.scaleBy(x: size.width / bounds.width, y: size.height / bounds.height)
            page.draw(with: .mediaBox, to: ctx)
        }
    }

    /// The scan enlarged 1.5x with its jagged edges smoothed, so it stays clean when zoomed in.
    static func smoothed(_ scan: GrayPage) -> GrayPage? {
        guard let source = scan.image else { return nil }
        let width = scan.width * 3 / 2, height = scan.height * 3 / 2
        guard let large = drawGray(width: width, height: height, body: { ctx in
            ctx.interpolationQuality = .high
            ctx.draw(source, in: CGRect(x: 0, y: 0, width: width, height: height))
        }) else { return nil }

        var input = large.pixels
        var output = Data(count: width * height)
        let ok = input.withUnsafeMutableBytes { inBytes in
            output.withUnsafeMutableBytes { outBytes -> Bool in
                var src = vImage_Buffer(data: inBytes.baseAddress, height: vImagePixelCount(height), width: vImagePixelCount(width), rowBytes: width)
                var dst = vImage_Buffer(data: outBytes.baseAddress, height: vImagePixelCount(height), width: vImagePixelCount(width), rowBytes: width)
                guard vImageTentConvolve_Planar8(&src, &dst, nil, 0, 0, 3, 3, 0, vImage_Flags(kvImageEdgeExtend)) == kvImageNoError else { return false }
                return vImageTableLookUp_Planar8(&dst, &dst, edgeCurve, vImage_Flags(kvImageNoFlags)) == kvImageNoError
            }
        }
        return ok ? GrayPage(width: width, height: height, pixels: output) : nil
    }

    /// Re-tightens edges after smoothing. Symmetric around mid-gray, so strokes keep their thickness.
    private static let edgeCurve: [UInt8] = (0...255).map { value in
        UInt8(max(0, min(255, (Double(value) - 127.5) * 1.8 + 127.5)).rounded())
    }

    // MARK: - Display

    /// Fits the page inside `pixelSize` and colours it for the reading theme.
    static func display(_ page: GrayPage, theme: ReadingTheme, pixelSize: CGSize) -> CGImage? {
        let width = Int(pixelSize.width), height = Int(pixelSize.height)
        guard width > 0, height > 0, let source = page.image else { return nil }
        let scale = min(CGFloat(width) / CGFloat(page.width), CGFloat(height) / CGFloat(page.height))
        let fitted = CGSize(width: CGFloat(page.width) * scale, height: CGFloat(page.height) * scale)
        let target = CGRect(
            x: (CGFloat(width) - fitted.width) / 2, y: (CGFloat(height) - fitted.height) / 2,
            width: fitted.width, height: fitted.height
        )
        guard let gray = drawGray(width: width, height: height, body: { ctx in
            ctx.interpolationQuality = .high
            ctx.draw(source, in: target)
        }), let provider = CGDataProvider(data: gray.pixels as CFData),
            let rgb = CGColorSpace(name: CGColorSpace.sRGB),
            let space = CGColorSpace(indexedBaseSpace: rgb, last: 255, colorTable: palette(for: theme)) else { return nil }

        return CGImage(
            width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 8, bytesPerRow: width,
            space: space, bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.none.rawValue),
            provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent
        )
    }

    /// 256 colours from ink to paper. The slight curve keeps thin strokes dark after shrinking.
    private static func palette(for theme: ReadingTheme) -> [UInt8] {
        let colors = theme.inkAndPaper
        return (0...255).flatMap { value -> [UInt8] in
            let ink = pow(1 - Double(value) / 255, 0.8)
            return zip(colors.ink, colors.paper).map { UInt8(($1 + ($0 - $1) * ink).rounded()) }
        }
    }

    // MARK: - Helpers

    private static func drawGray(width: Int, height: Int, body: (CGContext) -> Void) -> GrayPage? {
        var pixels = Data(repeating: 255, count: width * height)
        let ok = pixels.withUnsafeMutableBytes { bytes -> Bool in
            guard let ctx = CGContext(
                data: bytes.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width,
                space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue
            ) else { return false }
            body(ctx)
            return true
        }
        return ok ? GrayPage(width: width, height: height, pixels: pixels) : nil
    }

    /// Pixel size of the largest image on the page.
    private static func scanSize(of page: PDFPage) -> CGSize? {
        guard let dictionary = page.pageRef?.dictionary else { return nil }
        var resources: CGPDFDictionaryRef?
        var objects: CGPDFDictionaryRef?
        guard CGPDFDictionaryGetDictionary(dictionary, "Resources", &resources), let resources,
              CGPDFDictionaryGetDictionary(resources, "XObject", &objects), let objects else { return nil }

        var best: CGSize?
        CGPDFDictionaryApplyBlock(objects, { _, object, _ in
            var stream: CGPDFStreamRef?
            var width = 0, height = 0
            if CGPDFObjectGetValue(object, .stream, &stream), let stream, let info = CGPDFStreamGetDictionary(stream),
               CGPDFDictionaryGetInteger(info, "Width", &width), CGPDFDictionaryGetInteger(info, "Height", &height),
               CGFloat(width * height) > (best.map { $0.width * $0.height } ?? 0) {
                best = CGSize(width: width, height: height)
            }
            return true
        }, nil)
        return best
    }
}
