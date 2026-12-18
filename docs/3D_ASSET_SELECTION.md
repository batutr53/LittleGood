# 3D asset selection — 29 October 2026

Downloaded and imported: 14 Quaternius FBX files in assets/third_party/quaternius, including animated humanoid, separate sword/helmet/shoulders and ten medieval buildings. Source/CC0 provenance and SHA256 manifest are beside the files. Godot ufbx import succeeded. Knight exposes 12 animation clips. An isolated candidate wrapper maps idle/run/death/swing to those clips; the development battlefield uses it and the blacksmith building. This does not provide production armor sockets, all four classes, correctly timed combat hit animation or retargeted final characters.

Visual review found the knight has exaggerated stylized proportions. Village buildings have medieval timber/stone construction but are low-poly. These are candidate free assets, not a match for the user's detailed realistic Knight Online reference. No claim of final visual approval or complete 3D integration.

AI alternative: Meshy free web plan. Official help page checked: https://help.meshy.ai/en/articles/15696428-what-is-included-on-the-free-plan . It currently describes 100 monthly credits, up to ten Meshy 6 Lite downloads, CC BY 4.0 attribution and no free API. Other marketing pages give conflicting licensing summaries, so verify the actual account/export terms when generating. No login, paid plan, credits or image upload was performed.

Suggested original character brief for an AI 3D tool:
"Original dark fantasy medieval warrior, realistic adult human proportions, worn steel plate armor with restrained engraved bronze trim, burgundy cloth tabard, leather straps, enclosed helmet, no wings, no modern objects, no logos. Neutral A pose, symmetrical arms and legs separated, hands open, no weapon fused into fingers. Full body, clean manifold game topology, UV mapped PBR base color/normal/roughness/metallic, mobile-ready mesh, separate sword/shield/helmet objects, humanoid rig suitable for Godot glTF export. Do not recreate any existing named game character."

Map brief: "Original abandoned frontier abbey beside a pine forest, limestone arches, broken columns, weathered timber, moss and muted earth colors. Modular walls, arch doorway, stairs, stone floor, tower and props as separate meshes; real-world metre scale, traversable openings, simple collision proxies, atlas textures and no baked directional lighting. No characters, text or logos."

Do not use an AI thumbnail as a 3D asset. Validate downloaded geometry, UVs, rig, animation, triangles, textures, license and real engine appearance before replacing candidate assets.

## Meshy session — 29 October 2026

The user authorized operating the existing logged-in Chrome Meshy account to generate and download game models. Account UI showed Free tier, initially 110 credits. Selected Text to 3D / Meshy 6 Lite to use the free downloadable mode, CC BY 4.0. Generated one original armored warrior geometry for 10 credits. A daily check-in notification automatically reported +30 credits; the resulting balance shown was 130. No purchase or subscription was made.

The real Meshy 3D viewport was visually inspected: full body armored humanoid, enclosed helmet, layered shoulders and leg armor, empty hands; untextured geometry. UI reported 163,408 faces and 81,582 vertices. This is a high-resolution source candidate, not an Android-ready final mesh. The dedicated A-pose selector required subscription and was not used; A pose was requested in the text prompt only.

Opened the texture popover: Meshy 6 Lite, PBR maps enabled, displayed cost 10 credits. Before submitting texture generation, the browser tool reported that local browser use is disabled in Work settings. The texture action did not execute. No file was downloaded, no rig/animation was verified and no Meshy model was integrated in Godot. Resume from the existing Chrome Meshy tab once browser access is enabled; avoid generating a duplicate geometry.

## Meshy download and engine review — 29 October 2026

Resumed via the user-requested visible in-app browser. The account session loaded successfully without entering credentials. Generated PBR textures using 10 existing credits, downloaded the textured GLB, performed automatic humanoid rigging and downloaded the animated GLB. Files and attribution are in assets/third_party/meshy. No purchase. Actual exports contain 57 joints and Running/Walking only. Source triangle count 163,408. The automatic rig stretches the tabard into the forearms during motion; experimental local influence cleanup did not fully resolve it. Both original downloads preserved. A Godot review scene was launched and visually examined in rest and running poses. Screenshot: docs/screenshots/three-d/meshy-warrior-godot.png. This model is a source candidate, not a completed production character or full 3D migration.
