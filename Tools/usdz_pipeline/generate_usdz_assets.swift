#!/usr/bin/env swift
import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

// =============================================================================
// Tây Sơn Phong Vân — Automated USDZ PBR Asset Pipeline (Apple Silicon / macOS)
// Generates 6 real, Apple-compliant `.usdz` files (Y-up, meters, grounded pivot
// at y=0, smooth beveled/lathed/organic meshes, UV-synced diffuse/roughness/
// normal/AO PBR maps with physically valid albedos — no pure white/black).
// =============================================================================

struct Vec2 {
    var u: Float
    var v: Float
}

struct Vec3 {
    var x: Float
    var y: Float
    var z: Float

    static func + (a: Vec3, b: Vec3) -> Vec3 { Vec3(x: a.x + b.x, y: a.y + b.y, z: a.z + b.z) }
    static func - (a: Vec3, b: Vec3) -> Vec3 { Vec3(x: a.x - b.x, y: a.y - b.y, z: a.z - b.z) }
    static func * (a: Vec3, s: Float) -> Vec3 { Vec3(x: a.x * s, y: a.y * s, z: a.z * s) }

    func length() -> Float { sqrt(x * x + y * y + z * z) }
    func normalized() -> Vec3 {
        let l = length()
        return l > 1e-6 ? Vec3(x: x / l, y: y / l, z: z / l) : Vec3(x: 0, y: 1, z: 0)
    }
    static func cross(_ a: Vec3, _ b: Vec3) -> Vec3 {
        Vec3(x: a.y * b.z - a.z * b.y, y: a.z * b.x - a.x * b.z, z: a.x * b.y - a.y * b.x)
    }
    func rotatedX(_ rad: Float) -> Vec3 {
        let c = cos(rad), s = sin(rad)
        return Vec3(x: x, y: y * c - z * s, z: y * s + z * c)
    }
    func rotatedY(_ rad: Float) -> Vec3 {
        let c = cos(rad), s = sin(rad)
        return Vec3(x: x * c + z * s, y: y, z: -x * s + z * c)
    }
    func rotatedZ(_ rad: Float) -> Vec3 {
        let c = cos(rad), s = sin(rad)
        return Vec3(x: x * c - y * s, y: x * s + y * c, z: z)
    }
}

struct MeshData {
    var points: [Vec3] = []
    var normals: [Vec3] = []
    var uvs: [Vec2] = []
    var indices: [Int] = []

    mutating func append(_ other: MeshData, translate t: Vec3 = Vec3(x: 0, y: 0, z: 0),
                         rotX: Float = 0, rotY: Float = 0, rotZ: Float = 0,
                         scale s: Vec3 = Vec3(x: 1, y: 1, z: 1)) {
        let base = points.count
        for i in 0..<other.points.count {
            var p = Vec3(x: other.points[i].x * s.x, y: other.points[i].y * s.y, z: other.points[i].z * s.z)
            var n = Vec3(x: other.normals[i].x / max(1e-4, abs(s.x)),
                         y: other.normals[i].y / max(1e-4, abs(s.y)),
                         z: other.normals[i].z / max(1e-4, abs(s.z)))
            if rotX != 0 { p = p.rotatedX(rotX); n = n.rotatedX(rotX) }
            if rotY != 0 { p = p.rotatedY(rotY); n = n.rotatedY(rotY) }
            if rotZ != 0 { p = p.rotatedZ(rotZ); n = n.rotatedZ(rotZ) }
            points.append(p + t)
            normals.append(n.normalized())
            uvs.append(other.uvs[i])
        }
        for idx in other.indices {
            indices.append(base + idx)
        }
    }

    mutating func recomputeSmoothNormals() {
        var acc = Array(repeating: Vec3(x: 0, y: 0, z: 0), count: points.count)
        for i in stride(from: 0, to: indices.count, by: 3) {
            let i0 = indices[i], i1 = indices[i + 1], i2 = indices[i + 2]
            let fn = Vec3.cross(points[i1] - points[i0], points[i2] - points[i0])
            acc[i0] = acc[i0] + fn
            acc[i1] = acc[i1] + fn
            acc[i2] = acc[i2] + fn
        }
        normals = acc.map { $0.normalized() }
    }
}

// MARK: - Procedural Organic / Beveled Mesh Primitives

enum MeshBuilder {

    /// Surface of revolution along profile `[(radius, y)]` with elliptical X/Z factors.
    static func lathe(profile: [(r: Float, y: Float)], segments: Int = 20,
                      scaleX: Float = 1.0, scaleZ: Float = 1.0,
                      uvTileU: Float = 1.0, uvTileV: Float = 1.0,
                      capBottom: Bool = true, capTop: Bool = true) -> MeshData {
        var m = MeshData()
        guard profile.count >= 2 else { return m }
        let rings = profile.count
        var vCoords: [Float] = [0]
        var totalLen: Float = 0
        for i in 1..<rings {
            let dr = profile[i].r - profile[i - 1].r
            let dy = profile[i].y - profile[i - 1].y
            totalLen += max(0.001, hypot(dr, dy))
            vCoords.append(totalLen)
        }
        if totalLen > 1e-5 { vCoords = vCoords.map { $0 / totalLen } }

        for ring in 0..<rings {
            let (r, y) = profile[ring]
            let prev = profile[max(0, ring - 1)]
            let next = profile[min(rings - 1, ring + 1)]
            let tr = next.r - prev.r
            let ty = next.y - prev.y
            let nr = ty
            let ny = -tr

            for s in 0...segments {
                let u = Float(s) / Float(segments)
                let ang = u * Float.pi * 2.0
                let ca = cos(ang), sa = sin(ang)
                let px = ca * r * scaleX
                let pz = sa * r * scaleZ
                let nx = ca * nr / max(0.05, scaleX)
                let nz = sa * nr / max(0.05, scaleZ)
                m.points.append(Vec3(x: px, y: y, z: pz))
                m.normals.append(Vec3(x: nx, y: ny, z: nz).normalized())
                m.uvs.append(Vec2(u: u * uvTileU, v: vCoords[ring] * uvTileV))
            }
        }

        let strideCount = segments + 1
        for ring in 0..<(rings - 1) {
            for s in 0..<segments {
                let a = ring * strideCount + s
                let b = a + 1
                let c = (ring + 1) * strideCount + s
                let d = c + 1
                m.indices.append(contentsOf: [a, c, b, b, c, d])
            }
        }

        if capBottom, let first = profile.first, first.r > 0.002 {
            let centerIdx = m.points.count
            m.points.append(Vec3(x: 0, y: first.y, z: 0))
            m.normals.append(Vec3(x: 0, y: -1, z: 0))
            m.uvs.append(Vec2(u: 0.5, v: 0.5))
            let ringStart = m.points.count
            for s in 0...segments {
                let u = Float(s) / Float(segments)
                let ang = u * Float.pi * 2.0
                m.points.append(Vec3(x: cos(ang) * first.r * scaleX, y: first.y, z: sin(ang) * first.r * scaleZ))
                m.normals.append(Vec3(x: 0, y: -1, z: 0))
                m.uvs.append(Vec2(u: 0.5 + 0.5 * cos(ang), v: 0.5 + 0.5 * sin(ang)))
            }
            for s in 0..<segments {
                m.indices.append(contentsOf: [centerIdx, ringStart + s, ringStart + s + 1])
            }
        }

        if capTop, let last = profile.last, last.r > 0.002 {
            let centerIdx = m.points.count
            m.points.append(Vec3(x: 0, y: last.y, z: 0))
            m.normals.append(Vec3(x: 0, y: 1, z: 0))
            m.uvs.append(Vec2(u: 0.5, v: 0.5))
            let ringStart = m.points.count
            for s in 0...segments {
                let u = Float(s) / Float(segments)
                let ang = u * Float.pi * 2.0
                m.points.append(Vec3(x: cos(ang) * last.r * scaleX, y: last.y, z: sin(ang) * last.r * scaleZ))
                m.normals.append(Vec3(x: 0, y: 1, z: 0))
                m.uvs.append(Vec2(u: 0.5 + 0.5 * cos(ang), v: 0.5 + 0.5 * sin(ang)))
            }
            for s in 0..<segments {
                m.indices.append(contentsOf: [centerIdx, ringStart + s + 1, ringStart + s])
            }
        }
        return m
    }

    /// Smoothly chamfered/beveled box centered in X/Z, resting from `y = 0` to `y = h` (or centered if `centeredY`).
    static func beveledBox(w: Float, h: Float, d: Float, bevel: Float = 0.03,
                           centeredY: Bool = false, uvScale: Float = 1.0) -> MeshData {
        let b = min(bevel, min(w, min(h, d)) * 0.24)
        let hx = w * 0.5, hy = h * 0.5, hz = d * 0.5
        let ix = hx - b, iy = hy - b, iz = hz - b
        let yOff: Float = centeredY ? 0 : hy
        var m = MeshData()

        func addQuad(_ p0: Vec3, _ p1: Vec3, _ p2: Vec3, _ p3: Vec3, _ uMax: Float, _ vMax: Float) {
            let n = Vec3.cross(p1 - p0, p2 - p0).normalized()
            let base = m.points.count
            m.points.append(contentsOf: [p0, p1, p2, p3].map { Vec3(x: $0.x, y: $0.y + yOff, z: $0.z) })
            m.normals.append(contentsOf: [n, n, n, n])
            m.uvs.append(contentsOf: [Vec2(u: 0, v: 0), Vec2(u: uMax * uvScale, v: 0),
                                      Vec2(u: uMax * uvScale, v: vMax * uvScale), Vec2(u: 0, v: vMax * uvScale)])
            m.indices.append(contentsOf: [base, base + 1, base + 2, base, base + 2, base + 3])
        }

        // 6 main planar faces
        addQuad(Vec3(x: -ix, y: -iy, z: hz), Vec3(x: ix, y: -iy, z: hz), Vec3(x: ix, y: iy, z: hz), Vec3(x: -ix, y: iy, z: hz), w, h)
        addQuad(Vec3(x: ix, y: -iy, z: -hz), Vec3(x: -ix, y: -iy, z: -hz), Vec3(x: -ix, y: iy, z: -hz), Vec3(x: ix, y: iy, z: -hz), w, h)
        addQuad(Vec3(x: hx, y: -iy, z: iz), Vec3(x: hx, y: -iy, z: -iz), Vec3(x: hx, y: iy, z: -iz), Vec3(x: hx, y: iy, z: iz), d, h)
        addQuad(Vec3(x: -hx, y: -iy, z: -iz), Vec3(x: -hx, y: -iy, z: iz), Vec3(x: -hx, y: iy, z: iz), Vec3(x: -hx, y: iy, z: -iz), d, h)
        addQuad(Vec3(x: -ix, y: hy, z: iz), Vec3(x: ix, y: hy, z: iz), Vec3(x: ix, y: hy, z: -iz), Vec3(x: -ix, y: hy, z: -iz), w, d)
        addQuad(Vec3(x: -ix, y: -hy, z: -iz), Vec3(x: ix, y: -hy, z: -iz), Vec3(x: ix, y: -hy, z: iz), Vec3(x: -ix, y: -hy, z: iz), w, d)

        // 12 beveled edge strips
        addQuad(Vec3(x: -ix, y: iy, z: hz), Vec3(x: ix, y: iy, z: hz), Vec3(x: ix, y: hy, z: iz), Vec3(x: -ix, y: hy, z: iz), w, b)
        addQuad(Vec3(x: ix, y: iy, z: -hz), Vec3(x: -ix, y: iy, z: -hz), Vec3(x: -ix, y: hy, z: -iz), Vec3(x: ix, y: hy, z: -iz), w, b)
        addQuad(Vec3(x: hx, y: iy, z: iz), Vec3(x: hx, y: iy, z: -iz), Vec3(x: ix, y: hy, z: -iz), Vec3(x: ix, y: hy, z: iz), d, b)
        addQuad(Vec3(x: -hx, y: iy, z: -iz), Vec3(x: -hx, y: iy, z: iz), Vec3(x: -ix, y: hy, z: iz), Vec3(x: -ix, y: hy, z: -iz), d, b)

        addQuad(Vec3(x: ix, y: -iy, z: hz), Vec3(x: -ix, y: -iy, z: hz), Vec3(x: -ix, y: -hy, z: iz), Vec3(x: ix, y: -hy, z: iz), w, b)
        addQuad(Vec3(x: -ix, y: -iy, z: -hz), Vec3(x: ix, y: -iy, z: -hz), Vec3(x: ix, y: -hy, z: -iz), Vec3(x: -ix, y: -hy, z: -iz), w, b)
        addQuad(Vec3(x: hx, y: -iy, z: -iz), Vec3(x: hx, y: -iy, z: iz), Vec3(x: ix, y: -hy, z: iz), Vec3(x: ix, y: -hy, z: -iz), d, b)
        addQuad(Vec3(x: -hx, y: -iy, z: iz), Vec3(x: -hx, y: -iy, z: -iz), Vec3(x: -ix, y: -hy, z: -iz), Vec3(x: -ix, y: -hy, z: iz), d, b)

        addQuad(Vec3(x: ix, y: -iy, z: hz), Vec3(x: hx, y: -iy, z: iz), Vec3(x: hx, y: iy, z: iz), Vec3(x: ix, y: iy, z: hz), b, h)
        addQuad(Vec3(x: -hx, y: -iy, z: iz), Vec3(x: -ix, y: -iy, z: hz), Vec3(x: -ix, y: iy, z: hz), Vec3(x: -hx, y: iy, z: iz), b, h)
        addQuad(Vec3(x: hx, y: -iy, z: -iz), Vec3(x: ix, y: -iy, z: -hz), Vec3(x: ix, y: iy, z: -hz), Vec3(x: hx, y: iy, z: -iz), b, h)
        addQuad(Vec3(x: -ix, y: -iy, z: -hz), Vec3(x: -hx, y: -iy, z: -iz), Vec3(x: -hx, y: iy, z: -iz), Vec3(x: -ix, y: iy, z: -hz), b, h)

        // 8 corner bevel triangles
        func addTri(_ p0: Vec3, _ p1: Vec3, _ p2: Vec3) {
            let n = Vec3.cross(p1 - p0, p2 - p0).normalized()
            let base = m.points.count
            m.points.append(contentsOf: [p0, p1, p2].map { Vec3(x: $0.x, y: $0.y + yOff, z: $0.z) })
            m.normals.append(contentsOf: [n, n, n])
            m.uvs.append(contentsOf: [Vec2(u: 0, v: 0), Vec2(u: b, v: 0), Vec2(u: b * 0.5, v: b)])
            m.indices.append(contentsOf: [base, base + 1, base + 2])
        }
        addTri(Vec3(x: ix, y: iy, z: hz), Vec3(x: hx, y: iy, z: iz), Vec3(x: ix, y: hy, z: iz))
        addTri(Vec3(x: -hx, y: iy, z: iz), Vec3(x: -ix, y: iy, z: hz), Vec3(x: -ix, y: hy, z: iz))
        addTri(Vec3(x: hx, y: iy, z: -iz), Vec3(x: ix, y: iy, z: -hz), Vec3(x: ix, y: hy, z: -iz))
        addTri(Vec3(x: -ix, y: iy, z: -hz), Vec3(x: -hx, y: iy, z: -iz), Vec3(x: -ix, y: hy, z: -iz))

        addTri(Vec3(x: hx, y: -iy, z: iz), Vec3(x: ix, y: -iy, z: hz), Vec3(x: ix, y: -hy, z: iz))
        addTri(Vec3(x: -ix, y: -iy, z: hz), Vec3(x: -hx, y: -iy, z: iz), Vec3(x: -ix, y: -hy, z: iz))
        addTri(Vec3(x: ix, y: -iy, z: -hz), Vec3(x: hx, y: -iy, z: -iz), Vec3(x: ix, y: -hy, z: -iz))
        addTri(Vec3(x: -hx, y: -iy, z: -iz), Vec3(x: -ix, y: -iy, z: -hz), Vec3(x: -ix, y: -hy, z: -iz))
        return m
    }

