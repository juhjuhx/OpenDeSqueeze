import Foundation
enum Geometry {
    static func output(_ size: CGSize, factor: Double, preserveWidth: Bool) -> CGSize {
        func even(_ n: Double) -> Double { max(2, floor(n / 2) * 2) }
        return CGSize(width: even(preserveWidth ? size.width : size.width * factor),
                      height: even(preserveWidth ? size.height / factor : size.height))
    }
}
