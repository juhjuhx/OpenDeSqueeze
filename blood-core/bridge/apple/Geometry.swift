import Foundation
enum BloodGeometry {
    enum GeometryError: Error { case invalidDimensions }
    static func output(width: UInt64, height: UInt64, factor: UInt64, preserveHeight: Bool) throws -> (width: Int, height: Int) {
        let w = ods_output_width(width, factor, preserveHeight)
        let h = ods_output_height(height, factor, preserveHeight)
        guard w >= 2, h >= 2, let wi = Int(exactly: w), let hi = Int(exactly: h) else { throw GeometryError.invalidDimensions }
        return (wi, hi)
    }
}
