import XCTest
@testable import SnowMac

final class SnowWorldTests: XCTestCase {
    private let size = CGSize(width: 320, height: 240)
    private let step = 1.0 / 60

    private func support(
        velocityX: CGFloat = 0, velocityY: CGFloat = 0, offset: CGFloat = 0,
        visibleRanges: [Range<CGFloat>]? = nil
    ) -> SnowSupport {
        SnowSupport(id: "finder", minX: 80 + offset, maxX: 240 + offset, y: 135,
                    velocityX: velocityX, velocityY: velocityY, visibleRanges: visibleRanges)
    }

    private func fill(_ world: inout SnowWorld, seconds: Int = 12, locked: Bool = false) {
        for _ in 0..<(seconds * 60) {
            world.advance(elapsed: step, intensity: 1, locked: locked)
        }
    }

    func testStartupFlakesReachDockEarlyAndSpaceChangeKeepsItsSnow() {
        var world = SnowWorld(size: size)
        let dock = SnowSupport(id: "dock", minX: 55, maxX: 265, y: 40, velocityX: 0)
        world.update(size: size, supports: [dock])
        world.primeSnowfall(intensity: 0, snowOnSupports: true)
        XCTAssertTrue(world.frame.flakes.isEmpty)
        world.primeSnowfall(intensity: 0.5, snowOnSupports: true)
        let count = world.frame.flakes.count
        XCTAssertGreaterThan(count, 0)
        world.primeSnowfall(intensity: 0.5, snowOnSupports: true)
        XCTAssertEqual(world.frame.flakes.count, count)
        for _ in 0..<120 { world.advance(elapsed: step, intensity: 0.5, locked: false) }
        let dockSnow = mass(on: "dock", in: world.frame)
        XCTAssertGreaterThan(dockSnow, 0)
        world.clearWindowSupports()
        XCTAssertEqual(mass(on: "dock", in: world.frame), dockSnow)
    }

    func testDockKeepsVisibleSnowInLightSnowfall() throws {
        var world = SnowWorld(size: size)
        world.update(size: size, supports: [
            SnowSupport(id: "dock", minX: 55, maxX: 265, y: 40, velocityX: 0)
        ])
        for _ in 0..<(25 * 60) {
            world.advance(elapsed: step, intensity: 0.25, locked: true)
        }
        let dock = try XCTUnwrap(world.frame.drifts.first { $0.id == "dock" })
        XCTAssertGreaterThan(dock.heights.filter { $0 >= 2 }.count, dock.heights.count / 2)
        XCTAssertLessThanOrEqual(dock.heights.max() ?? .infinity, 8)
        fill(&world, seconds: 85, locked: true)
        let settledDock = try XCTUnwrap(world.frame.drifts.first { $0.id == "dock" })
        let highest = try XCTUnwrap(settledDock.heights.max())
        let lowest = try XCTUnwrap(settledDock.heights.min())
        XCTAssertGreaterThan(lowest, 0)
        XCTAssertGreaterThan(highest - lowest, 3)
        XCTAssertLessThanOrEqual(highest, 8)
    }

    func testSnowAccumulatesOnWindowAndFloor() {
        var world = SnowWorld(size: size)
        world.update(size: size, supports: [support()])
        fill(&world)

        XCTAssertTrue(world.frame.drifts.first(where: { $0.id == "finder" })?
            .heights.contains(where: { $0 > 0 }) == true)
        XCTAssertTrue(world.frame.drifts.first(where: { $0.id == nil })?
            .heights.contains(where: { $0 > 0 }) == true)
    }

    func testClosingOrReplacingWindowClearsItsSnow() {
        var world = SnowWorld(size: size)
        world.update(size: size, supports: [support()])
        fill(&world)

        world.update(size: size, supports: [])
        XCTAssertEqual(world.frame.drifts.compactMap(\.id), [])
        world.update(size: size, supports: [support()])
        XCTAssertTrue(world.frame.drifts.first(where: { $0.id == "finder" })?
            .heights.allSatisfy { $0 == 0 } == true)
    }

