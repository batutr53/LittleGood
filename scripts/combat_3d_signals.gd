extends Node3D
# Read-only spatial warnings, doors and interaction markers from the real run.
const C = preload("res://scripts/adventure_3d_coordinates.gd")
var adventure
var doors: Dictionary = {}
var warnings: Dictionary = {}
var bars: Dictionary = {}
var hazards: Dictionary = {}
var markers: Dictionary = {}

func setup(owner_scene) -> void:
	adventure = owner_scene
	if adventure.region == "sanctuary":
		for key in adventure.region_map.DOORS:
			var rect: Rect2 = adventure.region_map.DOORS[key]
			var mesh := MeshInstance3D.new()
			var box := BoxMesh.new()
			var spec: Dictionary = C.obstacle_to_3d(rect, 2.1)
			box.size = spec.size; mesh.mesh = box; mesh.position = spec.center
			var stone := StandardMaterial3D.new()
			stone.albedo_color = Color("665a48"); stone.roughness = 0.9
			mesh.material_override = stone; add_child(mesh); doors[key] = mesh
		for key in adventure.region_map.HAZARDS:
			hazards[key] = shape_node(Color(1, 0.2, 0.08, 0.5))
	for enemy in adventure.game.world.kingdom.adventure.run.enemies:
		warnings[int(enemy.id)] = shape_node(Color(1, 0.22, 0.07, 0.42))
		var bar := Label3D.new()
		bar.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		bar.font_size = 24; bar.pixel_size = 0.008
		bar.no_depth_test = false
		add_child(bar); bars[int(enemy.id)] = bar
	var map = adventure.region_map
	if adventure.region == "sanctuary":
		for key in ["INSCRIPTION", "SECRET", "TREASURE", "LORE", "RELIC"]:
			marker(key, map.get(key), "◆")
		for i in map.PLATES.size(): marker("plate_"+str(i), map.PLATES[i], "◇")
		for i in map.SWITCHES.size(): marker("switch_"+str(i), map.SWITCHES[i], "✦")
	else:
		marker("landmark", map.LANDMARK, "◆")
		if adventure.region == "wildwood":
			marker("chest", map.CHEST, "▣"); marker("harvest", map.HERBS, "✦")
		else:
			for key in map.NODES: marker(key, map.NODES[key].point, "✦")

func marker(key: String, point: Vector2, symbol: String) -> void:
	var label := Label3D.new()
	label.text = symbol; label.font_size = 52; label.pixel_size = 0.01
	label.modulate = Color("ffd885"); label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = C.world_to_3d(point, 0.65)
	add_child(label); markers[key] = label

func shape_node(color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = color
	node.material_override = material; node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node); return node

func polygon(node: MeshInstance3D, points: PackedVector2Array) -> void:
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(1, points.size()-1):
		for point in [points[0], points[i], points[i+1]]:
			mesh.surface_add_vertex(C.world_to_3d(point, 0.035))
	mesh.surface_end(); node.mesh = mesh

func rectangle(node: MeshInstance3D, rect: Rect2) -> void:
	polygon(node, PackedVector2Array([rect.position, rect.position+Vector2(rect.size.x,0), rect.end, rect.position+Vector2(0,rect.size.y)]))

func sample() -> void:
	var run: Dictionary = adventure.game.world.kingdom.adventure.run
	if adventure.region == "sanctuary":
		var closed: Array = adventure.region_map.doors(run)
		for key in doors: doors[key].visible = key in closed
		for key in hazards:
			var phase: String = preload("res://scripts/sanctuary.gd").phase(run,key)
			hazards[key].visible = phase != "safe"
			if phase != "safe":
				hazards[key].material_override.albedo_color = Color(1,0.18,0.07,0.65) if phase == "active" else Color(1,0.68,0.13,0.35)
				rectangle(hazards[key], adventure.region_map.HAZARDS[key].rect)
		markers.INSCRIPTION.visible = not run.landmark
		markers.SECRET.visible = not run.mechanisms.secret
		markers.TREASURE.visible = not run.chest
		markers.LORE.visible = not run.harvest
		markers.RELIC.visible = int(adventure.game.world.kingdom.adventure.regions.ancients.relic_item) == 0
		for i in 2: markers["plate_"+str(i)].visible = int(run.mechanisms.plates) <= i
		for i in 3: markers["switch_"+str(i)].visible = int(run.mechanisms.switches) <= i
	else:
		markers.landmark.visible = not run.landmark
		if adventure.region == "wildwood":
			markers.chest.visible = not run.chest; markers.harvest.visible = not run.harvest
		else:
			for key in adventure.region_map.NODES: markers[key].visible = not run.nodes.get(key, false)
	for enemy in run.enemies:
		var id: int = int(enemy.id)
		var data: Dictionary = preload("res://scripts/adventure.gd").enemies()[enemy.kind]
		bars[id].visible = enemy.hp > 0
		bars[id].position = C.world_to_3d(Vector2(enemy.x,enemy.y), 2.4)
		bars[id].text = str(int(enemy.hp))+" / "+str(int(data.health))
		warnings[id].visible = enemy.hp > 0 and enemy.state == "windup"
		if not warnings[id].visible: continue
		var p := Vector2(enemy.x,enemy.y)
		var aim := Vector2(enemy.aimx,enemy.aimy)
		if adventure.region == "sanctuary" and ((enemy.kind == "sunward_warden" and enemy.pattern == 1) or (enemy.kind == "sun_shade" and enemy.pattern == 0)):
			var direction: Vector2 = (aim-p).normalized()
			var side: Vector2 = direction.orthogonal()*(36 if enemy.kind == "sunward_warden" else 24)
			var end: Vector2 = p+direction*(260 if enemy.kind == "sunward_warden" else 250)
			polygon(warnings[id], PackedVector2Array([p-side,p+side,end+side,end-side]))
			continue
		var cone: bool = enemy.kind == "thornheart" and enemy.pattern == 0
		var root: bool = enemy.kind == "thornheart" and enemy.pattern == 1
		var center: Vector2 = aim if enemy.kind in ["spider","cave_stalker","ruin_sentinel","sun_shade"] or root else p
		var radius: float = 140 if cone else 70 if enemy.kind == "sun_shade" else 65 if enemy.kind == "ruin_sentinel" else 55 if enemy.kind == "cave_stalker" else 60 if enemy.kind == "spider" else 85 if root else 145 if enemy.kind == "thornheart" else int(data.range)+12
		var points := PackedVector2Array([center])
		for i in 33:
			var angle: float = (aim-p).angle()-1.21+float(i)*2.42/32 if cone else float(i)*TAU/32
			points.append(center+Vector2.from_angle(angle)*radius)
		polygon(warnings[id], points)
