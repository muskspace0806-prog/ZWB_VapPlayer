import Foundation

public enum ZWBVapEvent {
    case willStart
    case started
    case frame(Int)
    case stopped(lastFrame: Int)
    case finished(totalFrame: Int)
    case failed(Error)
    case suspended
    case restartedAfterVisible
}

public enum ZWBVapError: LocalizedError {
    case bundleResourceNotFound(String)
    case invalidCachedFile(URL)
    case invalidVapResource(URL)
    case downloadFailed(URL)
    case simulatorPlaybackUnsupported

    public var errorDescription: String? {
        switch self {
        case .bundleResourceNotFound(let name):
            return "VAP bundle resource not found: \(name)"
        case .invalidCachedFile(let url):
            return "VAP cache file is invalid: \(url.path)"
        case .invalidVapResource(let url):
            return "VAP resource does not contain vapc metadata: \(url.path)"
        case .downloadFailed(let url):
            return "VAP download failed: \(url.absoluteString)"
        case .simulatorPlaybackUnsupported:
            return "VAP playback is skipped on iOS Simulator to avoid a known official QGVAPlayer decoder crash. Run on a real device or set simulatorPolicy to allowPlayback for debugging."
        }
    }
}
