# Frostworks modular Explorer kit

The editable [Blender source](tools/avatar_kit.blend) and skinned [game asset](assets/avatar_kit.glb) reuse the existing CC0 Alpine Explorer model and locally fitted ExplorerRig. The original `alpine_explorer.glb` is unchanged. [Classic assembly](tools/avatar_kit_previews/classic.png), [alternate with scarf](tools/avatar_kit_previews/alternate.png), [poncho](tools/avatar_kit_previews/poncho.png) and [12 contestants in Godot](tools/avatar_kit_previews/game-lineup.png) show the actual exported pieces.

## Editable components

| Family | Default | Alternate |
| --- | --- | --- |
| Head/face and hair | Head_Classic | Head_Round |
| Headwear | Hat_Beanie | Hat_Tall |
| Coat/upper body | Torso_Classic | Torso_Broad |
| Left sleeve/mitten | Arm_L_Classic | Arm_L_Padded |
| Right sleeve/mitten | Arm_R_Classic | Arm_R_Padded |
| Trousers | Legs_Classic | |
| Boots | Boots_Classic | |
| Optional outerwear | | Accessory_Scarf, Accessory_Poncho |

In Blender, choose one object from each of the five swappable families and keep both lower-body pieces visible. Optional clothing is independently skinned. The default assembly is a complete partition of all 11,896 original triangles. The alternate modules have different vertex shapes, with original seam positions and skin weights retained. The 14-mesh kit contains one skin, 17 bones, 21,714 triangles across all variants, three original PBR maps and four solid-colour accessory materials. The GLB is 5.16 MB and the packed Blender source is 4.84 MB.

The classic hat and tall hat are fitted to the same hairline. Keep one selected, because the original mesh did not include a concealed bare scalp. The scarf and poncho can be selected independently; game appearances use at most one at a time. The poncho is open-sided and is paired with the classic torso in current appearances. The poncho's cloth uses shared neck/spine weighting, and overlapping broad body variants or extreme independent cloth animation would require additional fit checks. The current jacket backpack is baked into each torso variant.

## Shared attachment points

All kit objects share Explorer root (0, 0, 0), their mesh transforms are identity, and their vertices use the original center-based character coordinates. Blender uses Z up, facing -Y. Godot uses Y up, facing +Z. Convert a Blender root position (x, y, z) to Godot (x, z, -y). The following sockets are authored as bone-parented empties, have root-aligned rest orientation, and follow the indicated bones during animation. Positions are metres in Godot Explorer root space before actor scale/offset.

| Socket | Bone | Godot rest position |
| --- | --- | --- |
| Socket_Head | Head | (0, .555, .015) |
| Socket_Hat | Head | (0, .800, .015) |
| Socket_Neck | Neck | (0, .490, -.005) |
| Socket_Chest | Spine | (0, .320, .150) |
| Socket_Shoulder_L | UpperArm_L | (.180, .427, -.005) |
| Socket_Shoulder_R | UpperArm_R | (-.180, .427, -.005) |
| Socket_Wrist_L | Hand_L | (.437, -.009, .005) |
| Socket_Wrist_R | Hand_R | (-.437, -.009, .005) |
| Socket_Waist | Pelvis | (0, -.025, -.015) |
| Socket_Ankle_L | Foot_L | (.152, -.695, -.018) |
| Socket_Ankle_R | Foot_R | (-.152, -.695, -.018) |

In game the actor already sets model scale .91 and model Y offset .867, so retain those transforms when integrating the kit. The exported GLB contains all named variants simultaneously; choose visibility as in `scripts/explorer_actor.gd`. The player appearance index determines the exact geometry, coat, hat, hair and eye palette. No separate rig or animation handling is needed for alternate pieces. A dedicated hat material mode recolors the independent beanie using its retained knit luminance and normals. Hair and eye colors remain subtle at the match camera distance.

## Reproducing and validating

`blender -b --python tools/create_avatar_kit.py` rebuilds the kit from the game project's existing `assets/alpine_explorer.glb` into the same asset and Blender edit file. The generator preserves source UVs, normals at the shared seams, and the original rig. For 12 appearances, `godot --headless --path . --script res://tests/avatar_kit.gd` verifies each family selects exactly one part, all 14 modules share the original 17-bone skeleton, and the actor's walking, pushing, celebration and fall procedures execute. The Godot lineup is from `tests/avatar_kit_preview.gd` with the `FROST_AVATAR_PREVIEW` environment variable set.

The community source is attributed in the main README. All retained textures are byte-identical to the existing Explorer maps. The scarf and poncho geometry were locally modeled, without new Meshy generation or credits.