    /// Organic displaced foliage crown (smooth sculpted clump, zero plastic sphere look).
    static func organicFoliageBlob(rx: Float, ry: Float, rz: Float, seed: Float,
                                   latSegs: Int = 12, lonSegs: Int = 18) -> MeshData {
        var m = MeshData()
        for lat in 0...latSegs {
            let v = Float(lat) / Float(latSegs)
            let theta = v * Float.pi
            let st = sin(theta), ct = cos(theta)
            for lon in 0...lonSegs {
                let u = Float(lon) / Float(lonSegs)
                let phi = u * Float.pi * 2.0
                let nx = st * cos(phi)
                let ny = ct
                let nz = st * sin(phi)
                let bump = 1.0
                    + 0.13 * sin(phi * 3.0 + seed * 1.7) * st
                    + 0.09 * cos(theta * 4.0 - seed * 2.3)
                    + 0.06 * sin((nx * 5.2 + nz * 4.7) + seed)
                let flattenBottom: Float = ny < 0 ? (1.0 + ny * 0.22) : 1.0
                let p = Vec3(x: nx * rx * bump, y: ny * ry * bump * flattenBottom, z: nz * rz * bump)
                m.points.append(p)
                m.normals.append(Vec3(x: nx, y: ny, z: nz).normalized())
                m.uvs.append(Vec2(u: u * 2.0, v: v * 2.0))
            }
        }
        let strideCount = lonSegs + 1
        for lat in 0..<latSegs {
            for lon in 0..<lonSegs {
                let a = lat * strideCount + lon
                let b = a + 1
                let c = (lat + 1) * strideCount + lon
                let d = c + 1
                m.indices.append(contentsOf: [a, b, c, b, d, c])
            }
        }
        m.recomputeSmoothNormals()
        return m
    }

    /// Traditional Vietnamese sweeping concave tiled roof (`mái cong đầu đao`) with thickness.
    static func vietnameseCurvedRoof(ridgeHalfW: Float, eaveHalfW: Float, eaveHalfD: Float,
                                     baseY: Float, height: Float, eaveUpturn: Float = 0.18,
                                     segsU: Int = 12, segsV: Int = 10) -> MeshData {
        var m = MeshData()

        func roofPos(u: Float, v: Float, sideZ: Float) -> Vec3 {
            // u in [-1, 1] along width; v in [0, 1] from ridge (0) to eave (1)
            let halfW = ridgeHalfW + (eaveHalfW - ridgeHalfW) * v
            let x = u * halfW
            let z = sideZ * v * eaveHalfD
            // Traditional concave sweep + upturned corner eaves
            let slopeDrop = pow(v, 0.78) * height
            let cornerFactor = pow(abs(u), 2.4) * pow(v, 1.8)
            let ridgeCurl = pow(abs(u), 3.0) * pow(1.0 - v, 2.2) * (eaveUpturn * 0.85)
            let y = baseY + height - slopeDrop + cornerFactor * eaveUpturn + ridgeCurl
            return Vec3(x: x, y: y, z: z)
        }

        func addSlope(sideZ: Float) {
            let base = m.points.count
            for iv in 0...segsV {
                let v = Float(iv) / Float(segsV)
                for iu in 0...segsU {
                    let uNorm = Float(iu) / Float(segsU)
                    let u = uNorm * 2.0 - 1.0
                    let p = roofPos(u: u, v: v, sideZ: sideZ)
                    m.points.append(p)
                    m.normals.append(Vec3(x: 0, y: 1, z: 0))
                    m.uvs.append(Vec2(u: uNorm * 4.5, v: v * 2.6))
                }
            }
            let row = segsU + 1
            for iv in 0..<segsV {
                for iu in 0..<segsU {
                    let a = base + iv * row + iu
                    let b = a + 1
                    let c = base + (iv + 1) * row + iu
                    let d = c + 1
                    if sideZ > 0 {
                        m.indices.append(contentsOf: [a, c, b, b, c, d])
                    } else {
                        m.indices.append(contentsOf: [a, b, c, b, d, c])
                    }
                }
            }
        }

        // Front & back curved roof slopes + hipped left/right gable slopes
        addSlope(sideZ: 1.0)
        addSlope(sideZ: -1.0)

        func addHipEnd(sideX: Float) {
            let base = m.points.count
            for iv in 0...segsV {
                let v = Float(iv) / Float(segsV)
                for iu in 0...segsU {
                    let uNorm = Float(iu) / Float(segsU)
                    let zFrac = uNorm * 2.0 - 1.0
                    let x = sideX * (ridgeHalfW + (eaveHalfW - ridgeHalfW) * v)
                    let z = zFrac * (v * eaveHalfD)
                    let slopeDrop = pow(v, 0.78) * height
                    let cornerFactor = pow(abs(zFrac), 2.2) * pow(v, 1.8)
                    let y = baseY + height - slopeDrop + cornerFactor * eaveUpturn
                    m.points.append(Vec3(x: x, y: y, z: z))
                    m.normals.append(Vec3(x: sideX, y: 0.7, z: 0).normalized())
                    m.uvs.append(Vec2(u: uNorm * 3.0, v: v * 2.6))
                }
            }
            let row = segsU + 1
            for iv in 0..<segsV {
                for iu in 0..<segsU {
                    let a = base + iv * row + iu
                    let b = a + 1
                    let c = base + (iv + 1) * row + iu
                    let d = c + 1
                    if sideX > 0 {
                        m.indices.append(contentsOf: [a, b, c, b, d, c])
                    } else {
                        m.indices.append(contentsOf: [a, c, b, b, c, d])
                    }
                }
            }
        }
        addHipEnd(sideX: 1.0)
        addHipEnd(sideX: -1.0)

        // Underside soffit so roof has solid volume from low angles
        let soffit = beveledBox(w: eaveHalfW * 1.94, h: 0.08, d: eaveHalfD * 1.94, bevel: 0.02, centeredY: true, uvScale: 0.5)
        m.append(soffit, translate: Vec3(x: 0, y: baseY + 0.02, z: 0))
        m.recomputeSmoothNormals()
        return m
    }

    /// Curved sweeping cloth/cape/mane/tail ribbon with thickness.
    static func curvedCloth(topW: Float, botW: Float, length: Float, thickness: Float,
                            backCurve: Float, segsV: Int = 8, segsU: Int = 6) -> MeshData {
        var m = MeshData()
        func sample(uNorm: Float, vNorm: Float, zOff: Float) -> Vec3 {
            let w = topW + (botW - topW) * vNorm
            let x = (uNorm - 0.5) * w
            let y = -vNorm * length
            let arch = sin(uNorm * Float.pi) * 0.04 * (0.4 + vNorm)
            let z = -pow(vNorm, 1.35) * backCurve - arch + zOff
            return Vec3(x: x, y: y, z: z)
        }
        // Front & back sheets
        for (zOff, flip) in [(thickness * 0.5, false), (-thickness * 0.5, true)] as [(Float, Bool)] {
            let base = m.points.count
            for iv in 0...segsV {
                let v = Float(iv) / Float(segsV)
                for iu in 0...segsU {
                    let u = Float(iu) / Float(segsU)
                    m.points.append(sample(uNorm: u, vNorm: v, zOff: zOff))
                    m.normals.append(Vec3(x: 0, y: 0, z: flip ? -1 : 1))
                    m.uvs.append(Vec2(u: u, v: v))
                }
            }
            let row = segsU + 1
            for iv in 0..<segsV {
                for iu in 0..<segsU {
                    let a = base + iv * row + iu
                    let b = a + 1
                    let c = base + (iv + 1) * row + iu
                    let d = c + 1
                    if !flip {
                        m.indices.append(contentsOf: [a, c, b, b, c, d])
                    } else {
                        m.indices.append(contentsOf: [a, b, c, b, d, c])
                    }
                }
            }
        }
        m.recomputeSmoothNormals()
        return m
    }

