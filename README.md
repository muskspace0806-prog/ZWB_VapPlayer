# ZWBVapPlayer

中文 | [English](README_EN.md)

`ZWBVapPlayer` 是对 Tencent VAP iOS 的 Swift 封装。业务侧只需要使用统一的 Swift API，不需要直接处理 `HWDMP4PlayDelegate` 和 `VAPWrapViewDelegate` 两套官方代理。

## 重要说明：模拟器播放限制

Tencent 官方 `QGVAPlayer` 在部分 iOS Simulator 环境，尤其是 Apple Silicon 的 arm64 Simulator 上，播放某些 VAP 素材时可能在官方 VideoToolbox 解码路径崩溃。

为了保证接入方项目在模拟器上可以正常运行，本库默认会在 iOS Simulator 跳过 VAP 播放，不进入官方解码器：

- App/页面可以正常运行
- 组件不会因为官方解码器问题崩溃
- 模拟器上不会播放 VAP 动画
- 真机播放不受影响
- 业务侧会收到 `.failed(ZWBVapError.simulatorPlaybackUnsupported)`

需要强制在模拟器进入官方播放器调试时，可以显式打开：

```swift
vapView.play(
    .bundle(name: "video", subdirectory: "VAPLocalDemo"),
    options: .init(loopMode: .forever, simulatorPolicy: .allowPlayback)
)
```

## 功能

- Swift 风格播放 API，支持本地文件、Bundle 文件、远程 URL。
- 自动缓存远程视频和远程图片。
- 缓存文件名使用短 hash，规避 VAP 音频和特殊路径相关问题。
- 统一素材替换模型，支持保留素材默认文字颜色、指定文字颜色、本地图片和远程图片。
- 无限循环场景生命周期恢复：View 离开窗口时停止，返回后自动重新开始本轮动画。
- 默认使用 `aspectFit`，按 VAP `vapc.info.w/h` 计算显示比例，避免拉伸变形。
- CocoaPods 依赖 Tencent 官方 `QGVAPlayer 1.0.19`。
- SPM 保留本地 upstream snapshot，用于不走 CocoaPods 的项目。
- 记录官方库版本，方便后续同步升级。

## 安装

### CocoaPods

```ruby
platform :ios, '13.0'
use_frameworks!

target 'YourApp' do
  pod 'ZWBVapPlayer', :git => 'https://github.com/muskspace0806-prog/ZWB_VapPlayer.git', :tag => '0.1.1'
end
```

本库的 CocoaPods 版本依赖官方 `QGVAPlayer 1.0.19`：

```ruby
spec.dependency "QGVAPlayer", "1.0.19"
```

安装后打开 `.xcworkspace`：

```sh
pod install
```

### Swift Package Manager

在 Xcode 中添加 Package：

```text
https://github.com/muskspace0806-prog/ZWB_VapPlayer.git
```

或在 `Package.swift` 中添加：

```swift
.package(
    url: "https://github.com/muskspace0806-prog/ZWB_VapPlayer.git",
    from: "0.1.1"
)
```

SPM 无法直接依赖 CocoaPods 的 `QGVAPlayer`，因此 SPM 目标会使用仓库内 `Sources/TencentVAPCore` 的官方源码快照。官方源码版本记录在 [UPSTREAM_VERSION.md](UPSTREAM_VERSION.md)。

## 快速使用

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

播放 Bundle 内素材：

```swift
vapView.play(
    .bundle(name: "video", subdirectory: "VAPLocalDemo"),
    options: .init(loopMode: .forever, contentMode: .aspectFit)
)
```

播放本地文件：

```swift
vapView.play(
    .local(fileURL),
    options: .init(loopMode: .once)
)
```

## 无限循环与页面返回

官方 VAP 在无限循环播放时，如果 Controller 跳转到其他页面再返回，可能出现动画停止后不继续播放的问题。

本库默认策略是：

1. View 离开 window 时停止官方播放器。
2. View 返回 window 后重新开始当前循环任务。
3. 不强求恢复到精确帧，避免状态错乱和解码器异常。

这个策略只会默认作用于 `.forever` 无限循环。单次播放不会自动重播。

## 替换素材

```swift
vapView.play(
    .remote(videoURL),
    options: .init(loopMode: .forever),
    replacements: [
        // 显式指定替换文字颜色
        "sTxt1": .styledText("用户昵称", color: .systemPink),
        // UIImage 或 URL 都可以替换图片资源
        "savatar1": .imageURL(avatarURL)
    ]
)
```

如果要保留素材里的默认文字颜色，将 `.styledText("用户昵称", color: .systemPink)` 改成 `.text("用户昵称")`。

替换规则：

- 文本资源只替换文本。
- `.text(String)` 保留素材配置里的文字颜色；`.styledText(_:color:)` 使用指定颜色。
- 图片资源支持 `UIImage` 和远程 `URL`。
- 未匹配图片时返回 `nil, nil, nil`，避免官方融合流程异常。
- 远程 URL 下载前会做百分号编码。

## 显示比例

VAP 素材可能把 RGB、Alpha 和配置数据打包到一个不同尺寸的视频画布里，因此不能直接用 MP4 编码尺寸作为显示比例。

本库会优先读取 `vapc.info.w/h` 作为素材展示尺寸，再结合 `contentMode` 布局：

```swift
.init(contentMode: .aspectFit)
```

支持：

- `.scaleToFill`
- `.aspectFit`
- `.aspectFill`

## Demo

仓库内 Demo 包含：

- 本地素材播放
- 远程素材播放
- 文本/图片替换
- 无限循环恢复
- 官方原始 API 对照按钮
- 模拟器跳过播放提示

本地开发：

```ruby
target 'ZWB_VapPlayer' do
  pod 'ZWBVapPlayer', :path => '.'
end
```

```sh
pod install
open ZWB_VapPlayer.xcworkspace
```

## 官方版本同步

当前官方依赖记录在 [UPSTREAM_VERSION.md](UPSTREAM_VERSION.md)。

当 Tencent VAP 更新时：

1. 检查最新 `QGVAPlayer` pod 版本。
2. 更新 `ZWBVapPlayer.podspec` 中的 `spec.dependency "QGVAPlayer"`。
3. 如需 SPM 同步，更新 `Sources/TencentVAPCore` 官方源码快照。
4. 更新 `UPSTREAM_VERSION.md`。
5. 运行 `pod install`、`pod lib lint`、Demo 构建验证。
6. 打 tag 并发布 CocoaPods trunk。
