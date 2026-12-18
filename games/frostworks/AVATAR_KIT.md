# Frostworks modular Explorer kit

The editable [Blender source](tools/avatar_kit.blend) and skinned [game asset](assets/avatar_kit.glb) combine the CC0 Alpine and Young Explorer models on the locally fitted ExplorerRig. The original `alpine_explorer.glb` is unchanged. [Classic assembly](tools/avatar_kit_previews/classic.png), [alternate with scarf](tools/avatar_kit_previews/alternate.png), [poncho](tools/avatar_kit_previews/poncho.png) and [12 contestants in Godot](tools/avatar_kit_previews/game-lineup.png) show the actual exported pieces.

## Editable components

| Family | Default | Alternate |
| --- | --- | --- |
| Head/face and hair | Head_Classic | Head_Round |
| Alpine headwear | Hat_Beanie | Hat_Tall |
| Young Explorer face | Head_Scout | Head_Summit |
| Young Explorer hair | Hair_Spiky | Hair_Cropped, Hair_Swept |
| Young Explorer headwear | Bare crown | Hat_Harbour, Hat_Pilot over Hair_Cropped |
| Young Explorer neck | Accessory_Gaiter | Required with either Young Explorer face |
| Coat/upper body | Torso_Classic | Torso_Broad |
| Left sleeve/mitten | Arm_L_Classic | Arm_L_Padded |
| Right sleeve/mitten | Arm_R_Classic | Arm_R_Padded |
| Trousers | Legs_Classic | |
| Boots | Boots_Classic | |
| Optional outerwear | | Accessory_Scarf, Accessory_Poncho |

In Blender, choose one object from each of the five swappable families and keep both lower-body pieces visible. Optional clothing is independently skinned. The default assembly is a complete partition of all 11,896 original triangles. The alternate modules have different vertex shapes, with original seam positions and skin weights retained. The 22-mesh kit contains one skin, 17 bones, 11 sockets, 37,902 triangles across all variants and two sets of three 1K PBR maps. Only 11,896–17,338 triangles are visible on a single builder. The GLB is 9.48 MB and the Blender source is 8.68 MB.

On the Alpine face only, the classic hat and tall hat are fitted to the same hairline. Keep one selected, because the original mesh did not include a concealed bare scalp. The scarf and poncho can be selected independently; game appearances use at most one at a time. The poncho is open-sided and is paired with the classic torso in current appearances. The poncho's cloth uses shared neck/spine weighting, and overlapping broad body variants or extreme independent cloth animation would require additional fit checks. The current jacket backpack is baked into each torso variant.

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

## Selecting a builder

Press **B** or use the Builder button in practice. The selection stays through the practice reveal and retry. Reopening the game starts at the default. Online appearances follow the player ID order through the finale. Each Scout uses the knit gaiter and exactly one independently modeled hair mesh. Use the cropped crown under both new caps. Keep all the Alpine torso, trouser, boot and sleeve selections on their original rig. The original Alpine hair and eye palette shader does not recolor the Scout portrait atlas.

Compare the same yard camera with [Alpine](tools/avatar_kit_previews/alpine.jpg), [spiky](tools/avatar_kit_previews/builder-02.jpg), [swept](tools/avatar_kit_previews/builder-04.jpg) and [cropped](tools/avatar_kit_previews/builder-07.jpg) hair. The [rolling](tools/avatar_kit_previews/rolling.jpg), [walking](tools/avatar_kit_previews/walking.jpg), [celebration](tools/avatar_kit_previews/celebrate.jpg) and [staged four-player fall](tools/avatar_kit_previews/falling.jpg) use the production cameras. In the staged fall the actor descends before the opening reaches both feet. The timing still needs adjustment.

## Reproducing and validating

Run `blender -b -t 5 --python-exit-code 1 --python tools/create_avatar_kit.py -- --kit-only` in this folder. The generator calls `tools/winter_scout.py` on the optimized CC0 candidate. It preserves the common hairline and UVs, removes 75 disconnected green hood triangles and fits a graphite knit collar weighted across the spine, neck and head. Reimport with Godot 4.7 after regenerating.

Run `godot --headless --script res://tests/avatar_kit.gd` for the 12 geometry combinations, sockets, shared skeleton, resting boot contact and pose checks. In a fresh APPDATA containing `scout-godot-appdata`, run `godot --headless --fixed-fps 60 --script res://tests/avatar_yard.gd`. This stages ball positions and a four-entry result, drives practice input, checks the shooting camera, retry appearance, online selection lock, raised arm and the eliminating platform. For pictures, omit `--headless` and set `FROST_SCOUT_SHOTS` to an existing directory. The yard regression passed headless and rendered at 1600 × 900. The lineup comes from `tests/avatar_kit_preview.gd` with an absolute PNG path in `FROST_AVATAR_PREVIEW`. Physical phone performance remains unverified.