    /// Curved tapered tube along a list of `(center, radius)` control points (for branches, horse neck, bamboo, tusks).
    static func sweptTube(spine: [(p: Vec3, r: Float, sx: Float, sz: Float)], segments: Int = 14,
                          uvTileU: Float = 1.0, uvTileV: Float = 1.5) -> MeshData {
        var m = MeshData()
        guard spine.count >= 2 else { return m }

        for i in 0..<spine.count {
            let prev = spine[max(0, i - 1)].p
            let next = spine[min(spine.count - 1, i + 1)].p
            let tangent = (next - prev).normalized()
            let upRef = abs(tangent.y) < 0.92 ? Vec3(x: 0, y: 1, z: 0) : Vec3(x: 0, y: 0, z: 1)
            let right = Vec3.cross(upRef, tangent).normalized()
            let fwd = Vec3.cross(tangent, right).normalized()
            let node = spine[i]
            let v = Float(i) / Float(spine.count - 1)

            for s in 0...segments {
                let u = Float(s) / Float(segments)
                let ang = u * Float.pi * 2.0
                let ca = cos(ang), sa = sin(ang)
                let offset = right * (ca * node.r * node.sx) + fwd * (sa * node.r * node.sz)
                m.points.append(node.p + offset)
                m.normals.append(offset.normalized())
                m.uvs.append(Vec2(u: u * uvTileU, v: v * uvTileV))
            }
        }
        let row = segments + 1
        for i in 0..<(spine.count - 1) {
            for s in 0..<segments {
                let a = i * row + s
                let b = a + 1
                let c = (i + 1) * row + s
                let d = c + 1
                m.indices.append(contentsOf: [a, b, c, b, d, c])
            }
        }
        // End caps
        for (idx, isEnd) in [(0, false), (spine.count - 1, true)] {
            let ringStart = idx * row
            let centerIdx = m.points.count
            m.points.append(spine[idx].p)
            m.normals.append(Vec3(x: 0, y: isEnd ? 1 : -1, z: 0))
            m.uvs.append(Vec2(u: 0.5, v: 0.5))
            for s in 0..<segments {
                if isEnd {
                    m.indices.append(contentsOf: [centerIdx, ringStart + s, ringStart + s + 1])
                } else {
                    m.indices.append(contentsOf: [centerIdx, ringStart + s + 1, ringStart + s])
                }
            }
        }
        m.recomputeSmoothNormals()
        return m
    }
}

// MARK: - PBR Texture Set Generator (Albedo + Roughness + Normal + AO locked to same UV!)

struct PBRMaterialSpec {
    let name: String
    let metallic: Float
    let emissive: (Float, Float, Float)
    let textureStyle: TextureStyle
}

enum TextureStyle {
    case terracottaRoof
    case ironwoodDark
    case plasterWall
    case mortarStone
    case windowLantern
    case banyanBark
    case banyanFoliage
    case bambooStalk
    case silkLantern
    case bronzeArmor
    case crimsonBrocade
    case indigoCloth
    case leatherDark
    case horseCoat
    case horseMane
    case skinWarm
    case darkIron
}

final class PBRTextureBakery {
    let texSize: Int

    init(texSize: Int = 256) {
        self.texSize = texSize
    }

    private func hash2D(_ x: Int, _ y: Int, _ seed: Int) -> Float {
        var n = (x &* 374761393) &+ (y &* 668265263) &+ (seed &* 1442695041)
        n = (n ^ (n >> 13)) &* 1274126177
        n = n ^ (n >> 16)
        return Float(n & 0xFFFF) / 65535.0
    }

    private func valueNoise(_ x: Float, _ y: Float, period: Int, seed: Int) -> Float {
        let fx = floor(x), fy = floor(y)
        let tx = x - fx, ty = y - fy
        let sx = tx * tx * (3 - 2 * tx)
        let sy = ty * ty * (3 - 2 * ty)
        let ix = ((Int(fx) % period) + period) % period
        let iy = ((Int(fy) % period) + period) % period
        let ix1 = (ix + 1) % period
        let iy1 = (iy + 1) % period
        let c00 = hash2D(ix, iy, seed)
        let c10 = hash2D(ix1, iy, seed)
        let c01 = hash2D(ix, iy1, seed)
        let c11 = hash2D(ix1, iy1, seed)
        let a = c00 + (c10 - c00) * sx
        let b = c01 + (c11 - c01) * sx
        return a + (b - a) * sy
    }

    private func fbm(_ u: Float, _ v: Float, baseFreq: Int, seed: Int) -> Float {
        var sum: Float = 0
        var amp: Float = 0.55
        var freq = baseFreq
        for oct in 0..<3 {
            sum += valueNoise(u * Float(freq), v * Float(freq), period: freq, seed: seed + oct * 31) * amp
            freq *= 2
            amp *= 0.5
        }
        return sum
    }

    private func clampAlbedo(_ c: Float) -> UInt8 {
        // Strict PBR rule: avoid pure black (<0.06) and pure white (>0.88)
        let clamped = max(0.06, min(0.88, c))
        return UInt8(clamped * 255.0)
    }

    private func clampByte(_ v: Float) -> UInt8 {
        UInt8(max(0.0, min(1.0, v)) * 255.0)
    }

    /// Writes `name_albedo.png`, `name_roughness.png`, `name_normal.png`, `name_ao.png` into `dir`.
    func bake(style: TextureStyle, name: String, into dir: URL) throws {
        let w = texSize, h = texSize
        var albedo = [UInt8](repeating: 255, count: w * h * 4)
        var rough  = [UInt8](repeating: 200, count: w * h * 4)
        var ao     = [UInt8](repeating: 255, count: w * h * 4)
        var height = [Float](repeating: 0.5, count: w * h)

        var normalStrength: Float = 2.4

        for y in 0..<h {
            let v = Float(y) / Float(h)
            for x in 0..<w {
                let u = Float(x) / Float(w)
                let idx = y * w + x
                let p4 = idx * 4

                var r: Float = 0.5, g: Float = 0.5, b: Float = 0.5
                var rg: Float = 0.72
                var ht: Float = 0.5
                var occ: Float = 0.92

                switch style {
                case .terracottaRoof:
                    // Curved Vietnamese terracotta roof tiles (`ngói âm dương cổ`)
                    let cols: Float = 8.0, rows: Float = 7.0
                    let gx = u * cols, gy = v * rows
                    let cellX = floor(gx), cellY = floor(gy)
                    let lx = gx - cellX, ly = gy - cellY
                    let arch = sin(lx * Float.pi)
                    let overlap: Float = ly < 0.14 ? (ly / 0.14) : 1.0
                    let varTone: Float = (hash2D(Int(cellX), Int(cellY), 17) - 0.5) * 0.11
                    let wear = fbm(u, v, baseFreq: 8, seed: 23)
                    let moss: Float = max(0, fbm(u, v, baseFreq: 6, seed: 91) - 0.68) * 1.4
                    let seam: Float = (lx < 0.08 || lx > 0.92 || ly < 0.10) ? 0.0 : 1.0
                    let invOv: Float = 1.0 - overlap
                    ht = (0.20 + 0.65 * arch) * overlap * (0.85 + 0.15 * wear)
                    r = 0.54 + varTone + 0.07 * arch - 0.12 * invOv - 0.14 * moss
                    g = 0.25 + varTone * 0.6 + 0.04 * arch - 0.07 * invOv + 0.07 * moss
                    b = 0.17 + varTone * 0.4 - 0.04 * invOv - 0.03 * moss
                    rg = 0.64 + 0.24 * (1.0 - arch) + 0.10 * (1.0 - seam)
                    occ = 0.58 + 0.42 * min(overlap, 0.4 + 0.6 * arch)
                    normalStrength = 3.2

                case .ironwoodDark:
                    // Deep warm dark brown Vietnamese ironwood (`gỗ lim trầm`)
                    let planks: Float = 4.0
                    let py = v * planks
                    let plankID = Int(floor(py))
                    let ly = py - floor(py)
                    let seam: Float = (ly < 0.04 || ly > 0.96) ? 0.0 : 1.0
                    let grain: Float = sin((v * 42.0 + fbm(u, v, baseFreq: 6, seed: 41) * 4.5) * Float.pi) * 0.5 + 0.5
                    let varP: Float = (hash2D(plankID, 3, 53) - 0.5) * 0.07
                    let seamFactor: Float = 0.62 + 0.38 * seam
                    ht = seam * (0.55 + 0.30 * grain)
                    r = (0.31 + varP + 0.06 * grain) * seamFactor
                    g = (0.19 + varP * 0.7 + 0.04 * grain) * seamFactor
                    b = (0.12 + varP * 0.5 + 0.02 * grain) * seamFactor
                    rg = 0.56 + 0.22 * (1.0 - grain) + 0.16 * (1.0 - seam)
                    occ = 0.55 + 0.45 * seam * (0.82 + 0.18 * grain)
                    normalStrength = 2.2

                case .plasterWall:
                    // Warm muted ancient lime-plaster (no pure white!)
                    let n1 = fbm(u, v, baseFreq: 6, seed: 101)
                    let n2 = fbm(u, v, baseFreq: 16, seed: 107)
                    let damp = max(0, (v - 0.72) / 0.28) * 0.12
                    ht = 0.42 + 0.38 * n1 + 0.20 * n2
                    r = 0.76 - 0.08 * (1 - n1) - damp * 1.1
                    g = 0.69 - 0.08 * (1 - n1) - damp * 0.95
                    b = 0.56 - 0.07 * (1 - n1) - damp * 0.85
                    rg = 0.78 + 0.14 * n2
                    occ = 0.78 + 0.22 * n1
                    normalStrength = 1.6

                case .mortarStone:
                    // Weathered granite blocks with distinct recessed mortar joints
                    let rows: Float = 5.0, cols: Float = 4.0
                    let ry = v * rows
                    let rowID = Int(floor(ry))
                    let ly = ry - floor(ry)
                    let rx = u * cols + (rowID % 2 == 0 ? 0.0 : 0.5)
                    let colID = Int(floor(rx))
                    let lx = rx - floor(rx)
                    let bevelX = min(min(lx, 1 - lx) / 0.08, 1.0)
                    let bevelY = min(min(ly, 1 - ly) / 0.10, 1.0)
                    let stoneMask = min(bevelX, bevelY)
                    let noise = fbm(u, v, baseFreq: 10, seed: 67)
                    let tone = (hash2D(colID, rowID, 71) - 0.5) * 0.10
                    ht = 0.15 + 0.70 * stoneMask * (0.78 + 0.22 * noise)
                    let mortarR: Float = 0.52, mortarG: Float = 0.49, mortarB: Float = 0.42
                    let stoneR = 0.41 + tone + 0.07 * noise
                    let stoneG = 0.40 + tone + 0.07 * noise
                    let stoneB = 0.37 + tone + 0.06 * noise
                    r = mortarR + (stoneR - mortarR) * stoneMask
                    g = mortarG + (stoneG - mortarG) * stoneMask
                    b = mortarB + (stoneB - mortarB) * stoneMask
                    rg = 0.92 - 0.24 * stoneMask + 0.08 * (1 - noise)
                    occ = 0.56 + 0.44 * stoneMask
                    normalStrength = 3.4

                case .windowLantern:
                    // Warm wooden lattice over glowing amber rice-paper
                    let mx = abs((u * 4.0).truncatingRemainder(dividingBy: 1.0) - 0.5)
                    let my = abs((v * 4.0).truncatingRemainder(dividingBy: 1.0) - 0.5)
                    let isWood = (mx > 0.42 || my > 0.42 || u < 0.07 || u > 0.93 || v < 0.07 || v > 0.93)
                    let glow = fbm(u, v, baseFreq: 6, seed: 131)
                    if isWood {
                        ht = 0.85; r = 0.26; g = 0.15; b = 0.09; rg = 0.70; occ = 0.88
                    } else {
                        ht = 0.25; r = 0.84; g = 0.62 + 0.08 * glow; b = 0.28; rg = 0.48; occ = 0.94
                    }
                    normalStrength = 2.6

                case .banyanBark:
                    let ridge = fbm(u * 2.2, v * 0.6, baseFreq: 10, seed: 151)
                    let fine = fbm(u, v, baseFreq: 20, seed: 157)
                    ht = 0.25 + 0.55 * ridge + 0.20 * fine
                    r = 0.27 + 0.09 * ridge
                    g = 0.21 + 0.07 * ridge
                    b = 0.15 + 0.05 * ridge
                    rg = 0.80 + 0.14 * (1 - ridge)
                    occ = 0.55 + 0.45 * ridge
                    normalStrength = 3.6

                case .banyanFoliage:
                    // Muted olive-moss + warm sun-dappled tropical foliage
                    let cl = fbm(u, v, baseFreq: 10, seed: 173)
                    let fine = fbm(u, v, baseFreq: 24, seed: 179)
                    let sun = max(0, cl - 0.52) * 1.4
                    ht = 0.25 + 0.50 * cl + 0.25 * fine
                    r = 0.24 + 0.18 * cl + 0.08 * sun
                    g = 0.34 + 0.19 * cl + 0.05 * sun
                    b = 0.16 + 0.07 * fine
                    rg = 0.66 + 0.20 * (1 - cl)
                    occ = 0.52 + 0.48 * cl
                    normalStrength = 2.6

                case .bambooStalk:
                    let ringDist = abs((v * 5.0).truncatingRemainder(dividingBy: 1.0) - 0.5)
                    let isNode = ringDist > 0.44 ? 1.0 as Float : 0.0 as Float
                    let streak = fbm(u * 2.5, v * 0.4, baseFreq: 12, seed: 193)
                    ht = 0.5 + 0.35 * isNode + 0.10 * streak
                    r = 0.34 + 0.16 * isNode + 0.06 * streak
                    g = 0.45 + 0.10 * isNode + 0.08 * streak
                    b = 0.21 + 0.06 * isNode + 0.03 * streak
                    rg = 0.44 + 0.20 * isNode + 0.08 * (1 - streak)
                    occ = 0.88 - 0.16 * isNode
                    normalStrength = 2.4

                case .silkLantern:
                    let rib = abs(sin(v * Float.pi * 10.0))
                    let weave = fbm(u, v, baseFreq: 16, seed: 211)
                    ht = 0.35 + 0.55 * rib
                    r = 0.72 + 0.10 * rib - 0.05 * (1 - weave)
                    g = 0.28 + 0.12 * rib
                    b = 0.14 + 0.05 * rib
                    rg = 0.56 + 0.18 * (1 - rib)
                    occ = 0.72 + 0.28 * rib
                    normalStrength = 2.4

                case .bronzeArmor:
                    let ham = fbm(u, v, baseFreq: 14, seed: 223)
                    let patina = max(0, fbm(u, v, baseFreq: 6, seed: 229) - 0.66) * 1.6
                    ht = 0.40 + 0.45 * ham
                    r = 0.66 + 0.10 * ham - 0.22 * patina
                    g = 0.52 + 0.09 * ham - 0.06 * patina
                    b = 0.24 + 0.06 * ham + 0.04 * patina
                    rg = 0.24 + 0.22 * (1 - ham) + 0.24 * patina
                    occ = 0.72 + 0.28 * ham
                    normalStrength = 2.2

                case .crimsonBrocade:
                    let gx = abs((u * 12.0).truncatingRemainder(dividingBy: 1.0) - 0.5)
                    let gy = abs((v * 12.0).truncatingRemainder(dividingBy: 1.0) - 0.5)
                    let motif = (gx + gy < 0.34 && gx + gy > 0.24) ? 1.0 as Float : 0.0 as Float
                    let weave = fbm(u, v, baseFreq: 20, seed: 241)
                    ht = 0.45 + 0.25 * motif + 0.20 * weave
                    r = 0.50 + 0.16 * motif + 0.05 * weave
                    g = 0.14 + 0.26 * motif + 0.02 * weave
                    b = 0.13 + 0.08 * motif + 0.02 * weave
                    rg = 0.62 - 0.18 * motif + 0.14 * (1 - weave)
                    occ = 0.78 + 0.22 * weave
                    normalStrength = 1.8

                case .indigoCloth:
                    let qx = abs((u * 10.0).truncatingRemainder(dividingBy: 1.0) - 0.5)
                    let qy = abs((v * 10.0).truncatingRemainder(dividingBy: 1.0) - 0.5)
                    let stitch = (qx > 0.45 || qy > 0.45) ? 0.0 as Float : 1.0 as Float
                    let weave = fbm(u, v, baseFreq: 18, seed: 257)
                    ht = 0.35 + 0.40 * stitch + 0.20 * weave
                    r = (0.19 + 0.05 * weave) * (0.78 + 0.22 * stitch)
                    g = (0.24 + 0.05 * weave) * (0.78 + 0.22 * stitch)
                    b = (0.31 + 0.06 * weave) * (0.78 + 0.22 * stitch)
                    rg = 0.74 + 0.14 * (1 - weave)
                    occ = 0.68 + 0.32 * stitch
                    normalStrength = 1.9

                case .leatherDark:
                    let grain = fbm(u, v, baseFreq: 16, seed: 271)
                    ht = 0.38 + 0.45 * grain
                    r = 0.28 + 0.08 * grain
                    g = 0.18 + 0.05 * grain
                    b = 0.12 + 0.03 * grain
                    rg = 0.48 + 0.22 * (1 - grain)
                    occ = 0.74 + 0.26 * grain
                    normalStrength = 2.0

                case .horseCoat:
                    let fur = fbm(u * 2.5, v * 0.8, baseFreq: 14, seed: 283)
                    let sheen = fbm(u, v, baseFreq: 5, seed: 293)
                    ht = 0.42 + 0.35 * fur
                    r = 0.37 + 0.10 * sheen + 0.04 * fur
                    g = 0.21 + 0.06 * sheen + 0.02 * fur
                    b = 0.12 + 0.04 * sheen
                    rg = 0.52 + 0.18 * (1 - sheen)
                    occ = 0.76 + 0.24 * fur
                    normalStrength = 1.7

                case .horseMane:
                    let strand = fbm(u * 3.0, v * 0.5, baseFreq: 18, seed: 307)
                    ht = 0.30 + 0.55 * strand
                    r = 0.14 + 0.06 * strand
                    g = 0.11 + 0.04 * strand
                    b = 0.10 + 0.04 * strand
                    rg = 0.60 + 0.18 * (1 - strand)
                    occ = 0.64 + 0.36 * strand
                    normalStrength = 2.2

                case .skinWarm:
                    let pore = fbm(u, v, baseFreq: 16, seed: 317)
                    ht = 0.46 + 0.12 * pore
                    r = 0.76 + 0.04 * pore
                    g = 0.58 + 0.04 * pore
                    b = 0.45 + 0.03 * pore
                    rg = 0.62 + 0.08 * (1 - pore)
                    occ = 0.88 + 0.12 * pore
                    normalStrength = 0.8

                case .darkIron:
                    let brush = fbm(u * 2.0, v, baseFreq: 16, seed: 331)
                    ht = 0.40 + 0.40 * brush
                    r = 0.24 + 0.08 * brush
                    g = 0.25 + 0.08 * brush
                    b = 0.28 + 0.09 * brush
                    rg = 0.34 + 0.20 * (1 - brush)
                    occ = 0.74 + 0.26 * brush
                    normalStrength = 2.0
                }

                height[idx] = ht
                albedo[p4] = clampAlbedo(r)
                albedo[p4 + 1] = clampAlbedo(g)
                albedo[p4 + 2] = clampAlbedo(b)
                albedo[p4 + 3] = 255

                let rv = clampByte(rg)
                rough[p4] = rv; rough[p4 + 1] = rv; rough[p4 + 2] = rv; rough[p4 + 3] = 255

                let ov = clampByte(occ)
                ao[p4] = ov; ao[p4 + 1] = ov; ao[p4 + 2] = ov; ao[p4 + 3] = 255
            }
        }

        // Compute Sobel tangent-space normal map from exact heightfield
        var normal = [UInt8](repeating: 255, count: w * h * 4)
        for y in 0..<h {
            let ym = (y - 1 + h) % h
            let yp = (y + 1) % h
            for x in 0..<w {
                let xm = (x - 1 + w) % w
                let xp = (x + 1) % w
                let tl = height[ym * w + xm], t = height[ym * w + x], tr = height[ym * w + xp]
                let l  = height[y  * w + xm],                         r  = height[y  * w + xp]
                let bl = height[yp * w + xm], b = height[yp * w + x], br = height[yp * w + xp]
                let dx = (tr + 2 * r + br) - (tl + 2 * l + bl)
                let dy = (bl + 2 * b + br) - (tl + 2 * t + tr)
                let n = Vec3(x: -dx * normalStrength, y: -dy * normalStrength, z: 1.0).normalized()
                let p4 = (y * w + x) * 4
                normal[p4]     = clampByte(n.x * 0.5 + 0.5)
                normal[p4 + 1] = clampByte(n.y * 0.5 + 0.5)
                normal[p4 + 2] = clampByte(n.z * 0.5 + 0.5)
                normal[p4 + 3] = 255
            }
        }

        try writePNG(bytes: albedo, w: w, h: h, url: dir.appendingPathComponent("\(name)_albedo.png"))
        try writePNG(bytes: rough,  w: w, h: h, url: dir.appendingPathComponent("\(name)_roughness.png"))
        try writePNG(bytes: normal, w: w, h: h, url: dir.appendingPathComponent("\(name)_normal.png"))
        try writePNG(bytes: ao,     w: w, h: h, url: dir.appendingPathComponent("\(name)_ao.png"))
    }

