import Foundation
import CoreGraphics

@main struct VideoGeometryTests {
    static func main() throws {
        func close(_ actual: CGFloat, _ expected: CGFloat) {
            precondition(abs(actual - expected) < 0.00001, "\(actual) != \(expected)")
        }
        let natural = CGSize(width: 6000, height: 4000)
        let portrait = CGAffineTransform(a: 0, b: 1, c: -1, d: 0, tx: 4000, ty: 0)
        let display = try VideoGeometry.displaySize(naturalSize: natural, preferred: portrait)
        close(display.width, 4000)
        close(display.height, 6000)
        let p = try VideoGeometry.plan(naturalSize: natural, preferred: portrait, outputWidth: 5320, outputHeight: 6000)
        let corrected = CGRect(origin: .zero, size: natural).applying(p.transform).standardized
        close(corrected.minX, 0); close(corrected.minY, 0)
        close(corrected.width, 5320); close(corrected.height, 6000)
        let mirrored = CGAffineTransform(a: -1, b: 0, c: 0, d: 1, tx: 6000, ty: -120)
        let q = try VideoGeometry.plan(naturalSize: natural, preferred: mirrored, outputWidth: 6000, outputHeight: 2666)
        let flipped = CGRect(origin: .zero, size: natural).applying(q.transform).standardized
        close(flipped.minX, 0); close(flipped.minY, 0)
        close(flipped.width, 6000); close(flipped.height, 2666)
        do {
            _ = try VideoGeometry.plan(naturalSize: .zero, preferred: .identity, outputWidth: 10, outputHeight: 10)
            preconditionFailure("Invalid input accepted")
        } catch MediaGeometryError.invalid {}
        print("VideoGeometry: portrait, mirrored, zero input PASS")
    }
}
