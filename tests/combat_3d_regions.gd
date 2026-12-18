extends SceneTree
var checks: Dictionary = {}
func _initialize(): call_deferred("run")
func run():
	for region in preload("res://scripts/regions.gd").IDS:
		var game = load("res://scenes/main.tscn").instantiate()
		game.is_test_session = true; game.save_path = "user://three-d-regions-private.json"
		game.combat_3d_preview = true; root.add_child(game); current_scene = game
		var world: Dictionary = Persistence.load_world("res://tests/fixtures/planet-v085e2.json")
		preload("res://scripts/parallel_play.gd").ensure(world)
		game.world = world; game.view.world = world; game.has_player_world = true
		game.paused = true; game.show_world(true); game.ui.build(); game.ui.close()
		checks[region+"_enter"] = game.enter_adventure(region)
		await process_frame; await process_frame
		var scene = game.adventure_scene
		scene.controlled = true; scene.frozen = true
		var presenter = scene.battlefield_3d
		var state: Dictionary = world.kingdom.adventure.run
		var snapshot: String = JSON.stringify(world)
		presenter.sample(0.016, Vector2.ZERO, [])
		checks[region+"_readonly"] = JSON.stringify(world) == snapshot
		checks[region+"_all_enemies"] = presenter.models.size() == state.enemies.size()+1
		# Historical fixture has completed runs. Temporary live enemy for picking.
		var enemy: Dictionary = state.enemies[0]
		var original_enemy: Dictionary = enemy.duplicate(true)
		enemy.hp = preload("res://scripts/adventure.gd").enemies()[enemy.kind].health
		var position := Vector2(enemy.x,enemy.y)
		presenter.camera.position = preload("res://scripts/adventure_3d_coordinates.gd").world_to_3d(position)+Vector3(0,6.4,8)
		presenter.camera.look_at(preload("res://scripts/adventure_3d_coordinates.gd").world_to_3d(position,0.5))
		scene.frozen = false
		checks[region+"_pick"] = scene.targeting.select_at(presenter.project(position,0.9)) and int(scene.targeting.selected_id) == int(enemy.id)
		scene.targeting.clear(); scene.targeting.cycle()
		checks[region+"_cycle"] = int(scene.targeting.selected_id)>0
		scene.frozen = true
		# Exercise the visual warning with a temporary simulation snapshot, then restore.
		var old_state: String = enemy.state
		enemy.state = "windup"; presenter.signals_3d.sample()
		checks[region+"_warning"] = presenter.signals_3d.warnings[int(enemy.id)].visible
		enemy.state = old_state
		if region == "sanctuary":
			checks.sanctuary_closed_doors = presenter.signals_3d.doors.stone.visible and presenter.signals_3d.doors.runes.visible
			state.mechanisms.plates = 2; presenter.signals_3d.sample()
			checks.sanctuary_open_door = not presenter.signals_3d.doors.stone.visible
			state.mechanisms.plates = 0
			var clock: int = state.clock
			state.clock = 1850; presenter.signals_3d.sample()
			checks.sanctuary_active_hazard = presenter.signals_3d.hazards.spikes.visible
			state.clock = clock
		enemy.clear(); enemy.merge(original_enemy, true)
		checks[region+"_valid"] = Persistence.validate(world)
		scene.go_home(); await process_frame
		checks[region+"_return"] = not is_instance_valid(game.adventure_scene) and Persistence.validate(world)
		game.queue_free(); await process_frame; await process_frame
	print("COMBAT_3D_REGIONS ",JSON.stringify(checks))
	quit(1 if checks.values().has(false) else 0)