    func testOcclusionSplitsRenderingWithoutMovingOrLosingAccumulation() throws {
        var world = SnowWorld(size: size)
        world.update(size: size, supports: [support()])
        fill(&world)
        let before = try XCTUnwrap(world.frame.drifts.first { $0.id == "finder" })

        world.update(size: size, supports: [support(visibleRanges: [80..<120, 176..<240])])
        let segments = world.frame.drifts.filter { $0.id == "finder" }
        XCTAssertEqual(segments.map(\.left), [80, 176])
        XCTAssertEqual(segments.map(\.right), [120, 240])
        XCTAssertEqual(segments.first?.heights, Array(before.heights.prefix(5)))
        XCTAssertEqual(segments.last?.heights, Array(before.heights.suffix(8)))

        world.update(size: size, supports: [support(visibleRanges: [])])
        XCTAssertFalse(world.frame.drifts.contains { $0.id == "finder" })
        world.update(size: size, supports: [support()])
        XCTAssertEqual(world.frame.drifts.first { $0.id == "finder" }, before)
    }

    func testVisibleWindowSegmentCanBeginAtScreenEdge() throws {
        var world = SnowWorld(size: size)
        let spanningWindow = SnowSupport(id: "finder", minX: -64, maxX: 144, y: 135,
                                         velocityX: 0, visibleRanges: [0..<144])
        world.update(size: size, supports: [spanningWindow])
        fill(&world)
        let drift = try XCTUnwrap(world.frame.drifts.first { $0.id == "finder" })
        XCTAssertEqual(drift.left, 0)
        XCTAssertEqual(drift.right, 144)
        XCTAssertGreaterThan(drift.heights.reduce(0, +), 0)
    }

    func testResizeUpdatesFrameAndKeepsFloorSnowWithinNewBounds() throws {
        var world = SnowWorld(size: size)
        fill(&world)
        let originalFloor = try XCTUnwrap(world.frame.drifts.first)
        let resized = CGSize(width: 240, height: 200)

        world.update(size: resized, supports: [])

        let floor = try XCTUnwrap(world.frame.drifts.first)
        XCTAssertEqual(world.frame.size, resized)
        XCTAssertEqual(floor.right, resized.width)
        XCTAssertLessThan(floor.heights.count, originalFloor.heights.count)
        XCTAssertGreaterThan(floor.heights.max() ?? 0, 0)
        XCTAssertLessThanOrEqual(floor.heights.max() ?? 0, (originalFloor.heights.max() ?? 0) + 1)
        XCTAssertNotEqual(floor.heights, Array(originalFloor.heights.prefix(floor.heights.count)))
        XCTAssertTrue(world.frame.flakes.allSatisfy { $0.position.x <= resized.width + 10 })
    }

    func testResizedSurfaceInterpolatesColumnsByNormalizedPosition() {
        var surface = SnowSurface(SnowSupport(id: "dock", minX: 0, maxX: 80, y: 10, velocityX: 0))
        for index in surface.heights.indices {
            surface.heights[index] = CGFloat(index)
        }

        surface.reshape(to: SnowSupport(id: "dock", minX: 0, maxX: 40, y: 10, velocityX: 0))

        XCTAssertEqual(surface.heights.count, 5)
        for (index, height) in surface.heights.enumerated() {
            XCTAssertEqual(height, CGFloat(index) * 2 + 0.5, accuracy: 0.001)
        }
    }

    func testSupportAtOrAboveDisplayTopDoesNotCreateDrift() {
        var world = SnowWorld(size: size)
        let inside = SnowSupport(id: "inside", minX: 0, maxX: 80,
                                 y: size.height - 1, velocityX: 0)
        let edge = SnowSupport(id: "edge", minX: 80, maxX: 160,
                               y: size.height, velocityX: 0)
        let outside = SnowSupport(id: "outside", minX: 160, maxX: 240,
                                  y: size.height + 1, velocityX: 0)

        world.update(size: size, supports: [edge, inside, outside])

        XCTAssertEqual(world.frame.drifts.compactMap(\.id), ["inside"])
    }

