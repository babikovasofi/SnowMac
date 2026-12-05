import XCTest
@testable import SnowMac

final class SnowGameTests: XCTestCase {
    private let size = CGSize(width: 420, height: 300)
    private let step = 1.0 / 60

    func testThrownSnowmanBreaksOnceOnFloorAndDock() throws {
        for base: CGFloat in [0, 60] {
            var game = SnowGame(seed: 2)
            game.spawn(.snowman, at: CGPoint(x: 150, y: base + 41), width: size.width)
            game.beginDrag(id: try XCTUnwrap(game.frame.bodies.first?.id))
            game.drag(to: CGPoint(x: 150, y: base + 65), elapsed: 0.05, size: size)
            game.endDrag()
            XCTAssertTrue(game.advance(dt: step, size: size) { _, _ in base }.isEmpty)
            XCTAssertGreaterThan(try XCTUnwrap(game.frame.bodies.first?.center.y), base + 65)
            var impacts: [CGPoint] = []
            for _ in 0..<180 {
                impacts += game.advance(dt: step, size: size) { _, _ in base }
            }
            XCTAssertEqual(impacts, [CGPoint(x: 150, y: base + 3)])
            XCTAssertTrue(game.frame.bodies.isEmpty)
        }
    }

    func testGentlyReleasedSnowmanSurvivesFall() throws {
        var game = SnowGame(seed: 2)
        game.spawn(.snowman, at: CGPoint(x: 150, y: 220), width: size.width)
        let id = try XCTUnwrap(game.frame.bodies.first?.id)
        game.beginDrag(id: id)
        game.drag(to: CGPoint(x: 150, y: 221), elapsed: 0.1, size: size)
        game.endDrag()
        for _ in 0..<120 {
            XCTAssertTrue(game.advance(dt: step, size: size) { _, _ in 0 }.isEmpty)
        }
        XCTAssertEqual(game.frame.bodies.first?.id, id)
        XCTAssertEqual(game.frame.bodies.first?.center.y, 41)
    }

    func testBallStopsOnExactGroundContact() throws {
        var game = SnowGame(seed: 2)
        game.spawn(.ball, at: CGPoint(x: 100, y: 55.5), width: size.width)
        _ = game.advance(dt: 0.25, size: size, surface: { _, _ in 0 })
        let body = try XCTUnwrap(game.frame.bodies.first)
        XCTAssertEqual(body.center.y, 13)
        XCTAssertEqual(body.velocity.dy, 0)
    }

    func testBallWithZeroVerticalSpeedRestsOnRaisedSnow() throws {
        var game = SnowGame(seed: 2)
        game.spawn(.ball, at: CGPoint(x: 100, y: 13), width: size.width)
        let id = try XCTUnwrap(game.frame.bodies.first?.id)
        game.beginDrag(id: id)
        game.drag(to: CGPoint(x: 100, y: 23.625), elapsed: 0.125, size: size)
        game.endDrag()
        _ = game.advance(dt: 0.125, size: size, surface: { _, _ in 20 })
        XCTAssertEqual(game.frame.bodies.first?.center.y, 33)
    }

    func testThrownBallMovesByVelocityTimesElapsedTime() throws {
        var game = SnowGame(seed: 2)
        game.spawn(.ball, at: CGPoint(x: 160, y: 100), width: size.width)
        let id = try XCTUnwrap(game.frame.bodies.first?.id)
        game.beginDrag(id: id)
        game.drag(to: CGPoint(x: 170, y: 100), elapsed: 0.125, size: size)
        game.endDrag()
        _ = game.advance(dt: 0.125, size: size, surface: { _, _ in 0 })
        XCTAssertEqual(game.frame.bodies.first?.center.x, 180)
    }

    func testThreeSettledBallsCraftOneSnowman() {
        var world = SnowWorld(size: size)
        world.advance(elapsed: step, intensity: 0, locked: false)
        for height in [13, 39, 65] {
            world.spawn(.ball, at: CGPoint(x: 180, y: height))
        }
        world.advance(elapsed: step, intensity: 0, locked: false)
        XCTAssertEqual(world.gameFrame.bodies.map(\.kind), [.snowman])
    }

