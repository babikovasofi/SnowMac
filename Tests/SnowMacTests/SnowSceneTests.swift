import AppKit
import SwiftUI
import XCTest
@testable import SnowMac

final class SnowSceneTests: XCTestCase {
    func testStatusPanelStaysBelowMenuBarOnAShortSecondaryDisplay() {
        let screen = CGRect(x: -640, y: -120, width: 640, height: 380)
        let anchor = CGRect(x: -35, y: 260, width: 28, height: 28)
        let content = SnowMacDelegate.panelContentSize(in: screen)
        let nativeSize = CGSize(width: content.width + 12, height: content.height + 18)
        let frame = CGRect(origin: CGPoint(x: -180, y: 20), size: nativeSize)
        let origin = SnowMacDelegate.panelOrigin(frame: frame, below: anchor, in: screen)
        let positioned = CGRect(origin: origin, size: nativeSize)
        XCTAssertTrue(screen.contains(positioned))
        XCTAssertLessThan(positioned.maxY, anchor.minY)
    }

    func testPanelFrameStaysInsideNotchedShortDisplay() {
        let screen = CGRect(x: -640, y: -120, width: 640, height: 380)
        let anchor = CGRect(x: -35, y: 250, width: 28, height: 28)
        let frame = SnowMacDelegate.panelFrame(anchor: anchor, in: screen)
        XCTAssertTrue(screen.contains(frame))
        XCTAssertLessThanOrEqual(frame.maxY, anchor.minY)
        XCTAssertLessThanOrEqual(frame.width, 306)
        XCTAssertGreaterThan(frame.height, 0)
    }

    func testWindowSnowLayerStaysBelowNormalWindows() {
        XCTAssertLessThan(DisplaySnow.windowSnowLevel.rawValue, NSWindow.Level.normal.rawValue)
    }

    @MainActor
    func testPanelIsKeyableShadowedAndNotMain() {
        let panel = SnowMacPanel(contentRect: CGRect(x: 0, y: 0, width: 306, height: 505))
        defer { panel.orderOut(nil) }
        XCTAssertTrue(panel.canBecomeKey)
        XCTAssertFalse(panel.canBecomeMain)
        XCTAssertTrue(panel.hasShadow)
        XCTAssertLessThan(panel.level.rawValue, NSWindow.Level.statusBar.rawValue)
    }

    func testPanelFrameClampsToTheRightEdge() {
        let screen = CGRect(x: 0, y: 0, width: 400, height: 800)
        let anchor = CGRect(x: 380, y: 770, width: 28, height: 28)
        let frame = SnowMacDelegate.panelFrame(anchor: anchor, in: screen)
        XCTAssertTrue(screen.contains(frame))
        XCTAssertLessThanOrEqual(frame.maxX, screen.maxX)
    }

    func testPanelFrameCentersUnderTheAnchor() {
        let screen = CGRect(x: 0, y: 0, width: 1_200, height: 900)
        let anchor = CGRect(x: 586, y: 860, width: 28, height: 28)
        let frame = SnowMacDelegate.panelFrame(anchor: anchor, in: screen)
        XCTAssertEqual(frame.midX, anchor.midX, accuracy: 0.5)
        XCTAssertLessThan(frame.maxY, anchor.minY)
    }

    func testStatusItemHitTestingRejectsMissingButton() {
        XCTAssertFalse(SnowMacDelegate.statusItemContains(.zero, buttonFrame: nil))
        XCTAssertTrue(SnowMacDelegate.statusItemContains(
            CGPoint(x: 10, y: 10),
            buttonFrame: CGRect(x: 0, y: 0, width: 20, height: 20)
        ))
    }

    @MainActor
    func testHidingSnowKeepsTheSceneBehindApps() throws {
        guard let screen = NSScreen.screens.first else { throw XCTSkip("No local display") }
        let display = DisplaySnow(screen: screen)
        display.setWallpaper(NSImage(size: CGSize(width: 100, height: 60)))
        display.setVisible(true)
        XCTAssertTrue(display.isWallpaperVisible)
        XCTAssertTrue(display.isFallingSnowVisible)

        display.setVisible(false)
        XCTAssertTrue(display.isWallpaperVisible)
        XCTAssertFalse(display.isFallingSnowVisible)
        display.setVisible(true)
        for _ in 0..<2 {
            display.prepareForSpaceChange()
            XCTAssertTrue(display.isWallpaperVisible)
            XCTAssertFalse(display.isFallingSnowVisible)
            display.setVisible(true)
            XCTAssertTrue(display.isWallpaperVisible)
            XCTAssertTrue(display.isFallingSnowVisible)
        }
        display.teardown()
        XCTAssertFalse(display.isWallpaperVisible)
    }