    func testFlakeStartingExactlyOnNewSupportLands() throws {
        var world = SnowWorld(size: size)
        world.advance(elapsed: step * 2, intensity: 1, locked: false)
        for _ in 0..<20 {
            world.advance(elapsed: step, intensity: 0, locked: false)
        }
        let height = try XCTUnwrap(world.frame.flakes.first?.position.y)
        let newSupport = SnowSupport(id: "finder", minX: 0, maxX: size.width,
                                     y: height, velocityX: 0)
        world.update(size: size, supports: [newSupport])
        world.advance(elapsed: step, intensity: 0, locked: false)
        XCTAssertTrue(world.frame.flakes.isEmpty)
        XCTAssertGreaterThan(mass(on: "finder", in: world.frame), 0)
    }

    func testFirstContactIsHighestSupportWhenOneStepCrossesTwoEdges() throws {
        var world = SnowWorld(size: size)
        world.advance(elapsed: step * 2, intensity: 1, locked: false)
        for _ in 0..<20 {
            world.advance(elapsed: step, intensity: 0, locked: false)
        }
        let flake = try XCTUnwrap(world.frame.flakes.first)
        let higher = SnowSupport(id: "top", minX: 0, maxX: size.width,
                                 y: flake.position.y, velocityX: 0)
        let lower = SnowSupport(id: "bottom", minX: 0, maxX: size.width,
                                y: flake.position.y + flake.velocity.dy * step * 0.5, velocityX: 0)

        world.update(size: size, supports: [lower, higher])
        world.advance(elapsed: step, intensity: 0, locked: false)

        XCTAssertGreaterThan(mass(on: higher.id, in: world.frame), 0)
        XCTAssertEqual(mass(on: lower.id, in: world.frame), 0)
    }

    func testSnowAccumulatesOnDockBelowAnOverlappingWindow() {
        var world = SnowWorld(size: size)
        let window = SnowSupport(id: "finder", minX: 0, maxX: size.width, y: 145, velocityX: 0)
        let dock = SnowSupport(id: "dock", minX: 90, maxX: 260, y: 50, velocityX: 0)
        world.update(size: size, supports: [window, dock])
        fill(&world)
        XCTAssertGreaterThan(mass(on: "finder", in: world.frame), 0)
        XCTAssertGreaterThan(mass(on: "dock", in: world.frame), 0)
    }

    func testShrinkingWindowShedsSnowFromRemovedEdge() {
        var world = SnowWorld(size: size)
        let wide = SnowSupport(id: "finder", minX: 20, maxX: 260, y: 120, velocityX: 0)
        world.update(size: size, supports: [wide])
        fill(&world)
        let narrow = SnowSupport(id: "finder", minX: 20, maxX: 140, y: 120, velocityX: 0)
        world.update(size: size, supports: [narrow])

        XCTAssertTrue(world.frame.flakes.contains {
            $0.sourceSupportID == "finder" && $0.position.x >= 140 && $0.velocity.dy < 0
        })
        XCTAssertGreaterThan(mass(on: "finder", in: world.frame), 0)
    }

    func testShrinkingDockShedsSnowFromBothEdges() {
        var world = SnowWorld(size: size)
        let wide = SnowSupport(id: "dock", minX: 20, maxX: 300, y: 70, velocityX: 0)
        world.update(size: size, supports: [wide])
        fill(&world)
        let narrow = SnowSupport(id: "dock", minX: 85, maxX: 235, y: 55, velocityX: 0)
        world.update(size: size, supports: [narrow])

        let powder = world.frame.flakes.filter { $0.sourceSupportID == "dock" }
        XCTAssertTrue(powder.contains { $0.position.x < 85 && $0.velocity.dx < 0 })
        XCTAssertTrue(powder.contains { $0.position.x >= 235 && $0.velocity.dx > 0 })
        XCTAssertGreaterThan(mass(on: "dock", in: world.frame), 0)
    }

    func testLoweringWindowTopDuringResizeDislodgesSnow() {
        var world = SnowWorld(size: size)
        let tall = SnowSupport(id: "finder", minX: 20, maxX: 260, y: 145,
                               velocityX: 0, windowHeight: 115)
        world.update(size: size, supports: [tall])
        fill(&world)
        let shorter = SnowSupport(id: "finder", minX: 20, maxX: 260, y: 125,
                                  velocityX: 0, windowHeight: 95)
        world.update(size: size, supports: [shorter])
        XCTAssertTrue(world.frame.flakes.contains { $0.sourceSupportID == "finder" && $0.position.y > 145 })
    }