    private func writePNG(bytes: [UInt8], w: Int, h: Int, url: URL) throws {
        var mutable = bytes
        let cs = CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(data: &mutable, width: w, height: h, bitsPerComponent: 8,
                                  bytesPerRow: w * 4, space: cs,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
              let cgImage = ctx.makeImage(),
              let dst = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else {
            throw NSError(domain: "USDZPipeline", code: 1, userInfo: [NSLocalizedDescriptionKey: "Failed to encode PNG \(url.lastPathComponent)"])
        }
        CGImageDestinationAddImage(dst, cgImage, nil)
        guard CGImageDestinationFinalize(dst) else {
            throw NSError(domain: "USDZPipeline", code: 2, userInfo: [NSLocalizedDescriptionKey: "Failed to finalize PNG \(url.lastPathComponent)"])
        }
    }
}

// MARK: - USDA Scene Tree & Writer

final class USDNode {
    let name: String
    var translate: Vec3 = Vec3(x: 0, y: 0, z: 0)
    var rotateXYZ: Vec3 = Vec3(x: 0, y: 0, z: 0) // degrees
    var mesh: MeshData?
    var materialName: String?
    var children: [USDNode] = []

    init(name: String, translate: Vec3 = Vec3(x: 0, y: 0, z: 0), mesh: MeshData? = nil, materialName: String? = nil) {
        self.name = name
        self.translate = translate
        self.mesh = mesh
        self.materialName = materialName
    }
}

enum USDExporter {
    static func fmt(_ v: Float) -> String { String(format: "%.4f", v) }