    func testSystemLightingFollowsTheCurrentAppearanceAndOverridesAreStable() {
        XCTAssertFalse(SceneLighting.system.isNight(darkAppearance: false))
        XCTAssertTrue(SceneLighting.system.isNight(darkAppearance: true))
        XCTAssertFalse(SceneLighting.day.isNight(darkAppearance: true))
        XCTAssertTrue(SceneLighting.night.isNight(darkAppearance: false))
    }

    func testSceneCatalogAndCurrentWallpaperRoundTrip() throws {
        let builtInScenes = SnowScene.allCases.filter { $0 != .current }
        XCTAssertEqual(builtInScenes.count, 5)
        var decodedURLs: Set<URL> = []
        for scene in builtInScenes {
            for lighting in [SceneLighting.day, .night] {
                let url = try XCTUnwrap(scene.imageURL(lighting: lighting, darkAppearance: false), scene.rawValue)
                XCTAssertNotNil(NSImage(contentsOf: url), url.lastPathComponent)
                XCTAssertTrue(decodedURLs.insert(url).inserted)
            }
            let preview = try XCTUnwrap(scene.previewURL(), scene.rawValue)
            XCTAssertNotNil(NSImage(contentsOf: preview), preview.lastPathComponent)
        }
        XCTAssertEqual(decodedURLs.count, 10)
        XCTAssertNil(SnowScene.current.imageURL(lighting: .night, darkAppearance: true))
        XCTAssertNil(SnowScene.current.previewURL())
    }

    @MainActor
    func testChangingWallpaperKeepsTheLiveSnowWorld() throws {
        guard let screen = NSScreen.screens.first else { throw XCTSkip("No local display") }
        let display = DisplaySnow(screen: screen)
        let step = 1.0 / 60
        for _ in 0..<(16 * 60) {
            display.world.advance(elapsed: step, intensity: 0.5, locked: false)
        }
        display.world.spawn(.snowman)
        let snow = display.world.frame
        let game = display.world.gameFrame
        XCTAssertTrue(snow.drifts.flatMap(\.heights).contains { $0 > 0 })
        XCTAssertEqual(game.bodies.count, 1)

        display.setWallpaper(NSImage(size: CGSize(width: 100, height: 60)))
        XCTAssertEqual(display.world.frame, snow)
        XCTAssertEqual(display.world.gameFrame, game)
        display.setWallpaper(nil)
        XCTAssertEqual(display.world.frame, snow)
        XCTAssertEqual(display.world.gameFrame, game)
    }

    func testPreferencesPersistAndQuickGuideCanBeReplayed() throws {
        let suite = "SnowMacTests.\(UUID())"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        let fresh = SnowMacPreferences(defaults: defaults)
        XCTAssertEqual(fresh.settings, SnowMacSettings())
        XCTAssertEqual(fresh.settings.scene, .current)
        XCTAssertFalse(fresh.settings.hasSeenGuide)
        fresh.settings.snowfall = 0.6
        fresh.settings.scene = .village
        fresh.settings.lighting = .night
        fresh.settings.hasSeenGuide = true

        let reloaded = SnowMacPreferences(defaults: defaults)
        XCTAssertEqual(reloaded.settings, fresh.settings)
        reloaded.settings.hasSeenGuide = false
        XCTAssertFalse(SnowMacPreferences(defaults: defaults).settings.hasSeenGuide)
        XCTAssertEqual(reloaded.settings.scene, .village)
    }

    func testUnreadablePreferencesFallBackToSafeDefaults() throws {
        let suite = "SnowMacTests.\(UUID())"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set(Data("missing keys".utf8), forKey: SnowMacPreferences.storageKey)
        XCTAssertEqual(SnowMacPreferences(defaults: defaults).settings, SnowMacSettings())
    }

