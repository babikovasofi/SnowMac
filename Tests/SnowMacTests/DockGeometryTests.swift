import XCTest
@testable import SnowMac

final class DockGeometryTests: XCTestCase {
    func testWideDockEstimateIsLimitedToTheDisplayWidth() throws {
        let display = DisplayGeometry(
            frame: CGRect(x: 0, y: 0, width: 1470, height: 956),
            visibleFrame: CGRect(x: 0, y: 74, width: 1470, height: 849)
        )
        let bounds = try XCTUnwrap(display.bottomDockBounds(
            itemCount: 30, verticalPadding: 26
        ))

        XCTAssertEqual(bounds.midX, 735)
        XCTAssertEqual(bounds.width, 1454)
        XCTAssertEqual(bounds.height, 74)
        XCTAssertGreaterThan(bounds.minX, 0)
    }

    func testLiveDockWidthDoesNotTreatExtraTopReservationAsIconSize() throws {
        let frame = CGRect(x: 0, y: 0, width: 1470, height: 956)
        let widths = try [(59.0, 39.0), (75.0, 49.0), (59.0, 49.0)].map { reserved, preference in
            let display = DisplayGeometry(
                frame: frame, visibleFrame: CGRect(x: 0, y: reserved, width: frame.width, height: 800)
            )
            return try XCTUnwrap(display.bottomDockBounds(
                itemCount: 20, preferredTileSize: preference
            )).width
        }

        XCTAssertEqual(widths[0], 863.4, accuracy: 0.1)
        XCTAssertEqual(widths[1], 1069.4, accuracy: 0.1)
        XCTAssertEqual(widths[2], widths[0])
    }

    func testFallbackWidthFollowsLiveDockHeight() throws {
        let frame = CGRect(x: 0, y: 0, width: 1470, height: 956)
        let widths = try [43.0, 63.0, 35.0].map { height in
            let display = DisplayGeometry(
                frame: frame,
                visibleFrame: CGRect(x: 0, y: height, width: frame.width, height: 800)
            )
            return try XCTUnwrap(display.bottomDockBounds(
                itemCount: 20
            )).width
        }

        XCTAssertLessThan(widths[0], widths[1])
        XCTAssertLessThan(widths[2], widths[0])
    }

    func testFallbackWidthDoesNotShrinkWhenDockReachesTheScreenEdges() throws {
        let frame = CGRect(x: 0, y: 0, width: 1470, height: 956)
        let widths = try [80.0, 90.0].map { height in
            let display = DisplayGeometry(
                frame: frame,
                visibleFrame: CGRect(x: 0, y: height, width: frame.width, height: 800)
            )
            return try XCTUnwrap(display.bottomDockBounds(itemCount: 26)).width
        }

        XCTAssertGreaterThanOrEqual(widths[1], widths[0])
    }

    func testFallbackMatchesMeasuredDockWidthsAtTwoSizes() throws {
        let frame = CGRect(x: 0, y: 0, width: 1470, height: 956)

        for (height, width) in [(43.0, 559.0), (63.0, 991.0)] {
            let display = DisplayGeometry(
                frame: frame,
                visibleFrame: CGRect(x: 0, y: height, width: frame.width, height: 800)
            )
            let dock = try XCTUnwrap(display.bottomDockBounds(itemCount: 21))

            XCTAssertEqual(dock.midX, frame.midX)
            XCTAssertEqual(dock.width, width, accuracy: 1)
            XCTAssertEqual(dock.height, height)
        }
    }

    func testFallbackCountsRecentAndRunningAppTilesOnce() {
        let count = DockGeometryProvider.estimatedAppCount(
            pinned: ["pinned.app"],
            recent: ["pinned.app", "recent.app", "recent.app"],
            running: ["com.apple.finder", "pinned.app", "recent.app", "running.app", "running.app"]
        )

        XCTAssertEqual(count, 4)
    }

    func testRunningAppBeyondRecentLimitStillGetsATile() {
        let count = DockGeometryProvider.estimatedAppCount(
            pinned: ["pinned.app"],
            recent: ["first.app", "second.app", "third.app", "running.app"],
            running: ["running.app"]
        )

        XCTAssertEqual(count, 6)
    }

    func testObservedDockUsesLocalPointsAndRejectsFullScreenLayers() throws {
        let frame = CGRect(x: -1200, y: 40, width: 1200, height: 800)
        let display = DisplayGeometry(
            frame: frame, visibleFrame: CGRect(x: -1200, y: 100, width: 1200, height: 715)
        )
        let observed = CGRect(x: -900, y: 49, width: 600, height: 45)
        let dock = try XCTUnwrap(display.localBottomDockBounds(observed: observed, horizontalPadding: 8))
        XCTAssertEqual(dock, CGRect(x: 292, y: 0, width: 616, height: 54))
        XCTAssertNil(display.localBottomDockBounds(observed: frame))
    }

    func testMeasuredDockBodyKeepsItsExactWidth() throws {
        let display = DisplayGeometry(
            frame: CGRect(x: 0, y: 0, width: 1470, height: 956),
            visibleFrame: CGRect(x: 0, y: 74, width: 1470, height: 849)
        )
        let observed = CGRect(x: 100, y: 20, width: 600, height: 45)
        let exact = try XCTUnwrap(display.localBottomDockBounds(observed: observed, horizontalPadding: 0))
        XCTAssertEqual(exact.width, 600)
        XCTAssertEqual(exact.height, 65)
        XCTAssertEqual(exact.minX, 100)
    }

    func testFallbackAllowsDockAtTheMaximumReservedHeight() {
        let display = DisplayGeometry(
            frame: CGRect(x: 0, y: 0, width: 800, height: 400),
            visibleFrame: CGRect(x: 0, y: 100, width: 800, height: 270)
        )
        XCTAssertEqual(display.bottomDockBounds(itemCount: 5)?.height, 100)
    }

    func testAutoHiddenDockOnlyShowsWhenItTakesSpace() {
        XCTAssertFalse(DockGeometryProvider.dockIsRevealed(autohide: true, reservedBottom: 0))
        XCTAssertTrue(DockGeometryProvider.dockIsRevealed(autohide: true, reservedBottom: 76))
        XCTAssertTrue(DockGeometryProvider.dockIsRevealed(autohide: false, reservedBottom: 0))
    }

    func testDockCapInsetIsHalfTheOldGap() {
        let dock = CGRect(x: 0, y: 0, width: 1_470, height: 76)
        XCTAssertEqual(OverlayCoordinator.dockCapInset(for: dock), 17.48, accuracy: 0.01)
        let small = CGRect(x: 0, y: 0, width: 100, height: 60)
        XCTAssertEqual(OverlayCoordinator.dockCapInset(for: small), 8.5, accuracy: 0.01)
    }

    func testHiddenOrSideDockDoesNotInventABottomShelf() {
        let frame = CGRect(x: 0, y: 0, width: 1200, height: 800)
        let display = DisplayGeometry(frame: frame, visibleFrame: CGRect(x: 70, y: 0, width: 1130, height: 775))
        XCTAssertNil(display.bottomDockBounds(itemCount: 16))
        XCTAssertNil(display.localBottomDockBounds(observed: CGRect(x: 0, y: 100, width: 70, height: 530)))
        XCTAssertNil(display.localBottomDockBounds(observed: CGRect(x: 300, y: -50, width: 600, height: 58)))
    }
}
