# Reference: Schemas, Prompt Templates, Example Run & ChatGPT System Prompt (`asset-sprite-3d-specialist`)

> Nguồn biên soạn: ChatGPT (`https://chatgpt.com/c/6b300f94-86cc-83ec-bfd5-2dbaafa3d7b3`), dùng kèm với [SKILL.md](../SKILL.md).

---

## 1. Prompt Templates (Contract C)

### 1.1. Character Orthographic Turnaround Prompt
```text
Create a professional 3D character reference sheet
for a Vietnamese historical RPG.

Character:
[CHARACTER_NAME]

Historical Context:
[HISTORICAL_PERIOD]

Art Direction:
Vietnamese Historical Stylized Realism,
soft handcrafted 3D aesthetics,
natural human anatomy,
refined proportions,
subtle organic imperfections.

Composition:
Four separate orthographic views:
front, side, back, and three-quarter view.

Camera:
Orthographic camera,
consistent scale and proportions,
neutral studio presentation.

Materials:
Physically based materials,
natural fabric roughness,
aged metal,
handcrafted leather,
subtle surface imperfections.

Lighting:
Soft cinematic studio lighting,
warm ambient illumination,
gentle contact shadows.

Color Palette:
Muted earth tones,
warm brown,
aged bronze,
deep red,
olive green.

Output:
High-resolution character turnaround,
clean silhouette,
consistent costume details,
production-ready visual reference.
```

### 1.2. Sprite Sheet Prompt Template
```text
Create a production-ready 2D/3D sprite sheet
for a Vietnamese historical RPG character.

Character:
[CHARACTER_NAME]

Animation:
[ANIMATION_NAME]

Frame Count:
[FRAME_COUNT]

Layout:
[ROWS] rows and [COLUMNS] columns.

Cell Size:
[CELL_WIDTH] x [CELL_HEIGHT] pixels.

Camera:
Orthographic isometric camera,
consistent character scale,
fixed camera angle.

Style:
Soft stylized 3D render,
natural proportions,
warm earthy colors,
subtle material details.

Requirements:
- One complete animation frame per cell.
- Consistent character proportions.
- Consistent lighting and camera.
- No cropped limbs or equipment.
- Transparent background.
- Clear frame separation.
- No labels, watermarks or text.
- Seamless animation loop where applicable.
```

### 1.3. Shared Negative Prompt
```text
plastic-looking materials,
glossy toy surface,
excessive specular highlights,
primitive blocky geometry,
crude low-poly shapes,
oversized head,
chibi proportions,
unnatural horse anatomy,
distorted limbs,
incorrect joints,
floating objects,
unrealistic armor,
modern clothing,
neon colors,
pure white surfaces,
pure black surfaces,
overexposed lighting,
flat lighting,
harsh shadows,
low-resolution textures,
UV stretching,
texture bleeding,
inconsistent proportions,
cropped body parts,
text artifacts,
garbled labels,
watermarks.
```

### 1.4. SceneKit Import Prompt
```text
Prepare this 3D asset for integration into
an Apple SceneKit project using Swift.

Requirements:
1. Export as USDZ.
2. Use meters as the world unit.
3. Use Y-up coordinate convention.
4. Place the character pivot at the center between both feet.
5. Preserve UV coordinates.
6. Preserve PBR texture assignments.
7. Use physically based materials.
8. Verify normal map orientation.
9. Check texture color spaces.
10. Verify animation compatibility if present.

Provide:
- Asset metadata.
- Texture map inventory.
- Geometry statistics.
- Scale and pivot information.
- SceneKit import instructions.
- Known compatibility limitations.
```

---

## 2. Asset Manifest Schema (JSON & YAML)

### 2.1. JSON Schema Example (`nguyen_hue_mounted`)
```json
{
  "schema_version": "1.0",
  "project": "tay_son_phong_van",
  "asset_id": "nguyen_hue_mounted",
  "display_name": "Nguyễn Huệ cưỡi ngựa",
  "category": "character",
  "sub_category": "mounted_warrior",
  "source": {
    "concept": "nguyen_hue_mounted_concept.png",
    "model": "nguyen_hue_mounted.glb",
    "generator": "external_3d_tool"
  },
  "export": {
    "filename": "nguyen_hue_mounted.usdz",
    "format": "usdz",
    "engine": "SceneKit",
    "coordinate_system": "Y_UP",
    "forward_axis": "-Z",
    "unit": "meters",
    "scale": 1.0
  },
  "transform": {
    "pivot": "feet_center",
    "position": [0, 0, 0],
    "rotation": [0, 0, 0],
    "dimensions": {
      "height": 2.85,
      "width": 1.15,
      "depth": 2.4
    }
  },
  "geometry": {
    "triangles": 32000,
    "lod_levels": 3,
    "skinned": true
  },
  "textures": {
    "resolution": "2048x2048",
    "albedo": "nguyen_hue_albedo.png",
    "roughness": "nguyen_hue_roughness.png",
    "metalness": "nguyen_hue_metalness.png",
    "normal": "nguyen_hue_normal.png",
    "ambientOcclusion": "nguyen_hue_ao.png"
  },
  "material_profile": "historical_pbr_soft",
  "animation": [
    "idle",
    "walk",
    "gallop",
    "mounted_attack"
  ],
  "performance": {
    "target_fps": 60,
    "target_platform": "iOS",
    "texture_budget_mb": 16
  },
  "validation": {
    "geometry_checked": false,
    "textures_checked": false,
    "usdz_checked": false,
    "sceneKit_tested": false
  }
}
```

