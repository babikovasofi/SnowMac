import AppKit
import IOKit.ps
import OSLog
import SwiftUI

enum DisplaySelection: String { case all, primary }
enum DesktopSnowTool: String { case none, collect, shovel }

@MainActor
final class OverlayCoordinator: NSObject, ObservableObject {
    @Published private(set) var isLocked = true
    @Published private(set) var intensity = 0.25
    @Published var floorDepth: Double = 40
    @Published var wind: Double = 0
    @Published var snowOnSupports = true
    @Published var autoPlow = false {
        didSet { autoPlowTime = 0 }
    }
    var plowAcrossDisplays = false
    @Published var displaySelection: DisplaySelection = .all {
        didSet {
            guard displaySelection != oldValue else { return }
            if displaySelection == .primary {
                for display in displays.dropFirst() { display.setVisible(false) }
            }
            lastSampleTime = nil
        }
    }
    @Published private(set) var tool: DesktopSnowTool = .none

    private let provider = WindowGeometryProvider()
    private let dockGeometry = DockGeometryProvider()
    private var displays: [DisplaySnow] = []
    private var sceneImage: NSImage?
    private var autoPlowTime: TimeInterval = 0
    private var timer: Timer?
    private var motion = WindowMotion()
    private var lastFrameTime: TimeInterval?
    private var lastSampleTime: TimeInterval?
    private var sleepState = SnowSleepState()
    private var isSleeping: Bool { sleepState.isSuspended }
    private var isSceneVisible = true
    private var spaceSettlesAt = -TimeInterval.infinity
    private var isThermallyPaused = false
    private var onBattery = false
    private var lastPowerSample = -TimeInterval.infinity
    private var timerInterval: TimeInterval?
    private let lifecycleLog = Logger(subsystem: "app.snowmac.SnowMac", category: "Sleep")
    // SnowMac can be frontmost at launch, before any other app supplies an activation event.
    @Published private(set) var isDesktopActive = true

