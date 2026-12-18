extends SceneTree
var checks: Dictionary = {}
func _initialize(): call_deferred("run")
func run():
	var preview = load("res://scenes/three_d/combat_3d_preview.tscn").instantiate()
	root.add_child(preview); current_scene = preview
	await process_frame; await process_frame
	var game = preview.get_node("Game")
	var scene = game.adventure_scene
	scene.controlled = true; scene.set_physics_process(false)
	var world: Dictionary = game.world
	checks.fresh_world_valid = Persistence.validate(world)
	checks.private_save = game.save_path != Persistence.PATH and game.is_test_session
	var state: Dictionary = world.kingdom.adventure.run
	var wolf: Dictionary = state.enemies[0]
	var path: PackedVector2Array = scene.region_map.path(Vector2(state.x,state.y),Vector2(660,1160),false)
	checks.path_exists = not path.is_empty()
	for point in path:
		for i in 100:
			var direction: Vector2 = point-Vector2(state.x,state.y)
			if direction.length()<7: break
			scene.movement = direction.normalized(); scene._physics_process(.05)
	scene.movement = Vector2.ZERO
	scene.targeting.choose(int(wolf.id))
	var xp: int = world.kingdom.adventure.hero.xp
	for i in 300:
		if wolf.hp<=0 or world.kingdom.adventure.hero.defeated:break
		var distance: Vector2 = Vector2(wolf.x,wolf.y)-Vector2(state.x,state.y)
		scene.movement = distance.normalized() if distance.length()>65 else Vector2.ZERO
		scene.actions = {"attack":true,"skill":true}
		scene._physics_process(.05)
	checks.wolf_defeated = wolf.hp == 0 and not world.kingdom.adventure.hero.defeated
	checks.real_experience = world.kingdom.adventure.hero.xp>xp
	checks.real_drop = not state.loot.is_empty()
	checks.presenter_has_drop = scene.battlefield_3d.drops.size()==state.loot.size()
	var presenter = scene.battlefield_3d
	var tree_point: Vector2 = presenter.tree_views[0].point
	presenter.fade_obstructions(tree_point+Vector2(0,.5),0)
	checks.overhanging_tree_fades = presenter.tree_views[0].faded and presenter.tree_views[0].entries[0].mesh.get_surface_override_material(0)!=null
	presenter.fade_obstructions(Vector2(-100,-100),0)
	checks.tree_restores = not presenter.tree_views[0].faded
	checks.healthy_save = Persistence.validate(world)
	# Modal freezes both combat input and skill use, then X restores the scene.
	scene.open_rpg_panel("inventory")
	var clock: int = state.clock
	scene.actions = {"attack":true,"skill":true}; scene._physics_process(.1)
	checks.inventory_pauses_combat = state.clock == clock
	game.ui.close();scene._physics_process(.05)
	checks.inventory_resumes = not scene.rpg_overlay
	scene.go_home(); await process_frame
	checks.return_valid = not is_instance_valid(game.adventure_scene) and Persistence.validate(world)
	print("COMBAT_3D_FIRST_HUNT ",JSON.stringify(checks))
	preview.queue_free();await process_frame;await process_frame
	quit(1 if checks.values().has(false) else 0)