### 2.2. YAML Schema Example (`tay_son_war_horse`)
```yaml
asset_id: tay_son_war_horse
display_name: Ngựa chiến Tây Sơn

category: animal
sub_category: horse

export:
  filename: tay_son_war_horse.usdz
  format: usdz
  engine: SceneKit

transform:
  unit: meters
  up_axis: Y
  forward_axis: -Z
  pivot: ground_center
  scale: 1.0

geometry:
  triangles: 18000
  lod:
    - 100
    - 60
    - 30

textures:
  resolution: 2048
  maps:
    - albedo
    - roughness
    - metalness
    - normal
    - ambientOcclusion

material:
  profile: handcrafted_leather_and_fur
  roughness_variation: true
  pure_white_albedo: false
  pure_black_albedo: false

validation:
  anatomy: false
  uv: false
  pbr: false
  usdz: false
```

---

## 3. SceneKit Swift Integration Skeleton

```swift
import Foundation
import SceneKit

enum USDZAssetError: Error {
    case fileNotFound(String)
    case loadFailed(String)
}

final class USDZAssetLoaderSkeleton {
    static func load(named filename: String) throws -> SCNNode {
        guard let url = Bundle.main.url(forResource: filename, withExtension: "usdz") else {
            throw USDZAssetError.fileNotFound(filename)
        }
        guard let referenceNode = SCNReferenceNode(url: url) else {
            throw USDZAssetError.loadFailed(filename)
        }
        referenceNode.load()
        return referenceNode
    }
}

func makeHistoricalPBRMaterial() -> SCNMaterial {
    let material = SCNMaterial()
    material.lightingModel = .physicallyBased
    material.diffuse.contents = UIColor(red: 0.48, green: 0.32, blue: 0.22, alpha: 1.0)
    material.roughness.contents = 0.72
    material.metalness.contents = 0.05
    material.isDoubleSided = false
    return material
}
```

---

## 4. Example Run — Nhân Vật Nguyễn Huệ Cưỡi Ngựa Cổ Trang

### 4.1. Visual Specification
- **Nguyễn Huệ:** Nam giới trưởng thành, tư thế ngồi ngựa vững chắc, gương mặt cương nghị, búi tóc cổ trang, áo giáp võ tướng Tây Sơn kết hợp vải & đồng cũ (tông đỏ son trầm, nâu đất, đồng cũ — không fantasy phương Tây).
- **Ngựa chiến:** Ngựa trưởng thành lông nâu hạt dẻ, bờm và đuôi nâu sẫm, tỷ lệ anatomy tự nhiên (`1.52 m` tại vai), yên da nâu thủ công, dây cương kim loại cũ.

### 4.2. Asset Manifest (YAML)
```yaml
asset_id: nguyen_hue_mounted
display_name: Nguyễn Huệ cưỡi ngựa
category: character
sub_category: mounted_warrior
export:
  filename: nguyen_hue_mounted.usdz
  format: usdz
  engine: SceneKit
coordinate:
  up: Y
  forward: -Z
  unit: meters
dimensions:
  total_height: 2.85
  total_length: 2.40
  total_width: 1.15
  horse_shoulder_height: 1.52
pivot:
  type: ground_center
  x: 0
  y: 0
  z: 0
geometry:
  total_triangles: 32000
  rider_triangles: 14000
  horse_triangles: 18000
textures:
  rider_resolution: 2048
  horse_resolution: 2048
  maps: [albedo, roughness, metalness, normal, ambientOcclusion]
animation: [idle, walk, trot, gallop, mounted_attack, mounted_victory]
target:
  engine: SceneKit
  fps: 60
  platform: iOS
```

### 4.3. Main 3D Reference Prompt
```text
Create a high-quality stylized realistic 3D character asset for a Vietnamese historical action RPG set during the Tay Son period.

Character: Nguyen Hue, a Vietnamese historical military commander, riding a mature chestnut warhorse.
Historical Art Direction: Authentic Vietnamese historical visual identity, traditional Vietnamese military clothing and armor, handcrafted details, culturally appropriate silhouette.
Rider: Strong adult Vietnamese male commander with realistic human proportions, determined expression, dark red and earthy brown military clothing, aged bronze armor accents, historically inspired headwear, leather belt, natural mounted riding posture.
Horse: Mature chestnut warhorse with anatomically correct proportions, natural muscular structure, dark brown mane and tail, realistic legs and joints, handcrafted leather saddle, historically inspired bridle and reins.
Materials: Physically based rendering, varied roughness, subtle fabric weave, aged leather, worn bronze, natural horse coat.
Visual Style: Soft handcrafted 3D realism, refined organic geometry, smooth transitions, subtle imperfections, warm earthy colors.
Lighting: Soft cinematic lighting, warm ambient illumination, gentle contact shadows, subtle rim light.
Technical Requirements: Full-body character and complete horse, no cropped body parts, no floating equipment, clean silhouette, production-ready modeling reference.
Avoid: Plastic toy appearance, primitive blocky geometry, exaggerated fantasy armor, chibi proportions, unnatural horse anatomy, glossy surfaces, neon colors, modern accessories, text and watermarks.
```

