extends SubViewportContainer
# Optional presentation of the existing authoritative expedition; does not tick it.
const C = preload("res://scripts/adventure_3d_coordinates.gd")
var adventure
var models: Dictionary = {}
var drops: Dictionary = {}
var selected: MeshInstance3D
var last_profile: Dictionary = {}
var previous_hp: Dictionary = {}
var previous_swing: float = 0.0
var transient_count: int = 0
var signals_3d
var tree_views: Array = []
var hero_feedback: Dictionary = {}
var economy_mode: bool = false
@onready var stage: Node3D = $Viewport/Stage
@onready var camera: Camera3D = $Viewport/Stage/Camera

func _ready() -> void:
	adventure = get_parent()
	resized.connect(func(): queue_redraw())
	var map = adventure.region_map
	var material := ShaderMaterial.new()
	material.shader = preload("res://assets/three_d/terrain.gdshader")
	var biome: Color = {"wildwood": Color("394f31"), "iron_hills": Color("555349"), "ashen_desert": Color("9c8253"), "sanctuary": Color("4b605c")}[adventure.region]
	material.set_shader_parameter("grass_color", biome)
	material.set_shader_parameter("soil_color", biome.lightened(0.08))
	var ground := PlaneMesh.new()
	ground.size = map.SIZE / C.UNITS_PER_METER
	var floor_mesh := MeshInstance3D.new()
	floor_mesh.mesh = ground
	floor_mesh.material_override = material
	floor_mesh.position = C.world_to_3d(map.SIZE / 2)
	stage.add_child(floor_mesh)
	# Reuse the real obstacle footprints so visible walls match simulation collision.
	for rect: Rect2 in map.solids(load("res://scripts/parallel_play.gd").boss_locked(adventure.game.world)):
		if rect.size.x < 30 and rect.size.y < 30: continue # tree trunks have their own visible model
		if adventure.region != "sanctuary" and rect.size.x>60 and rect.size.y>60 and ResourceLoader.exists("res://assets/three_d/environment/rock.glb"):
			fit_prop("res://assets/three_d/environment/rock.glb",C.world_to_3d(rect.get_center()),Vector3(rect.size.x/C.UNITS_PER_METER,1.3,rect.size.y/C.UNITS_PER_METER))
			continue
		var wall := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		var spec: Dictionary = C.obstacle_to_3d(rect, 1.1)
		mesh.size = spec.size
		wall.mesh = mesh
		wall.position = spec.center
		var stone := StandardMaterial3D.new()
		stone.albedo_color = Color("68726a")
		wall.material_override = stone
		stage.add_child(wall)
	if ResourceLoader.exists("res://assets/three_d/environment/oak.glb") and adventure.region == "wildwood":
		for point: Vector2 in map.trees():
			var tree: Node3D = add_prop("res://assets/three_d/environment/oak.glb", C.world_to_3d(point), 3.4+fmod(point.x,0.8))
			tree.rotation.y = fmod(point.x+point.y,TAU)
			for mesh: MeshInstance3D in tree.find_children("*","MeshInstance3D",true,false): mesh.lod_bias = 0.3
			var entries: Array = []
			for mesh: MeshInstance3D in tree.find_children("*","MeshInstance3D",true,false):
				var materials: Array = []
				for surface in mesh.mesh.get_surface_count():
					var base: Material = mesh.get_active_material(surface)
					var faded: StandardMaterial3D = base.duplicate() if base is StandardMaterial3D else StandardMaterial3D.new()
					faded.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
					faded.albedo_color.a = 0.16
					materials.append(faded)
				entries.append({"mesh":mesh,"materials":materials})
			tree_views.append({"point":point/C.UNITS_PER_METER,"entries":entries,"faded":false})
	if ResourceLoader.exists("res://assets/three_d/environment/temple.glb"):
		var landmark: Vector2 = map.INSCRIPTION if adventure.region == "sanctuary" else map.LANDMARK
		add_prop("res://assets/three_d/environment/temple.glb", C.world_to_3d(landmark), 4.4)
	var hero: Node3D = load("res://scenes/three_d/modular_warrior.tscn").instantiate()
	hero.character_class = adventure.game.world.kingdom.adventure.hero.get("class", "warrior")
	stage.add_child(hero)
	models[0] = hero
	for enemy in adventure.game.world.kingdom.adventure.run.enemies:
		if enemy.kind in ["stone_crawler", "sunward_warden", "ruin_sentinel"] and ResourceLoader.exists("res://assets/three_d/characters/golem.glb"):
			var guardian = load("res://scenes/three_d/modular_warrior.tscn").instantiate()
			guardian.character_class = "golem"
			stage.add_child(guardian)
			guardian.scale = Vector3.ONE * (1.8 if enemy.kind == "sunward_warden" else 1.25)
			models[int(enemy.id)] = guardian
			continue
		# Enemy artwork remains the original silhouette until its 3D replacement is validated.
		var actor := Sprite3D.new()
		actor.texture = adventure.enemy_texture(enemy.kind)
		actor.pixel_size = (2.8 if enemy.kind == "thornheart" else 1.7) / actor.texture.get_height()
		actor.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		actor.position.y = 0.85
		actor.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		stage.add_child(actor)
		models[int(enemy.id)] = actor
	selected = MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.48
	ring.outer_radius = 0.55
	ring.rings = 24
	ring.ring_segments = 8
	selected.mesh = ring
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color("ffd885")
	gold.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	selected.material_override = gold
	stage.add_child(selected)
	signals_3d = preload("res://scripts/combat_3d_signals.gd").new()
	stage.add_child(signals_3d)
	signals_3d.setup(adventure)
	for child in adventure.get_children():
		if child != self and child is Node2D: child.hide()
	adventure.camera.enabled = false
	sample(0.0, Vector2.ZERO, [])