    func testScatterToolClearsWindowSnowWithoutCreatingABall() {
        var world = SnowWorld(size: size)
        world.update(size: size, supports: [support()])
        fill(&world)
        let before = mass(on: "finder", in: world.frame)
        guard let drift = world.frame.drifts.first(where: { $0.id == "finder" }),
              let column = drift.heights.indices.max(by: { drift.heights[$0] < drift.heights[$1] }) else {
            return XCTFail("Expected accumulated window snow")
        }
        let x = drift.firstColumnX + (CGFloat(column) + 0.5) * drift.columnWidth
        world.shovel(at: CGPoint(x: x, y: drift.baseY + drift.heights[column]), direction: 1)
        XCTAssertLessThan(mass(on: "finder", in: world.frame), before)
        XCTAssertTrue(world.frame.flakes.contains(where: \.isDislodged))
        XCTAssertTrue(world.gameFrame.bodies.isEmpty)
    }

    func testMovementTransfersSnowAndFastMotionShedsMore() {
        var stationary = SnowWorld(size: size)
        stationary.update(size: size, supports: [support()])
        fill(&stationary)

        var slow = stationary
        var fast = stationary
        var vertical = stationary
        let startingMass = mass(on: "finder", in: stationary.frame)
        let displacement: CGFloat = 18
        stationary.update(size: size, supports: [support(velocityX: 18)])
        slow.update(size: size, supports: [support(velocityX: 72, offset: displacement)])
        fast.update(size: size, supports: [support(velocityX: 430, offset: displacement)])
        vertical.update(size: size, supports: [support(velocityY: -430)])
        for _ in 0..<12 {
            stationary.advance(elapsed: step, intensity: 0, locked: false)
            slow.advance(elapsed: step, intensity: 0, locked: false)
            fast.advance(elapsed: step, intensity: 0, locked: false)
            vertical.advance(elapsed: step, intensity: 0, locked: false)
        }

        let stationaryMass = mass(on: "finder", in: stationary.frame)
        let slowMass = mass(on: "finder", in: slow.frame)
        let fastMass = mass(on: "finder", in: fast.frame)
        XCTAssertGreaterThanOrEqual(stationaryMass, startingMass)
        XCTAssertLessThan(slowMass, stationaryMass)
        XCTAssertLessThan(fastMass, slowMass)
        let fastDislodged = fast.frame.flakes.filter(\.isDislodged)
        let slowDislodged = slow.frame.flakes.filter(\.isDislodged)
        XCTAssertGreaterThan(fastDislodged.count, slowDislodged.count)
        XCTAssertFalse(slowDislodged.isEmpty)
        XCTAssertTrue(slowDislodged.allSatisfy { $0.velocity.dx < 72 })
        XCTAssertTrue(fastDislodged.allSatisfy { $0.velocity.dx > 0 })
        XCTAssertLessThan(mass(on: "finder", in: vertical.frame), slowMass)
        XCTAssertTrue(vertical.frame.flakes.contains { $0.isDislodged && $0.velocity.dy < -100 })
    }

    func testDislodgedFlakeAcceleratesTowardFloor() throws {
        var world = SnowWorld(size: size)
        world.update(size: size, supports: [support()])
        fill(&world)
        world.update(size: size, supports: [support(velocityX: 430)])
        world.advance(elapsed: step, intensity: 0, locked: false)
        let released = try XCTUnwrap(world.frame.flakes.first(where: \.isDislodged))

        world.update(size: size, supports: [])
        world.advance(elapsed: step * 4, intensity: 0, locked: false)
        let falling = try XCTUnwrap(world.frame.flakes.first(where: \.isDislodged))
        XCTAssertLessThan(falling.position.y, released.position.y)
        XCTAssertLessThan(falling.velocity.dy, released.velocity.dy)
    }