    func start() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(rebuildDisplays),
            name: NSApplication.didChangeScreenParametersNotification,
            object: nil
        )
        let workspace = NSWorkspace.shared.notificationCenter
        workspace.addObserver(
            self,
            selector: #selector(frontmostApplicationChanged),
            name: NSWorkspace.didActivateApplicationNotification,
            object: nil
        )
        workspace.addObserver(
            self,
            selector: #selector(spaceChanged),
            name: NSWorkspace.activeSpaceDidChangeNotification,
            object: nil
        )
        workspace.addObserver(
            self,
            selector: #selector(displaySlept),
            name: NSWorkspace.screensDidSleepNotification,
            object: nil
        )
        workspace.addObserver(
            self,
            selector: #selector(displayWoke),
            name: NSWorkspace.screensDidWakeNotification,
            object: nil
        )

        workspace.addObserver(self, selector: #selector(systemWillSleep),
                              name: NSWorkspace.willSleepNotification, object: nil)
        workspace.addObserver(self, selector: #selector(systemDidWake),
                              name: NSWorkspace.didWakeNotification, object: nil)
        updatePowerSource(now: ProcessInfo.processInfo.systemUptime)
        rebuildDisplays()
        frontmostApplicationChanged()
        if timer == nil { armTimer() }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        timerInterval = nil
        NotificationCenter.default.removeObserver(self)
        NSWorkspace.shared.notificationCenter.removeObserver(self)
        closeWindows()
    }

    func setLocked(_ locked: Bool) {
        guard isLocked != locked else { return }
        isLocked = locked
        if locked { cancelPlay() }
        armTimer()
    }

    func setIntensity(_ intensity: Double) {
        self.intensity = min(max(intensity, 0), 1)
    }

    @objc private func rebuildDisplays() {
        guard !isSleeping else { return }
        closeWindows()
        resetMotion()
        dockGeometry.invalidate()
        let screens = NSScreen.screens
        displays = screens.map { DisplaySnow(screen: $0) }

        for display in displays { display.setWallpaper(sceneImage) }
    }

    func setWallpaper(_ url: URL?) {
        sceneImage = url.flatMap { NSImage(contentsOf: $0) }
        for display in displays { display.setWallpaper(sceneImage) }
    }

    func spawn(_ kind: SnowBodyKind) {
        guard !isLocked, let display = activeDisplay else { return }
        display.world.spawn(kind)
        display.render()
    }

    func startPlow() {
        guard !isLocked else { return }
        let targets = plowAcrossDisplays ? displays.filter(\.isVisible) : activeDisplay.map { [$0] } ?? []
        for display in targets { display.world.startPlow() }
    }

    func setTool(_ tool: DesktopSnowTool) {
        guard tool == .none || !isLocked else { return }
        self.tool = self.tool == tool ? .none : tool
        for display in displays { display.configureInteraction(locked: isLocked, tool: self.tool) }
    }

    private var activeDisplay: DisplaySnow? {
        let cursor = NSEvent.mouseLocation
        return displays.first { $0.isVisible && $0.geometry.frame.contains(cursor) }
            ?? displays.first { $0.isVisible }
    }

    private func cancelPlay() {
        tool = .none
        autoPlowTime = 0
        for display in displays {
            display.world.cancelInteraction()
            display.configureInteraction(locked: true, tool: .none)
        }
    }

    @objc private func frontmostApplicationChanged() {
        guard let identifier = NSWorkspace.shared.frontmostApplication?.bundleIdentifier else { return }
        let next = Self.showsDesktopSnow(
            bundleIdentifier: identifier,
            snowMacIdentifier: Bundle.main.bundleIdentifier,
            previouslyVisible: isDesktopActive
        )
        guard next != isDesktopActive else { return }
        isDesktopActive = next
        resetMotion()
        if !next {
            for display in displays { display.setVisible(false) }
            cancelPlay()
        }
        armTimer()
    }

    nonisolated static func dockCapInset(for dock: CGRect) -> CGFloat {
        min(max(14, dock.height * 0.46), dock.width * 0.17) * 0.5
    }

    nonisolated static func showsDesktopSnow(
        bundleIdentifier: String?,
        snowMacIdentifier: String?,
        previouslyVisible: Bool,
        hasVisibleForegroundWindow: Bool? = nil
    ) -> Bool {
        guard let bundleIdentifier else { return false }
        if bundleIdentifier == snowMacIdentifier { return previouslyVisible }
        return true
    }

    nonisolated static func hasVisibleWindow(owner: Int32, windows: [DesktopWindow], frames: [CGRect]) -> Bool {
        windows.contains { window in
            guard window.identity.owner == owner, window.isSupport else { return false }
            return frames.contains { frame in
                let visible = window.frame.intersection(frame)
                return visible.width >= 24 && visible.height >= 24
            }
        }
    }

    @objc private func spaceChanged() {
        spaceSettlesAt = ProcessInfo.processInfo.systemUptime + 0.4
        for display in displays { display.prepareForSpaceChange() }
        cancelPlay()
        resetMotion()
        dockGeometry.invalidate()
    }

    @objc private func displaySlept() {
        let wasSuspended = isSleeping
        sleepState.screensSleeping = true
        reconcileSleep(wasSuspended: wasSuspended)
    }

    @objc private func displayWoke() {
        let wasSuspended = isSleeping
        sleepState.screensSleeping = false
        reconcileSleep(wasSuspended: wasSuspended)
    }

    @objc private func systemWillSleep() {
        let wasSuspended = isSleeping
        sleepState.systemSleeping = true
        reconcileSleep(wasSuspended: wasSuspended)
    }

    @objc private func systemDidWake() {
        let wasSuspended = isSleeping
        sleepState.systemSleeping = false
        reconcileSleep(wasSuspended: wasSuspended)
    }

    private func reconcileSleep(wasSuspended: Bool) {
        guard wasSuspended != isSleeping else { return }
        resetMotion()
        if isSleeping {
            lifecycleLog.info("Snow simulation suspended")
            armTimer()
            for display in displays { display.setVisible(false) }
            cancelPlay()
            return
        }

        lifecycleLog.info("Snow simulation resumed")
        let screens = NSScreen.screens
        if screens.map({ $0.frame }) != displays.map({ $0.geometry.frame }) {
            rebuildDisplays()
        }
        isSceneVisible = !isThermallyPaused
        dockGeometry.invalidate()
        updatePowerSource(now: ProcessInfo.processInfo.systemUptime)
        frontmostApplicationChanged()
        armTimer()
    }

    private var cadence: SnowCadence {
        let process = ProcessInfo.processInfo
        return SnowCadence.select(locked: isLocked, visible: isSceneVisible,
                                  economy: onBattery || process.isLowPowerModeEnabled,
                                  thermal: process.thermalState)
    }

    private func updatePowerSource(now: TimeInterval) {
        lastPowerSample = now
        guard let snapshot = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let source = IOPSGetProvidingPowerSourceType(snapshot)?.takeUnretainedValue() else { return }
        onBattery = source as String == kIOPSBatteryPowerValue
    }

    private func armTimer() {
        let interval = isSleeping ? nil : (isDesktopActive ? 1 / cadence.framesPerSecond : 0.25)
        guard timerInterval != interval else { return }
        timer?.invalidate()
        timer = nil
        timerInterval = interval
        guard let interval else { return }
        let timer = Timer(timeInterval: interval, target: self, selector: #selector(tick), userInfo: nil, repeats: true)
        timer.tolerance = min(0.03, interval * 0.1)
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private func closeWindows() {
        cancelPlay()
        for display in displays { display.teardown() }
        displays.removeAll()
    }

    private func resetMotion() {
        lastFrameTime = nil
        lastSampleTime = nil
        motion.reset()
        for display in displays { display.world.resetClock() }
    }

    @objc private func tick() {
        guard !isSleeping, let primary = displays.first else { return }
        if !isDesktopActive {
            frontmostApplicationChanged()
            return
        }
        let now = ProcessInfo.processInfo.systemUptime
        guard now >= spaceSettlesAt else { return }
        let criticallyHot = ProcessInfo.processInfo.thermalState == .critical
        if criticallyHot != isThermallyPaused {
            isThermallyPaused = criticallyHot
            resetMotion()
            isSceneVisible = !criticallyHot
            if criticallyHot {
                for display in displays { display.setVisible(false) }
                cancelPlay()
            }
            armTimer()
        }
        guard !isThermallyPaused else { return }
        if now - lastPowerSample >= 2 { updatePowerSource(now: now) }
        let currentCadence = cadence
        armTimer()

        let sampleInterval = 1 / currentCadence.geometrySamplesPerSecond
        if now - (lastSampleTime ?? -.infinity) >= sampleInterval - 0.002 {
            if NSWorkspace.shared.frontmostApplication?.bundleIdentifier != "com.apple.finder" {
                frontmostApplicationChanged()
                guard isDesktopActive else { return }
            }
            sampleWindows(primary: primary.geometry.frame, now: now)
            lastSampleTime = now
            let visible = displays.contains(where: \.isVisible)
            if visible != isSceneVisible {
                isSceneVisible = visible
                lastFrameTime = nil
                motion.reset()
                armTimer()
            }
        }

        guard isSceneVisible else { return }
        let elapsed = lastFrameTime.map { now - $0 } ?? 0
        lastFrameTime = now
        if autoPlow && !isLocked {
            autoPlowTime += elapsed
            if autoPlowTime >= 45 {
                autoPlowTime = 0
                startPlow()
            }
        }

        let renderingCadence = cadence
        for display in displays where display.isVisible {
            display.world.primeSnowfall(intensity: intensity * renderingCadence.snowfallScale,
                                        snowOnSupports: snowOnSupports)
            display.world.advance(elapsed: elapsed, intensity: intensity * renderingCadence.snowfallScale, locked: isLocked,
                                  floorDepth: floorDepth, wind: wind, snowOnSupports: snowOnSupports,
                                  toolsEnabled: !isLocked,
                                  simulationStepsPerSecond: renderingCadence.simulationStepsPerSecond)
            display.configureInteraction(locked: isLocked, tool: tool)
            display.render()
        }
    }

    private func sampleWindows(primary: CGRect, now: TimeInterval) {
        guard let observedWindows = provider.windows(primaryFrame: primary) else {
            motion.reset()
            return
        }
        let windows = observedWindows
        let velocity = motion.update(windows: windows, timestamp: now)

        let screens = NSScreen.screens
        for (index, display) in displays.enumerated() {
            let frame = display.geometry.frame
            if let screen = screens.first(where: { $0.frame == frame }) {
                display.geometry = DisplayGeometry(frame: frame, visibleFrame: screen.visibleFrame)
            }
            let selected = displaySelection == .all || index == 0
            let visible = selected && DesktopSupports.displayIsVisible(for: observedWindows, on: display.geometry)
            if visible {
                display.coveredSince = nil
                display.setVisible(true)
            } else {
                let since = display.coveredSince ?? now
                display.coveredSince = since
                if now - since >= 0.8 { display.setVisible(false) }
            }
            guard visible else { continue }

            let surfaces = DesktopSupports.surfaces(for: windows, on: display.geometry)
            var supports = surfaces.map { surface in
                SnowSupport(
                    id: surface.id,
                    minX: surface.xRange.lowerBound,
                    maxX: surface.xRange.upperBound,
                    y: surface.y,
                    velocityX: velocity[surface.identity]?.dx ?? 0,
                    velocityY: velocity[surface.identity]?.dy ?? 0,
                    visibleRanges: surface.visibleRanges, windowHeight: surface.windowHeight
                )
            }
            display.showsDockCap = DesktopSupports.showsDockCap(for: observedWindows, on: display.geometry)
            display.dockBounds = dockGeometry.bottomBounds(for: display.geometry, primaryFrame: primary,
                                                         minimumRefreshInterval: isLocked ? 1 : 0.35)
            if let dock = display.dockBounds {
                // The rounded shoulders do not support a horizontal snow layer.
                let topEdge = dock.insetBy(dx: Self.dockCapInset(for: dock), dy: 0)
                supports.append(SnowSupport(id: "dock", minX: topEdge.minX, maxX: topEdge.maxX,
                                            y: dock.maxY, velocityX: 0))
            }
            display.world.update(size: frame.size, supports: supports, dockBounds: display.dockBounds)
        }
    }
}

@MainActor
final class PassiveSnowPanel: NSPanel {
    init(frame: CGRect, level: NSWindow.Level) {
        super.init(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel],
                   backing: .buffered, defer: false)
        self.level = level
        configureOverlay()
        ignoresMouseEvents = true
    }
}