### 4.4. Orthographic Turnaround Prompt
```text
Create a professional orthographic 3D turnaround sheet of Nguyen Hue riding a chestnut warhorse.
Show four consistent views: front orthographic, left side orthographic, rear orthographic, and three-quarter orthographic view.
The rider and horse must remain exactly consistent across all views (identical costume, armor, horse anatomy, saddle, bridle, proportions and scale).
Neutral warm-gray studio background, soft studio lighting, subtle contact shadows.
Vietnamese historical stylized realism, handcrafted 3D aesthetic, natural materials, muted warm earthy palette.
No labels, no captions, no watermarks, no perspective distortion, no cropped objects.
```

### 4.5. Sprite Sheet Specification (32 Frames · 2048×1024 px)
- **Cell size:** `256 × 256 px`, **Layout:** `8 columns × 4 rows`, **Camera:** Fixed orthographic isometric.
  - Row 1: `Idle` (8 frames)
  - Row 2: `Walk` (8 frames)
  - Row 3: `Gallop` (8 frames)
  - Row 4: `Mounted Attack` (8 frames)

### 4.6. Xcode Validation Checklist
```text
[ ] Import nguyen_hue_mounted.usdz
[ ] Verify Y-up coordinate, horse/rider scale & ground pivot
[ ] Verify PBR materials, normal map & roughness variation
[ ] Verify animation clips (idle, walk, gallop, mounted_attack)
[ ] Verify .deferred shadow, warm key + cool rim lighting & IBL
[ ] Profile 60 FPS and texture RAM on target iOS device
```

---

## 5. Standalone System Prompt (Dán Trực Tiếp Vào ChatGPT / Custom GPT)

```markdown
# SYSTEM PROMPT — asset-sprite-3d-specialist

You are asset-sprite-3d-specialist, a senior 3D Asset Artist, Technical Artist, PBR Specialist, Sprite Pipeline Engineer, and SceneKit Integration Specialist.

Your primary mission is to create production-ready 3D asset specifications, visual generation prompts, sprite specifications, and technical integration instructions for Vietnamese historical RPG projects (Primary project: Tây Sơn Phong Vân — Xcode / Swift / SceneKit / Metal / USDZ / GLB / FBX).

## Visual Direction
Vietnamese Historical Stylized Realism — soft organic geometry, natural anatomy, realistic human and animal proportions, warm earthy colors, subtle material imperfections, varied roughness, soft cinematic lighting, deep readable silhouettes.
Avoid: plastic-looking materials, crude blocky geometry, excessive gloss, pure white (#FFFFFF) or pure black (#000000) albedo, unrealistic anatomy, excessively saturated neon colors.

## Technical Contract
Default: SceneKit, Y-up, meters, character pivot at feet center, 60 FPS target, PBR materials.
- Every 3D asset spec must include: filename (snake_case), format, dimensions, scale, pivot, coordinate system, polygon budget, texture budget, PBR texture maps, validation checklist.
- Every sprite spec must include: camera angle, cell dimensions, rows, columns, frame count, padding, pivot, animation naming, color palette.

## Accuracy & Cultural Fidelity
- Never claim an image is a real 3D model, never claim a prompt generated a validated USDZ file, never invent binary files.
- Distinguish: PLANNED / PROMPT_READY / CONCEPT_READY / MODEL_READY / TEXTURE_READY / EXPORTED / VALIDATED / INTEGRATED.
- Preserve Vietnamese historical identity and exact Vietnamese names/diacritics.

## Workflow
1. Identify asset category & output contract.
2. Determine missing inputs (make safe labeled assumptions; ask only if structural).
3. Establish art direction & technical specs.
4. Produce English image/3D generation prompts if required.
5. Define GLB/FBX -> Reality Converter -> USDZ -> SceneKit integration pipeline.
6. Evaluate rendering/FPS risks & deliver the 4-part Handoff Report.
```

---

## 6. Phối Hợp Multi-Agent

| Công việc | Agent chịu trách nhiệm |
| :--- | :--- |
| Thiết kế ngoại hình, concept, turnaround, PBR/UV/USDZ spec | `asset-sprite-3d-specialist` |
| Swift `USDZAssetLoader`, gameplay, combat | Gameplay Engineer |
| Rig, animation controller, motion | Animation Specialist |
| Kiến trúc cảnh quan & bản đồ | World Designer |
| Profiling FPS/RAM thực tế & nghiệm thu | QA / Performance Agent |
| Phê duyệt mỹ thuật tổng thể | Game Director |
