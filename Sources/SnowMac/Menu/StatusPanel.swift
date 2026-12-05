import AppKit
import SwiftUI

struct StatusPanel: View {
    @ObservedObject var coordinator: OverlayCoordinator
    @ObservedObject var preferences: SnowMacPreferences
    var onClose: () -> Void = {}
    @State private var showsSettings = false
    @State private var guideStep = 0

    var body: some View {
        ZStack {
            Color(nsColor: .windowBackgroundColor)
            PanelSnow(intensity: coordinator.intensity)
            VStack(spacing: 0) {
                header
                    .padding(14)
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    if !preferences.settings.hasSeenGuide { guide }
                    snowfall
                    driftDepth
                    gameplay
                    sceneControls
                    if showsSettings {
                        Divider()
                        settings
                    }
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            Divider()
            footer
                .padding(14)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private var header: some View {
        HStack {
            HStack(spacing: 6) {
                Image(systemName: "snowflake")
                    .font(.headline)
                    .accessibilityHidden(true)
                Text("SnowMac")
                    .font(.headline)
            }
            Spacer()
            Button {
                coordinator.setLocked(!coordinator.isLocked)
            } label: {
                Image(systemName: coordinator.isLocked ? "lock.fill" : "lock.open")
                    .frame(width: 24, height: 22)
                    .foregroundStyle(coordinator.isLocked ? Color.accentColor : Color.secondary)
            }
            .accessibilityLabel("Desktop interaction lock")
            .accessibilityValue(coordinator.isLocked ? "Locked" : "Unlocked")
            .help(coordinator.isLocked ? "Unlock desktop interaction" : "Lock desktop interaction")
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.caption.weight(.semibold))
                    .frame(width: 22, height: 22)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Close panel")
            .help("Close panel")
        }
    }

    private var snowfall: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("Snowfall").fontWeight(.medium)
                Spacer()
                Text(preferences.settings.snowfall, format: .percent.precision(.fractionLength(0)))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            .accessibilityHidden(true)
            Slider(value: $preferences.settings.snowfall, in: 0...1) { Text("Snowfall") }
                .labelsHidden()
        }
    }