extension NSPanel {
    fileprivate func configureOverlay() {
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        collectionBehavior = [.canJoinAllSpaces, .transient, .ignoresCycle, .fullScreenNone]
        animationBehavior = .none
        isMovable = false
    }
}

@MainActor
final class SnowMarkerWindow: NSPanel {
    private let marker = SnowMarker(frame: NSRect(x: 0, y: 0, width: 28, height: 28))
    private var hasBeenUnlocked = false

    init(origin: NSPoint) {
        super.init(contentRect: NSRect(origin: origin, size: marker.frame.size),
                   styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        level = NSWindow.Level(rawValue: NSWindow.Level.normal.rawValue - 1)
        configureOverlay()
        ignoresMouseEvents = true
        contentView = marker
    }

    func reconcile(locked: Bool, visibleFrames: [CGRect]) {
        let center = CGPoint(x: frame.midX, y: frame.midY)
        let onVisibleDisplay = visibleFrames.contains { $0.contains(center) }
        if !locked && onVisibleDisplay { hasBeenUnlocked = true }
        ignoresMouseEvents = locked || !onVisibleDisplay
        if ignoresMouseEvents { marker.cancelDrag() }
        if hasBeenUnlocked && onVisibleDisplay {
            if !isVisible { orderFrontRegardless() }
        } else if isVisible {
            orderOut(nil)
        }
    }
}
