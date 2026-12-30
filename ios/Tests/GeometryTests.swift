import XCTest
final class GeometryTests: XCTestCase {
    func testWidth() { XCTAssertEqual(Geometry.output(CGSize(width: 3840, height: 2160), factor: 1.33, preserveWidth: true), CGSize(width: 3840, height: 1624)) }
    func testHeight() { XCTAssertEqual(Geometry.output(CGSize(width: 1920, height: 1080), factor: 2, preserveWidth: false), CGSize(width: 3840, height: 1080)) }
}