    private var driftDepth: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Snowdrift depth")
                .fontWeight(.medium)
                .accessibilityHidden(true)
            Slider(value: $preferences.settings.depth, in: 0...80) { Text("Snowdrift depth") }
                .labelsHidden()
        }
    }

    private var gameplay: some View {
        HStack {
            Button {
                coordinator.startPlow()
            } label: {
                Label("Call snowplow", systemImage: "truck.box")
            }
            .help("Send the plow across the snow.")
            Button {
                coordinator.setTool(.shovel)
            } label: {
                Label("Scatter snow", systemImage: coordinator.tool == .shovel ? "wind.circle.fill" : "wind")
            }
            .help("Click or drag on settled snow to scatter it. Turn off to roll snowballs.")
            .accessibilityAddTraits(coordinator.tool == .shovel ? .isSelected : [])
        }
        .disabled(coordinator.isLocked || !coordinator.isDesktopActive)
    }

    private var sceneControls: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                scenePreview(for: preferences.settings.scene)
                Menu {
                    ForEach(SnowScene.allCases) { scene in
                        Button {
                            preferences.settings.scene = scene
                        } label: {
                            if scene == preferences.settings.scene {
                                Label(scene.title, systemImage: "checkmark")
                            } else {
                                Text(scene.title)
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text(preferences.settings.scene.title).lineLimit(1)
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
                .menuStyle(.borderlessButton)
                .accessibilityLabel("Desktop scene")
                .accessibilityValue(preferences.settings.scene.title)
                Spacer(minLength: 0)
            }

            if preferences.settings.scene != .current {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Lighting")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Picker("Lighting", selection: $preferences.settings.lighting) {
                        ForEach(SceneLighting.allCases) { option in
                            Text(option.title).tag(option)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                }
                .padding(8)
                .background(Color(nsColor: .controlBackgroundColor), in: .rect(cornerRadius: 8))
            }
        }
    }

    @ViewBuilder
    private func scenePreview(for scene: SnowScene) -> some View {
        Group {
            if let url = scene.previewURL(), let image = NSImage(contentsOf: url) {
                Image(nsImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } else {
                Image(systemName: "photo")
                    .resizable()
                    .scaledToFit()
                    .padding(10)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: 64, height: 40)
        .clipShape(.rect(cornerRadius: 5))
        .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(.quaternary))
        .accessibilityHidden(true)
    }

    private var footer: some View {
        HStack {
            Button {
                showsSettings.toggle()
            } label: {
                Label("Settings", systemImage: "gearshape")
            }
            Spacer()
            Button("Quit SnowMac") {
                NSApplication.shared.terminate(nil)
            }
            .keyboardShortcut("q")
        }
    }

    private var settings: some View {
        VStack(alignment: .leading, spacing: 8) {
            Slider(value: $preferences.settings.wind, in: -1...1) {
                Text("Wind")
            }
            Toggle("Snow on windows and Dock", isOn: $preferences.settings.snowOnSupports)
            Toggle("Run plow automatically", isOn: $preferences.settings.autoPlow)
            Toggle("Plow all enabled displays", isOn: Binding(
                get: { preferences.settings.plowAcrossDisplays ?? false },
                set: { preferences.settings.plowAcrossDisplays = $0 }
            ))
            Picker("Displays", selection: $preferences.settings.displays) {
                Text("All displays").tag(DisplaySelection.all.rawValue)
                Text("Main display").tag(DisplaySelection.primary.rawValue)
            }
            Button("Show quick guide") {
                guideStep = 0
                preferences.settings.hasSeenGuide = false
                showsSettings = false
            }
        }
    }

    private var guide: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(guideStep == 0 ? "Snow in the menu bar" : "Play on the desktop")
                .font(.subheadline.weight(.semibold))
            Text(guideStep == 0
                 ? "Try the snowfall slider. Open SnowMac anytime from the snowflake icon."
                 : "Unlock, then drag across settled snow to roll a snowball. Stack three to make a snowman.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            HStack {
                Button("Skip") { finishGuide() }
                Spacer()
                if guideStep == 0 {
                    Button("Next") { guideStep = 1 }
                } else {
                    Button("Done") { finishGuide() }
                }
            }
        }
        .padding(9)
        .background(.quaternary, in: .rect(cornerRadius: 8))
    }

    private func finishGuide() {
        preferences.settings.hasSeenGuide = true
        guideStep = 0
    }
}

struct PanelSnow: View {
    let intensity: Double

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            Canvas { context, size in
                let value = min(1, max(0, intensity))
                let count = Int(10 + 34 * value)
                let width = Double(size.width)
                let height = Double(size.height)
                let travel = height + 16
                let time = timeline.date.timeIntervalSinceReferenceDate
                for index in 0..<count {
                    let seed = Double(index)
                    let x = (seed * 0.618_033_988_75).truncatingRemainder(dividingBy: 1) * width
                    let phase = (seed * 0.734).truncatingRemainder(dividingBy: 1)
                    let speed = 14 + 18 * ((seed * 0.37).truncatingRemainder(dividingBy: 1))
                    let y = (time * speed + phase * travel * 2).truncatingRemainder(dividingBy: travel) - 8
                    let radius = 0.7 + 1.5 * ((seed * 0.29).truncatingRemainder(dividingBy: 1))
                    let rect = CGRect(x: CGFloat(x - radius), y: CGFloat(y - radius),
                                      width: CGFloat(radius * 2), height: CGFloat(radius * 2))
                    context.fill(Path(ellipseIn: rect), with: .color(.white.opacity(0.18 + 0.22 * value)))
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