    func testStackOfBricksDoesNotCraftASnowman() {
        var world = SnowWorld(size: size)
        world.advance(elapsed: step, intensity: 0, locked: false)
        for height in [11, 33, 55] {
            world.spawn(.brick, at: CGPoint(x: 180, y: height))
        }
        world.advance(elapsed: step, intensity: 0, locked: false)
        XCTAssertEqual(world.gameFrame.bodies.map(\.kind), [.brick, .brick, .brick])
    }

    func testHeldBallDoesNotCraftUntilReleased() throws {
        var world = SnowWorld(size: size)
        world.advance(elapsed: step, intensity: 0, locked: false)
        for height in [13, 39, 65] {
            world.spawn(.ball, at: CGPoint(x: 180, y: height))
        }
        let top = try XCTUnwrap(world.gameFrame.bodies.last)
        world.beginDrag(id: top.id)
        world.advance(elapsed: step, intensity: 0, locked: false)
        XCTAssertEqual(world.gameFrame.bodies.map(\.kind), [.ball, .ball, .ball])
        world.endDrag()
        world.advance(elapsed: step, intensity: 0, locked: false)
        XCTAssertEqual(world.gameFrame.bodies.map(\.kind), [.snowman])
    }

    func testDragClampsTheSnowballToTheLowerLeftCorner() throws {
        var world = SnowWorld(size: size)
        world.advance(elapsed: step, intensity: 0, locked: false)
        world.spawn(.ball, at: CGPoint(x: 180, y: 50))
        let ball = try XCTUnwrap(world.gameFrame.bodies.first)
        world.beginDrag(id: ball.id)
        world.drag(to: CGPoint(x: -70, y: -40), elapsed: 0.2)
        XCTAssertEqual(world.gameFrame.bodies.first?.center, CGPoint(x: 13, y: 13))
    }

    func testFastSnowballBreaksASnowBrick() throws {
        var world = SnowWorld(size: size)
        world.advance(elapsed: step, intensity: 0, locked: false)
        world.spawn(.ball, at: CGPoint(x: 130, y: 75))
        world.spawn(.brick, at: CGPoint(x: 230, y: 75))
        let ball = try XCTUnwrap(world.gameFrame.bodies.first)
        world.beginDrag(id: ball.id)
        world.drag(to: CGPoint(x: 185, y: 75), elapsed: 0.02)
        world.endDrag()
        for _ in 0..<5 { world.advance(elapsed: step, intensity: 0, locked: false) }
        XCTAssertTrue(world.gameFrame.bodies.isEmpty)
        XCTAssertFalse(world.frame.flakes.isEmpty)
    }

    func testHardThrowBreaksBothBallsAndProducesDebris() throws {
        var world = SnowWorld(size: size)
        world.advance(elapsed: step, intensity: 0, locked: false)
        world.spawn(.ball, at: CGPoint(x: 160, y: 75))
        world.spawn(.ball, at: CGPoint(x: 220, y: 75))
        let ball = try XCTUnwrap(world.gameFrame.bodies.first)
        world.beginDrag(id: ball.id)
        world.drag(to: CGPoint(x: 190, y: 75), elapsed: 0.02)
        world.endDrag()
        for _ in 0..<5 { world.advance(elapsed: step, intensity: 0, locked: false) }
        XCTAssertTrue(world.gameFrame.bodies.isEmpty)
        XCTAssertFalse(world.frame.flakes.isEmpty)
    }

