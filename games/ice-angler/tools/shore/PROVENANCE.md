# Ice Angler shoreline

The [Frozen Shoreline](https://www.meshy.ai/posts/01a262e2-9305-7726-9687-d5fcfc8184e1) by gnocchini2 was acquired from the Meshy community. The project lead checked the listing in a browser and verified its CC0 license before use. The original GLB had 1,790,794 triangles, 67,262,144 bytes and SHA-256 `56525fc8f6cb29723d4c97463b74db3464211d3cb3e982d729e2093df8bbfccd`. No new Meshy generation was used.

From the Ice Angler directory, rebuild with Blender 5.2 and the verified source file.

```powershell
blender -b --factory-startup --python-exit-code 1 --python tools/shore/prepare_bank.py -- "PATH_TO_ORIGINAL.glb"
```

The master file is kept outside the repository. Only the optimized runtime mesh is included. The diorama's other components are original Godot geometry and shaders authored for Ice Angler. The silhouetted tree tiers use two procedurally built spruce meshes, the ridges use seeded faceted terrain, and the timber lodge uses batched beams, luminous windows and a drifting smoke shader. The sky and atmospheric shading are procedural. The approved concept image is a reference and is never shown as the playable background.


The optimized `assets/shore/frozen_shoreline.glb` has 2,990 triangles, a single surface and 512×512 base-color, metallic-roughness and normal maps, totalling 292,700 bytes. The source is a vertical relief tile. Four differently tilted patches share one MultiMesh draw, with their back faces and square edges embedded in drifts. An isolated Godot 4.7 Compatibility render at 1440×810 measured 22 draw calls for the complete background and a test ice plane, including shadow passes. This measurement excludes players, gear and UI.
