extends SceneTree
var checks: Dictionary = {}
var network
func _initialize():call_deferred("run")
func run():
	network = root.get_node("Network")
	var level = load("res://scenes/level/level.tscn").instantiate()
	root.add_child(level);current_scene=level
	var deadline: int = Time.get_ticks_msec()+15000
	while Time.get_ticks_msec()<deadline:
		await process_frame
		if network.players.size()==2 and level.players_container.get_child_count()==2:break
	checks.two_peers=network.players.size()==2
	checks.two_models=level.players_container.get_child_count()==2
	var local = level._get_local_player()
	if not is_instance_valid(local):
		print("TEMPLATE_CLIENT ",JSON.stringify(checks));quit(1);return
	while local.player_inventory==null and Time.get_ticks_msec()<deadline:await process_frame
	checks.inventory_received=local.player_inventory!=null
	if local.player_inventory==null:quit(1);return
	checks.starter_items=local.player_inventory.slots.filter(func(s):return not s.is_empty()).size()==13
	var role: String = str(network.player_info.nick)
	var chosen: String = "sword" if role=="ClientA" else "axe"
	var index: int = -1
	for i in local.player_inventory.slots.size():
		if local.player_inventory.slots[i].item_id==chosen:index=i;break
	local.request_equip_item.rpc_id(1,index,Item.ItemType.WEAPON)
	level._on_chat_message_sent("HELLO_"+role)
	await create_timer(1.5).timeout
	checks.equipped_on_server=local.player_inventory.equipped_weapon.item_id==chosen
	checks.own_weapon_visible=local.get_node(local.HAND_EQUIPMENT_PATH+local.WEAPON_NODES_BY_ITEM[chosen]).visible
	var other
	for player in level.players_container.get_children():
		if player!=local:other=player
	var other_weapon: String = "axe" if role=="ClientA" else "sword"
	checks.remote_equipment=other.get_node(other.HAND_EQUIPMENT_PATH+other.WEAPON_NODES_BY_ITEM[other_weapon]).visible
	checks.chat_from_both=level.multiplayer_chat.chat_history.any(func(message):return "HELLO_ClientA" in message) and level.multiplayer_chat.chat_history.any(func(message):return "HELLO_ClientB" in message)
	# Genuine non-owner network request must not unequip the other player's weapon.
	other.request_unequip_item.rpc_id(1,Item.ItemType.WEAPON,-1)
	await create_timer(.5).timeout
	checks.non_owner_rejected=other.get_node(other.HAND_EQUIPMENT_PATH+other.WEAPON_NODES_BY_ITEM[other_weapon]).visible
	level.toggle_inventory()
	checks.inventory_opens=level.inventory_visible and level.inventory_ui.visible
	level.inventory_ui.close_button.pressed.emit()
	checks.inventory_x_closes=not level.inventory_visible and not level.inventory_ui.visible
	level.multiplayer_chat.toggle_chat();await process_frame
	checks.chat_input_blocks=level.is_chat_visible()
	level._close_chat()
	checks.chat_closes=not level.is_chat_visible()
	print("TEMPLATE_CLIENT ",role," ",JSON.stringify(checks))
	await create_timer(.5).timeout
	network.leave_game();level.queue_free();await process_frame
	quit(1 if checks.values().has(false) else 0)