    func testGentleCollisionKeepsBothBalls() throws {
        var world = SnowWorld(size: size)
        world.advance(elapsed: step, intensity: 0, locked: false)
        world.spawn(.ball, at: CGPoint(x: 160, y: 75))
        world.spawn(.ball, at: CGPoint(x: 220, y: 75))
        let ball = try XCTUnwrap(world.gameFrame.bodies.first)
        world.beginDrag(id: ball.id)
        world.drag(to: CGPoint(x: 190, y: 75), elapsed: 0.12)
        world.endDrag()
        for _ in 0..<10 { world.advance(elapsed: step, intensity: 0, locked: false) }
        let balls = world.gameFrame.bodies
        XCTAssertEqual(balls.count, 2)
        let first = try XCTUnwrap(balls.first)
        let second = try XCTUnwrap(balls.last)
        XCTAssertGreaterThanOrEqual(abs(first.center.x - second.center.x), 25.9)
    }

    func testBrickSpawnRemainsOnSameSideAfterFirstBrickMoves() throws {
        var world = SnowWorld(size: size)
        world.advance(elapsed: step, intensity: 0, locked: false)
        world.spawn(.brick)
        let first = try XCTUnwrap(world.gameFrame.bodies.first)
        world.beginDrag(id: first.id)
        let movedX: CGFloat = first.center.x < size.width / 2 ? size.width - 90 : 90
        world.drag(to: CGPoint(x: movedX, y: 100), elapsed: 0.2)
        world.endDrag()
        world.spawn(.brick)
        let new = try XCTUnwrap(world.gameFrame.bodies.last)
        XCTAssertEqual(new.center.x, first.center.x)
        XCTAssertNotEqual(new.id, first.id)
    }

    func testBrickFallsOnceItsSupportIsMoved() throws {
        var world = SnowWorld(size: size)
        world.advance(elapsed: step, intensity: 0, locked: false)
        world.spawn(.brick, at: CGPoint(x: 180, y: 11))
        world.spawn(.brick, at: CGPoint(x: 180, y: 33))
        world.advance(elapsed: step, intensity: 0, locked: false)
        XCTAssertEqual(world.gameFrame.bodies.last?.center.y, 33)
        let base = try XCTUnwrap(world.gameFrame.bodies.first)
        world.beginDrag(id: base.id)
        world.drag(to: CGPoint(x: 300, y: 11), elapsed: 0.2)
        world.endDrag()
        for _ in 0..<25 { world.advance(elapsed: step, intensity: 0, locked: false) }
        XCTAssertEqual(world.gameFrame.bodies.last?.center.y, 11)
    }

    func testShovelClearsProfileAndPilesSnowAhead() throws {
        var world = try settledWorld()
        let before = try XCTUnwrap(world.frame.drifts.first).heights
        world.shovel(at: CGPoint(x: 135, y: 0), direction: 1)
        let after = try XCTUnwrap(world.frame.drifts.first).heights
        XCTAssertTrue(zip(before, after).contains { $0 > 0 && $1 == 0 })
        XCTAssertTrue(zip(before, after).contains { $1 > $0 })
    }

    func testPlowClearsEverySurfaceAndPausesSnowfall() throws {
        var world = SnowWorld(size: size)
        world.update(size: size, supports: [
            SnowSupport(id: "dock", minX: 155, maxX: 270, y: 55, velocityX: 0),
            SnowSupport(id: "window", minX: 25, maxX: 130, y: 100, velocityX: 0)
        ])
        for _ in 0..<(60 * 40) { world.advance(elapsed: step, intensity: 1, locked: false) }
        XCTAssertEqual(world.frame.drifts.count, 3)
        XCTAssertTrue(world.frame.drifts.allSatisfy { $0.heights.contains { $0 > 0 } })
        world.spawn(.snowman)

        world.startPlow()
        for _ in 0..<(60 * 8) where world.gameFrame.plow != nil {
            world.advance(elapsed: step, intensity: 1, locked: false)
        }
        XCTAssertNil(world.gameFrame.plow)
        XCTAssertTrue(world.frame.drifts.flatMap(\.heights).allSatisfy { $0 == 0 })
        XCTAssertTrue(world.frame.flakes.isEmpty)
        XCTAssertEqual(world.gameFrame.bodies.count, 1)

        for _ in 0..<119 { world.advance(elapsed: step, intensity: 1, locked: false) }
        XCTAssertTrue(world.frame.flakes.isEmpty)
        XCTAssertTrue(world.frame.drifts.flatMap(\.heights).allSatisfy { $0 == 0 })
        for _ in 0..<6 { world.advance(elapsed: step, intensity: 1, locked: false) }
        XCTAssertFalse(world.frame.flakes.isEmpty)
    }

