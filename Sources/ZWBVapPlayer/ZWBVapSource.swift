import Foundation

public enum ZWBVapSource {
    case local(URL)
    case remote(URL, cacheKey: String? = nil)
    case bundle(name: String, ext: String = "mp4", bundle: Bundle = .main, subdirectory: String? = nil)
}