    @MainActor
    func testRenderedSnapshotsForReview() throws {
        let size = CGSize(width: 900, height: 260)
        let dock = CGRect(x: 300, y: 0, width: 300, height: 74)
        let base = dockSnapshotFrame(size: size, dock: dock)
        let ground = base.drifts.filter { $0.id == nil }
        let settled = SnowFrame(size: size, flakes: [], drifts: ground)
        let cap = SnowFrame(size: size, flakes: [], drifts: base.drifts.filter { $0.id == "dock" })
        let body = RoundedRectangle(cornerRadius: 16)
            .fill(Color.gray.opacity(0.35))
            .frame(width: dock.width, height: dock.height)
            .offset(x: dock.minX, y: size.height - dock.height)
        let dockView = ZStack(alignment: .topLeading) {
            SnowView(frame: settled, dockBounds: dock)
            SnowView(frame: cap)
            body
        }
        XCTAssertTrue(writeSnapshot(dockView, size: size, name: "dock-after.png"))
        let plowView = ZStack(alignment: .topLeading) {
            SnowView(frame: settled, dockBounds: dock)
            SnowView(frame: cap)
            body
            SnowView(frame: SnowFrame(size: size, flakes: [], drifts: []),
                     plow: CGPoint(x: 420, y: 96), plowLoad: 0.7)
        }
        XCTAssertTrue(writeSnapshot(plowView, size: size, name: "plow-after.png"))

        let suite = "SnowMacTests.\(UUID())"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let preferences = SnowMacPreferences(defaults: defaults)
        preferences.settings.scene = .bakery
        preferences.settings.lighting = .night
        preferences.settings.snowfall = 0.86
        preferences.settings.hasSeenGuide = true
        let coordinator = OverlayCoordinator()
        XCTAssertTrue(writeWindowSnapshot(StatusPanel(coordinator: coordinator, preferences: preferences),
                                          size: CGSize(width: 306, height: 505), name: "panel-after.png"))
    }

    private func dockSnapshotFrame(size: CGSize, dock: CGRect) -> SnowFrame {
        let column: CGFloat = 8
        var ground = [CGFloat](repeating: 0, count: Int(size.width / column))
        for index in ground.indices {
            let x = (CGFloat(index) + 0.5) * column
            let underDock = x >= dock.minX && x <= dock.maxX
            let shoulder = min(1, max(0, min(abs(x - dock.minX), abs(x - dock.maxX)) / 26))
            ground[index] = underDock ? 0 : 10 + 14 * shoulder
        }
        var cap = [CGFloat](repeating: 0, count: Int(dock.width / column))
        for index in cap.indices {
            let position = (CGFloat(index) + 0.5) / CGFloat(cap.count)
            let edge = min(1, min(position, 1 - position) * 12)
            cap[index] = (6.5 + 1.8 * sin(position * 21)) * edge
        }
        return SnowFrame(size: size, flakes: [], drifts: [
            SnowDrift(id: nil, left: 0, right: size.width, baseY: 0,
                      firstColumnX: 0, columnWidth: column, heights: ground),
            SnowDrift(id: "dock", left: dock.minX, right: dock.maxX, baseY: dock.maxY,
                      firstColumnX: dock.minX, columnWidth: column, heights: cap)
        ])
    }

    @MainActor
    private func writeSnapshot<V: View>(_ view: V, size: CGSize, name: String) -> Bool {
        let renderer = ImageRenderer(content: view.frame(width: size.width, height: size.height))
        renderer.scale = 2
        guard let image = renderer.nsImage,
              let tiff = image.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiff),
              let png = bitmap.representation(using: .png, properties: [:]) else { return false }
        return savePNG(png, name: name)
    }

    @MainActor
    private func writeWindowSnapshot<V: View>(_ view: V, size: CGSize, name: String) -> Bool {
        let host = NSHostingView(rootView: view.frame(width: size.width, height: size.height))
        host.frame = CGRect(origin: .zero, size: size)
        let window = NSWindow(contentRect: CGRect(origin: CGPoint(x: -12_000, y: -12_000), size: size),
                              styleMask: [.borderless], backing: .buffered, defer: false)
        window.contentView = host
        window.orderFrontRegardless()
        host.layoutSubtreeIfNeeded()
        window.displayIfNeeded()
        defer { window.orderOut(nil) }
        guard let bitmap = host.bitmapImageRepForCachingDisplay(in: host.bounds) else { return false }
        host.cacheDisplay(in: host.bounds, to: bitmap)
        guard let png = bitmap.representation(using: .png, properties: [:]) else { return false }
        return savePNG(png, name: name)
    }

    private func savePNG(_ png: Data, name: String) -> Bool {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        let directory = root.appendingPathComponent("swarm-report/screenshots", isDirectory: true)
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            try png.write(to: directory.appendingPathComponent(name))
            return true
        } catch {
            return false
        }
    }
}
