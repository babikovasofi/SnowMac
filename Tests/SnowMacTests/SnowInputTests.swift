import CoreGraphics
import XCTest
@testable import SnowMac

final class SnowInputTests: XCTestCase {
    func testGroundAndDockInputStayOutsideTheNativeDock() {
        let dock = CGRect(x: 200, y: 0, width: 200, height: 60)
        let frame = SnowFrame(size: CGSize(width: 600, height: 400), flakes: [], drifts: [
            drift(id: nil, left: 0, width: 600, baseY: 0),
            drift(id: "dock", left: 200, width: 200, baseY: 60)
        ])

        let regions = SnowInputRegions.make(from: frame, dockBounds: dock)
        XCTAssertTrue(regions.allSatisfy { !$0.rect.intersects(dock) })
        XCTAssertTrue(regions.contains { $0.kind == .ground && $0.rect.maxX <= dock.minX })
        XCTAssertTrue(regions.contains { $0.kind == .ground && $0.rect.minX >= dock.maxX })
        XCTAssertTrue(regions.contains { $0.kind == .dock && $0.rect.minY == dock.maxY })
    }

    func testGroundSnowTapersOnBothSidesOfDock() {
        let dock = CGRect(x: 200, y: 0, width: 200, height: 60)
        let ground = drift(id: nil, left: 0, width: 600, baseY: 0)
        func depth(_ x: CGFloat) -> CGFloat {
            SnowInputRegions.depthScale(at: x, drift: ground, dockBounds: dock)
        }
        XCTAssertEqual(depth(150), 1)
        XCTAssertGreaterThan(depth(190), 0)
        XCTAssertLessThan(depth(190), 1)
        XCTAssertEqual(depth(190), depth(410))
        XCTAssertEqual(depth(200), 0)
        XCTAssertEqual(depth(300), 0)
    }

    func testWindowInputUsesOnlyVisibleSnowAndStaysAboveItsEdge() {
        let frame = SnowFrame(size: CGSize(width: 300, height: 180), flakes: [], drifts: [
            SnowDrift(id: "window", left: 55, right: 82, baseY: 121, firstColumnX: 50,
                      columnWidth: 10, heights: [3, 0, 4, 0])
        ])
        let rects = SnowInputRegions.make(from: frame, dockBounds: nil).map(\.rect)
        XCTAssertEqual(rects, [
            CGRect(x: 55, y: 121, width: 5, height: 4),
            CGRect(x: 70, y: 121, width: 10, height: 6)
        ])
    }

    func testDockCapLeavesAnInsetAtBothEnds() {
        let cap = drift(id: "dock", left: 100, width: 200, baseY: 60)
        XCTAssertEqual(SnowInputRegions.capEdgeInset(for: cap), 10)
        XCTAssertEqual(SnowInputRegions.depthScale(at: 110, drift: cap, dockBounds: nil), 0)
        XCTAssertEqual(SnowInputRegions.depthScale(at: 290, drift: cap, dockBounds: nil), 0)
        XCTAssertGreaterThan(SnowInputRegions.depthScale(at: 120, drift: cap, dockBounds: nil), 0)
        XCTAssertLessThan(SnowInputRegions.depthScale(at: 120, drift: cap, dockBounds: nil), 1)
        XCTAssertEqual(SnowInputRegions.depthScale(at: 200, drift: cap, dockBounds: nil), 1)
    }

    func testDockCapEdgeInsetIsHalf() {
        let drift = SnowDrift(id: "dock", left: 0, right: 200, baseY: 70,
                              firstColumnX: 0, columnWidth: 8,
                              heights: Array(repeating: 6, count: 25))
        XCTAssertEqual(SnowInputRegions.capEdgeInset(for: drift), 10)
    }

    private func drift(id: String?, left: CGFloat, width: CGFloat, baseY: CGFloat) -> SnowDrift {
        SnowDrift(id: id, left: left, right: left + width, baseY: baseY, firstColumnX: left,
                  columnWidth: 10, heights: Array(repeating: 8, count: Int(width / 10)))
    }
}
