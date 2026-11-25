# Mutation report

Base: `206107a` · tests: `xcodebuild test -project SnowMac.xcodeproj -scheme SnowMac -destination 'platform=macOS' -derivedDataPath .build/xcode` · mutants: 12 of 163 candidates
Score: **8/12 = 67%** (min 60%)

## Survived — tests stay green with this bug

- `Sources/SnowMac/Simulation/SnowGame.swift:154` / → *: `< (support.size.width + body.size.width) / 2` → `< (support.size.width + body.size.width) * 2`
- `Sources/SnowMac/Simulation/SnowWorld.swift:152` - → +: `let samples = [point.x - radius + 3, point.x, point.x + radius - 3]` → `let samples = [point.x + radius + 3, point.x, point.x + radius - 3]`
- `Sources/SnowMac/Simulation/SnowWorld.swift:152` - → +: `let samples = [point.x - radius + 3, point.x, point.x + radius - 3]` → `let samples = [point.x - radius + 3, point.x, point.x + radius + 3]`
- `Sources/SnowMac/Simulation/SnowWorld.swift:361` + → -: `let top = supports[index].support.y + supports[index].heights[column]` → `let top = supports[index].support.y - supports[index].heights[column]`

## Killed

- `Sources/SnowMac/Desktop/SnowGameWindows.swift:118` + → -
- `Sources/SnowMac/Simulation/SnowGame.swift:155` / → *
- `Sources/SnowMac/Simulation/SnowGame.swift:155` <= → <
- `Sources/SnowMac/Simulation/SnowGame.swift:139` - → +
- `Sources/SnowMac/Simulation/SnowGame.swift:98` + → -
- `Sources/SnowMac/Simulation/SnowSurface.swift:61` + → -
- `Sources/SnowMac/Simulation/SnowGame.swift:139` != → ==
- `Sources/SnowMac/Simulation/SnowGame.swift:139` != → ==
