import UIKit

public enum ZWBVapReplacement {
    case text(String)
    case image(UIImage)
    case imageURL(URL)
}

public struct ZWBVapReplacementContext {
    public let tag: String
    public let contentTag: String
    public let type: ZWBVapResourceType
}

public enum ZWBVapResourceType: Equatable {
    case text
    case image
    case other(String)
}
