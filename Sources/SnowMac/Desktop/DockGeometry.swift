import AppKit
import ApplicationServices
import CoreGraphics

@MainActor
final class DockGeometryProvider {
    private struct Snapshot {
        let windowBounds: [CGRect]
        let iconListBounds: [CGRect]
        let itemCount: Int
        let preferredTileSize: CGFloat?
    }

    private let preferences = UserDefaults(suiteName: "com.apple.dock")
    private var snapshot: Snapshot?
    private var lastRead = -TimeInterval.infinity

    func invalidate() {
        lastRead = -TimeInterval.infinity
    }

    nonisolated static func dockIsRevealed(autohide: Bool, reservedBottom: CGFloat) -> Bool {
        !autohide || reservedBottom >= 8
    }

    func bottomBounds(for display: DisplayGeometry, primaryFrame: CGRect) -> CGRect? {
        if let orientation = preferences?.string(forKey: "orientation"), orientation != "bottom" {
            return nil
        }
        let liveVisibleFrame = NSScreen.screens.first { $0.frame == display.frame }?.visibleFrame
        let currentDisplay = DisplayGeometry(frame: display.frame, visibleFrame: liveVisibleFrame ?? display.visibleFrame)
        guard Self.dockIsRevealed(
            autohide: preferences?.bool(forKey: "autohide") == true,
            reservedBottom: currentDisplay.visibleFrame.minY - currentDisplay.frame.minY
        ) else {
            return nil
        }
        let now = ProcessInfo.processInfo.systemUptime
        if now - lastRead >= 0.35 {
            snapshot = readSnapshot()
            lastRead = now
        }
        guard let snapshot else { return nil }
        for bounds in snapshot.windowBounds {
            let appKitBounds = DisplayGeometry.appKitRect(for: bounds, primaryFrame: primaryFrame)
            if let dock = currentDisplay.localBottomDockBounds(observed: appKitBounds, horizontalPadding: 0) {
                return dock
            }
        }
        for bounds in snapshot.iconListBounds {
            let appKitBounds = DisplayGeometry.appKitRect(for: bounds, primaryFrame: primaryFrame)
            if let dock = currentDisplay.localBottomDockBounds(observed: appKitBounds, horizontalPadding: 8) {
                return dock
            }
        }
        let verticalPadding: CGFloat
        if #available(macOS 26, *) { verticalPadding = 26 } else { verticalPadding = 20 }
        return currentDisplay.bottomDockBounds(itemCount: snapshot.itemCount,
                                               preferredTileSize: snapshot.preferredTileSize,
                                               verticalPadding: verticalPadding)
    }

    private func readSnapshot() -> Snapshot {
        let applications = NSWorkspace.shared.runningApplications
        let dock = applications.first { $0.bundleIdentifier == "com.apple.dock" }
        let iconList = dock.flatMap { Self.accessibilityBounds(for: $0.processIdentifier) }
        let windows = CGWindowListCopyWindowInfo(.optionAll, kCGNullWindowID) as? [[String: Any]] ?? []
        let pinned = preferences?.array(forKey: "persistent-apps") as? [[String: Any]] ?? []
        let others = preferences?.array(forKey: "persistent-others") ?? []
        let recents = (preferences?.object(forKey: "show-recents") as? Bool ?? true)
            ? (preferences?.array(forKey: "recent-apps") as? [[String: Any]] ?? []) : []
        let known = Set((pinned + recents).compactMap(Self.tileBundleIdentifier)).union(["com.apple.finder"])
        let regular = applications.filter { $0.activationPolicy == .regular && !$0.isTerminated }
        let unpinnedApps = regular.filter { app in
            app.bundleIdentifier.map { !known.contains($0) } ?? false
        }.count

        let dockLevel = Int(CGWindowLevelForKey(.dockWindow))
        let dockWindows = windows.compactMap { window -> CGRect? in
            guard let dock,
                  (window[kCGWindowOwnerPID as String] as? NSNumber)?.int32Value == dock.processIdentifier,
                  (window[kCGWindowIsOnscreen as String] as? Bool) == true,
                  (window[kCGWindowLayer as String] as? Int) == dockLevel else {
                return nil
            }
            return Self.bounds(of: window)
        }
        let owners = Set(regular.filter { !$0.isHidden }.map(\.processIdentifier))
        let minimized = Self.minimizedWindowCount(owners: owners)
        let tileSize = preferences?.double(forKey: "tilesize") ?? 0
        return Snapshot(windowBounds: dockWindows,
                        iconListBounds: iconList.map { [$0] } ?? [],
                        itemCount: 2 + pinned.count + others.count + min(3, recents.count)
                            + unpinnedApps + minimized,
                        preferredTileSize: tileSize > 0 ? CGFloat(tileSize) : nil)
    }

    private static func tileBundleIdentifier(_ tile: [String: Any]) -> String? {
        (tile["tile-data"] as? [String: Any])?["bundle-identifier"] as? String
    }

    private static func bounds(of window: [String: Any]) -> CGRect? {
        guard let dictionary = window[kCGWindowBounds as String] as? [String: Any] else { return nil }
        return CGRect(dictionaryRepresentation: dictionary as CFDictionary)
    }

    private static func minimizedWindowCount(owners: Set<pid_t>) -> Int {
        guard AXIsProcessTrusted() else { return 0 }
        var count = 0
        for owner in owners.prefix(12) {
            let app = AXUIElementCreateApplication(owner)
            AXUIElementSetMessagingTimeout(app, 0.02)
            guard let windows = attribute(kAXWindowsAttribute, of: app) as? [AXUIElement] else { continue }
            for window in windows where boolAttribute(kAXMinimizedAttribute, of: window) == true {
                count += 1
                if count >= 8 { return count }
            }
        }
        return count
    }

    private static func accessibilityBounds(for pid: pid_t) -> CGRect? {
        guard AXIsProcessTrusted() else { return nil }
        let dock = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(dock, 0.03)
        let children = attribute(kAXChildrenAttribute, of: dock) as? [AXUIElement] ?? []
        for child in children.prefix(8) {
            if attribute(kAXRoleAttribute, of: child) as? String == kAXListRole {
                return elementBounds(child)
            }
            let nested = attribute(kAXChildrenAttribute, of: child) as? [AXUIElement] ?? []
            for item in nested.prefix(8) where attribute(kAXRoleAttribute, of: item) as? String == kAXListRole {
                if let bounds = elementBounds(item) { return bounds }
            }
        }
        return nil
    }

    private static func elementBounds(_ element: AXUIElement) -> CGRect? {
        var origin = CGPoint.zero
        var size = CGSize.zero
        guard let position = attribute(kAXPositionAttribute, of: element),
              let dimensions = attribute(kAXSizeAttribute, of: element),
              CFGetTypeID(position) == AXValueGetTypeID(), CFGetTypeID(dimensions) == AXValueGetTypeID(),
              AXValueGetValue(position as! AXValue, .cgPoint, &origin),
              AXValueGetValue(dimensions as! AXValue, .cgSize, &size) else { return nil }
        return CGRect(origin: origin, size: size)
    }

    private static func attribute(_ key: String, of element: AXUIElement) -> CFTypeRef? {
        var value: CFTypeRef?
        return AXUIElementCopyAttributeValue(element, key as CFString, &value) == .success ? value : nil
    }

    private static func boolAttribute(_ key: String, of element: AXUIElement) -> Bool? {
        (attribute(key, of: element) as? NSNumber)?.boolValue
    }
}
