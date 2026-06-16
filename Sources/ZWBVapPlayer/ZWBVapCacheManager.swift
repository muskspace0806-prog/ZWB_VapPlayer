import UIKit

public final class ZWBVapCacheManager {
    public static let shared = ZWBVapCacheManager()

    public let videoDirectory: URL
    public let imageDirectory: URL

    public init(fileManager: FileManager = .default) {
        let root = fileManager.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("ZWBVapPlayer", isDirectory: true)
        self.videoDirectory = root.appendingPathComponent("video", isDirectory: true)
        self.imageDirectory = root.appendingPathComponent("image", isDirectory: true)
        try? fileManager.createDirectory(at: videoDirectory, withIntermediateDirectories: true)
        try? fileManager.createDirectory(at: imageDirectory, withIntermediateDirectories: true)
    }

    public func resolve(_ source: ZWBVapSource, completion: @escaping (Result<URL, Error>) -> Void) {
        switch source {
        case .local(let url):
            completion(.success(url))
        case .bundle(let name, let ext, let bundle, let subdirectory):
            let bundledURL = bundle.url(forResource: name, withExtension: ext, subdirectory: subdirectory)
                ?? bundle.url(forResource: name, withExtension: ext)
            guard let url = bundledURL else {
                completion(.failure(ZWBVapError.bundleResourceNotFound("\(name).\(ext)")))
                return
            }
            completion(.success(url))
        case .remote(let url, let cacheKey):
            cachedRemoteFile(url: url, cacheKey: cacheKey, directory: videoDirectory, ext: "mp4", completion: completion)
        }
    }

    public func image(for url: URL, completion: @escaping (UIImage?) -> Void) {
        cachedRemoteFile(url: url, cacheKey: nil, directory: imageDirectory, ext: url.pathExtension.isEmpty ? "png" : url.pathExtension) { result in
            switch result {
            case .success(let fileURL):
                completion(UIImage(contentsOfFile: fileURL.path))
            case .failure:
                completion(nil)
            }
        }
    }

    public func removeAll() {
        let fileManager = FileManager.default
        try? fileManager.removeItem(at: videoDirectory)
        try? fileManager.removeItem(at: imageDirectory)
        try? fileManager.createDirectory(at: videoDirectory, withIntermediateDirectories: true)
        try? fileManager.createDirectory(at: imageDirectory, withIntermediateDirectories: true)
    }

    private func cachedRemoteFile(
        url: URL,
        cacheKey: String?,
        directory: URL,
        ext: String,
        completion: @escaping (Result<URL, Error>) -> Void
    ) {
        let fileURL = directory.appendingPathComponent(shortFileName(for: cacheKey ?? url.absoluteString, ext: ext))
        if FileManager.default.fileExists(atPath: fileURL.path) {
            completion(.success(fileURL))
            return
        }

        let requestURL = encodedURL(url)
        URLSession.shared.downloadTask(with: requestURL) { temporaryURL, _, error in
            if let error {
                completion(.failure(error))
                return
            }
            guard let temporaryURL else {
                completion(.failure(ZWBVapError.downloadFailed(url)))
                return
            }
            do {
                if FileManager.default.fileExists(atPath: fileURL.path) {
                    try FileManager.default.removeItem(at: fileURL)
                }
                try FileManager.default.moveItem(at: temporaryURL, to: fileURL)
                completion(.success(fileURL))
            } catch {
                completion(.failure(error))
            }
        }.resume()
    }

    private func encodedURL(_ url: URL) -> URL {
        guard let encoded = url.absoluteString.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let encodedURL = URL(string: encoded) else {
            return url
        }
        return encodedURL
    }

    private func shortFileName(for key: String, ext: String) -> String {
        "\(fnv1a64(key)).\(ext)"
    }

    private func fnv1a64(_ string: String) -> String {
        var hash: UInt64 = 0xcbf29ce484222325
        for byte in string.utf8 {
            hash ^= UInt64(byte)
            hash &*= 0x100000001b3
        }
        return String(format: "%016llx", hash)
    }
}