    static func writeUSDA(root: USDNode, materials: [PBRMaterialSpec], to url: URL) throws {
        var lines: [String] = []
        lines.reserveCapacity(4096)
        lines.append("""
        #usda 1.0
        (
            defaultPrim = "\(root.name)"
            metersPerUnit = 1
            upAxis = "Y"
        )

        def Xform "\(root.name)" (
            kind = "component"
        )
        {
            def Scope "Materials"
            {
        """)

        for mat in materials {
            let mp = "/\(root.name)/Materials/\(mat.name)"
            let emLine = (mat.emissive.0 > 0 || mat.emissive.1 > 0 || mat.emissive.2 > 0)
                ? "                color3f inputs:emissiveColor = (\(fmt(mat.emissive.0)), \(fmt(mat.emissive.1)), \(fmt(mat.emissive.2)))\n"
                : ""
            lines.append("""
                    def Material "\(mat.name)"
                    {
                        token outputs:surface.connect = <\(mp)/PBRShader.outputs:surface>
                        def Shader "PBRShader"
                        {
                            uniform token info:id = "UsdPreviewSurface"
                            color3f inputs:diffuseColor.connect = <\(mp)/AlbedoTex.outputs:rgb>
                            float inputs:roughness.connect = <\(mp)/RoughnessTex.outputs:r>
                            normal3f inputs:normal.connect = <\(mp)/NormalTex.outputs:rgb>
                            float inputs:occlusion.connect = <\(mp)/AOTex.outputs:r>
                            float inputs:metallic = \(fmt(mat.metallic))
            \(emLine)                token outputs:surface
                        }
                        def Shader "STReader"
                        {
                            uniform token info:id = "UsdPrimvarReader_float2"
                            token inputs:varname = "st"
                            float2 outputs:result
                        }
                        def Shader "AlbedoTex"
                        {
                            uniform token info:id = "UsdUVTexture"
                            asset inputs:file = @textures/\(mat.name)_albedo.png@
                            float2 inputs:st.connect = <\(mp)/STReader.outputs:result>
                            token inputs:sourceColorSpace = "sRGB"
                            token inputs:wrapS = "repeat"
                            token inputs:wrapT = "repeat"
                            float3 outputs:rgb
                        }
                        def Shader "RoughnessTex"
                        {
                            uniform token info:id = "UsdUVTexture"
                            asset inputs:file = @textures/\(mat.name)_roughness.png@
                            float2 inputs:st.connect = <\(mp)/STReader.outputs:result>
                            token inputs:sourceColorSpace = "raw"
                            token inputs:wrapS = "repeat"
                            token inputs:wrapT = "repeat"
                            float outputs:r
                        }
                        def Shader "NormalTex"
                        {
                            uniform token info:id = "UsdUVTexture"
                            asset inputs:file = @textures/\(mat.name)_normal.png@
                            float2 inputs:st.connect = <\(mp)/STReader.outputs:result>
                            float4 inputs:bias = (-1, -1, -1, 0)
                            float4 inputs:scale = (2, 2, 2, 1)
                            token inputs:sourceColorSpace = "raw"
                            token inputs:wrapS = "repeat"
                            token inputs:wrapT = "repeat"
                            float3 outputs:rgb
                        }
                        def Shader "AOTex"
                        {
                            uniform token info:id = "UsdUVTexture"
                            asset inputs:file = @textures/\(mat.name)_ao.png@
                            float2 inputs:st.connect = <\(mp)/STReader.outputs:result>
                            token inputs:sourceColorSpace = "raw"
                            token inputs:wrapS = "repeat"
                            token inputs:wrapT = "repeat"
                            float outputs:r
                        }
                    }
            """)
        }
        lines.append("    }")

        func emitNode(_ node: USDNode, indent: String) {
            let hasTransform = (abs(node.translate.x) > 1e-5 || abs(node.translate.y) > 1e-5 || abs(node.translate.z) > 1e-5 ||
                                abs(node.rotateXYZ.x) > 1e-5 || abs(node.rotateXYZ.y) > 1e-5 || abs(node.rotateXYZ.z) > 1e-5)

            if let mesh = node.mesh {
                lines.append("\(indent)def Mesh \"\(node.name)\" (")
                lines.append("\(indent)    prepend apiSchemas = [\"MaterialBindingAPI\"]")
                lines.append("\(indent))")
                lines.append("\(indent){")
                if let mat = node.materialName {
                    lines.append("\(indent)    rel material:binding = </\(root.name)/Materials/\(mat)>")
                }
                if hasTransform {
                    emitTransform(node, indent: indent + "    ")
                }
                let triCount = mesh.indices.count / 3
                let counts = Array(repeating: "3", count: triCount).joined(separator: ", ")
                let idxStr = mesh.indices.map(String.init).joined(separator: ", ")
                let ptsStr = mesh.points.map { "(\(fmt($0.x)), \(fmt($0.y)), \(fmt($0.z)))" }.joined(separator: ", ")
                let nrmStr = mesh.normals.map { "(\(fmt($0.x)), \(fmt($0.y)), \(fmt($0.z)))" }.joined(separator: ", ")
                let uvStr  = mesh.uvs.map { "(\(fmt($0.u)), \(fmt($0.v)))" }.joined(separator: ", ")
                lines.append("\(indent)    uniform token subdivisionScheme = \"none\"")
                lines.append("\(indent)    int[] faceVertexCounts = [\(counts)]")
                lines.append("\(indent)    int[] faceVertexIndices = [\(idxStr)]")
                lines.append("\(indent)    point3f[] points = [\(ptsStr)]")
                lines.append("\(indent)    normal3f[] normals = [\(nrmStr)] (")
                lines.append("\(indent)        interpolation = \"vertex\"")
                lines.append("\(indent)    )")
                lines.append("\(indent)    texCoord2f[] primvars:st = [\(uvStr)] (")
                lines.append("\(indent)        interpolation = \"vertex\"")
                lines.append("\(indent)    )")
                for child in node.children { emitNode(child, indent: indent + "    ") }
                lines.append("\(indent)}")
            } else {
                lines.append("\(indent)def Xform \"\(node.name)\"")
                lines.append("\(indent){")
                if hasTransform {
                    emitTransform(node, indent: indent + "    ")
                }
                for child in node.children { emitNode(child, indent: indent + "    ") }
                lines.append("\(indent)}")
            }
        }

        func emitTransform(_ node: USDNode, indent: String) {
            var ops: [String] = []
            if abs(node.translate.x) > 1e-5 || abs(node.translate.y) > 1e-5 || abs(node.translate.z) > 1e-5 {
                lines.append("\(indent)double3 xformOp:translate = (\(fmt(node.translate.x)), \(fmt(node.translate.y)), \(fmt(node.translate.z)))")
                ops.append("\"xformOp:translate\"")
            }
            if abs(node.rotateXYZ.x) > 1e-5 || abs(node.rotateXYZ.y) > 1e-5 || abs(node.rotateXYZ.z) > 1e-5 {
                lines.append("\(indent)float3 xformOp:rotateXYZ = (\(fmt(node.rotateXYZ.x)), \(fmt(node.rotateXYZ.y)), \(fmt(node.rotateXYZ.z)))")
                ops.append("\"xformOp:rotateXYZ\"")
            }
            if !ops.isEmpty {
                lines.append("\(indent)uniform token[] xformOpOrder = [\(ops.joined(separator: ", "))]")
            }
        }

        for child in root.children {
            emitNode(child, indent: "    ")
        }
        lines.append("}")

        let text = lines.joined(separator: "\n") + "\n"
        try text.write(to: url, atomically: true, encoding: .utf8)
    }

    static func packageUSDZ(stageDir: URL, usdaName: String, outUSDZ: URL) throws {
        if FileManager.default.fileExists(atPath: outUSDZ.path) {
            try FileManager.default.removeItem(at: outUSDZ)
        }
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/usr/bin/usdzip")
        proc.currentDirectoryURL = stageDir
        proc.arguments = ["--arkitAsset", usdaName, outUSDZ.path]
        let pipe = Pipe()
        proc.standardOutput = pipe
        proc.standardError = pipe
        try proc.run()
        proc.waitUntilExit()
        if proc.terminationStatus != 0 {
            let log = String(data: pipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
            throw NSError(domain: "USDZPipeline", code: Int(proc.terminationStatus),
                          userInfo: [NSLocalizedDescriptionKey: "usdzip failed for \(outUSDZ.lastPathComponent): \(log)"])
        }
    }
}

// MARK: - 6 Priority Ancient Đại Việt 3D Assets (Meters, Y-up, Grounded Pivot y = 0)

enum DaiVietAssetFactory {

    // 1. Traditional Tay Son Village House (`house_tay_son.usdz` — ~4.4m x 3.4m x 3.45m)
    static func buildHouseTaySon() -> (USDNode, [PBRMaterialSpec]) {
        let root = USDNode(name: "HouseTaySon")
        let mats: [PBRMaterialSpec] = [
            PBRMaterialSpec(name: "mortar_stone", metallic: 0.02, emissive: (0, 0, 0), textureStyle: .mortarStone),
            PBRMaterialSpec(name: "plaster_wall", metallic: 0.01, emissive: (0, 0, 0), textureStyle: .plasterWall),
            PBRMaterialSpec(name: "ironwood_dark", metallic: 0.04, emissive: (0, 0, 0), textureStyle: .ironwoodDark),
            PBRMaterialSpec(name: "terracotta_roof", metallic: 0.03, emissive: (0, 0, 0), textureStyle: .terracottaRoof),
            PBRMaterialSpec(name: "window_lantern", metallic: 0.02, emissive: (0.48, 0.30, 0.08), textureStyle: .windowLantern),
            PBRMaterialSpec(name: "bronze_armor", metallic: 0.78, emissive: (0, 0, 0), textureStyle: .bronzeArmor)
        ]

        // Stone foundation + 2 beveled entrance steps + column stone bases
        var stone = MeshData()
        stone.append(MeshBuilder.beveledBox(w: 3.85, h: 0.28, d: 3.05, bevel: 0.04, uvScale: 0.8))
        stone.append(MeshBuilder.beveledBox(w: 1.48, h: 0.16, d: 0.44, bevel: 0.03, uvScale: 0.8),
                     translate: Vec3(x: -0.42, y: 0, z: 1.66))
        stone.append(MeshBuilder.beveledBox(w: 1.62, h: 0.08, d: 0.24, bevel: 0.02, uvScale: 0.8),
                     translate: Vec3(x: -0.42, y: 0, z: 1.92))
        let colCoords: [(Float, Float)] = [
            (-1.66, -1.24), (1.66, -1.24), (-1.66, 1.28), (1.66, 1.28), (-0.52, 1.28), (0.58, 1.28)
        ]
        let plinthBase = MeshBuilder.lathe(profile: [(0.14, 0), (0.14, 0.06), (0.11, 0.11), (0.10, 0.13)], segments: 12)
        for (cx, cz) in colCoords {
            stone.append(plinthBase, translate: Vec3(x: cx, y: 0.27, z: cz))
        }
        root.children.append(USDNode(name: "stone_plinth", mesh: stone, materialName: "mortar_stone"))

        // Warm muted lime-plaster 3-bay house body
        var walls = MeshData()
        walls.append(MeshBuilder.beveledBox(w: 3.36, h: 1.72, d: 2.34, bevel: 0.04, uvScale: 0.7),
                     translate: Vec3(x: 0, y: 0.28, z: -0.10))
        root.children.append(USDNode(name: "plaster_walls", mesh: walls, materialName: "plaster_wall"))

        // Deep ironwood structural columns, beams, carved doorway, porch overhang & window mullions
        var wood = MeshData()
        let columnMesh = MeshBuilder.lathe(profile: [(0.088, 0), (0.084, 0.9), (0.076, 1.72)], segments: 14, uvTileV: 2.0)
        for (cx, cz) in colCoords {
            wood.append(columnMesh, translate: Vec3(x: cx, y: 0.36, z: cz))
        }
        // Horizontal tie beams & verandah header
        wood.append(MeshBuilder.beveledBox(w: 3.58, h: 0.14, d: 0.14, bevel: 0.025), translate: Vec3(x: 0, y: 1.96, z: 1.28))
        wood.append(MeshBuilder.beveledBox(w: 3.58, h: 0.14, d: 0.14, bevel: 0.025), translate: Vec3(x: 0, y: 1.96, z: -1.24))
        wood.append(MeshBuilder.beveledBox(w: 0.14, h: 0.14, d: 2.66, bevel: 0.025), translate: Vec3(x: -1.66, y: 1.96, z: 0.02))
        wood.append(MeshBuilder.beveledBox(w: 0.14, h: 0.14, d: 2.66, bevel: 0.025), translate: Vec3(x: 1.66, y: 1.96, z: 0.02))
        // Carved double wooden doorway + threshold + porch awning
        wood.append(MeshBuilder.beveledBox(w: 0.94, h: 1.38, d: 0.10, bevel: 0.02), translate: Vec3(x: -0.44, y: 0.28, z: 1.08))
        wood.append(MeshBuilder.beveledBox(w: 1.36, h: 0.07, d: 0.46, bevel: 0.02), translate: Vec3(x: -0.44, y: 1.74, z: 1.38), rotX: 0.24)
        // Window frame surround
        wood.append(MeshBuilder.beveledBox(w: 0.88, h: 0.08, d: 0.12, bevel: 0.015), translate: Vec3(x: 0.86, y: 0.82, z: 1.09))
        wood.append(MeshBuilder.beveledBox(w: 0.88, h: 0.08, d: 0.12, bevel: 0.015), translate: Vec3(x: 0.86, y: 1.54, z: 1.09))
        root.children.append(USDNode(name: "timber_frame", mesh: wood, materialName: "ironwood_dark"))

        // Backlit rice-paper lattice window (named `window_glow` for night-time lighting control!)
        let winMesh = MeshBuilder.beveledBox(w: 0.78, h: 0.68, d: 0.06, bevel: 0.01, uvScale: 1.0)
        var winPlaced = MeshData()
        winPlaced.append(winMesh, translate: Vec3(x: 0.86, y: 0.88, z: 1.09))
        root.children.append(USDNode(name: "window_glow", mesh: winPlaced, materialName: "window_lantern"))

        // Sweeping curved ancient Vietnamese terracotta roof + rustic water jar
        var roof = MeshBuilder.vietnameseCurvedRoof(
            ridgeHalfW: 1.18, eaveHalfW: 2.26, eaveHalfD: 1.88,
            baseY: 1.98, height: 1.38, eaveUpturn: 0.24
        )
        // Rustic ceramic water jar (`chum nước`) beside the porch
        let jar = MeshBuilder.lathe(profile: [
            (0.14, 0.0), (0.22, 0.14), (0.25, 0.30), (0.21, 0.44), (0.15, 0.50), (0.18, 0.54)
        ], segments: 16)
        roof.append(jar, translate: Vec3(x: -1.36, y: 0.28, z: 1.38))
        root.children.append(USDNode(name: "roof_main", mesh: roof, materialName: "terracotta_roof"))

        // Decorative antique bronze ridge beam + curved upturned dragon-tail finials (`đầu đao`)
        var ridge = MeshData()
        ridge.append(MeshBuilder.beveledBox(w: 2.38, h: 0.11, d: 0.14, bevel: 0.03), translate: Vec3(x: 0, y: 3.32, z: 0))
        for side in [-1.0, 1.0] as [Float] {
            let finial = MeshBuilder.sweptTube(spine: [
                (Vec3(x: side * 1.16, y: 3.36, z: 0), 0.065, 1, 1),
                (Vec3(x: side * 1.32, y: 3.45, z: 0), 0.052, 1, 1),
                (Vec3(x: side * 1.40, y: 3.59, z: 0), 0.032, 1, 1),
                (Vec3(x: side * 1.36, y: 3.68, z: 0), 0.016, 1, 1)
            ], segments: 10)
            ridge.append(finial)
        }
        root.children.append(USDNode(name: "roof_ridge", mesh: ridge, materialName: "bronze_armor"))

        return (root, mats)
    }

