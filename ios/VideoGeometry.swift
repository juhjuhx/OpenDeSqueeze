import Foundation
import CoreGraphics

enum MediaGeometryError: LocalizedError {
    case invalid
    var errorDescription: String? { "Unsupported dimensions or transform." }
}

struct VideoGeometry {
    let width: Int
    let height: Int
    let transform: CGAffineTransform

    /// Normalize the encoded track into its display-oriented rectangle before applying
    /// the separately computed Blood output dimensions. Never crop a rotated/mirrored track.
    static func plan(naturalSize: CGSize, preferred: CGAffineTransform,
                     outputWidth: Int, outputHeight: Int) throws -> VideoGeometry {
        let bounds = CGRect(origin: .zero, size: naturalSize).applying(preferred).standardized
        guard bounds.width.isFinite, bounds.height.isFinite, bounds.minX.isFinite,
              bounds.minY.isFinite, bounds.width > 0, bounds.height > 0,
              outputWidth >= 2, outputHeight >= 2 else { throw MediaGeometryError.invalid }
        let transform = preferred
            .concatenating(CGAffineTransform(translationX: -bounds.minX, y: -bounds.minY))
            .concatenating(CGAffineTransform(scaleX: CGFloat(outputWidth) / bounds.width,
                                            y: CGFloat(outputHeight) / bounds.height))
        return VideoGeometry(width: outputWidth, height: outputHeight, transform: transform)
    }

    static func displaySize(naturalSize: CGSize, preferred: CGAffineTransform) throws -> CGSize {
        let b = CGRect(origin: .zero, size: naturalSize).applying(preferred).standardized
        guard b.width.isFinite, b.height.isFinite, b.width >= 2, b.height >= 2,
              b.width <= 16_384, b.height <= 16_384 else { throw MediaGeometryError.invalid }
        return b.size
    }
}
