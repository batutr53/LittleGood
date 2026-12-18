extends Node3D
# Presentation only. No XP, damage, loot, equipment or saved state mutations.
@export var character_class: String = "warrior"
var moving: float = 0.0
var swing: float = 0.0
var defeated: bool = false
var variants: Dictionary = {}
var players: Array[AnimationPlayer] = []
var parts: Dictionary = {}
var current_clip: String = ""
var event_clip: String = ""
var event_remaining: float = 0.0
var appearance: Dictionary = {}
var skeleton: Skeleton3D
var weapon_socket: BoneAttachment3D
var sword: Node3D
var left_socket: BoneAttachment3D
var offhand: Node3D
var current_weapon_path: String = ""
var current_offhand_path: String = ""

func _ready() -> void:
	for kind in ["light", "heavy"]:
		var filename: String = character_class + ("_light" if kind == "light" else "")
		var path: String = "res://legacy/assets/three_d/characters/" + filename + ".glb"
		if not ResourceLoader.exists(path): continue
		var model: Node3D = load(path).instantiate()
		model.name = kind.capitalize()
		add_child(model)
		variants[kind] = model
		var animations: Array[Node] = model.find_children("*", "AnimationPlayer", true, false)
		if not animations.is_empty():
			var player: AnimationPlayer = animations[0]
			players.append(player)
			for clip in ["Idle", "Running", "Walking"]:
				if player.has_animation(clip): player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
		parts[kind] = {}
		for mesh: MeshInstance3D in model.find_children("Slot_*", "MeshInstance3D", true, false):
			parts[kind][str(mesh.name).trim_prefix("Slot_")] = mesh
		if kind == "heavy":
			var bones: Array[Node] = model.find_children("*", "Skeleton3D", true, false)
			if not bones.is_empty(): skeleton = bones[0]
	apply_profile({"parts": {}})
	if skeleton != null:
		weapon_socket = socket("RightHand", "MainHandSocket")
		left_socket = socket("LeftHand", "OffHandSocket")
		sync_weapons()

func socket(suffix: String, title: String) -> BoneAttachment3D:
	var attachment := BoneAttachment3D.new()
	attachment.name = title
	for index in skeleton.get_bone_count():
		if skeleton.get_bone_name(index).ends_with(suffix): attachment.bone_name = skeleton.get_bone_name(index)
	skeleton.add_child(attachment)
	return attachment

func attach_item(attachment: BoneAttachment3D, path: String, height: float, grip: float) -> Node3D:
	var holder := Node3D.new()
	attachment.add_child(holder)
	var index: int = skeleton.find_bone(attachment.bone_name)
	var rest: Transform3D = skeleton.global_transform*skeleton.get_bone_global_rest(index)
	holder.scale = Vector3.ONE/maxf(rest.basis.get_scale().length()/sqrt(3.0),0.0001)
	holder.rotation = rest.basis.orthonormalized().inverse().get_euler()
	var model: Node3D = load(path).instantiate()
	holder.add_child(model)
	var bounds := AABB(); var first: bool = true
	for mesh: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		var box: AABB = model.global_transform.affine_inverse()*mesh.global_transform*mesh.get_aabb()
		bounds = box if first else bounds.merge(box); first = false
	var factor: float = height/maxf(bounds.size.y,0.01)
	model.scale = Vector3.ONE*factor
	model.position = -Vector3(bounds.get_center().x,bounds.position.y+bounds.size.y*grip,bounds.get_center().z)*factor
	return holder

func sync_weapons() -> void:
	if weapon_socket == null or character_class == "golem":return
	var specialization: String = str(appearance.get("specialization",character_class))
	var bow: bool = character_class == "rogue" and specialization == "archer"
	var kind: String = "staff" if character_class == "mage" else "mace" if character_class == "priest" else "bow" if bow else "dagger" if character_class == "rogue" else "sword"
	var path: String = "res://legacy/assets/three_d/weapons/"+kind+".glb"
	if kind == "sword":path = "res://legacy/assets/third_party/quaternius/knight/Sword.fbx"
	if path != current_weapon_path and ResourceLoader.exists(path):
		if is_instance_valid(sword):sword.queue_free()
		sword = attach_item(left_socket if bow else weapon_socket,path,1.65 if kind=="staff" else 1.25 if bow else .45 if kind=="dagger" else .8, .43 if bow else .5 if kind=="staff" else .13)
		current_weapon_path = path
	if is_instance_valid(sword):sword.visible = int(appearance.get("weapon",{}).get("id",0))>0
	var dual: bool = character_class=="rogue" and specialization=="assassin"
	var offhand_path: String = "res://legacy/assets/three_d/weapons/"+("dagger" if dual else "shield")+".glb"
	if offhand_path != current_offhand_path and ResourceLoader.exists(offhand_path):
		if is_instance_valid(offhand):offhand.queue_free()
		offhand = attach_item(left_socket,offhand_path,.45 if dual else .8,.13 if dual else .5)
		current_offhand_path = offhand_path
	if is_instance_valid(offhand):offhand.visible = not bow and (int(appearance.get("weapon",{}).get("id",0))>0 if dual else int(appearance.get("shield",{}).get("id",0))>0)

func apply_world(world: Dictionary) -> void:
	apply_profile(preload("res://legacy/scripts/equipment_3d_profile.gd").sample(world))

func apply_profile(profile: Dictionary) -> void:
	if appearance == profile: return
	appearance = profile.duplicate(true)
	sync_weapons()
	for slot in preload("res://legacy/scripts/equipment_3d_profile.gd").BODY_SLOTS:
		var entry: Dictionary = profile.get("parts", {}).get(slot, {})
		var chosen: String = str(entry.get("variant", "heavy"))
		if not variants.has(chosen): chosen = "heavy"
		for kind in parts:
			if not parts[kind].has(slot): continue
			var mesh: MeshInstance3D = parts[kind][slot]
			mesh.visible = kind == chosen
			# Rebirth feedback is an overlay, retaining the PBR base materials.
			if int(entry.get("rebirth", 0)) > 0:
				var glow := StandardMaterial3D.new()
				glow.albedo_color = Color(0.4, 0.65, 1, 0.08)
				glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				glow.emission_enabled = true
				glow.emission = Color(0.16, 0.35, 0.8)
				glow.emission_energy_multiplier = 0.3
				mesh.material_overlay = glow
			else: mesh.material_overlay = null

func cue(name: String) -> void:
	if not name in ["Attack", "Cast", "Dodge", "Hit"]: return
	if name in ["Attack","Cast"] and character_class=="rogue" and appearance.get("specialization","")=="archer" and players.any(func(p):return p.has_animation("BowAttack")):name="BowAttack"
	event_clip = name
	event_remaining = {"Attack": 0.55, "Cast": 0.8, "Dodge": 0.5, "Hit": 0.3,"BowAttack":.55}[name]

func _process(delta: float) -> void:
	event_remaining = maxf(0.0, event_remaining - delta)
	var clip: String = "Death" if defeated else event_clip if event_remaining > 0.0 else "Running" if moving > 0.1 else "Idle"
	if clip == current_clip: return
	current_clip = clip
	for player in players:
		if player.has_animation(clip): player.play(clip, 0.1)
