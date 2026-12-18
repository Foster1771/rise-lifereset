// swift-tools-version:5.9
import PackageDescription

// RiseCore — чистая логика приложения Rise (Life Reset RU), вынесенная
// в отдельный Swift Package, чтобы её можно было гонять в CI на Linux
// (`swift test`) без Xcode и без macOS.
//
// Источники не копируются: в Sources/RiseCore лежат симлинки на реальные
// файлы проекта LifeResetRU (генерируются скриптом Tools/make_rise_core.py).
// Поэтому код не расходится между приложением и пакетом.
let package = Package(
    name: "RiseCore",
    platforms: [
        .iOS(.v17),
        .macOS(.v12)
    ],
    products: [
        .library(name: "RiseCore", targets: ["RiseCore"])
    ],
    targets: [
        .target(name: "RiseCore", path: "Sources/RiseCore"),
        .testTarget(name: "RiseCoreTests", dependencies: ["RiseCore"], path: "Tests/RiseCoreTests")
    ]
)
