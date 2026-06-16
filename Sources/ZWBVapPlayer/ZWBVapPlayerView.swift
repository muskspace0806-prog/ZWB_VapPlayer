import AVFoundation
import UIKit

#if canImport(QGVAPlayer)
import QGVAPlayer
#elseif canImport(TencentVAPCore)
import TencentVAPCore
#endif

public final class ZWBVapPlayerView: UIView {
    public var onEvent: ((ZWBVapEvent) -> Void)? {
        didSet {
            delegateAdapter.onEvent = onEvent
        }
    }

    public var cacheManager: ZWBVapCacheManager = .shared {
        didSet {
            delegateAdapter.cacheManager = cacheManager
        }
    }

    private let viewportView = UIView()
    private let playerView: QGVAPWrapView = {
        let view = QGVAPWrapView(frame: .zero)
        view.autoDestoryAfterFinish = false
        return view
    }()
    private let delegateAdapter = ZWBVapDelegateAdapter()
    private var currentTask: PlaybackTask?
    private var requestID = UUID()
    private var userStopped = false
    private var suspendedBecauseInvisible = false
    private var activeContentMode: ZWBVapContentMode = .aspectFit
    private var activeVideoSize: CGSize = .zero

    public override init(frame: CGRect) {
        super.init(frame: frame)
        setup()
    }

    public required init?(coder: NSCoder) {
        super.init(coder: coder)
        setup()
    }

    public override func didMoveToWindow() {
        super.didMoveToWindow()
        if window == nil {
            suspendForInvisibleViewIfNeeded()
        } else {
            restartAfterVisibleIfNeeded()
        }
    }

    public override func layoutSubviews() {
        super.layoutSubviews()
        updatePlayerFrame()
    }

    public func play(
        _ source: ZWBVapSource,
        options: ZWBVapOptions = .default,
        replacements: [String: ZWBVapReplacement] = [:]
    ) {
        userStopped = false
        suspendedBecauseInvisible = false
        let task = PlaybackTask(source: source, options: options, replacements: replacements)
        guard !shouldSkipPlaybackOnSimulator(options: options) else {
            currentTask = nil
            requestID = UUID()
            playerView.stopHWDMP4()
            onEvent?(.failed(ZWBVapError.simulatorPlaybackUnsupported))
            return
        }
        currentTask = task
        start(task, emitsRestartEvent: false)
    }

    public func stop() {
        userStopped = true
        suspendedBecauseInvisible = false
        currentTask = nil
        requestID = UUID()
        playerView.stopHWDMP4()
    }

    public func pause() {
        playerView.pauseHWDMP4()
    }

    public func resume() {
        playerView.resumeHWDMP4()
    }

    private func setup() {
        delegateAdapter.onEvent = onEvent
        delegateAdapter.cacheManager = cacheManager
        clipsToBounds = true
        viewportView.clipsToBounds = true
        addSubview(viewportView)
        viewportView.addSubview(playerView)
    }

    private func shouldSkipPlaybackOnSimulator(options: ZWBVapOptions) -> Bool {
        ZWBVapEnvironment.isSimulator && options.simulatorPolicy == .skipPlayback
    }

    private func start(_ task: PlaybackTask, emitsRestartEvent: Bool) {
        requestID = UUID()
        let activeRequestID = requestID
        cacheManager.resolve(task.source) { [weak self] result in
            DispatchQueue.main.async {
                guard let self, self.requestID == activeRequestID, !self.userStopped else { return }
                switch result {
                case .success(let fileURL):
                    self.playResolvedFile(fileURL, task: task, emitsRestartEvent: emitsRestartEvent)
                case .failure(let error):
                    self.onEvent?(.failed(error))
                }
            }
        }
    }

    private func playResolvedFile(_ fileURL: URL, task: PlaybackTask, emitsRestartEvent: Bool) {
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            onEvent?(.failed(ZWBVapError.invalidCachedFile(fileURL)))
            return
        }
        guard task.options.enableOldVersion || containsVapMetadata(fileURL) else {
            onEvent?(.failed(ZWBVapError.invalidVapResource(fileURL)))
            return
        }

        delegateAdapter.replacements = task.replacements
        activeContentMode = task.options.contentMode
        activeVideoSize = vapPresentationSize(for: fileURL) ?? videoPresentationSize(for: fileURL) ?? .zero
        setNeedsLayout()
        layoutIfNeeded()
        playerView.setMute(task.options.isMuted)
        playerView.contentMode = qgvapContentMode(for: task.options.contentMode)
        playerView.hwd_enterBackgroundOP = .stop
        playerView.playHWDMP4(fileURL.path, repeatCount: task.options.loopMode.repeatCount, delegate: delegateAdapter)