    func testDislodgedFlakesEmergeFromExposedSpan() {
        var world = SnowWorld(size: size)
        world.update(size: size, supports: [support()])
        fill(&world, seconds: 30)
        let exposed: Range<CGFloat> = 177..<192
        world.update(size: size, supports: [support(velocityX: 800, visibleRanges: [exposed])])
        world.advance(elapsed: step, intensity: 0, locked: false)

        let released = world.frame.flakes.filter(\.isDislodged)
        XCTAssertFalse(released.isEmpty)
        for flake in released {
            let startXWithoutFlutter = flake.position.x - flake.velocity.dx * step
            XCTAssertGreaterThanOrEqual(startXWithoutFlutter, exposed.lowerBound - 1)
            XCTAssertLessThanOrEqual(startXWithoutFlutter, exposed.upperBound + 1)
        }
    }

    func testZeroIntensityStopsEmittingAndKeepsSettledSnowWhenUnlocked() {
        var world = SnowWorld(size: size)
        fill(&world)
        for _ in 0..<600 {
            world.advance(elapsed: step, intensity: 0, locked: false)
        }
        XCTAssertTrue(world.frame.flakes.isEmpty)
        let before = world.frame
        world.advance(elapsed: step * 2, intensity: 0, locked: false)
        XCTAssertEqual(before, world.frame)
    }

    func testLockedSnowMeltsGraduallyAndSettlesIntoSmallerDrift() {
        var world = SnowWorld(size: size)
        fill(&world, seconds: 85)
        guard let before = world.frame.drifts.first?.heights else {
            return XCTFail("Missing floor drift")
        }
        XCTAssertGreaterThan(before.max() ?? 0, 10)

        world.advance(elapsed: step, intensity: 1, locked: true)
        guard let after = world.frame.drifts.first?.heights else {
            return XCTFail("Missing floor drift")
        }
        for (previous, next) in zip(before, after) {
            XCTAssertGreaterThanOrEqual(next, previous - step)
            if previous > 6 { XCTAssertLessThan(next, previous) }
        }
        for _ in 0..<(15 * 60) {
            world.advance(elapsed: step, intensity: 1, locked: true, floorDepth: 14)
        }
        XCTAssertLessThanOrEqual(world.frame.drifts.first?.heights.max() ?? .infinity, 14)
    }

    func testGroundSnowRetainsDunesEvenAfterProlongedSnowfall() throws {
        var world = SnowWorld(size: size)
        fill(&world, seconds: 150)
        let ground = try XCTUnwrap(world.frame.drifts.first)
        let high = try XCTUnwrap(ground.heights.max())
        let low = try XCTUnwrap(ground.heights.min())
        XCTAssertGreaterThan(low, 0)
        XCTAssertGreaterThan(high - low, 8)
        XCTAssertLessThanOrEqual(high, 40)
    }

    func testLightSnowBuildsFloorDriftThatLastsAfterSnowfallStops() throws {
        var world = SnowWorld(size: size)
        for _ in 0..<(20 * 60) {
            world.advance(elapsed: step, intensity: 0.25, locked: true)
        }
        let peak = try XCTUnwrap(world.frame.drifts.first?.heights.max())
        XCTAssertGreaterThan(peak, 6)
        for _ in 0..<(12 * 60) {
            world.advance(elapsed: step, intensity: 0, locked: true)
        }
        let remaining = try XCTUnwrap(world.frame.drifts.first?.heights.max())
        XCTAssertGreaterThanOrEqual(remaining, peak - 2)
    }

    func testDriftDepthChangesAccumulationWithoutChangingEmission() {
        var shallow = SnowWorld(size: size)
        var deep = shallow
        for _ in 0..<60 {
            shallow.advance(elapsed: step, intensity: 0.25, locked: true, floorDepth: 8)
            deep.advance(elapsed: step, intensity: 0.25, locked: true, floorDepth: 40)
        }
        XCTAssertEqual(shallow.frame.flakes, deep.frame.flakes)
        for _ in 0..<(25 * 60) {
            shallow.advance(elapsed: step, intensity: 0.25, locked: true, floorDepth: 8)
            deep.advance(elapsed: step, intensity: 0.25, locked: true, floorDepth: 40)
        }
        XCTAssertGreaterThan(deep.frame.drifts[0].heights.reduce(0, +), shallow.frame.drifts[0].heights.reduce(0, +))
    }

