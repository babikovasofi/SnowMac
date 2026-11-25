# Mutation report

Base: `206107a` · tests: `xcodebuild test -project SnowMac.xcodeproj -scheme SnowMac -destination 'platform=macOS' -derivedDataPath .build/xcode` · mutants: 12 of 116 candidates
Score: **8/12 = 67%** (min 60%)

## Survived — tests stay green with this bug

- `Sources/SnowMac/Simulation/SnowGame.swift:146` <= → <: `let directlyOnDock = body.center.x >= old.minX && body.center.x <= old.maxX` → `let directlyOnDock = body.center.x >= old.minX && body.center.x < old.maxX`
- `Sources/SnowMac/App/SnowMacApp.swift:235` false → true: `isMovable = false` → `isMovable = true`
- `Sources/SnowMac/App/SnowMacApp.swift:227` false → true: `backing: .buffered, defer: false)` → `backing: .buffered, defer: true)`
- `Sources/SnowMac/Desktop/DockGeometry.swift:27` >= → >: `if now - lastRead >= 0.35 {` → `if now - lastRead > 0.35 {`

## Killed

- `Sources/SnowMac/Simulation/SnowGame.swift:117` == → !=
- `Sources/SnowMac/Desktop/SnowGameWindows.swift:118` + → -
- `Sources/SnowMac/Simulation/SnowGame.swift:145` - → +
- `Sources/SnowMac/Simulation/SnowGame.swift:152` + → -
- `Sources/SnowMac/Simulation/SnowSurface.swift:61` + → -
- `Sources/SnowMac/Simulation/SnowSurface.swift:59` * → /
- `Sources/SnowMac/Simulation/SnowSurface.swift:63` + → -
- `Sources/SnowMac/Simulation/SnowGame.swift:147` - → +