    func testSnowmenSpawnAtDistinctUnoccupiedPositions() throws {
        var world = SnowWorld(size: size)
        world.advance(elapsed: step, intensity: 0, locked: false)
        world.spawn(.snowman)
        world.spawn(.snowman)
        XCTAssertEqual(world.gameFrame.bodies.count, 2)
        let first = try XCTUnwrap(world.gameFrame.bodies.first)
        let second = try XCTUnwrap(world.gameFrame.bodies.last)
        XCTAssertGreaterThan(abs(first.center.x - second.center.x), first.size.width)
    }

    func testLockCancelsPlowAndDragWithoutDeletingBodies() throws {
        var world = try settledWorld()
        world.spawn(.snowman, at: CGPoint(x: 110, y: 100))
        let snowman = try XCTUnwrap(world.gameFrame.bodies.first)
        world.beginDrag(id: snowman.id)
        world.drag(to: CGPoint(x: 120, y: 105), elapsed: 0.08)
        let position = world.gameFrame.bodies.first?.center
        world.startPlow()
        world.advance(elapsed: step, intensity: 0, locked: false)
        XCTAssertNotNil(world.gameFrame.plow)
        world.advance(elapsed: step, intensity: 0, locked: true)
        XCTAssertNil(world.gameFrame.plow)
        world.drag(to: CGPoint(x: 300, y: 250), elapsed: 0.01)
        world.shovel(at: CGPoint(x: 120, y: 0), direction: -1)
        XCTAssertEqual(world.gameFrame.bodies.first?.center, position)
        XCTAssertEqual(world.gameFrame.bodies.first?.velocity, .zero)
    }

    func testCollectUsesGroundSnowAndProducesDraggableBall() throws {
        var world = try settledWorld()
        let ground = try XCTUnwrap(world.frame.drifts.first)
        let tallest = try XCTUnwrap(ground.heights.indices.max { ground.heights[$0] < ground.heights[$1] })
        let x = ground.firstColumnX + (CGFloat(tallest) + 0.5) * ground.columnWidth
        world.collect(at: CGPoint(x: x, y: 0))
        XCTAssertEqual(world.gameFrame.bodies.last?.kind, .ball)
        XCTAssertEqual(world.frame.drifts.first?.heights[tallest], 0)
    }

    func testRollingGrowsOneBallAndRemovesSnowAlongThePath() throws {
        var world = try settledWorld()
        let before = try XCTUnwrap(world.frame.drifts.first).heights.reduce(0, +)
        let start = CGPoint(x: 90, y: 12)
        XCTAssertTrue(world.canRollSnow(at: start))
        XCTAssertTrue(world.beginRoll(at: start))
        let seed = try XCTUnwrap(world.gameFrame.bodies.first)
        world.roll(to: CGPoint(x: 181, y: 12), elapsed: 0.2)
        let grown = try XCTUnwrap(world.gameFrame.bodies.first)
        XCTAssertEqual(world.gameFrame.bodies.count, 1)
        XCTAssertEqual(seed.id, grown.id)
        XCTAssertGreaterThan(grown.size.width, seed.size.width)
        XCTAssertLessThan(try XCTUnwrap(world.frame.drifts.first).heights.reduce(0, +), before)
        XCTAssertTrue(world.frame.flakes.contains { $0.sourceSupportID == "debris" })

        world.advance(elapsed: step, intensity: 0, locked: true)
        XCTAssertFalse(world.beginRoll(at: start))
        let heldPosition = try XCTUnwrap(world.gameFrame.bodies.first).center
        world.roll(to: CGPoint(x: 240, y: 12), elapsed: 0.1)
        XCTAssertEqual(world.gameFrame.bodies.first?.center, heldPosition)
    }

