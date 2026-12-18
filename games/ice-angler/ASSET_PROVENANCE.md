# Ice Angler asset register

## Verified fish sources

Checked on December 17, 2026 before making the game copies. The source checkpoint is Northern-Frontier-Assets commit `b323eaf9ce074ae85c3917f3aecbf8369cec6b1f`, under `Northern_Frontier_Chapter1/assets/creatures`. [Meshy's licensing guidance](https://help.meshy.ai/en/articles/10225410-what-are-the-community-guidelines-for-meshy) places published community 3D models under [CC0](https://creativecommons.org/publicdomain/zero/1.0/), which permits modification and commercial use. This applies to models and embedded materials. No separate reference images are included.

| Game copy | Model and author | License evidence | Original SHA-256 |
| --- | --- | --- | --- |
| `fish/northern_pike.glb` | [Northern Pike](https://www.meshy.ai/posts/northern-pike-01a1e73b-c63f-7148-9f98-eee7a79c620a), ZNMediaProductions | Public community listing and Northern Frontier's catalog identify this as CC0. The original has 123,900 triangles and 69,629 vertices. | `e75e091195b954975b25d06c685eef4ecb7b31fac5bc185338506a0cb914a657` |
| `fish/brook_trout.glb` | [Brook trout](https://www.meshy.ai/es/posts/brook-trout-01a1daa0-3e97-74e2-80b2-5cecbe89d901), lkubasik90 | CC0 explicitly displayed on the Spanish edition of the source listing. Its 214,110 triangles and 118,444 vertices match the local file. | `37bdc1f805a2d27b5407c46d32ec65d41ed04376fb8c005857d59ee4900a5887` |


## Approved Northern Frontier cast

The owner explicitly confirmed commercial Ice Angler reuse on December 17, 2026. The source project documents 53 approved NPC models numbered 03–55, in addition to Ryan and the Elder. The five selected identities come from the same checkpoint under `Northern_Frontier_Chapter1/assets/characters/cast` with roles in `region/population_cast.json`. They remain first-party project assets under the owner's permission. No CC0 designation is claimed for the characters.

| Identity | Existing role | Copy |
| --- | --- | --- |
| 12 | Derby racer 1 | `anglers/npc_12.glb` |
| 32 | Mail-sled driver | `anglers/npc_32.glb` |
| 38 | Kennel tender | `anglers/npc_38.glb` |
| 48 | Skijor guide | `anglers/npc_48.glb` |
| 54 | Trail-flag checker | `anglers/npc_54.glb` |

Selection preserves distinct existing faces, ages, hair, parkas and body shapes. The roster records roles and locations, without cultural self-identifications. No ethnicity or cultural biography is inferred from a model's appearance.

## Preparation and checks

Run these commands in the Ice Angler game directory with Blender 5.2, Godot 4.7 and a separate Godot test profile. Replace `PATH_TO_NF_CHAPTER1` with the path to the verified Northern Frontier game. The Blender scripts check source hashes before processing each asset.

```powershell
blender -b --factory-startup --python-exit-code 1 --python tools/assets/prepare_fish.py -- PATH_TO_NF_CHAPTER1
blender -b --factory-startup --python-exit-code 1 --python tools/assets/seat_anglers.py -- PATH_TO_NF_CHAPTER1 assets/anglers
godot --headless --script res://tools/assets/check_assets.gd
```

The pike and brook trout have 7,000 and 6,999 triangles respectively. Each fish is one metre long, centered with its nose pointing along +Z. Scale uniformly to the gameplay length. Both use 512 px PBR maps.

The anglers retain their original wardrobe, skin and face textures. Blender poses the shared source rigs, fits the coat hems to a 44 cm seat and bakes each seated pose to one static mesh with one material. The original rigs are unchanged. The runtime copies have 15,496–15,500 triangles each with a 1K albedo map. Their origin is on the ice below the hips, with forward along +Z. The five characters and two fish total 4,118,768 bytes of GLB data. A static bake cuts skinning work and keeps the hands fixed. It does not supply individual finger or elbow animation.

Godot 4.7 on the Compatibility renderer was used to compare front, side and three-quarter seated poses against a 44 cm test seat and rod. The source asset test checks the game copies for floor, grip and seat contact, fish length and centering, albedo, map dimensions, triangle counts and one surface per mesh. It passed for all five characters and four fish. Godot also rendered the complete chair, basket, rod and cast assembly plus a side view of all four fish. Actual phone GPU performance is unmeasured.

## Further community sources

These links were checked for CC0 on December 17. The imported equipment and new fish are identified separately below.

- [Fishing Rod by Lena Nix](https://www.meshy.ai/posts/01a1f0d1-bfb8-7455-a9b6-39183b5a580c) and [Cork Fishing Rod and Reel by Anya Frost](https://www.meshy.ai/ru/posts/cork-fishing-rod-and-reel-01a23105-3b29-7625-98ac-e441393036c2)
- [Rustic Wooden Folding Chair](https://www.meshy.ai/zh/posts/019f355d-fb07-700f-b207-cd6bf8308dfc)
- [Woven Basket by amridder22](https://www.meshy.ai/posts/woven-basket-01a204f0-643c-72da-9e10-53adf7dca531)
- [Frozen Shoreline by gnocchini2](https://www.meshy.ai/posts/01a262e2-9305-7726-9687-d5fcfc8184e1)
- [Yellow perch by kayipkule](https://www.meshy.ai/posts/01a2553c-5101-7126-9462-92306f481c31)

## Imported fishing equipment

[Weathered Fishing Rod by static_quartz772](https://www.meshy.ai/posts/weathered-fishing-rod-01a25b60-a3ef-7426-a226-0e32077902d3) was downloaded through the free Meshy community library. CC0 was confirmed in the download session before importing. Original SHA-256 `9cb4bb16ae38435b8e54d00d84a692f3b041dfccf8c6d9c4dee98bbeccaa3b97`. The 607,260-triangle source includes the hanging bobber, hook and line. The game copy omits the hanging assembly so the line can follow the fish.

[Rustic Wooden Folding Chair 3D by bjlin](https://www.meshy.ai/zh/posts/019f355d-fb07-700f-b207-cd6bf8308dfc), CC0 confirmed on the listing. Original SHA-256 `111a30268df1b105c09afa68a1fb9cc7a7c9aba2b16e2e607395cde89b533949`. The 656,118-triangle original includes a cloth draped over its back. The copy uses a 44 cm seat height and an origin on the ice directly below the seated hips.

[Woven Basket by amridder22](https://www.meshy.ai/posts/woven-basket-01a204f0-643c-72da-9e10-53adf7dca531), CC0 on the listing and verified before import. Original SHA-256 `21d96741eb48a53d61db8843e1521b38ae5a71e65e38ac9301fb53dd91db7b72`. The 15,802-triangle original was resized to 40 cm diameter and 30 cm high with an origin at its bottom center.

## New shared Northern Frontier fish

[Yellow perch by kayipkule](https://www.meshy.ai/posts/01a2553c-5101-7126-9462-92306f481c31) is a free community model with a CC0 listing, verified before import. The downloaded rigged GLB has 17,656 triangles and no playable clips. Its SHA-256 is `0b058dc3bd2875786da0c983a94f8a681ae37ab01414638b025a9ac159848723`. The optimized rest mesh is shared as `fish/yellow_perch.glb` and `Northern_Frontier_Chapter1/assets/creatures/YellowPerch.glb`.

[Open-Mouth Golden Walleye by quirky_canyon818](https://www.meshy.ai/posts/open-mouth-golden-walleye-01a234bc-2312-7699-9622-bbc49da98d7b) is a free CC0 Meshy community model, verified on the listing before import. Original SHA-256 `c6ca1b4a57d2e56b1ad68b48cffda9ef5bae5c6639bdbd778d5d7b6a4f8edaaf`. The original 1,017,340 triangles were reduced for a single shared mesh named `walleye.glb` in Ice Angler and `Walleye.glb` in Northern Frontier.


## Additional build commands

Use the verified raw download folder for these two passes. The received source filenames and SHA-256 checks are in the scripts. The additional fish are centered and face +Z. The perch has 6,999 triangles and the walleye has 7,000. They use 512 px maps, matching the pike and trout. The GLBs in the two repositories have identical SHA-256 hashes for each new species.

```powershell
blender -b --factory-startup --python-exit-code 1 --python tools/assets/prepare_fish.py -- PATH_TO_NF_CHAPTER1 DOWNLOAD_FOLDER
blender -b --factory-startup --python-exit-code 1 --python tools/assets/prepare_gear.py -- DOWNLOAD_FOLDER
```

Each item has one surface and 512 px maps. The rod uses 9,199 triangles, the chair 6,900 and the basket about 4,400. The rod pivots at the hand. Its tip guide is at (0, 0.10, 1.01) in local metres. The narrow line threaded along its guides can alias at small sizes. The game's live line runs from the tip to the active bobber or catch.

## Lake surface

The ice texture is the original Northern Frontier Chapter 1 `assets/lake_detail.png`. The playable lake uses the ice branch of that project's `surfaces.gdshader` adapted to five openings, with the refined `fishing_hole.gd` and `fishing_water.gdshader` from the same session. The [Frozen Shoreline](tools/shore/PROVENANCE.md) mesh is used only at the distant bank.