func project(point: Vector2, height: float = 0.0) -> Vector2:
	return camera.unproject_position(C.world_to_3d(point, height))

func sample(delta: float, movement: Vector2, cues: Array) -> void:
	var world: Dictionary = adventure.game.world
	if economy_mode != adventure.game.view.low_quality:
		economy_mode = adventure.game.view.low_quality
		stretch_shrink = 2 if economy_mode else 1
		$Viewport/Stage/Sun.shadow_enabled = not economy_mode
	var run: Dictionary = world.kingdom.adventure.run
	var hero: Node3D = models[0]
	signals_3d.sample()
	var progression: Dictionary = world.rpg.progression[world.rpg.active] if world.has("rpg") else {}
	var current: Dictionary = {"hp":int(world.kingdom.adventure.hero.hp),"xp":int(world.kingdom.adventure.hero.xp),"mana":float(progression.get("mana",0))}
	if not hero_feedback.is_empty():
		for stat in ["hp","xp","mana"]:
			var change: int = roundi(float(current[stat])-float(hero_feedback[stat]))
			if change == 0: continue
			floating(C.world_to_3d(Vector2(run.x,run.y),2.1), ("+" if change>0 else "")+str(change)+" "+{"hp":"HP","xp":"EXP","mana":"MP"}[stat], Color("e2b4ff") if stat=="xp" else Color("80c9ff") if stat=="mana" else Color("ff796b") if change<0 else Color("9cf1b5"))
	hero_feedback = current
	hero.position = C.world_to_3d(Vector2(run.x, run.y))
	hero.rotation.y = atan2(float(run.facing[0]), float(run.facing[1]))
	hero.moving = movement.length()
	hero.defeated = world.kingdom.adventure.hero.defeated
	var profile: Dictionary = preload("res://scripts/equipment_3d_profile.gd").sample(world)
	if profile != last_profile:
		hero.apply_profile(profile)
		last_profile = profile
	if float(run.swing) > previous_swing: hero.cue("Attack")
	previous_swing = float(run.swing)
	if cues.has("skill"): hero.cue("Cast")
	if cues.has("dodge"): hero.cue("Dodge")
	if cues.has("hurt"): hero.cue("Hit")
	for cue in cues:
		if cue is Dictionary and cue.has("damage"):
			floating(C.world_to_3d(Vector2(cue.x, cue.y), 1.8), str(int(cue.damage)), Color("ffe8a6"))
	for enemy in run.enemies:
		var actor: Node3D = models[int(enemy.id)]
		if not actor is Sprite3D:
			var destination: Vector3 = C.world_to_3d(Vector2(enemy.x, enemy.y))
			actor.moving = 1.0 if actor.position.distance_to(destination) > 0.005 else 0.0
			actor.position = destination
			actor.rotation.y = atan2(float(run.x-enemy.x), float(run.y-enemy.y))
			actor.defeated = enemy.hp <= 0
			if enemy.state == "windup" and actor.event_remaining <= 0.0: actor.cue("Attack")
			continue
		actor.position = C.world_to_3d(Vector2(enemy.x, enemy.y), 1.3 if enemy.kind == "thornheart" else 0.85)
		actor.modulate = Color(1, 0.6, 0.5) if enemy.state == "windup" else Color.WHITE
		actor.visible = enemy.hp > 0
	for loot in run.loot:
		if not drops.has(int(loot.id)):
			var node := Label3D.new()
			node.text = "◆"
			node.font_size = 64
			node.modulate = Color("ffd885")
			node.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			stage.add_child(node)
			drops[int(loot.id)] = node
		var node: Label3D = drops[int(loot.id)]
		node.position = C.world_to_3d(Vector2(loot.x, loot.y), 0.3)
		node.visible = not loot.taken
	var id: int = adventure.targeting.selected_id if is_instance_valid(adventure.targeting) else 0
	selected.visible = id > 0 and models.has(id)
	if selected.visible:
		selected.position = models[id].position
		selected.position.y = 0.04
	var destination: Vector3 = hero.position + Vector3(0, 6.4, 8)
	camera.position = destination if delta == 0 else camera.position.lerp(destination, 1.0-exp(-delta*7.0))
	camera.look_at(hero.position + Vector3(0, 0.5, 0))
	fade_obstructions(Vector2(hero.position.x,hero.position.z), id)

