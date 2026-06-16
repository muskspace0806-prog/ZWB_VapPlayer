import Foundation

public struct ZWBVapOptions: Equatable {
    public var loopMode: ZWBVapLoopMode
    public var lifecyclePolicy: ZWBVapLifecyclePolicy
    public var isMuted: Bool
    public var enableOldVersion: Bool
    public var contentMode: ZWBVapContentMode
    public var simulatorPolicy: ZWBVapSimulatorPolicy

    public init(
        loopMode: ZWBVapLoopMode = .once,
        lifecyclePolicy: ZWBVapLifecyclePolicy = .automatic,
        isMuted: Bool = false,
        enableOldVersion: Bool = false,
        contentMode: ZWBVapContentMode = .aspectFit,
        simulatorPolicy: ZWBVapSimulatorPolicy = .skipPlayback
    ) {
        self.loopMode = loopMode
        self.lifecyclePolicy = lifecyclePolicy
        self.isMuted = isMuted
        self.enableOldVersion = enableOldVersion
        self.contentMode = contentMode
        self.simulatorPolicy = simulatorPolicy
    }

    public static let `default` = ZWBVapOptions()
}

public enum ZWBVapContentMode: Equatable {
    case scaleToFill
    case aspectFit
    case aspectFill
}

public enum ZWBVapLoopMode: Equatable {
    case once
    case count(Int)
    case forever

    var repeatCount: Int {
        switch self {
        case .once:
            return 0
        case .count(let count):
            return max(0, count - 1)
        case .forever:
            return -1
        }
    }

    var shouldAutoRestartWhenVisible: Bool {
        self == .forever
    }
}

public enum ZWBVapLifecyclePolicy: Equatable {
    case none
    case automatic
    case restartLoopWhenVisible

    func shouldRestart(loopMode: ZWBVapLoopMode) -> Bool {
        switch self {
        case .none:
            return false
        case .automatic:
            return loopMode.shouldAutoRestartWhenVisible
        case .restartLoopWhenVisible:
            return true
        }
    }
}

public enum ZWBVapSimulatorPolicy: Equatable {
    case skipPlayback
    case allowPlayback
}

public enum ZWBVapEnvironment {
    public static var isSimulator: Bool {
        #if targetEnvironment(simulator)
        return true
        #else
        return false
        #endif
    }
}