    func testLargeWakeFrameHasBoundedCatchUp() {
        var wake = SnowWorld(size: size)
        var shortInterval = wake
        wake.advance(elapsed: 3_600, intensity: 1, locked: false)
        shortInterval.advance(elapsed: step * 5, intensity: 1, locked: false)
        XCTAssertEqual(wake.frame, shortInterval.frame)
    }

    func testRenderCadenceDoesNotChangeFixedStepSimulation() {
        var perFrame = SnowWorld(size: size, seed: 1_234)
        var everyOtherFrame = perFrame
        for _ in 0..<180 {
            perFrame.advance(elapsed: step, intensity: 0.7, locked: false)
            perFrame.advance(elapsed: step, intensity: 0.7, locked: false)
            everyOtherFrame.advance(elapsed: step * 2, intensity: 0.7, locked: false)
        }
        XCTAssertEqual(perFrame.frame, everyOtherFrame.frame)
    }

    func testParticleLimitIncludesDislodgedSnow() {
        var world = SnowWorld(size: size, particleLimit: 32)
        world.update(size: size, supports: [support()])
        fill(&world, seconds: 20)
        world.update(size: size, supports: [support(velocityX: 600)])
        for _ in 0..<120 {
            world.advance(elapsed: step, intensity: 1, locked: false)
            XCTAssertLessThanOrEqual(world.frame.flakes.count, 32)
        }
    }

    func testDockResizeCarriesRestingBodiesAndTheirStack() throws {
        var world = SnowWorld(size: size)
        let top: CGFloat = 60
        world.update(size: size, supports: [
            SnowSupport(id: "dock", minX: 80, maxX: 240, y: top, velocityX: 0)
        ])
        world.advance(elapsed: step, intensity: 0, locked: false)
        world.spawn(.ball, at: CGPoint(x: 160, y: top + 13))
        world.spawn(.ball, at: CGPoint(x: 160, y: top + 39))
        for _ in 0..<30 { world.advance(elapsed: step, intensity: 0, locked: false) }
        XCTAssertEqual(world.gameFrame.bodies.count, 2)

        world.update(size: size, supports: [
            SnowSupport(id: "dock", minX: 60, maxX: 260, y: top + 12, velocityX: 0)
        ])
        let bodies = world.gameFrame.bodies
        XCTAssertEqual(bodies.count, 2)
        let lowest = try XCTUnwrap(bodies.min { $0.center.y < $1.center.y })
        let highest = try XCTUnwrap(bodies.max { $0.center.y < $1.center.y })
        XCTAssertEqual(lowest.center.y - lowest.size.height / 2, top + 12, accuracy: 1)
        XCTAssertEqual(highest.center.y - highest.size.height / 2,
                       lowest.center.y + lowest.size.height / 2, accuracy: 1)
        XCTAssertGreaterThan(highest.center.y, lowest.center.y)
    }

    func testHiddenDockLetsRestingSnowFallToTheFloor() throws {
        var world = SnowWorld(size: size)
        let top: CGFloat = 60
        world.update(size: size, supports: [
            SnowSupport(id: "dock", minX: 80, maxX: 240, y: top, velocityX: 0)
        ])
        world.advance(elapsed: step, intensity: 0, locked: false)
        world.spawn(.ball, at: CGPoint(x: 160, y: top + 13))
        for _ in 0..<5 { world.advance(elapsed: step, intensity: 0, locked: false) }
        XCTAssertEqual(world.gameFrame.bodies.first?.center.y, top + 13)

        world.update(size: size, supports: [])
        for _ in 0..<120 { world.advance(elapsed: step, intensity: 0, locked: false) }
        let ball = try XCTUnwrap(world.gameFrame.bodies.first)
        XCTAssertLessThan(ball.center.y - ball.size.height / 2, 5)
    }