    func testRollingScoopsDockAndWindowSnow() throws {
        var world = SnowWorld(size: size)
        world.update(size: size, supports: [
            SnowSupport(id: "dock", minX: 80, maxX: 200, y: 58, velocityX: 0),
            SnowSupport(id: "window", minX: 220, maxX: 395, y: 150, velocityX: 0)
        ])
        for _ in 0..<(60 * 46) { world.advance(elapsed: step, intensity: 1, locked: false) }
        for (id, top) in [("dock", CGFloat(58)), ("window", CGFloat(150))] {
            let before = try XCTUnwrap(world.frame.drifts.first { $0.id == id })
            let column = try XCTUnwrap(before.heights.indices.max { before.heights[$0] < before.heights[$1] })
            let x = before.firstColumnX + (CGFloat(column) + 0.5) * before.columnWidth
            XCTAssertTrue(world.beginRoll(at: CGPoint(x: x, y: top + before.heights[column])))
            world.endDrag()
            let after = try XCTUnwrap(world.frame.drifts.first { $0.id == id })
            XCTAssertLessThan(after.heights[column], before.heights[column])
        }
    }

    func testThreeBallsCraftASnowmanStandingOnTheDock() throws {
        var world = SnowWorld(size: size)
        let dockTop: CGFloat = 58
        world.update(size: size, supports: [
            SnowSupport(id: "dock", minX: 65, maxX: 310, y: dockTop, velocityX: 0)
        ])
        world.advance(elapsed: step, intensity: 0, locked: false)
        for offset in [13, 39, 65] {
            world.spawn(.ball, at: CGPoint(x: 180, y: dockTop + CGFloat(offset)))
        }
        world.advance(elapsed: step, intensity: 0, locked: false)
        let snowman = try XCTUnwrap(world.gameFrame.bodies.first)
        XCTAssertEqual(world.gameFrame.bodies.count, 1)
        XCTAssertEqual(snowman.kind, .snowman)
        XCTAssertEqual(snowman.center.y - snowman.size.height / 2, dockTop)
    }

    func testHardLandingScattersPowderAcrossTheGround() throws {
        var world = SnowWorld(size: size)
        world.advance(elapsed: step, intensity: 0, locked: false)
        world.spawn(.ball, at: CGPoint(x: 180, y: 175))
        let ball = try XCTUnwrap(world.gameFrame.bodies.first)
        world.beginDrag(id: ball.id)
        world.drag(to: CGPoint(x: 180, y: 28), elapsed: 0.05)
        world.endDrag()
        for _ in 0..<6 { world.advance(elapsed: step, intensity: 0, locked: false) }
        XCTAssertTrue(world.gameFrame.bodies.isEmpty)
        let powder = world.frame.flakes.filter { $0.sourceSupportID == "debris" }
        XCTAssertGreaterThanOrEqual(powder.count, 20)
        XCTAssertTrue(powder.contains { $0.velocity.dx < -20 })
        XCTAssertTrue(powder.contains { $0.velocity.dx > 20 })
    }

    func testFastDownwardImpactShattersBothStackedBalls() throws {
        var world = SnowWorld(size: size)
        world.advance(elapsed: step, intensity: 0, locked: false)
        world.spawn(.ball, at: CGPoint(x: 180, y: 13))
        world.spawn(.ball, at: CGPoint(x: 180, y: 175))
        let ball = try XCTUnwrap(world.gameFrame.bodies.last)
        world.beginDrag(id: ball.id)
        world.drag(to: CGPoint(x: 180, y: 48), elapsed: 0.05)
        world.endDrag()
        for _ in 0..<6 { world.advance(elapsed: step, intensity: 0, locked: false) }
        XCTAssertTrue(world.gameFrame.bodies.isEmpty)
        XCTAssertTrue(world.frame.flakes.contains { $0.sourceSupportID == "debris" })
    }