        if emitsRestartEvent {
            onEvent?(.restartedAfterVisible)
        }
    }

    private func containsVapMetadata(_ fileURL: URL) -> Bool {
        guard let data = try? Data(contentsOf: fileURL, options: .mappedIfSafe) else {
            return false
        }
        return data.range(of: Data("vapc".utf8)) != nil
    }

    private func vapPresentationSize(for fileURL: URL) -> CGSize? {
        guard let data = try? Data(contentsOf: fileURL, options: .mappedIfSafe),
              let configData = vapConfigData(in: data),
              let json = try? JSONSerialization.jsonObject(with: configData) as? [String: Any],
              let info = json["info"] as? [String: Any],
              let width = numberValue(info["w"]),
              let height = numberValue(info["h"]),
              width > 0,
              height > 0 else {
            return nil
        }
        return CGSize(width: width, height: height)
    }

    private func vapConfigData(in data: Data) -> Data? {
        let marker = Data("vapc".utf8)
        guard let markerRange = data.range(of: marker),
              markerRange.lowerBound >= 4 else {
            return nil
        }

        let sizeOffset = markerRange.lowerBound - 4
        let atomSize = data[sizeOffset..<markerRange.lowerBound].reduce(UInt32(0)) { value, byte in
            (value << 8) | UInt32(byte)
        }
        let contentStart = markerRange.upperBound
        let contentLength = Int(atomSize) - 8
        guard contentLength > 0,
              contentStart + contentLength <= data.count else {
            return nil
        }
        return data.subdata(in: contentStart..<(contentStart + contentLength))
    }

    private func numberValue(_ value: Any?) -> CGFloat? {
        switch value {
        case let number as NSNumber:
            return CGFloat(truncating: number)
        case let string as String:
            guard let double = Double(string) else {
                return nil
            }
            return CGFloat(double)
        default:
            return nil
        }
    }

    private func videoPresentationSize(for fileURL: URL) -> CGSize? {
        let asset = AVAsset(url: fileURL)
        guard let track = asset.tracks(withMediaType: .video).first else {
            return nil
        }
        let transformedSize = track.naturalSize.applying(track.preferredTransform)
        let size = CGSize(width: abs(transformedSize.width), height: abs(transformedSize.height))
        guard size.width > 0, size.height > 0 else {
            return nil
        }
        return size
    }

    private func qgvapContentMode(for mode: ZWBVapContentMode) -> QGVAPWrapViewContentMode {
        switch mode {
        case .scaleToFill:
            return .scaleToFill
        case .aspectFit:
            return .aspectFit
        case .aspectFill:
            return .aspectFill
        }
    }

    private func updatePlayerFrame() {
        guard bounds.width > 0, bounds.height > 0 else {
            viewportView.frame = bounds
            playerView.frame = viewportView.bounds
            return
        }

        let videoSize = activeVideoSize.width > 0 && activeVideoSize.height > 0 ? activeVideoSize : bounds.size
        switch activeContentMode {
        case .scaleToFill:
            viewportView.frame = bounds
        case .aspectFit:
            viewportView.frame = rect(for: videoSize, inside: bounds, fill: false)
        case .aspectFill:
            viewportView.frame = rect(for: videoSize, inside: bounds, fill: true)
        }
        playerView.frame = viewportView.bounds
    }

    private func rect(for size: CGSize, inside bounds: CGRect, fill: Bool) -> CGRect {
        let widthRatio = bounds.width / size.width
        let heightRatio = bounds.height / size.height
        let ratio = fill ? max(widthRatio, heightRatio) : min(widthRatio, heightRatio)
        let width = size.width * ratio
        let height = size.height * ratio
        return CGRect(
            x: bounds.midX - width / 2,
            y: bounds.midY - height / 2,
            width: width,
            height: height
        )
    }

    private func suspendForInvisibleViewIfNeeded() {
        guard let task = currentTask,
              !userStopped,
              task.options.lifecyclePolicy.shouldRestart(loopMode: task.options.loopMode) else {
            return
        }
        suspendedBecauseInvisible = true
        playerView.stopHWDMP4()
        onEvent?(.suspended)
    }

    private func restartAfterVisibleIfNeeded() {
        guard suspendedBecauseInvisible,
              let task = currentTask,
              !userStopped,
              task.options.lifecyclePolicy.shouldRestart(loopMode: task.options.loopMode) else {
            return
        }
        suspendedBecauseInvisible = false
        start(task, emitsRestartEvent: true)
    }
}

private struct PlaybackTask {
    let source: ZWBVapSource
    let options: ZWBVapOptions
    let replacements: [String: ZWBVapReplacement]
}
