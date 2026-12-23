// swift-tools-version:5.3

import PackageDescription

let package = Package(
  name: "tauri-plugin-houhub-native",
  platforms: [
    .macOS(.v10_13),
    .iOS(.v14),
  ],
  products: [
    .library(
      name: "tauri-plugin-houhub-native",
      type: .static,
      targets: ["tauri-plugin-houhub-native"])
  ],
  dependencies: [
    .package(name: "Tauri", path: "../.tauri/tauri-api")
  ],
  targets: [
    .target(
      name: "tauri-plugin-houhub-native",
      dependencies: [
        .byName(name: "Tauri")
      ],
      path: "Sources")
  ]
)