    func testPlowStartsOnTheRightAndBuildsLoadWhileSweepingLeft() throws {
        var world = try settledWorld()
        world.startPlow()
        XCTAssertGreaterThan(try XCTUnwrap(world.gameFrame.plow).x, size.width)
        for _ in 0..<60 { world.advance(elapsed: step, intensity: 0, locked: false) }
        XCTAssertLessThan(try XCTUnwrap(world.gameFrame.plow).x, size.width - 80)
        XCTAssertGreaterThan(world.gameFrame.plowLoad, 0)
    }

    func testGentleReleaseSettlesWithoutThrow() throws {
        var game = SnowGame(seed: 2)
        game.spawn(.ball, at: CGPoint(x: 100, y: 100), width: size.width)
        let id = try XCTUnwrap(game.frame.bodies.first?.id)
        game.beginDrag(id: id)
        game.drag(to: CGPoint(x: 101, y: 100), elapsed: 0.2, size: size)
        game.endDrag()
        XCTAssertEqual(game.frame.bodies.first?.velocity, .zero)
    }

    func testOffsetHandRolledStackCraftsOnFloorAndBareDockShoulder() {
        let dock = CGRect(x: 100, y: 0, width: 160, height: 48)
        for dockBounds: CGRect? in [nil, dock] {
            var game = SnowGame(seed: 1)
            game.dockBounds = dockBounds
            let base = dockBounds?.maxY ?? 0
            for (x, y, diameter) in [(105.0, 23.5, 47.0), (120, 64, 34), (131, 92.5, 23)] {
                game.beginRoll(at: CGPoint(x: 300, y: 0), width: size.width)
                game.gather((diameter * diameter - 144) / 14)
                let centerX = dockBounds == nil ? x : 105 - (x - 105) / 2
                let placement = CGPoint(x: centerX, y: base + y)
                game.drag(to: placement, elapsed: 0.2, size: size)
                game.drag(to: placement, elapsed: 0.2, size: size)
                game.endDrag()
                for _ in 0..<10 { _ = game.advance(dt: step, size: size) { _, _ in 0 } }
            }
            XCTAssertEqual(game.frame.bodies.map(\.kind), [.snowman])
            XCTAssertEqual(game.frame.bodies.first?.center.y, base + SnowBodyKind.snowman.size.height / 2)
        }
    }

    func testThreeSlightlyOffsetBallsStillCraftASnowman() {
        var world = SnowWorld(size: size)
        world.advance(elapsed: step, intensity: 0, locked: false)
        for (x, y) in [(CGFloat(174), CGFloat(13)), (182, 39), (178, 65)] {
            world.spawn(.ball, at: CGPoint(x: x, y: y))
        }
        world.advance(elapsed: step, intensity: 0, locked: false)
        XCTAssertEqual(world.gameFrame.bodies.map(\.kind), [.snowman])
    }

    func testFastBallStopsAtTheSideEdge() throws {
        var game = SnowGame(seed: 2)
        game.spawn(.ball, at: CGPoint(x: 30, y: 100), width: size.width)
        let id = try XCTUnwrap(game.frame.bodies.first?.id)
        game.beginDrag(id: id)
        game.drag(to: CGPoint(x: -20, y: 100), elapsed: 0.02, size: size)
        game.endDrag()
        for _ in 0..<10 { _ = game.advance(dt: 1.0 / 60, size: size, surface: { _, _ in 0 }) }
        let ball = try XCTUnwrap(game.frame.bodies.first)
        XCTAssertEqual(ball.velocity.dx, 0)
        XCTAssertEqual(ball.center.x, ball.size.width / 2, accuracy: 0.5)
    }