    // 2. Ancient Village Banyan & Bamboo (`tree_bamboo_banyan.usdz` — ~4.1m H)
    static func buildTreeBambooBanyan() -> (USDNode, [PBRMaterialSpec]) {
        let root = USDNode(name: "TreeBambooBanyan")
        let mats: [PBRMaterialSpec] = [
            PBRMaterialSpec(name: "banyan_bark", metallic: 0.01, emissive: (0, 0, 0), textureStyle: .banyanBark),
            PBRMaterialSpec(name: "banyan_foliage", metallic: 0.01, emissive: (0, 0, 0), textureStyle: .banyanFoliage),
            PBRMaterialSpec(name: "bamboo_stalk", metallic: 0.03, emissive: (0, 0, 0), textureStyle: .bambooStalk)
        ]

        // Gnarled trunk + flared buttress roots + 3 organic diverging boughs
        var bark = MeshBuilder.sweptTube(spine: [
            (Vec3(x: 0.00, y: 0.00, z: 0.00), 0.36, 1.10, 1.05),
            (Vec3(x: -0.02, y: 0.45, z: 0.02), 0.25, 1.05, 1.00),
            (Vec3(x: 0.03, y: 1.05, z: -0.02), 0.20, 1.00, 1.00),
            (Vec3(x: 0.00, y: 1.68, z: 0.01), 0.16, 1.00, 1.00),
            (Vec3(x: -0.04, y: 2.22, z: 0.00), 0.11, 1.00, 1.00)
        ], segments: 16, uvTileU: 2.0, uvTileV: 2.5)

        // 4 Flared buttress roots gripping the soil cleanly at y = 0
        for i in 0..<4 {
            let ang = Float(i) * (Float.pi * 0.5) + 0.35
            let ca = cos(ang), sa = sin(ang)
            let rootTube = MeshBuilder.sweptTube(spine: [
                (Vec3(x: ca * 0.12, y: 0.54, z: sa * 0.12), 0.12, 1, 1),
                (Vec3(x: ca * 0.36, y: 0.20, z: sa * 0.36), 0.09, 1, 1),
                (Vec3(x: ca * 0.62, y: 0.02, z: sa * 0.62), 0.045, 1, 1)
            ], segments: 10)
            bark.append(rootTube)
        }
        // 3 Sweeping boughs
        let boughs: [(Float, Float, Float)] = [(-0.78, 2.38, 0.28), (0.82, 2.42, -0.22), (0.12, 2.52, -0.68)]
        for (bx, by, bz) in boughs {
            let bough = MeshBuilder.sweptTube(spine: [
                (Vec3(x: 0, y: 1.56, z: 0), 0.12, 1, 1),
                (Vec3(x: bx * 0.55, y: 1.98, z: bz * 0.55), 0.09, 1, 1),
                (Vec3(x: bx, y: by, z: bz), 0.055, 1, 1)
            ], segments: 10)
            bark.append(bough)
        }
        root.children.append(USDNode(name: "trunk_bark", mesh: bark, materialName: "banyan_bark"))

        // Layered sculpted organic foliage canopy (`canopy_group` for gentle sway + seasonal tinting)
        let canopyGroup = USDNode(name: "canopy_group")
        var leaves = MeshData()
        let clusters: [(Vec3, Float, Float, Float, Float)] = [
            (Vec3(x: 0.00, y: 2.75, z: 0.00), 1.18, 0.82, 1.12, 1.1),
            (Vec3(x: -0.78, y: 2.44, z: 0.32), 0.86, 0.64, 0.84, 2.4),
            (Vec3(x: 0.84, y: 2.50, z: -0.24), 0.90, 0.66, 0.86, 3.7),
            (Vec3(x: 0.16, y: 2.58, z: -0.72), 0.78, 0.62, 0.76, 5.1),
            (Vec3(x: -0.24, y: 2.52, z: 0.68), 0.74, 0.58, 0.72, 6.3),
            (Vec3(x: 0.06, y: 3.42, z: 0.04), 0.84, 0.68, 0.80, 7.9)
        ]
        for (pos, rx, ry, rz, seed) in clusters {
            leaves.append(MeshBuilder.organicFoliageBlob(rx: rx, ry: ry, rz: rz, seed: seed), translate: pos)
        }
        canopyGroup.children.append(USDNode(name: "foliage_mesh", mesh: leaves, materialName: "banyan_foliage"))
        root.children.append(canopyGroup)

        // Slender Vietnamese bamboo cluster accent beside the roots
        var bamboo = MeshData()
        let stalks: [(Float, Float, Float, Float, Float)] = [
            (-0.74, -0.44, 2.95, -0.18, -0.06),
            (-0.92, -0.24, 3.35, -0.28, 0.10),
            (-0.62, -0.60, 2.45, -0.10, -0.16)
        ]
        for (sx, sz, h, bendX, bendZ) in stalks {
            let tube = MeshBuilder.sweptTube(spine: [
                (Vec3(x: sx, y: 0.0, z: sz), 0.044, 1, 1),
                (Vec3(x: sx + bendX * 0.25, y: h * 0.35, z: sz + bendZ * 0.25), 0.040, 1, 1),
                (Vec3(x: sx + bendX * 0.62, y: h * 0.72, z: sz + bendZ * 0.62), 0.033, 1, 1),
                (Vec3(x: sx + bendX, y: h, z: sz + bendZ), 0.022, 1, 1)
            ], segments: 10, uvTileV: 2.5)
            bamboo.append(tube)
        }
        root.children.append(USDNode(name: "bamboo_accent", mesh: bamboo, materialName: "bamboo_stalk"))

        return (root, mats)
    }

    // 3. Traditional Ancient Lantern Post (`lantern_prop.usdz` — ~2.45m H)
    static func buildLanternProp() -> (USDNode, [PBRMaterialSpec]) {
        let root = USDNode(name: "LanternProp")
        let mats: [PBRMaterialSpec] = [
            PBRMaterialSpec(name: "mortar_stone", metallic: 0.02, emissive: (0, 0, 0), textureStyle: .mortarStone),
            PBRMaterialSpec(name: "ironwood_dark", metallic: 0.04, emissive: (0, 0, 0), textureStyle: .ironwoodDark),
            PBRMaterialSpec(name: "bronze_armor", metallic: 0.80, emissive: (0, 0, 0), textureStyle: .bronzeArmor),
            PBRMaterialSpec(name: "silk_lantern", metallic: 0.02, emissive: (0.85, 0.42, 0.12), textureStyle: .silkLantern)
        ]

        // Octagonal carved stone base grounded at y = 0
        let stoneBase = MeshBuilder.lathe(profile: [
            (0.24, 0.00), (0.24, 0.14), (0.20, 0.20), (0.16, 0.32), (0.13, 0.36)
        ], segments: 8)
        root.children.append(USDNode(name: "stone_base", mesh: stoneBase, materialName: "mortar_stone"))

        // Tapered beveled timber post + curved bracket arm + tiny decorative roof cap
        var wood = MeshData()
        wood.append(MeshBuilder.beveledBox(w: 0.13, h: 2.02, d: 0.13, bevel: 0.025), translate: Vec3(x: 0, y: 0.34, z: 0))
        wood.append(MeshBuilder.beveledBox(w: 0.56, h: 0.08, d: 0.08, bevel: 0.018), translate: Vec3(x: 0.23, y: 2.18, z: 0))
        wood.append(MeshBuilder.beveledBox(w: 0.28, h: 0.06, d: 0.06, bevel: 0.015), translate: Vec3(x: 0.16, y: 2.04, z: 0), rotZ: 0.62)
        // Small wooden roof finial atop post
        wood.append(MeshBuilder.lathe(profile: [(0.16, 0.0), (0.10, 0.07), (0.02, 0.13)], segments: 4),
                    translate: Vec3(x: 0, y: 2.34, z: 0), rotY: Float.pi * 0.25)
        root.children.append(USDNode(name: "wood_post", mesh: wood, materialName: "ironwood_dark"))

        // Bronze hook & lantern end-caps
        var bronze = MeshData()
        let hook = MeshBuilder.lathe(profile: [(0.014, 0.0), (0.014, 0.14)], segments: 8)
        bronze.append(hook, translate: Vec3(x: 0.44, y: 2.06, z: 0))
        let topCap = MeshBuilder.lathe(profile: [(0.085, 0.0), (0.095, 0.025), (0.065, 0.05)], segments: 14)
        let botCap = MeshBuilder.lathe(profile: [(0.065, 0.0), (0.095, 0.025), (0.085, 0.045)], segments: 14)
        bronze.append(topCap, translate: Vec3(x: 0.44, y: 2.03, z: 0))
        bronze.append(botCap, translate: Vec3(x: 0.44, y: 1.66, z: 0))
        root.children.append(USDNode(name: "bronze_fittings", mesh: bronze, materialName: "bronze_armor"))

        // Ribbed glowing silk lantern (`lantern_glow` node for day/night glow modulation!)
        let silkBody = MeshBuilder.lathe(profile: [
            (0.080, 0.00), (0.135, 0.05), (0.172, 0.13), (0.178, 0.19),
            (0.168, 0.25), (0.130, 0.31), (0.080, 0.35)
        ], segments: 18)
        var lanternMesh = MeshData()
        lanternMesh.append(silkBody, translate: Vec3(x: 0.44, y: 1.69, z: 0))
        // Hanging silk tassel
        let tassel = MeshBuilder.lathe(profile: [(0.024, 0.0), (0.032, 0.06), (0.018, 0.18), (0.012, 0.22)], segments: 10)
        lanternMesh.append(tassel, translate: Vec3(x: 0.44, y: 1.44, z: 0))
        root.children.append(USDNode(name: "lantern_glow", mesh: lanternMesh, materialName: "silk_lantern"))

        return (root, mats)
    }

