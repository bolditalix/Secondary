import AppKit
import UniformTypeIdentifiers

enum Icon {
    /// Purple, blue, green, orange and pink.
    static let colors = [0.74, 0.58, 0.38, 0.08, 0.93].map {
        NSColor(hue: $0, saturation: 0.7, brightness: 0.9, alpha: 1)
    }

    /// An app's icon in another color, with its shading kept.
    static func tinted(_ icon: NSImage, _ color: NSColor) -> NSImage {
        let isGray = averageSaturation(of: icon) < 0.15
        return draw { square in
            icon.draw(in: square)
            color.setFill()
            // Changing the hue does nothing to black and white, so color the light parts instead.
            square.fill(using: isGray ? .multiply : .hue)
            icon.draw(in: square, from: .zero, operation: .destinationIn, fraction: 1)
        }
    }

    /// A picture fitted into a square.
    static func fitted(_ picture: NSImage) -> NSImage {
        draw { square in
            let scale = min(square.width / picture.size.width, square.height / picture.size.height)
            let size = NSSize(width: picture.size.width * scale, height: picture.size.height * scale)
            picture.draw(in: NSRect(x: (square.width - size.width) / 2, y: (square.height - size.height) / 2,
                                    width: size.width, height: size.height))
        }
    }

    static func write(_ icon: NSImage, to url: URL) throws {
        let sizes = [16, 32, 64, 128, 256, 512, 1024]
        guard let file = CGImageDestinationCreateWithURL(url as CFURL, UTType.icns.identifier as CFString,
                                                         sizes.count, nil)
        else { throw Problem("The icon couldn’t be saved.") }
        for size in sizes {
            guard let image = bitmap(size, { icon.draw(in: $0) }).cgImage else { continue }
            CGImageDestinationAddImage(file, image, nil)
        }
        guard CGImageDestinationFinalize(file) else { throw Problem("The icon couldn’t be saved.") }
    }

    private static func draw(_ drawing: (NSRect) -> Void) -> NSImage {
        let image = NSImage(size: NSSize(width: 1024, height: 1024))
        image.addRepresentation(bitmap(1024, drawing))
        return image
    }

    private static func bitmap(_ size: Int, _ drawing: (NSRect) -> Void) -> NSBitmapImageRep {
        let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size,
                                      bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                      colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        drawing(NSRect(x: 0, y: 0, width: size, height: size))
        NSGraphicsContext.restoreGraphicsState()
        return bitmap
    }

    private static func averageSaturation(of icon: NSImage) -> CGFloat {
        let small = bitmap(32) { icon.draw(in: $0) }
        let pixels = (0..<32 * 32).compactMap { small.colorAt(x: $0 % 32, y: $0 / 32) }
            .filter { $0.alphaComponent > 0.5 }
        return pixels.map(\.saturationComponent).reduce(0, +) / CGFloat(max(pixels.count, 1))
    }
}
