# Mutation report

Base: `HEAD` · tests: `xcodebuild test -project SnowMac.xcodeproj -scheme SnowMac -destination 'platform=macOS' -derivedDataPath .build/xcode -only-testing:SnowMacTests/DockGeometryTests` · mutants: 4 of 4 candidates
Score: **2/4 = 50%** (min 60%)

## Survived — tests stay green with this bug

- `Sources/SnowMac/Desktop/DockGeometry.swift:88` + → -: `+ unpinnedApps + minimized)` → `- unpinnedApps + minimized)`
- `Sources/SnowMac/Desktop/DockGeometry.swift:88` + → -: `+ unpinnedApps + minimized)` → `+ unpinnedApps - minimized)`

## Killed

- `Sources/SnowMac/Desktop/DisplayGeometry.swift:17` * → /
- `Sources/SnowMac/Desktop/DisplayGeometry.swift:17` - → +