    // 4. Organic War Horse (`horse_mount.usdz` — ~1.58m H x 2.15m L, articulated legs/neck/tail!)
    static func buildHorseMount() -> (USDNode, [PBRMaterialSpec]) {
        let root = USDNode(name: "HorseMount")
        let mats: [PBRMaterialSpec] = [
            PBRMaterialSpec(name: "horse_coat", metallic: 0.02, emissive: (0, 0, 0), textureStyle: .horseCoat),
            PBRMaterialSpec(name: "horse_mane", metallic: 0.02, emissive: (0, 0, 0), textureStyle: .horseMane),
            PBRMaterialSpec(name: "crimson_brocade", metallic: 0.04, emissive: (0, 0, 0), textureStyle: .crimsonBrocade),
            PBRMaterialSpec(name: "leather_dark", metallic: 0.06, emissive: (0, 0, 0), textureStyle: .leatherDark),
            PBRMaterialSpec(name: "bronze_armor", metallic: 0.82, emissive: (0, 0, 0), textureStyle: .bronzeArmor)
        ]

        // Sculpted horse barrel (chest -> belly -> rounded croup) oriented along +Z forward
        let barrel = MeshBuilder.sweptTube(spine: [
            (Vec3(x: 0, y: 0.86, z: -0.72), 0.14, 1.00, 1.00),
            (Vec3(x: 0, y: 0.90, z: -0.52), 0.30, 0.94, 1.05),
            (Vec3(x: 0, y: 0.86, z: -0.18), 0.29, 0.90, 1.04),
            (Vec3(x: 0, y: 0.85, z: 0.16),  0.28, 0.88, 1.02),
            (Vec3(x: 0, y: 0.90, z: 0.48),  0.32, 0.96, 1.08),
            (Vec3(x: 0, y: 0.88, z: 0.68),  0.17, 0.92, 0.95)
        ], segments: 18, uvTileU: 2.0, uvTileV: 2.0)
        root.children.append(USDNode(name: "coat_body", mesh: barrel, materialName: "horse_coat"))

        // Crimson brocade saddlecloth + sculpted leather saddle + bronze trim
        var cloth = MeshData()
        cloth.append(MeshBuilder.curvedCloth(topW: 0.62, botW: 0.68, length: 0.36, thickness: 0.028, backCurve: 0.04),
                     translate: Vec3(x: 0.28, y: 1.02, z: -0.02), rotY: Float.pi * 0.5, rotZ: -0.18)
        cloth.append(MeshBuilder.curvedCloth(topW: 0.62, botW: 0.68, length: 0.36, thickness: 0.028, backCurve: 0.04),
                     translate: Vec3(x: -0.28, y: 1.02, z: -0.02), rotY: -Float.pi * 0.5, rotZ: 0.18)
        cloth.append(MeshBuilder.beveledBox(w: 0.62, h: 0.07, d: 0.66, bevel: 0.025),
                     translate: Vec3(x: 0, y: 1.08, z: -0.02))
        root.children.append(USDNode(name: "saddle_cloth", mesh: cloth, materialName: "crimson_brocade"))

        var saddle = MeshData()
        saddle.append(MeshBuilder.beveledBox(w: 0.52, h: 0.09, d: 0.46, bevel: 0.03), translate: Vec3(x: 0, y: 1.13, z: -0.02))
        saddle.append(MeshBuilder.beveledBox(w: 0.44, h: 0.12, d: 0.09, bevel: 0.03), translate: Vec3(x: 0, y: 1.18, z: 0.20))
        saddle.append(MeshBuilder.beveledBox(w: 0.46, h: 0.13, d: 0.09, bevel: 0.03), translate: Vec3(x: 0, y: 1.18, z: -0.24))
        // Chest & rump leather harness straps
        saddle.append(MeshBuilder.beveledBox(w: 0.62, h: 0.06, d: 0.06, bevel: 0.015), translate: Vec3(x: 0, y: 0.88, z: 0.64))
        root.children.append(USDNode(name: "saddle_leather", mesh: saddle, materialName: "leather_dark"))

        var bronze = MeshData()
        bronze.append(MeshBuilder.lathe(profile: [(0.07, 0), (0.07, 0.03)], segments: 12),
                      translate: Vec3(x: 0, y: 0.88, z: 0.68), rotX: Float.pi * 0.5)
        for sx in [-0.30, 0.30] as [Float] {
            bronze.append(MeshBuilder.beveledBox(w: 0.03, h: 0.24, d: 0.03, bevel: 0.008), translate: Vec3(x: sx, y: 0.66, z: 0.02))
            bronze.append(MeshBuilder.beveledBox(w: 0.05, h: 0.09, d: 0.11, bevel: 0.012), translate: Vec3(x: sx, y: 0.58, z: 0.02))
        }
        root.children.append(USDNode(name: "saddle_bronze", mesh: bronze, materialName: "bronze_armor"))

        // Articulated Neck + Head + Ears + Mane (`neck_head` pivot at chest)
        let neckHead = USDNode(name: "neck_head", translate: Vec3(x: 0, y: 0.96, z: 0.52))
        var headCoat = MeshBuilder.sweptTube(spine: [
            (Vec3(x: 0, y: -0.02, z: -0.04), 0.21, 0.78, 1.05),
            (Vec3(x: 0, y: 0.22,  z: 0.10),  0.17, 0.72, 1.00),
            (Vec3(x: 0, y: 0.44,  z: 0.22),  0.135, 0.74, 0.96),
            (Vec3(x: 0, y: 0.50,  z: 0.32),  0.13, 0.82, 0.95)
        ], segments: 14)
        // Sculpted muzzle pointing forward & slightly down
        headCoat.append(MeshBuilder.sweptTube(spine: [
            (Vec3(x: 0, y: 0.50, z: 0.28), 0.135, 0.84, 0.96),
            (Vec3(x: 0, y: 0.43, z: 0.46), 0.100, 0.78, 0.90),
            (Vec3(x: 0, y: 0.35, z: 0.62), 0.072, 0.82, 0.88)
        ], segments: 14))
        // Alert pointed ears
        let ear = MeshBuilder.lathe(profile: [(0.036, 0), (0.030, 0.06), (0.012, 0.14), (0.004, 0.16)], segments: 10)
        headCoat.append(ear, translate: Vec3(x: -0.075, y: 0.56, z: 0.28), rotX: 0.18, rotZ: 0.18)
        headCoat.append(ear, translate: Vec3(x:  0.075, y: 0.56, z: 0.28), rotX: 0.18, rotZ: -0.18)
        neckHead.children.append(USDNode(name: "head_coat", mesh: headCoat, materialName: "horse_coat"))

        let mane = MeshBuilder.sweptTube(spine: [
            (Vec3(x: 0, y: 0.08, z: -0.12), 0.065, 0.65, 1.2),
            (Vec3(x: 0, y: 0.28, z: 0.00),  0.075, 0.65, 1.3),
            (Vec3(x: 0, y: 0.48, z: 0.13),  0.065, 0.65, 1.2),
            (Vec3(x: 0, y: 0.60, z: 0.25),  0.042, 0.65, 1.0)
        ], segments: 10)
        neckHead.children.append(USDNode(name: "mane_mesh", mesh: mane, materialName: "horse_mane"))
        root.children.append(neckHead)

        // Articulated Flowing Tail (`tail` pivot at croup)
        let tailNode = USDNode(name: "tail", translate: Vec3(x: 0, y: 0.92, z: -0.70))
        let tailMesh = MeshBuilder.sweptTube(spine: [
            (Vec3(x: 0, y: 0.00, z: 0.00),   0.055, 0.85, 0.85),
            (Vec3(x: 0, y: -0.14, z: -0.12), 0.075, 0.90, 0.95),
            (Vec3(x: 0, y: -0.38, z: -0.18), 0.082, 0.92, 0.95),
            (Vec3(x: 0, y: -0.60, z: -0.14), 0.042, 0.85, 0.85)
        ], segments: 12)
        tailNode.children.append(USDNode(name: "tail_mesh", mesh: tailMesh, materialName: "horse_mane"))
        root.children.append(tailNode)

        // 4 Articulated Tapered Anatomical Legs (`leg_fl`, `leg_fr`, `leg_bl`, `leg_br`) grounded at y = 0.0!
        let legSpecs: [(String, Vec3)] = [
            ("leg_fl", Vec3(x: -0.19, y: 0.76, z: 0.46)),
            ("leg_fr", Vec3(x:  0.19, y: 0.76, z: 0.46)),
            ("leg_bl", Vec3(x: -0.20, y: 0.76, z: -0.46)),
            ("leg_br", Vec3(x:  0.20, y: 0.76, z: -0.46))
        ]
        for (lName, pivot) in legSpecs {
            let isBack = lName.contains("_b")
            let legPivot = USDNode(name: lName, translate: pivot)
            let upper = MeshBuilder.sweptTube(spine: [
                (Vec3(x: 0, y: 0.04, z: 0.00),                   isBack ? 0.115 : 0.095, 0.9, 1.1),
                (Vec3(x: 0, y: -0.24, z: isBack ? -0.05 : 0.01), 0.068, 0.9, 1.0),
                (Vec3(x: 0, y: -0.46, z: isBack ? -0.03 : 0.00), 0.052, 0.9, 1.0),
                (Vec3(x: 0, y: -0.67, z: 0.01),                  0.048, 0.9, 1.0)
            ], segments: 12)
            let hoof = MeshBuilder.lathe(profile: [
                (0.060, -0.76), (0.058, -0.71), (0.048, -0.66)
            ], segments: 12)
            legPivot.children.append(USDNode(name: "\(lName)_coat", mesh: upper, materialName: "horse_coat"))
            legPivot.children.append(USDNode(name: "\(lName)_hoof", mesh: hoof, materialName: "horse_mane"))
            root.children.append(legPivot)
        }

        return (root, mats)
    }

    // 5. Hero Nguyễn Huệ (`hero_nguyen_hue.usdz` — ~1.82m realistic heroic Đại Việt proportions, articulated!)
    static func buildHeroNguyenHue() -> (USDNode, [PBRMaterialSpec]) {
        let root = USDNode(name: "HeroNguyenHue")
        let mats: [PBRMaterialSpec] = [
            PBRMaterialSpec(name: "crimson_brocade", metallic: 0.06, emissive: (0, 0, 0), textureStyle: .crimsonBrocade),
            PBRMaterialSpec(name: "bronze_armor", metallic: 0.84, emissive: (0, 0, 0), textureStyle: .bronzeArmor),
            PBRMaterialSpec(name: "indigo_cloth", metallic: 0.02, emissive: (0, 0, 0), textureStyle: .indigoCloth),
            PBRMaterialSpec(name: "leather_dark", metallic: 0.08, emissive: (0, 0, 0), textureStyle: .leatherDark),
            PBRMaterialSpec(name: "skin_warm", metallic: 0.0, emissive: (0, 0, 0), textureStyle: .skinWarm),
            PBRMaterialSpec(name: "horse_mane", metallic: 0.03, emissive: (0, 0, 0), textureStyle: .horseMane)
        ]

        // Sculpted heroic torso + flowing battle robe skirts
        let torsoCloth = MeshBuilder.lathe(profile: [
            (0.24, 0.56), (0.21, 0.78), (0.17, 0.94), (0.19, 1.08),
            (0.23, 1.28), (0.21, 1.41), (0.09, 1.46)
        ], segments: 18, scaleX: 1.08, scaleZ: 0.72)
        // Neck column
        let neck = MeshBuilder.lathe(profile: [(0.072, 1.42), (0.066, 1.52)], segments: 12)
        root.children.append(USDNode(name: "torso_tunic", mesh: torsoCloth, materialName: "crimson_brocade"))
        root.children.append(USDNode(name: "neck_skin", mesh: neck, materialName: "skin_warm"))

        // Sculpted Đại Việt lamellar bronze cuirass, mirror medallion & belt clasp
        var armor = MeshBuilder.lathe(profile: [
            (0.185, 0.96), (0.205, 1.08), (0.242, 1.26), (0.215, 1.38)
        ], segments: 18, scaleX: 1.12, scaleZ: 0.78)
        // Hộ tâm kính (bronze chest mirror)
        let mirror = MeshBuilder.lathe(profile: [(0.085, 0), (0.085, 0.025), (0.065, 0.036)], segments: 16)
        armor.append(mirror, translate: Vec3(x: 0, y: 1.22, z: 0.17), rotX: Float.pi * 0.5)
        // Belt buckle
        armor.append(MeshBuilder.beveledBox(w: 0.11, h: 0.10, d: 0.05, bevel: 0.02), translate: Vec3(x: 0, y: 0.91, z: 0.165))
        root.children.append(USDNode(name: "torso_armor", mesh: armor, materialName: "bronze_armor"))

        // Leather war belt & side tassets
        var leather = MeshData()
        leather.append(MeshBuilder.lathe(profile: [(0.195, 0.88), (0.202, 0.96), (0.192, 0.98)], segments: 16, scaleX: 1.10, scaleZ: 0.78))
        root.children.append(USDNode(name: "waist_belt", mesh: leather, materialName: "leather_dark"))

        // Articulated Head Pivot (`head_pivot`) — realistic sculpted head + Tây Sơn red headband & topknot
        let headPivot = USDNode(name: "head_pivot", translate: Vec3(x: 0, y: 1.50, z: 0))
        let skull = MeshBuilder.lathe(profile: [
            (0.055, 0.00), (0.098, 0.06), (0.116, 0.14), (0.118, 0.21), (0.098, 0.28), (0.048, 0.31)
        ], segments: 18, scaleX: 0.96, scaleZ: 1.06)
        headPivot.children.append(USDNode(name: "head_skin", mesh: skull, materialName: "skin_warm"))

        var hair = MeshBuilder.lathe(profile: [
            (0.112, 0.16), (0.124, 0.22), (0.106, 0.29), (0.042, 0.325)
        ], segments: 16, scaleX: 1.00, scaleZ: 1.08)
        let topknot = MeshBuilder.lathe(profile: [
            (0.036, 0.31), (0.058, 0.36), (0.046, 0.41), (0.015, 0.43)
        ], segments: 12)
        hair.append(topknot, translate: Vec3(x: 0, y: 0, z: -0.03))
        headPivot.children.append(USDNode(name: "head_hair", mesh: hair, materialName: "horse_mane"))

        // Iconic Tây Sơn crimson warrior headband + trailing sash ribbon
        var band = MeshBuilder.lathe(profile: [(0.120, 0.195), (0.125, 0.235), (0.120, 0.245)], segments: 18, scaleX: 1.02, scaleZ: 1.10)
        band.append(MeshBuilder.curvedCloth(topW: 0.065, botW: 0.048, length: 0.34, thickness: 0.014, backCurve: 0.10),
                    translate: Vec3(x: 0, y: 0.22, z: -0.13))
        headPivot.children.append(USDNode(name: "head_band", mesh: band, materialName: "crimson_brocade"))
        root.children.append(headPivot)

        // Articulated Sweeping Battle Cloak (`cape_pivot`)
        let capePivot = USDNode(name: "cape_pivot", translate: Vec3(x: 0, y: 1.38, z: -0.15))
        let capeMesh = MeshBuilder.curvedCloth(topW: 0.46, botW: 0.68, length: 0.96, thickness: 0.022, backCurve: 0.20)
        capePivot.children.append(USDNode(name: "cape_cloth", mesh: capeMesh, materialName: "crimson_brocade"))
        root.children.append(capePivot)

        // Articulated Left & Right Arms (`arm_left`, `arm_right`) + curved bronze pauldrons + weapon anchor
        for (name, side) in [("arm_left", Float(-1.0)), ("arm_right", Float(1.0))] {
            let armPivot = USDNode(name: name, translate: Vec3(x: side * 0.28, y: 1.34, z: 0))
            let pauldron = MeshBuilder.lathe(profile: [
                (0.115, -0.05), (0.122, 0.01), (0.095, 0.065), (0.035, 0.085)
            ], segments: 14, scaleX: 1.08, scaleZ: 1.18)
            var armBronze = MeshData()
            armBronze.append(pauldron, translate: Vec3(x: side * 0.03, y: 0.01, z: 0), rotZ: -side * 0.24)
            armPivot.children.append(USDNode(name: "\(name)_pauldron", mesh: armBronze, materialName: "bronze_armor"))

            let sleeve = MeshBuilder.lathe(profile: [
                (0.062, -0.28), (0.074, -0.12), (0.078, 0.00)
            ], segments: 12)
            armPivot.children.append(USDNode(name: "\(name)_sleeve", mesh: sleeve, materialName: "crimson_brocade"))

            let bracer = MeshBuilder.lathe(profile: [
                (0.050, -0.52), (0.058, -0.36), (0.062, -0.27)
            ], segments: 12)
            armPivot.children.append(USDNode(name: "\(name)_bracer", mesh: bracer, materialName: "leather_dark"))

            let hand = MeshBuilder.lathe(profile: [
                (0.025, -0.60), (0.044, -0.56), (0.042, -0.51)
            ], segments: 10)
            armPivot.children.append(USDNode(name: "\(name)_hand", mesh: hand, materialName: "skin_warm"))

            if side > 0 {
                armPivot.children.append(USDNode(name: "weapon_anchor", translate: Vec3(x: 0, y: -0.57, z: 0.06)))
            }
            root.children.append(armPivot)
        }

        // Articulated Left & Right Legs (`leg_left`, `leg_right`) grounded cleanly at y = 0.0!
        for (name, side) in [("leg_left", Float(-1.0)), ("leg_right", Float(1.0))] {
            let legPivot = USDNode(name: name, translate: Vec3(x: side * 0.12, y: 0.86, z: 0))
            let thigh = MeshBuilder.lathe(profile: [
                (0.068, -0.44), (0.084, -0.22), (0.094, 0.02)
            ], segments: 12)
            legPivot.children.append(USDNode(name: "\(name)_pants", mesh: thigh, materialName: "indigo_cloth"))

            var boot = MeshBuilder.lathe(profile: [
                (0.062, -0.82), (0.058, -0.64), (0.070, -0.44)
            ], segments: 12)
            boot.append(MeshBuilder.beveledBox(w: 0.125, h: 0.09, d: 0.24, bevel: 0.03),
                        translate: Vec3(x: 0, y: -0.86, z: 0.045))
            legPivot.children.append(USDNode(name: "\(name)_boot", mesh: boot, materialName: "leather_dark"))

            var knee = MeshData()
            knee.append(MeshBuilder.lathe(profile: [(0.052, 0), (0.055, 0.025), (0.035, 0.04)], segments: 10),
                        translate: Vec3(x: 0, y: -0.43, z: 0.055), rotX: Float.pi * 0.5)
            legPivot.children.append(USDNode(name: "\(name)_knee", mesh: knee, materialName: "bronze_armor"))
            root.children.append(legPivot)
        }

        return (root, mats)
    }

