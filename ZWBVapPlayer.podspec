Pod::Spec.new do |spec|
  spec.name         = "ZWBVapPlayer"
  spec.version      = "0.1.1"
  spec.summary      = "Swift wrapper for Tencent VAP with cache, replacement, and lifecycle recovery."
  spec.description  = "ZWBVapPlayer wraps Tencent VAP for Swift projects, normalizes delegate usage, downloads remote assets to short local cache paths, supports text replacement with optional color and local/remote image replacement, and restarts infinite-loop animations when views become visible again."
  spec.homepage     = "https://github.com/muskspace0806-prog/ZWB_VapPlayer"
  spec.license      = { :type => "MIT" }
  spec.author       = { "hule" => "hule" }
  spec.source       = { :git => "https://github.com/muskspace0806-prog/ZWB_VapPlayer.git", :tag => spec.version.to_s }
  spec.platform     = :ios, "13.0"
  spec.swift_version = "5.0"

  spec.source_files = "Sources/ZWBVapPlayer/**/*.swift"

  spec.frameworks = [
    "AVFoundation",
    "UIKit"
  ]

  spec.dependency "QGVAPlayer", "1.0.19"

  spec.requires_arc = true
end
