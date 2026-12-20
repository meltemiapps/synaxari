// swift-tools-version: 6.0
// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import PackageDescription

let package = Package(
    name: "SynaxariCore",
    defaultLocalization: "en",
    platforms: [.iOS(.v18), .watchOS(.v11), .macOS(.v15)],
    products: [.library(name: "SynaxariCore", targets: ["SynaxariCore"])],
    targets: [
        .target(name: "SynaxariCore", resources: [.copy("Resources/Seed"), .copy("Resources/Media")]),
        .testTarget(name: "SynaxariCoreTests", dependencies: ["SynaxariCore"]),
    ]
)
