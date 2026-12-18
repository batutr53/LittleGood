# Meshy asset intake and derivatives

## Latest snapshot — 29 October 2026

The user's latest direction switches the main 3D foundation to the downloaded
devmoreir4 multiplayer template in client3d. These assets and experimental
adapters remain preserved in the parent project; they are not yet integrated
into that new client. No new generation is pending.

Web-generated originals: warrior (two armor designs), priest, mage, rogue,
golem, temple, barracks and oak. Original account creator: batuhanturk34.
The web generation forms selected CC BY 4.0. Attribution: "Original assets
generated with Meshy by batuhanturk34, adapted for LittleGod. CC BY 4.0,
https://creativecommons.org/licenses/by/4.0/".

Later the account balance/plan changed outside the agent's actions. API creation,
previously rejected for the free plan, then succeeded. The agent did not buy a
subscription. CLI-created originals: staff, mace, bow, dagger, shield and rock;
created in the user's account with original LittleGod prompts. Preserve Meshy
and account licensing terms and the original source files with distribution.

Five armor variants (heavy/light warrior, priest, mage, rogue) now have their
own Meshy remesh (~12k triangles), 24-bone rig, walking/running and six action
clips. Rogue has an additional bow shot. Parent game derivatives split geometry
into five equipment parts. Priest/Mage lower robe weights were locally adapted
to the pelvis to limit tearing. Rendered in Godot; cloth, grip alignment and
per-item wardrobe coverage still need production polish. The static golem's
older local guessed rig is experimental and is not equivalent to those five rigs.

API task charges were reported as 323 credits total: five remeshes (25), five
rigs (25), six animation tasks (93), six previews plus refinements (180).
Observed API balance before these tasks: 1230; after: 907. Earlier web task
charges/rewards are separate. No purchase was made by the agent.
All paid creates reached SUCCEEDED and needed GLBs were saved. Raw task JSON
snapshots in builds contain temporary signed URLs and are not for publishing.

Generation/derivative tools: devtools/meshy_asset_batch.json,
devtools/build_meshy_rigged_characters.py, devtools/optimize_3d_assets.mjs.
Downloaded sources are never overwritten. Source directory is .gdignore'd;
only selected derivatives under assets/three_d are imported/exported.
The generated staff source contains two staff silhouettes despite its prompt;
its current derivative is a review asset, not an approved final equipped item.

## Earlier first-source review (historical)

Generated in the user's existing Meshy account on 29 October 2026. Original LittleGod prompt, Meshy 6 Lite Text to 3D and PBR texture generation. The generation interface explicitly selected **CC BY 4.0**. Attribution: "Warrior model generated with Meshy by batuhanturk34, adapted for LittleGod. CC BY 4.0, https://creativecommons.org/licenses/by/4.0/". Preserve this attribution in distributed credits if used.

Source: https://www.meshy.ai/tr/workspace (user account asset library; not a public model permalink). Prompt and session evidence: docs/3D_ASSET_SELECTION.md. No plan purchase, no subscription and no reference-image upload. Geometry used 10 existing credits, textures 10; automated daily reward added 30; last observed balance 120. Two GLB downloads used, eight remained in the download UI before the second export.

- warrior_source.glb: untouched downloaded PBR geometry, 11,216,836 bytes; SHA256 3A650DB281A68F46E490EA470966D94F2BE0FA69233572C629E4B58D06C58EF1.
- warrior_rigged_source.glb: untouched automatic Meshy rig; SHA256 56AC6D5A6DD6E1FD1FD4BDA653CAF982259733BA9F222CEFBC2B0413EBE8E824. 57 joints, Running and Walking clips. Visually rejected for production: arm-to-tabard stretching during locomotion.
- warrior_weight_candidate.glb: experimental local weight repair by devtools/repair_meshy_warrior_weights.py; SHA256 3E68AB55D2FA867FB8A757D1716EF8EEBAE9E3D96FF358A6282601FB40FC3814. Improved some torso influences but residual stretching remains. Not approved for gameplay replacement.

163,408 source triangles, PBR textures embedded. Static source is usable for review, not yet an optimized mobile character. No attack/death clip in the exported GLB; selecting a library preview is not an exported animation. No production game scene or APK was replaced by this asset.

Review scene: res://scenes/three_d/meshy_warrior_review.tscn. Real Godot screenshot: docs/screenshots/three-d/meshy-warrior-godot.png. Next required work: clean separated A-pose source/topology, valid skin weights, attack/skill/dodge/hit/death clips, LOD and texture budgets, equipment sockets, combat integration and device profiling.
