extends SceneTree
var checks: Dictionary = {}
func _initialize(): call_deferred("run")
func run():
	var world: Dictionary = Persistence.load_world("res://tests/fixtures/planet-v085e2.json")
	load("res://scripts/rpg_progression.gd").ensure(world)
	load("res://scripts/armory.gd").ensure(world)
	var original: Dictionary = world.duplicate(true)
	var adapter = load("res://scripts/equipment_3d_profile.gd")
	var profile: Dictionary = adapter.sample(world)
	checks.read_only = world == original
	checks.five_slots = profile.parts.keys().size() == 5
	var actor = load("res://scenes/three_d/modular_warrior.tscn").instantiate()
	root.add_child(actor)
	await process_frame
	actor.apply_profile(profile)
	checks.two_distinct_mesh_variants = actor.variants.size() == 2
	checks.real_slot_geometry = actor.parts.heavy.size() == 5 and actor.parts.light.size() == 5
	for slot in adapter.BODY_SLOTS:
		var other: Dictionary = profile.duplicate(true)
		other.parts[slot].variant = "heavy"
		actor.apply_profile(other)
		checks[slot+"_heavy"] = actor.parts.heavy[slot].visible and not actor.parts.light[slot].visible
		other.parts[slot].variant = "light"
		actor.apply_profile(other)
		checks[slot+"_light"] = actor.parts.light[slot].visible and not actor.parts.heavy[slot].visible
	for clip in ["Running", "Walking", "Idle", "Attack", "Cast", "Dodge", "Hit", "Death"]:
		checks["clip_"+clip] = actor.players.all(func(p): return p.has_animation(clip))
	actor.cue("Attack");actor._process(0.01)
	checks.action_clip_plays = actor.current_clip == "Attack"
	actor.defeated = true;actor._process(0.01)
	checks.death_overrides = actor.current_clip == "Death"
	checks.world_unchanged = world == original
	print("MODULAR_3D_EQUIPMENT ", JSON.stringify(checks))
	quit(1 if checks.values().has(false) else 0)
