# 3D client foundation

Source: https://github.com/devmoreir4/godot-3d-multiplayer-template
Pinned commit: 51b2614fbd92e4c79a3353832256d41d79a6cf4a
Downloaded: 29 October 2026.

The original template assets, scenes, controller, inventory, equipment, chat,
menus and network code are retained here. LICENSE and all asset ATTRIBUTIONS.md
files must accompany distribution. Original untouched Git checkout is in
../tools/reference-projects/godot-3d-multiplayer-template.

Local additions: optional --host, --join=address, --nick=name, --skin=color,
--port=number and --local-test launcher flags, plus two-client regression test.
Disconnected player nodes are detached before queue_free so their synchronizers
do not send to an already closed peer during the next frame.
Without these flags the upstream Host/Join menu and UDP 8080 behavior remain.
--local-test binds a host to loopback, for development only.

This is an independent Godot project under LittleGod. Parent .gdignore keeps it
out of the older client's imports/Android builds. Existing city, saves, accounts,
combat/quests and Meshy assets remain in the parent project and are not yet
migrated. Template attack is visual only; movement is client-authoritative;
inventory operations are server checked. No live deployment was performed.
