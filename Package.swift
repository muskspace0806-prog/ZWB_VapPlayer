// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "ZWBVapPlayer",
    platforms: [
        .iOS(.v13)
    ],
    products: [
        .library(
            name: "ZWBVapPlayer",
            targets: ["ZWBVapPlayer"]
        )
    ],
    targets: [
        .target(
            name: "TencentVAPCore",
            path: "Sources/TencentVAPCore",
            exclude: [
                "SOURCE_MANIFEST.sha256",
                "UPSTREAM_VERSION.md"
            ],
            sources: [
                "Classes",
                "Shaders/QGHWDShaders.metal"
            ],
            publicHeadersPath: "include",
            cSettings: [
                .headerSearchPath("."),
                .headerSearchPath("Classes"),
                .headerSearchPath("Classes/Controllers"),
                .headerSearchPath("Classes/Controllers/Decoders"),
                .headerSearchPath("Classes/Models"),
                .headerSearchPath("Classes/MP4Parser"),
                .headerSearchPath("Classes/Utils"),
                .headerSearchPath("Classes/Utils/Categorys"),
                .headerSearchPath("Classes/Utils/Logger"),
                .headerSearchPath("Classes/Views/Metal"),
                .headerSearchPath("Classes/Views/Metal/Vapx"),
                .headerSearchPath("Classes/Views/OpenGL"),
                .headerSearchPath("Shaders")
            ],
            linkerSettings: [
                .linkedFramework("AVFoundation"),
                .linkedFramework("CoreVideo"),
                .linkedFramework("GLKit"),
                .linkedFramework("Metal"),
                .linkedFramework("MetalKit"),
                .linkedFramework("OpenGLES"),
                .linkedFramework("QuartzCore"),
                .linkedFramework("VideoToolbox")
            ]
        ),
        .target(
            name: "ZWBVapPlayer",
            dependencies: ["TencentVAPCore"],
            path: "Sources/ZWBVapPlayer"
        )
    ]
)
