#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
OUT_DIR="$REPO_ROOT/Assets/USDZ"

echo "== Tây Sơn Phong Vân USDZ Pipeline =="
echo "Output: $OUT_DIR"

mkdir -p "$OUT_DIR"
swift "$SCRIPT_DIR/generate_usdz_assets.swift" "$OUT_DIR"

echo ""
echo "== Verifying SceneKit / ModelIO import & Bounding Boxes =="
swift - "$OUT_DIR" << 'SWIFT'
import Foundation
import ModelIO
import SceneKit
import SceneKit.ModelIO

let dir = URL(fileURLWithPath: CommandLine.arguments[1])
let files = try FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)
    .filter { $0.pathExtension == "usdz" }
    .sorted { $0.lastPathComponent < $1.lastPathComponent }

for url in files {
    let mdl = MDLAsset(url: url)
    mdl.loadTextures()
    let scene = SCNScene(mdlAsset: mdl)
    let (minB, maxB) = scene.rootNode.boundingBox
    var meshCount = 0
    var pbrMatCount = 0
    scene.rootNode.enumerateHierarchy { node, _ in
        if let g = node.geometry {
            meshCount += 1
            for m in g.materials where m.lightingModel == .physicallyBased {
                pbrMatCount += 1
            }
        }
    }
    let w = maxB.x - minB.x
    let h = maxB.y - minB.y
    let d = maxB.z - minB.z
    print(String(format: "✔ %-24s | meshes=%2d pbrMats=%2d | size=%.2fx%.2fx%.2fm | minY=%.3f",
                 (url.lastPathComponent as NSString).utf8String!, meshCount, pbrMatCount, w, h, d, minB.y))
}
SWIFT
