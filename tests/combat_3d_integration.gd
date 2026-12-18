extends SceneTree
var checks: Dictionary = {}
func _initialize(): call_deferred("run")
func run():
	var game = load("res://scenes/main.tscn").instantiate()
	game.is_test_session = true
	game.save_path = "user://combat-3d-integration-private.json"
	game.combat_3d_preview = true
	root.add_child(game);current_scene = game
	var world: Dictionary = Persistence.load_world("res://tests/fixtures/planet-v085e2.json")
	game.world = world;game.view.world = world;game.has_player_world = true
	game.paused = true;game.show_world(true);game.ui.language = "tr"
	game.ui.build();game.ui.close()
	await process_frame;await process_frame
	checks.enter = game.enter_adventure("wildwood")
	await process_frame;await process_frame
	var scene = game.adventure_scene
	scene.controlled = true
	var presenter = scene.battlefield_3d
	checks.presenter = is_instance_valid(presenter)
	checks.live_world = presenter.adventure.game.world == world
	checks.five_equipment_parts = presenter.models[0].parts.heavy.size() == 5
	var run: Dictionary = world.kingdom.adventure.run
	var x: float = run.x
	scene.movement = Vector2.RIGHT
	scene._physics_process(0.1)
	checks.simulation_moves = run.x > x
	checks.model_follows = presenter.models[0].position.is_equal_approx(preload("res://scripts/adventure_3d_coordinates.gd").world_to_3d(Vector2(run.x,run.y)))
	checks.hud = scene.buttons.has("attack") and scene.buttons.has("skill") and scene.buttons.has("interact")
	scene.open_rpg_panel("inventory")
	checks.inventory_blocks_movement = scene.rpg_overlay and scene.frozen
	game.ui.close();await process_frame;await process_frame
	checks.inventory_closes = not scene.rpg_overlay
	scene.go_home();await process_frame
	checks.return_home = not is_instance_valid(game.adventure_scene) and not run.active
	checks.save_valid = Persistence.validate(world)
	print("COMBAT_3D_INTEGRATION ", JSON.stringify(checks))
	game.queue_free()
	await process_frame;await process_frame
	quit(1 if checks.values().has(false) else 0)
