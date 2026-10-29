extends SceneTree
var checks: Dictionary = {}
func _initialize():call_deferred("run")
func action(name: String) -> void:
	var event := InputEventAction.new();event.action=name;event.pressed=true
	Input.parse_input_event(event)
	await process_frame
	event=InputEventAction.new();event.action=name;event.pressed=false
	Input.parse_input_event(event)
	await process_frame
func capture(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("D:/LittleGod/docs/screenshots/three-d/template-"+name+"-20261029.png")
func run():
	var level=load("res://scenes/level/level.tscn").instantiate()
	root.add_child(level);current_scene=level
	await create_timer(1.5).timeout
	var local=level._get_local_player()
	checks.host_started=is_instance_valid(local)
	if not is_instance_valid(local):print("TEMPLATE_GRAPHICAL ",JSON.stringify(checks));quit(1);return
	var before: Vector3 = local.position
	Input.action_press("move_forward")
	await create_timer(.7).timeout
	Input.action_release("move_forward")
	checks.action_moves_character=local.position.distance_to(before)>.5
	await action("inventory")
	checks.action_opens_inventory=level.inventory_visible and level.inventory_ui.visible
	await capture("inventory")
	var frozen_position: Vector3 = local.position
	Input.action_press("move_forward");await create_timer(.25).timeout;Input.action_release("move_forward")
	checks.inventory_blocks_movement=Vector2(local.position.x,local.position.z).distance_to(Vector2(frozen_position.x,frozen_position.z))<.01
	level.inventory_ui.close_button.pressed.emit();await process_frame
	checks.x_closes_inventory=not level.inventory_visible
	await action("pause")
	checks.escape_opens_pause=level.pause_menu.is_menu_visible()
	await action("pause")
	checks.escape_closes_pause=not level.pause_menu.is_menu_visible()
	await action("toggle_chat")
	checks.chat_opens=level.multiplayer_chat.is_chat_visible()
	await action("pause")
	checks.escape_closes_chat=not level.multiplayer_chat.is_chat_visible()
	await capture("gameplay")
	print("TEMPLATE_GRAPHICAL ",JSON.stringify(checks))
	# Leave the working scene open for the user's inspection.
