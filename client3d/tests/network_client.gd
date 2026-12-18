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
	var session=level.littlegod_session
	while session.private_view.is_empty() and Time.get_ticks_msec()<deadline:await process_frame
	checks.littlegod_world=session.private_view.has("kingdom") and session.private_view.has("cells")
	checks.littlegod_hero=not session.private_view.get("kingdom",{}).get("adventure",{}).get("hero",{}).is_empty()
	checks.littlegod_expedition=session.private_view.get("kingdom",{}).get("adventure",{}).get("run",{}).get("active",false)
	checks.littlegod_class=session.private_view.get("kingdom",{}).get("adventure",{}).get("hero",{}).get("class","")==("warrior" if network.player_info.get("skin",0)==Character.SkinColor.BLUE else "rogue")
	var active_enemies=session.private_view.kingdom.adventure.run.get("enemies",[]);var first_enemy=active_enemies.filter(func(enemy):return int(enemy.hp)>0)
	if not first_enemy.is_empty():
		var enemy=first_enemy[0];var point=session.view.map_to_world(Vector2(float(enemy.x),float(enemy.y)))
		checks.littlegod_enemy_targeting=session.view._select_enemy_near(Vector2(point.x,point.z)) and session.selected_id==int(enemy.id)
	else:checks.littlegod_enemy_targeting=false
	checks.littlegod_hud=is_instance_valid(session.hud) and is_instance_valid(session.hud.page)
	if checks.littlegod_hud:
		session.hud._on_page("inventory")
		checks.littlegod_inventory_content="ÇANTA" in session.hud.page_text.text and "eşya" in session.hud.page_text.text
		checks.littlegod_inventory_freezes=session.panel_open
		session.hud._close_page()
		checks.littlegod_inventory_x_closes=not session.panel_open and not session.hud.page.visible
		session.hud._on_page("quests")
		checks.littlegod_quest_panel="SEFER" in session.hud.page_text.text and "Canlı düşman" in session.hud.page_text.text
		session.hud._close_page()
		var saved_world=session.private_view;var city_world=saved_world.duplicate(true);var building_id=int(city_world.kingdom.next_building)
		city_world.kingdom.buildings.append({"id":building_id,"kind":"house","cell":0,"level":1,"progress":1000,"required":1000})
		session.view._update_city(city_world,false)
		checks.littlegod_city_building_3d=session.view.city_nodes.has(building_id) and session.view.city_nodes[building_id].has_node("SelectionRing")
		checks.littlegod_creature_workers=session.view.city_workers.size()==city_world.kingdom.workers.size() and session.view.city_workers.values().all(func(actor):return actor.has_node("WorkArm"))
		session.private_view=city_world
		var city_point: Vector2=session.view.city_positions[building_id]
		checks.littlegod_city_select=session.view._select_building_near(city_point) and session.selected_building_id==building_id and session.hud.selected_page=="building"
		session.hud._close_page();session.view._update_city(saved_world,true);session.private_view=saved_world
		var worker_world=saved_world.duplicate(true);var colony=load("res://legacy/scripts/colony.gd");var worker_id=int(worker_world.kingdom.workers[0].id)
		var job_started=colony.start(worker_world,worker_id,"wood")
		for step_index in range(10):worker_world.tick+=1;colony.tick(worker_world)
		var cargo:int=int(worker_world.colony.jobs.get(str(worker_id),{}).get("buffer",0))
		checks.littlegod_worker_gathering=job_started and cargo>0 and int(colony.collect(worker_world,worker_id))>0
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