    // 6. Ancient Đại Việt Soldier (`npc_soldier.usdz` — ~1.76m realistic proportions, articulated!)
    static func buildNPCSoldier() -> (USDNode, [PBRMaterialSpec]) {
        let root = USDNode(name: "NPCSoldier")
        let mats: [PBRMaterialSpec] = [
            PBRMaterialSpec(name: "indigo_cloth", metallic: 0.02, emissive: (0, 0, 0), textureStyle: .indigoCloth),
            PBRMaterialSpec(name: "leather_dark", metallic: 0.08, emissive: (0, 0, 0), textureStyle: .leatherDark),
            PBRMaterialSpec(name: "dark_iron", metallic: 0.78, emissive: (0, 0, 0), textureStyle: .darkIron),
            PBRMaterialSpec(name: "bronze_armor", metallic: 0.80, emissive: (0, 0, 0), textureStyle: .bronzeArmor),
            PBRMaterialSpec(name: "skin_warm", metallic: 0.0, emissive: (0, 0, 0), textureStyle: .skinWarm)
        ]

        // Quilted military tunic
        let tunic = MeshBuilder.lathe(profile: [
            (0.22, 0.58), (0.19, 0.80), (0.165, 0.92), (0.20, 1.18), (0.19, 1.36), (0.085, 1.42)
        ], segments: 16, scaleX: 1.06, scaleZ: 0.74)
        root.children.append(USDNode(name: "torso_tunic", mesh: tunic, materialName: "indigo_cloth"))

        // Laced leather brigandine vest & waist belt
        let vest = MeshBuilder.lathe(profile: [
            (0.18, 0.90), (0.195, 1.04), (0.215, 1.24), (0.195, 1.34)
        ], segments: 16, scaleX: 1.10, scaleZ: 0.80)
        root.children.append(USDNode(name: "torso_vest", mesh: vest, materialName: "leather_dark"))

        let buckle = MeshBuilder.beveledBox(w: 0.095, h: 0.085, d: 0.045, bevel: 0.015)
        var bucklePlaced = MeshData()
        bucklePlaced.append(buckle, translate: Vec3(x: 0, y: 0.90, z: 0.16))
        root.children.append(USDNode(name: "belt_buckle", mesh: bucklePlaced, materialName: "bronze_armor"))

        // Head + traditional conical-domed Đại Việt iron helmet (`mũ chóp sắt`)
        let headPivot = USDNode(name: "head_pivot", translate: Vec3(x: 0, y: 1.44, z: 0))
        let skull = MeshBuilder.lathe(profile: [
            (0.052, 0.00), (0.094, 0.06), (0.110, 0.14), (0.110, 0.21), (0.088, 0.27), (0.040, 0.30)
        ], segments: 16, scaleX: 0.95, scaleZ: 1.04)
        headPivot.children.append(USDNode(name: "head_skin", mesh: skull, materialName: "skin_warm"))

        let helmet = MeshBuilder.lathe(profile: [
            (0.195, 0.19), (0.155, 0.22), (0.125, 0.28), (0.075, 0.34), (0.022, 0.38)
        ], segments: 18)
        headPivot.children.append(USDNode(name: "helmet_iron", mesh: helmet, materialName: "dark_iron"))

        let finial = MeshBuilder.lathe(profile: [(0.022, 0.37), (0.028, 0.40), (0.008, 0.46)], segments: 10)
        headPivot.children.append(USDNode(name: "helmet_finial", mesh: finial, materialName: "bronze_armor"))
        root.children.append(headPivot)

        // Articulated Arms (`arm_left`, `arm_right`)
        for (name, side) in [("arm_left", Float(-1.0)), ("arm_right", Float(1.0))] {
            let armPivot = USDNode(name: name, translate: Vec3(x: side * 0.25, y: 1.30, z: 0))
            let sleeve = MeshBuilder.lathe(profile: [(0.058, -0.27), (0.068, -0.10), (0.072, 0.01)], segments: 12)
            armPivot.children.append(USDNode(name: "\(name)_sleeve", mesh: sleeve, materialName: "indigo_cloth"))
            let bracer = MeshBuilder.lathe(profile: [(0.048, -0.50), (0.055, -0.34), (0.058, -0.26)], segments: 12)
            armPivot.children.append(USDNode(name: "\(name)_bracer", mesh: bracer, materialName: "leather_dark"))
            let hand = MeshBuilder.lathe(profile: [(0.022, -0.57), (0.040, -0.53), (0.038, -0.49)], segments: 10)
            armPivot.children.append(USDNode(name: "\(name)_hand", mesh: hand, materialName: "skin_warm"))
            if side > 0 {
                armPivot.children.append(USDNode(name: "weapon_anchor", translate: Vec3(x: 0, y: -0.54, z: 0.05)))
            }
            root.children.append(armPivot)
        }

        // Articulated Legs (`leg_left`, `leg_right`) grounded at y = 0.0
        for (name, side) in [("leg_left", Float(-1.0)), ("leg_right", Float(1.0))] {
            let legPivot = USDNode(name: name, translate: Vec3(x: side * 0.11, y: 0.84, z: 0))
            let pants = MeshBuilder.lathe(profile: [(0.064, -0.44), (0.078, -0.22), (0.088, 0.02)], segments: 12)
            legPivot.children.append(USDNode(name: "\(name)_pants", mesh: pants, materialName: "indigo_cloth"))
            var boot = MeshBuilder.lathe(profile: [(0.058, -0.80), (0.055, -0.60), (0.064, -0.43)], segments: 12)
            boot.append(MeshBuilder.beveledBox(w: 0.118, h: 0.085, d: 0.22, bevel: 0.025),
                        translate: Vec3(x: 0, y: -0.84, z: 0.04))
            legPivot.children.append(USDNode(name: "\(name)_boot", mesh: boot, materialName: "leather_dark"))
            root.children.append(legPivot)
        }

        return (root, mats)
    }
}

// MARK: - CLI Entry Point

let args = CommandLine.arguments
let outDirPath = args.count > 1 ? args[1] : "Assets/USDZ"
let outDir = URL(fileURLWithPath: outDirPath, isDirectory: true)
let fm = FileManager.default
try fm.createDirectory(at: outDir, withIntermediateDirectories: true)

let tempRoot = fm.temporaryDirectory.appendingPathComponent("tspv_usdz_build_\(Int(Date().timeIntervalSince1970))", isDirectory: true)
defer { try? fm.removeItem(at: tempRoot) }

let bakery = PBRTextureBakery(texSize: 256)

let jobs: [(fileBase: String, build: () -> (USDNode, [PBRMaterialSpec]))] = [
    ("house_tay_son",      DaiVietAssetFactory.buildHouseTaySon),
    ("tree_bamboo_banyan", DaiVietAssetFactory.buildTreeBambooBanyan),
    ("lantern_prop",       DaiVietAssetFactory.buildLanternProp),
    ("horse_mount",        DaiVietAssetFactory.buildHorseMount),
    ("hero_nguyen_hue",    DaiVietAssetFactory.buildHeroNguyenHue),
    ("npc_soldier",        DaiVietAssetFactory.buildNPCSoldier)
]

for job in jobs {
    let stageDir = tempRoot.appendingPathComponent(job.fileBase, isDirectory: true)
    let texDir = stageDir.appendingPathComponent("textures", isDirectory: true)
    try fm.createDirectory(at: texDir, withIntermediateDirectories: true)

    let (rootNode, materials) = job.build()
    for mat in materials {
        try bakery.bake(style: mat.textureStyle, name: mat.name, into: texDir)
    }
    let usdaName = "\(job.fileBase).usda"
    try USDExporter.writeUSDA(root: rootNode, materials: materials, to: stageDir.appendingPathComponent(usdaName))

    let outUSDZ = outDir.appendingPathComponent("\(job.fileBase).usdz")
    try USDExporter.packageUSDZ(stageDir: stageDir, usdaName: usdaName, outUSDZ: outUSDZ)
    let attrs = try fm.attributesOfItem(atPath: outUSDZ.path)
    let kb = (attrs[.size] as? NSNumber)?.intValue ?? 0
    print("✅ Generated \(outUSDZ.lastPathComponent) (\(kb / 1024) KB)")
}
print("🎉 All 6 USDZ assets built successfully into \(outDir.path)")
