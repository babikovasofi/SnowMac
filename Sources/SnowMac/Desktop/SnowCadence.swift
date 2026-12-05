import Foundation

struct SnowCadence: Equatable {
    let framesPerSecond: Double
    let geometrySamplesPerSecond: Double
    let simulationStepsPerSecond: Double
    let snowfallScale: Double

    static func select(locked: Bool, visible: Bool, economy: Bool,
                       thermal: ProcessInfo.ThermalState) -> Self {
        if !visible {
            return Self(framesPerSecond: 2, geometrySamplesPerSecond: 2,
                        simulationStepsPerSecond: 30, snowfallScale: 0)
        }
        if thermal == .critical || thermal == .serious {
            return Self(framesPerSecond: locked ? 15 : 30, geometrySamplesPerSecond: locked ? 5 : 15,
                        simulationStepsPerSecond: locked ? 20 : 60, snowfallScale: 0.35)
        }
        if economy {
            return Self(framesPerSecond: locked ? 18 : 45, geometrySamplesPerSecond: locked ? 6 : 22,
                        simulationStepsPerSecond: locked ? 24 : 60, snowfallScale: 0.6)
        }
        return Self(framesPerSecond: locked ? 24 : 60, geometrySamplesPerSecond: locked ? 10 : 30,
                    simulationStepsPerSecond: locked ? 30 : 60, snowfallScale: 1)
    }
}

struct SnowSleepState {
    var systemSleeping = false
    var screensSleeping = false

    var isSuspended: Bool { systemSleeping || screensSleeping }
}
