---
name: game-asset-pipeline
description: 3D vehicle and circuit assets, PBR materials, texture budgets, import settings, LOD, mesh optimization, and strict asset licensing.
---

# Game Asset Pipeline

## Licensing Gate
- Every imported asset MUST have a verified license (prefer CC0 / permissive) recorded in `docs/asset_licenses/ASSET_MANIFEST.md` before use.
- Never fabricate licenses, permissions, or asset provenance.
- Do not import copyrighted vehicle brands or logos without permission.

## Technical Standards
- Preferred 3D format: `GLB` / `glTF` with ETC2/ASTC VRAM compression enabled.
- Shared vehicle socket convention: chassis root, 4 wheel pivots (`FL`, `FR`, `RL`, `RR`), hood/cockpit/bumper camera anchors, and brake-light material slot.

## Verification Checklist
- [ ] License manifest entry exists for every external or procedural asset.
- [ ] Materials compatible with `GL Compatibility` renderer on Android.