    func testSlowBallStopsAtTheSideEdgeWithoutBouncing() throws {
        var game = SnowGame(seed: 2)
        game.spawn(.ball, at: CGPoint(x: 30, y: 100), width: size.width)
        let id = try XCTUnwrap(game.frame.bodies.first?.id)
        game.beginDrag(id: id)
        game.drag(to: CGPoint(x: 13, y: 100), elapsed: 0.2, size: size)
        game.endDrag()
        for _ in 0..<5 { _ = game.advance(dt: 1.0 / 60, size: size, surface: { _, _ in 0 }) }
        let ball = try XCTUnwrap(game.frame.bodies.first)
        XCTAssertEqual(ball.velocity.dx, 0)
        XCTAssertGreaterThanOrEqual(ball.center.x - ball.size.width / 2, -0.5)
    }

    func testGatherGrowsFromTheBase() throws {
        var game = SnowGame(seed: 2)
        game.beginRoll(at: CGPoint(x: 100, y: 50), width: size.width)
        let before = try XCTUnwrap(game.frame.bodies.first)
        game.gather(10)
        let after = try XCTUnwrap(game.frame.bodies.first)
        XCTAssertGreaterThan(after.size.width, before.size.width)
        XCTAssertEqual(after.center.y - after.size.height / 2,
                       before.center.y - before.size.height / 2, accuracy: 0.001)
    }

    func testMoveRestingBodiesIgnoresSubPointJitter() throws {
        let old = SnowSupport(id: "dock", minX: 0, maxX: 420, y: 60, velocityX: 0)
        let next = SnowSupport(id: "dock", minX: 0, maxX: 420, y: 60.4, velocityX: 0)
        var game = SnowGame(seed: 2)
        game.spawn(.ball, at: CGPoint(x: 200, y: 73), width: size.width)
        let before = try XCTUnwrap(game.frame.bodies.first).center
        game.moveRestingBodies(from: old, to: next)
        XCTAssertEqual(game.frame.bodies.first?.center, before)
    }

    func testMoveRestingBodiesCarriesAStackWithFourPointGap() throws {
        let old = SnowSupport(id: "dock", minX: 0, maxX: 420, y: 60, velocityX: 0)
        let next = SnowSupport(id: "dock", minX: 0, maxX: 420, y: 72, velocityX: 0)
        var game = SnowGame(seed: 2)
        game.spawn(.ball, at: CGPoint(x: 200, y: 73), width: size.width)
        game.spawn(.ball, at: CGPoint(x: 200, y: 103), width: size.width)
        game.moveRestingBodies(from: old, to: next)
        let bodies = game.frame.bodies
        XCTAssertEqual(bodies.count, 2)
        XCTAssertEqual(bodies[0].center.y, 85)
        XCTAssertEqual(bodies[1].center.y, 115)
    }

    func testSolidDockBlocksDraggedBodyAtItsSideAndSupportsOuterShoulder() throws {
        var world = SnowWorld(size: size)
        let dock = CGRect(x: 120, y: 0, width: 180, height: 60)
        let cap = SnowSupport(id: "dock", minX: 135, maxX: 285, y: 60, velocityX: 0)
        world.update(size: size, supports: [cap], dockBounds: dock)
        world.advance(elapsed: step, intensity: 0, locked: false)
        world.spawn(.snowman, at: CGPoint(x: 60, y: 41))
        let body = try XCTUnwrap(world.gameFrame.bodies.first)
        world.beginDrag(id: body.id)
        world.drag(to: CGPoint(x: 250, y: 41), elapsed: 0.1)
        XCTAssertEqual(world.gameFrame.bodies.first?.center.x, dock.minX - body.size.width / 2)
        world.drag(to: CGPoint(x: 124, y: 150), elapsed: 0.1)
        world.drag(to: CGPoint(x: 124, y: 80), elapsed: 0.2)
        world.drag(to: CGPoint(x: 124, y: 101), elapsed: 0.2)
        world.endDrag()
        for _ in 0..<60 { world.advance(elapsed: step, intensity: 0, locked: false) }
        XCTAssertEqual(world.gameFrame.bodies.first?.center, CGPoint(x: 124, y: 101))
    }