func fade_obstructions(hero_point: Vector2, target_id: int) -> void:
	var eye := Vector2(camera.position.x,camera.position.z)
	var targets: Array[Vector2] = [hero_point]
	if target_id > 0 and models.has(target_id): targets.append(Vector2(models[target_id].position.x,models[target_id].position.z))
	for tree in tree_views:
		var faded: bool = false
		for point: Vector2 in targets:
			var closest: Vector2 = Geometry2D.get_closest_point_to_segment(tree.point, point, eye)
			# Crowns extend behind the trunk; also fade when standing under a tree.
			if tree.point.distance_to(point)<2.0 or (tree.point.distance_to(closest)<1.8 and tree.point.y>point.y-1.5): faded = true
		if faded == tree.faded: continue
		tree.faded = faded
		for entry in tree.entries:
			for surface in entry.materials.size(): entry.mesh.set_surface_override_material(surface,entry.materials[surface] if faded else null)

func add_prop(path: String, point: Vector3, height: float) -> Node3D:
	var model: Node3D = load(path).instantiate()
	stage.add_child(model)
	var bounds := AABB()
	var first: bool = true
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var box: AABB = model.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
		bounds = box if first else bounds.merge(box)
		first = false
	var factor: float = height / maxf(bounds.size.y, 0.01)
	model.scale = Vector3.ONE * factor
	model.position = point - Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z)*factor
	return model

func fit_prop(path: String, point: Vector3, extent: Vector3) -> Node3D:
	var holder := Node3D.new()
	stage.add_child(holder); holder.position = point
	var model: Node3D = load(path).instantiate()
	holder.add_child(model)
	var bounds := AABB(); var first: bool = true
	for mesh: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		var box: AABB = model.global_transform.affine_inverse()*mesh.global_transform*mesh.get_aabb()
		bounds = box if first else bounds.merge(box); first = false
	model.scale = extent/bounds.size.max(Vector3.ONE*.001)
	model.position = -Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)*model.scale
	return holder

func floating(point: Vector3, text: String, color: Color) -> void:
	if transient_count >= 20: return
	transient_count += 1
	var label := Label3D.new()
	label.text = text
	label.position = point
	label.font_size = 48
	label.modulate = color
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	stage.add_child(label)
	var tween := create_tween()
	tween.tween_property(label, "position:y", point.y + 0.7, 0.7)
	tween.tween_callback(func(): label.queue_free(); transient_count -= 1)
