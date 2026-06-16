# Tencent VAP Upstream

Source: https://github.com/Tencent/vap

Dependency: CocoaPods `QGVAPlayer`

Current dependency version: 1.0.19

Podspec source tag: iOS1.0.19

Checked date: 2026-06-16

Minimum iOS version for this wrapper: 13.0

The wrapper CocoaPod depends on Tencent's official `QGVAPlayer` pod and does not compile the local `Sources/TencentVAPCore` snapshot into the pod.

Official `QGVAPlayer 1.0.19` podspec summary:

- Source: `https://github.com/Tencent/vap.git`
- Tag: `iOS1.0.19`
- Source files include `iOS/QGVAPlayer/QGVAPlayer/**/*.{h,m}`
- Shader file includes `iOS/QGVAPlayer/QGVAPlayer/Shaders/QGHWDShaders.metal`

The local `Sources/TencentVAPCore` directory is historical/reference material for local experiments only. It should not be edited as part of the CocoaPods wrapper path.

## Update Process

1. Run `pod trunk info QGVAPlayer` or check the Tencent VAP release notes.
2. Update `spec.dependency "QGVAPlayer"` in `ZWBVapPlayer.podspec`.
3. Run `pod install`.
4. Build the podspec and demo app.
5. If Metal shader loading fails in a host app, follow Tencent's note and add `Pods/QGVAPlayer/.../Shaders/QGHWDShaders.metal` to the app target as a file reference.
