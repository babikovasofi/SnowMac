import AppKit
import Combine
import Darwin
import SwiftUI

@main
enum SnowMacApp {
    @MainActor
    static func main() {
        let app = NSApplication.shared
        let delegate = SnowMacDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        withExtendedLifetime(delegate) { app.run() }
    }
}

@MainActor
final class SnowMacDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?
    private var panel: SnowMacPanel?
    private var panelHost: NSHostingView<StatusPanel>?
    private var globalClickMonitor: Any?
    private var localClickMonitor: Any?
    private var coordinator: OverlayCoordinator?
    private var instanceLock: Int32 = -1
    private var preferences: SnowMacPreferences?
    private var preferencesSubscription: AnyCancellable?
    private var appearanceObservation: NSKeyValueObservation?
    private var wallpaperURL: URL?

    func applicationDidFinishLaunching(_ notification: Notification) {
        if ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
            || NSClassFromString("XCTestCase") != nil { return }
        let lockPath = FileManager.default.temporaryDirectory
            .appendingPathComponent("app.snowmac.SnowMac.lock").path
        instanceLock = open(lockPath, O_CREAT | O_RDWR | O_NOFOLLOW, mode_t(0o600))
        guard instanceLock >= 0, flock(instanceLock, LOCK_EX | LOCK_NB) == 0 else {
            NSApplication.shared.terminate(nil)
            return
        }
        let coordinator = OverlayCoordinator()
        self.coordinator = coordinator
        let preferences = SnowMacPreferences()
        self.preferences = preferences

        let host = NSHostingView(rootView: StatusPanel(
            coordinator: coordinator,
            preferences: preferences,
            onClose: { [weak self] in self?.hidePanel() }
        ))
        host.autoresizingMask = [.width, .height]
        host.wantsLayer = true
        host.layer?.cornerRadius = 12
        host.layer?.masksToBounds = true
        let panel = SnowMacPanel(contentRect: NSRect(x: 0, y: 0, width: 306, height: 505))
        panel.contentView = host
        panel.onClose = { [weak self] in self?.hidePanel() }
        self.panel = panel
        self.panelHost = host

        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem = item
        item.button?.image = NSImage(systemSymbolName: "snowflake", accessibilityDescription: "SnowMac")
        item.button?.target = self
        item.button?.action = #selector(togglePanel)

        let workspace = NSWorkspace.shared.notificationCenter
        for notification in [NSWorkspace.willSleepNotification, NSWorkspace.screensDidSleepNotification] {
            workspace.addObserver(self, selector: #selector(hidePanel), name: notification, object: nil)
        }
        coordinator.start()
        preferencesSubscription = preferences.$settings.sink { [weak self] settings in
            self?.apply(settings, to: coordinator)
        }
        appearanceObservation = NSApp.observe(\.effectiveAppearance, options: [.new]) { [weak self] _, _ in
            DispatchQueue.main.async {
                if let self, let preferences = self.preferences {
                    self.applyWallpaper(preferences.settings)
                }
            }
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        hidePanel()
        NSWorkspace.shared.notificationCenter.removeObserver(self)
        appearanceObservation?.invalidate()
        preferencesSubscription?.cancel()
        coordinator?.stop()
        if instanceLock >= 0 {
            close(instanceLock)
            instanceLock = -1
        }
    }

    private func apply(_ settings: SnowMacSettings, to coordinator: OverlayCoordinator) {
        if coordinator.intensity != settings.snowfall { coordinator.setIntensity(settings.snowfall) }
        if coordinator.floorDepth != settings.depth { coordinator.floorDepth = settings.depth }
        if coordinator.wind != settings.wind { coordinator.wind = settings.wind }
        if coordinator.snowOnSupports != settings.snowOnSupports {
            coordinator.snowOnSupports = settings.snowOnSupports
        }
        if coordinator.autoPlow != settings.autoPlow { coordinator.autoPlow = settings.autoPlow }
        coordinator.plowAcrossDisplays = settings.plowAcrossDisplays ?? false
        let displays = DisplaySelection(rawValue: settings.displays) ?? .all
        if coordinator.displaySelection != displays { coordinator.displaySelection = displays }
        applyWallpaper(settings)
    }

    private func applyWallpaper(_ settings: SnowMacSettings) {
        let dark = NSApp.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        let url = settings.scene.imageURL(lighting: settings.lighting, darkAppearance: dark)
        guard wallpaperURL != url else { return }
        wallpaperURL = url
        coordinator?.setWallpaper(url)
    }

    @objc private func togglePanel() {
        if panel?.isVisible == true {
            hidePanel()
        } else {
            showPanel()
        }
    }

    private func showPanel() {
        guard let panel, let button = statusItem?.button, let buttonWindow = button.window,
              let screen = buttonWindow.screen ?? NSScreen.main else { return }
        let anchor = buttonWindow.convertToScreen(button.convert(button.bounds, to: nil))
        let frame = Self.panelFrame(anchor: anchor, in: screen.visibleFrame)
        panelHost?.frame = CGRect(origin: .zero, size: frame.size)
        panel.setFrame(frame, display: true)
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)
        installClickMonitors()
    }

    @objc private func hidePanel() {
        panel?.orderOut(nil)
        removeClickMonitors()
    }

    private func installClickMonitors() {
        removeClickMonitors()
        globalClickMonitor = NSEvent.addGlobalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown]
        ) { [weak self] _ in
            self?.hidePanel()
        }
        localClickMonitor = NSEvent.addLocalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown, .keyDown]
        ) { [weak self] event in
            guard let self, let panel = self.panel, panel.isVisible else { return event }
            if event.type == .keyDown {
                if event.keyCode == 53 {
                    self.hidePanel()
                    return nil
                }
                return event
            }
            let point = NSEvent.mouseLocation
            if !panel.frame.contains(point) && !self.pointIsOnStatusItem(point) {
                self.hidePanel()
            }
            return event
        }
    }

    private func removeClickMonitors() {
        if let globalClickMonitor { NSEvent.removeMonitor(globalClickMonitor) }
        if let localClickMonitor { NSEvent.removeMonitor(localClickMonitor) }
        globalClickMonitor = nil
        localClickMonitor = nil
    }

    private func pointIsOnStatusItem(_ point: NSPoint) -> Bool {
        guard let button = statusItem?.button, let buttonWindow = button.window else {
            return Self.statusItemContains(point, buttonFrame: nil)
        }
        return Self.statusItemContains(
            point,
            buttonFrame: buttonWindow.convertToScreen(button.convert(button.bounds, to: nil))
        )
    }

    nonisolated static func statusItemContains(_ point: CGPoint, buttonFrame: CGRect?) -> Bool {
        guard let buttonFrame else { return false }
        return buttonFrame.contains(point)
    }

    nonisolated static func panelContentSize(in workArea: CGRect) -> CGSize {
        CGSize(width: max(1, min(306, workArea.width - 24)),
               height: max(1, min(505, workArea.height - 40)))
    }

    nonisolated static func panelOrigin(frame: CGRect, below anchor: CGRect, in workArea: CGRect) -> CGPoint {
        CGPoint(
            x: min(max(frame.minX, workArea.minX + 4), max(workArea.minX + 4, workArea.maxX - frame.width - 4)),
            y: max(workArea.minY + 4, min(workArea.maxY - 4, anchor.minY - 2) - frame.height)
        )
    }

    nonisolated static func panelFrame(anchor: CGRect, in workArea: CGRect) -> CGRect {
        let margin: CGFloat = 4
        let gap: CGFloat = 6
        let width = max(1, min(306, workArea.width - 24))
        let available = max(1, min(505, anchor.minY - workArea.minY - gap - margin * 2))
        let size = CGSize(width: width, height: available)
        let x = min(max(anchor.midX - width / 2, workArea.minX + margin),
                    max(workArea.minX + margin, workArea.maxX - width - margin))
        let y = max(workArea.minY + margin,
                    min(workArea.maxY - margin, anchor.minY - gap) - size.height)
        return CGRect(origin: CGPoint(x: x, y: y), size: size)
    }
}

@MainActor
final class SnowMacPanel: NSPanel {
    var onClose: (() -> Void)?

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    override func cancelOperation(_ sender: Any?) {
        onClose?()
    }

    init(contentRect: NSRect) {
        super.init(contentRect: contentRect, styleMask: [.borderless, .nonactivatingPanel],
                   backing: .buffered, defer: false)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        level = NSWindow.Level(rawValue: NSWindow.Level.statusBar.rawValue - 1)
        collectionBehavior = [.canJoinAllSpaces, .ignoresCycle]
        isReleasedWhenClosed = false
        animationBehavior = .none
        isMovable = false
        hidesOnDeactivate = true
    }
}
