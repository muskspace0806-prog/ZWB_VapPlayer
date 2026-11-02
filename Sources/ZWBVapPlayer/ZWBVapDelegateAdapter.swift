import Foundation
import UIKit

#if canImport(QGVAPlayer)
import QGVAPlayer
#elseif canImport(TencentVAPCore)
import TencentVAPCore
#endif

final class ZWBVapDelegateAdapter: NSObject, VAPWrapViewDelegate, HWDMP4PlayDelegate {
    var replacements: [String: ZWBVapReplacement] = [:]
    var cacheManager: ZWBVapCacheManager = .shared
    var onEvent: ((ZWBVapEvent) -> Void)?

    func vapWrap_viewshouldStartPlayMP4(_ container: UIView, config: QGVAPConfigModel) -> Bool {
        emit(.willStart)
        return true
    }

    func shouldStartPlayMP4(_ container: UIView!, config: QGVAPConfigModel!) -> Bool {
        emit(.willStart)
        return true
    }

    func vapWrap_viewDidStartPlayMP4(_ container: UIView) {
        emit(.started)
    }

    func viewDidStartPlayMP4(_ container: UIView!) {
        emit(.started)
    }

    func vapWrap_viewDidPlayMP4(at frame: QGMP4AnimatedImageFrame, view container: UIView) {
        emit(.frame(frame.frameIndex))
    }

    func viewDidPlayMP4(at frame: QGMP4AnimatedImageFrame!, view container: UIView!) {
        emit(.frame(frame?.frameIndex ?? 0))
    }

    func vapWrap_viewDidStopPlayMP4(_ lastFrameIndex: Int, view container: UIView) {
        emit(.stopped(lastFrame: lastFrameIndex))
    }

    func viewDidStopPlayMP4(_ lastFrameIndex: Int, view container: UIView!) {
        emit(.stopped(lastFrame: lastFrameIndex))
    }

    func vapWrap_viewDidFinishPlayMP4(_ totalFrameCount: Int, view container: UIView) {
        emit(.finished(totalFrame: totalFrameCount))
    }

    func viewDidFinishPlayMP4(_ totalFrameCount: Int, view container: UIView!) {
        emit(.finished(totalFrame: totalFrameCount))
    }

    func vapWrap_viewDidFailPlayMP4(_ error: Error) {
        emit(.failed(error))
    }

    func viewDidFailPlayMP4(_ error: Error!) {
        emit(.failed(error))
    }

    func vapWrapview_content(forVapTag tag: String, resource info: QGVAPSourceInfo) -> String {
        content(for: tag, info: info)
    }

    func content(forVapTag tag: String!, resource info: QGVAPSourceInfo!) -> String! {
        content(for: tag, info: info)
    }

    func vapWrapView_loadVapImage(withURL urlStr: String, context: [AnyHashable: Any], completion completionBlock: @escaping VAPImageCompletionBlock) {
        loadImage(with: urlStr, context: context, completion: completionBlock)
    }

    func loadVapImage(withURL urlStr: String!, context: [AnyHashable: Any]!, completion completionBlock: @escaping VAPImageCompletionBlock) {
        loadImage(with: urlStr, context: context, completion: completionBlock)
    }

    private func content(for tag: String?, info: QGVAPSourceInfo?) -> String {
        let tag = tag ?? ""
        guard let info else { return tag }
        let type = resourceType(info)
        let key = matchedReplacementKey(tag: tag, info: info)

        // The replacement value itself is authoritative. Some QGVAPlayer builds
        // bridge the Objective-C string enum differently, so an unfamiliar type
        // description must not discard a valid text replacement.
        if let key, let replacement = replacements[key] {
            switch replacement {
            case .text(let value):
                return type == .image ? tag : value
            case .styledText(let value, color: let color):
                guard type != .image else { return tag }
                info.color = color
                return value
            case .image:
                return type == .text ? "" : key
            case .imageURL(let url):
                return type == .text ? "" : url.absoluteString
            }
        }

        switch type {
        case .text:
            return ""
        case .image:
            return tag
        case .other:
            return ""
        }
    }

    private func loadImage(
        with urlString: String?,
        context: [AnyHashable: Any]?,
        completion completionBlock: @escaping VAPImageCompletionBlock
    ) {
        let resource = context?["resource"] as? QGVAPSourceInfo
        let key = matchedReplacementKey(tag: urlString ?? "", info: resource)
        guard let key, let replacement = replacements[key] else {
            completionBlock(nil, nil, nil)
            return
        }

        switch replacement {
        case .text(_), .styledText(_, color: _):
            completionBlock(nil, nil, nil)
        case .image(let image):
            completionBlock(image, nil, urlString)
        case .imageURL(let url):
            cacheManager.image(for: url) { image in
                completionBlock(image, nil, url.absoluteString)
            }
        }
    }

    private func matchedReplacementKey(tag: String, info: QGVAPSourceInfo?) -> String? {
        let contentTag = info?.contentTag ?? ""
        return replacements.keys.first { key in
            key == tag ||
            key == contentTag ||
            tag.contains(key) ||
            contentTag.contains(key)
        }
    }

    private func resourceType(_ info: QGVAPSourceInfo) -> ZWBVapResourceType {
        let raw = info.type.map { String(describing: $0) } ?? ""
        switch raw {
        case "txt", "textStr":
            return .text
        case "img", "imgUrl":
            return .image
        default:
            return .other(raw)
        }
    }

    private func emit(_ event: ZWBVapEvent) {
        DispatchQueue.main.async { [onEvent] in
            onEvent?(event)
        }
    }
}
