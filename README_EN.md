# ZWBVapPlayer

[中文](README.md) | English

`ZWBVapPlayer` is a Swift wrapper around Tencent VAP for iOS. It exposes one Swift-first API so app code does not need to deal with both official delegates, `HWDMP4PlayDelegate` and `VAPWrapViewDelegate`.

## Important: Simulator Playback Limitation

Tencent's official `QGVAPlayer` can crash in the official VideoToolbox decoder path on some iOS Simulator environments, especially Apple Silicon arm64 Simulator runtimes, when playing certain VAP assets.

To keep host apps stable in Simulator, this wrapper skips VAP playback on iOS Simulator by default:

- The app and page still run normally.
- The component does not enter the official decoder crash path.
- VAP animation is not rendered in Simulator.
- Real-device playback is unaffected.
- App code receives `.failed(ZWBVapError.simulatorPlaybackUnsupported)`.

You can explicitly opt into the official Simulator behavior for debugging:

```swift
vapView.play(
    .bundle(name: "video", subdirectory: "VAPLocalDemo"),
    options: .init(loopMode: .forever, simulatorPolicy: .allowPlayback)
)
```

## Features

- Swift-first API for local files, bundle files, and remote URLs.
- Automatic remote video and image caching.
- Short hash cache file names to avoid VAP audio and special-path issues.
- One replacement model for text with either the material's default color or an explicit color, local images, and remote images.
- Infinite-loop lifecycle recovery: when the view leaves and returns to a window, the wrapper restarts the current loop.
- Default `aspectFit` rendering based on VAP `vapc.info.w/h` to avoid stretching.
- CocoaPods integration with Tencent's official `QGVAPlayer 1.0.19`.
- SPM support through a bundled upstream source snapshot.
- Upstream version tracking for future official updates.

## Installation

### CocoaPods

```ruby
platform :ios, '13.0'
use_frameworks!

target 'YourApp' do
  pod 'ZWBVapPlayer', :git => 'https://github.com/muskspace0806-prog/ZWB_VapPlayer.git', :tag => '0.1.1'
end
```

The CocoaPods package depends on Tencent's official `QGVAPlayer 1.0.19`:

```ruby
spec.dependency "QGVAPlayer", "1.0.19"
```

Then run:

```sh
pod install
```

Open the generated `.xcworkspace`.

### Swift Package Manager

Add this package in Xcode:

```text
https://github.com/muskspace0806-prog/ZWB_VapPlayer.git
```

Or add it in `Package.swift`:

```swift
.package(
    url: "https://github.com/muskspace0806-prog/ZWB_VapPlayer.git",
    from: "0.1.1"
)
```

SPM cannot directly depend on the CocoaPods `QGVAPlayer`, so the SPM target uses the bundled official source snapshot under `Sources/TencentVAPCore`. The upstream version is tracked in [UPSTREAM_VERSION.md](UPSTREAM_VERSION.md).

## Quick Start

```swift
import UIKit
import ZWBVapPlayer

let vapView = ZWBVapPlayerView()

vapView.onEvent = { event in
    switch event {
    case .started:
        print("started")
    case .finished(let totalFrame):
        print("finished: \(totalFrame)")
    case .failed(let error):
        print(error.localizedDescription)
    default:
        break
    }
}

vapView.play(
    .remote(URL(string: "https://res.gimmelive.net/def/pic/1780563698921?imageslim")!),
    options: .init(loopMode: .forever, contentMode: .aspectFit),
    replacements: [
        "sTxt1": .styledText("Swift user", color: .systemRed),
        "savatar1": .imageURL(URL(string: "https://example.com/avatar.png")!)
    ]
)
```

Play a bundled asset:

```swift
vapView.play(
    .bundle(name: "video", subdirectory: "VAPLocalDemo"),
    options: .init(loopMode: .forever, contentMode: .aspectFit)
)
```

Play a local file:

```swift
vapView.play(
    .local(fileURL),
    options: .init(loopMode: .once)
)
```

## Infinite Loop Recovery

The official VAP player may stop and fail to continue when an infinitely looping animation leaves a controller and then returns.

The wrapper's default strategy is:

1. Stop the official player when the view leaves the window.
2. Restart the current task when the view returns to the window.
3. Do not try to resume the exact frame, which is less stable for loop playback.

This applies to `.forever` loops by default. Single-play animations are not replayed automatically.

## Replacements

```swift
vapView.play(
    .remote(videoURL),
    options: .init(loopMode: .forever),
    replacements: [
        // Uses the supplied color for this text resource.
        "sTxt1": .styledText("User name", color: .systemPink),
        // Image resources accept UIImage or a remote URL.
        "savatar1": .imageURL(avatarURL)
    ]
)
```

To keep the color configured in the material, replace `.styledText("User name", color: .systemPink)` with `.text("User name")`.

Replacement rules:

- Text resources are replaced only with text values.
- `.text(String)` keeps the color configured in the material; `.styledText(_:color:)` sets an explicit color.
- Image resources support `UIImage` and remote `URL`.
- Unmatched image requests return `nil, nil, nil` to avoid official merge-flow issues.
- Remote URLs are percent-encoded before download.

## Display Ratio

VAP assets may pack RGB, alpha, and configuration data into a video canvas whose encoded MP4 size is not the desired display size.

The wrapper reads `vapc.info.w/h` as the presentation size and then applies `contentMode`:

```swift
.init(contentMode: .aspectFit)
```

Supported modes:

- `.scaleToFill`
- `.aspectFit`
- `.aspectFill`

## Demo

The demo app includes:

- Local asset playback
- Remote asset playback
- Text/image replacement
- Infinite-loop recovery
- Official raw API comparison
- Simulator skip-playback behavior

For local development:

```ruby
target 'ZWB_VapPlayer' do
  pod 'ZWBVapPlayer', :path => '.'
end
```

```sh
pod install
open ZWB_VapPlayer.xcworkspace
```

## Upstream Updates

The current official dependency is tracked in [UPSTREAM_VERSION.md](UPSTREAM_VERSION.md).

When Tencent VAP updates:

1. Check the latest `QGVAPlayer` pod version.
2. Update `spec.dependency "QGVAPlayer"` in `ZWBVapPlayer.podspec`.
3. Update `Sources/TencentVAPCore` if SPM also needs the new official source snapshot.
4. Update `UPSTREAM_VERSION.md`.
5. Run `pod install`, `pod lib lint`, and demo build verification.
6. Tag the release and publish it to CocoaPods trunk.