    func testDraggingSnowmanOntoWindowCatchesFeetAndAllowsPlacement() throws {
        var world = SnowWorld(size: size)
        let window = SnowSupport(id: "finder", minX: 40, maxX: 240, y: 100, velocityX: 0)
        world.update(size: size, supports: [window])
        world.advance(elapsed: step, intensity: 0, locked: false)
        world.spawn(.snowman, at: CGPoint(x: 110, y: 65))
        let id = try XCTUnwrap(world.gameFrame.bodies.first?.id)
        world.beginDrag(id: id)
        world.drag(to: CGPoint(x: 110, y: 153), elapsed: 0.1)
        world.drag(to: CGPoint(x: 110, y: 100), elapsed: 0.2)
        XCTAssertEqual(world.gameFrame.bodies.first?.center.y, 141)
        world.endDrag()
        for _ in 0..<60 { world.advance(elapsed: step, intensity: 0, locked: false) }
        XCTAssertEqual(world.gameFrame.bodies.first?.center.y, 141)
    }

    func testSnowballCanBePlacedDirectlyOnWindowRim() throws {
        var world = SnowWorld(size: size)
        let window = SnowSupport(id: "finder", minX: 40, maxX: 240, y: 100, velocityX: 0)
        world.update(size: size, supports: [window])
        world.advance(elapsed: step, intensity: 0, locked: false)
        world.spawn(.ball, at: CGPoint(x: 110, y: 60))
        let id = try XCTUnwrap(world.gameFrame.bodies.first?.id)
        world.beginDrag(id: id)
        world.drag(to: CGPoint(x: 110, y: 100), elapsed: 0.1)
        XCTAssertEqual(world.gameFrame.bodies.first?.center.y, 113)
        world.endDrag()
        for _ in 0..<60 { world.advance(elapsed: step, intensity: 0, locked: false) }
        XCTAssertEqual(world.gameFrame.bodies.first?.center.y, 113)
    }

    func testLockedSnowmanImmediatelyClearsExpandingDock() throws {
        var world = SnowWorld(size: size)
        world.advance(elapsed: step, intensity: 0, locked: false)
        world.spawn(.snowman, at: CGPoint(x: 100, y: 41))
        world.advance(elapsed: step, intensity: 0, locked: true)
        world.update(size: size, supports: [], dockBounds: CGRect(x: 119, y: 0, width: 180, height: 60))
        XCTAssertEqual(world.gameFrame.bodies.first?.center.y, 101)
    }

    func testSnowmanRidesWindowAndBouncesOnFastMovement() throws {
        var world = SnowWorld(size: size)
        func window(_ x: CGFloat, _ y: CGFloat, _ speed: CGFloat) -> SnowSupport {
            SnowSupport(id: "finder", minX: x, maxX: x + 180, y: y, velocityX: speed)
        }
        world.update(size: size, supports: [window(40, 100, 0)])
        world.advance(elapsed: step, intensity: 0, locked: false)
        world.spawn(.snowman, at: CGPoint(x: 100, y: 141))
        world.update(size: size, supports: [window(50, 108, 80)])
        XCTAssertEqual(world.gameFrame.bodies.first?.center, CGPoint(x: 110, y: 149))
        world.update(size: size, supports: [window(80, 108, 850)])
        let body = try XCTUnwrap(world.gameFrame.bodies.first)
        XCTAssertEqual(body.center, CGPoint(x: 140, y: 149))
        XCTAssertGreaterThan(body.velocity.dy, 0)
    }

    private func settledWorld() throws -> SnowWorld {
        var world = SnowWorld(size: size)
        for _ in 0..<(60 * 40) { world.advance(elapsed: step, intensity: 1, locked: false) }
        let ground = try XCTUnwrap(world.frame.drifts.first)
        XCTAssertGreaterThan(ground.heights.max() ?? 0, 8)
        return world
    }
}