    func testHardLandingLeavesALocalMoundAndFarColumnsStayPut() throws {
        var world = SnowWorld(size: size)
        world.advance(elapsed: step, intensity: 0, locked: false)
        let before = try XCTUnwrap(world.frame.drifts.first).heights
        let x: CGFloat = 160
        world.spawn(.ball, at: CGPoint(x: x, y: 175))
        for _ in 0..<90 { world.advance(elapsed: step, intensity: 0, locked: false) }

        let ground = try XCTUnwrap(world.frame.drifts.first)
        let column = Int((x - ground.firstColumnX) / ground.columnWidth)
        let near = (max(0, column - 1)...min(ground.heights.count - 1, column + 1))
            .map { ground.heights[$0] }.max() ?? 0
        let farEnd = max(0, column - 5)
        let far = ground.heights.prefix(farEnd).max() ?? 0
        XCTAssertGreaterThan(near, 1)
        XCTAssertLessThanOrEqual(far, (before.prefix(farEnd).max() ?? 0) + 0.5)
    }

    func testRollingBallStaysOnDockWhenItsFootprintOverlaps() throws {
        var world = SnowWorld(size: size)
        let top: CGFloat = 60
        world.update(size: size, supports: [
            SnowSupport(id: "dock", minX: 100, maxX: 220, y: top, velocityX: 0)
        ])
        for _ in 0..<(60 * 20) {
            world.advance(elapsed: step, intensity: 1, locked: false)
        }
        let dock = try XCTUnwrap(world.frame.drifts.first { $0.id == "dock" })
        let column = dock.heights.indices
            .filter { $0 > dock.heights.count / 4 && $0 < dock.heights.count / 2 }
            .max { dock.heights[$0] < dock.heights[$1] } ?? dock.heights.count / 3
        let x = dock.firstColumnX + (CGFloat(column) + 0.5) * dock.columnWidth
        let surface = top + dock.heights[column]
        XCTAssertTrue(world.beginRoll(at: CGPoint(x: x, y: surface)))

        world.roll(to: CGPoint(x: dock.left - 3, y: surface), elapsed: 0.1)
        let held = try XCTUnwrap(world.gameFrame.bodies.first)
        XCTAssertGreaterThanOrEqual(held.center.y - held.size.height / 2, top - 1)
    }

    func testHeldBallStaysOnTheDockWhenTheCursorMovesDown() throws {
        var world = SnowWorld(size: size)
        let top: CGFloat = 60
        world.update(size: size, supports: [
            SnowSupport(id: "dock", minX: 100, maxX: 220, y: top, velocityX: 0)
        ])
        for _ in 0..<(60 * 20) {
            world.advance(elapsed: step, intensity: 1, locked: false)
        }
        let dock = try XCTUnwrap(world.frame.drifts.first { $0.id == "dock" })
        let column = dock.heights.indices.max { dock.heights[$0] < dock.heights[$1] } ?? 0
        let x = dock.firstColumnX + (CGFloat(column) + 0.5) * dock.columnWidth
        let surface = top + dock.heights[column]
        XCTAssertTrue(world.beginRoll(at: CGPoint(x: x, y: surface)))
        let bottomBefore = try XCTUnwrap(world.gameFrame.bodies.first).center.y
            - (world.gameFrame.bodies.first?.size.height ?? 0) / 2

        world.roll(to: CGPoint(x: x, y: surface - 40), elapsed: 0.1)
        let held = try XCTUnwrap(world.gameFrame.bodies.first)
        let heldBottom = held.center.y - held.size.height / 2
        XCTAssertGreaterThanOrEqual(heldBottom, top - 1)
        XCTAssertLessThanOrEqual(heldBottom, bottomBefore + 1)

        world.roll(to: CGPoint(x: dock.right + 24, y: surface - 40), elapsed: 0.1)
        let dropped = try XCTUnwrap(world.gameFrame.bodies.first)
        XCTAssertLessThan(dropped.center.y - dropped.size.height / 2, bottomBefore - 10)
    }

    private func mass(on id: String, in frame: SnowFrame) -> CGFloat {
        frame.drifts.first(where: { $0.id == id })?.heights.reduce(0, +) ?? 0
    }
}
