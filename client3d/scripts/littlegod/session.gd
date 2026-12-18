extends Node
# Existing LittleGod world dictionaries remain the gameplay authority.
# This node runs combat only on the ENet server; clients submit bounded commands.
const A=preload("res://legacy/scripts/adventure.gd")
const H=preload("res://legacy/scripts/hero.gd")
const R=preload("res://legacy/scripts/rpg_progression.gd")
const REG=preload("res://legacy/scripts/regions.gd")
const K=preload("res://legacy/scripts/kingdom.gd")
const I=preload("res://legacy/scripts/industry.gd")
const ARM=preload("res://legacy/scripts/armory.gd")
var level
var profiles: Dictionary={}
var rooms: Dictionary={}
var commands: Dictionary={}
var sequences: Dictionary={}
var received_at: Dictionary={}
var private_view: Dictionary={}
var actors: Dictionary={}
var packet: Dictionary={}
var tick_time: float=0.0
var city_time: float=0.0
var sequence: int=0
var view
var hud
var selected_id: int=0
var selected_building_id: int=0
var move_building_id: int=0
var send_clock: float=0.0
var input_sequence: int=0
var pending: Dictionary={}
var panel_open: bool=false
var loaded_region: String=""
var full_state_time: float=0.0

func _ready():
	level=get_parent()
	add_to_group("LittleGodSession")
	view=load("res://scripts/littlegod/world_view.gd").new();view.session=self;add_child(view)
	hud=load("res://scripts/littlegod/interface.gd").new();hud.session=self;add_child(hud)
	multiplayer.peer_disconnected.connect(remove_profile)

func register(id: int,info: Dictionary):
	var player=level.players_container.get_node_or_null(str(id))
	if player:
		player.get_node("GodotRobot3D").hide()
	if not multiplayer.is_server():return
	var world: Dictionary=WorldGen.generate(20261029+id%1000,"LittleGod")
	preload("res://legacy/scripts/estate.gd").start(world)
	preload("res://legacy/scripts/parallel_play.gd").ensure(world)
	preload("res://legacy/scripts/colony.gd").ensure(world)
	var cls: String=str(info.get("class",["warrior","priest","mage","rogue"][clampi(int(info.get("skin",0)),0,3)]))
	if not cls in ["warrior","priest","mage","rogue"]:cls="warrior"
	if not R.switch(world,cls):
		push_warning("Could not activate starting %s; keeping the compatible starter profile."%cls)
	var nickname: String=Network.sanitize_nickname(str(info.get("nick","Arden")),"Arden")
	world.kingdom.adventure.hero.name=nickname if H.valid_name(nickname) else "Arden"
	profiles[id]=world
	commands[id]={};sequences[id]=-1;received_at[id]=0
	enter_region(id,"wildwood")
	broadcast()

func remove_profile(id: int):
	leave_room(id)
	profiles.erase(id);commands.erase(id);sequences.erase(id);received_at.erase(id)
	if actors.has(id):actors[id].queue_free();actors.erase(id)

func leave_room(id: int):
	if not profiles.has(id):return
	var world: Dictionary=profiles[id]
	var run: Dictionary=world.kingdom.adventure.run
	if not run.is_empty():
		run.enemies=run.enemies.duplicate(true)
		if run.has("mechanisms"):run.mechanisms=run.mechanisms.duplicate(true)
	for key in rooms:
		rooms[key].members.erase(id)

func enter_region(id: int,region: String) -> bool:
	if not profiles.has(id) or not REG.unlocked(profiles[id],region):return false
	var world: Dictionary=profiles[id]
	var run: Dictionary=world.kingdom.adventure.run
	if not run.is_empty() and run.active:
		if not A.can_travel(world):return false
		leave_room(id);A.exit(world)
	if not A.enter(world,false,region):return false
	run=world.kingdom.adventure.run
	if not rooms.has(region) or rooms[region].members.is_empty():
		rooms[region]={"enemies":run.enemies,"members":[],"hits":{}}
		if run.has("mechanisms"):rooms[region].mechanisms=run.mechanisms
	run.enemies=rooms[region].enemies
	if run.has("mechanisms"):run.mechanisms=rooms[region].mechanisms
	if not id in rooms[region].members:rooms[region].members.append(id)
	return true

func controller(player,delta: float):
	if not player.is_multiplayer_authority():return
	if private_view.is_empty():return
	send_clock+=delta
	var blocked: bool=panel_open or level.is_gameplay_input_blocked() or level.is_chat_visible() or (hud!=null and hud.message!=null and hud.message.has_focus())
	var movement: Vector2=Vector2.ZERO if blocked else hud.touch_move if hud!=null and hud.touch_active else Input.get_vector("move_left","move_right","move_forward","move_backward")
	var direction: Vector3=Vector3(movement.x,0,movement.y).rotated(Vector3.UP,player._spring_arm_offset.rotation.y)
	if not blocked:
		if Input.is_action_just_pressed("attack"):pending.attack=true
		if Input.is_action_just_pressed("pickup"):pending.interact=true
		if Input.is_action_just_pressed("jump"):pending.dodge=true
		if Input.is_physical_key_pressed(KEY_Q):pending.skill=true;pending.skill_slot=0
		if Input.is_physical_key_pressed(KEY_R):pending.skill=true;pending.skill_slot=1
		if Input.is_physical_key_pressed(KEY_F):pending.heal=true
	if send_clock<.05:return
	send_clock=0.0;input_sequence+=1
	var command: Dictionary=pending.duplicate() if not blocked else {}
	pending.clear();command.move=[direction.x,direction.z];command.target_id=selected_id
	if multiplayer.is_server():accept_command(multiplayer.get_unique_id(),input_sequence,command)
	else:submit_command.rpc_id(1,input_sequence,command)

@rpc("any_peer","unreliable_ordered")
func submit_command(number: int,command: Dictionary):
	if multiplayer.is_server():accept_command(multiplayer.get_remote_sender_id(),number,command)

func accept_command(id: int,number: int,command: Dictionary) -> bool:
	if not profiles.has(id) or command.size()>10 or number<=int(sequences.get(id,-1)):return false
	var move=command.get("move",[0,0])
	if not move is Array or move.size()!=2:return false
	for value in move:
		if not (value is float or value is int) or not is_finite(float(value)):return false
	var vector:=Vector2(move[0],move[1]).limit_length(1)
	var filtered: Dictionary={"move":vector,"target_id":clampi(int(command.get("target_id",0)),0,4),"skill_slot":clampi(int(command.get("skill_slot",0)),0,2)}
	for key in ["attack","skill","dodge","heal","interact"]:filtered[key]=command.get(key,false)==true
	commands[id]=filtered;sequences[id]=number;received_at[id]=Time.get_ticks_msec()
	return true

func _physics_process(delta: float):
	if not multiplayer.is_server() or profiles.is_empty():return
	tick_time+=minf(delta,.2);city_time+=minf(delta,.2)
	while tick_time>=.05:
		tick_time-=.05
		for id in profiles:
			var world: Dictionary=profiles[id]
			if not world.kingdom.adventure.run.get("active",false):continue
			var command: Dictionary=commands.get(id,{}).duplicate()
			if Time.get_ticks_msec()-int(received_at.get(id,0))>250:command={"move":Vector2.ZERO}
			command._skip_enemy_ai=true
			var cues: Array=A.step(world,command)
			var region: String=REG.current(world)
			for cue in cues:
				if cue is Dictionary and cue.has("enemy_id"):
					var key: String=str(cue.enemy_id)
					if not rooms[region].hits.has(key):rooms[region].hits[key]=[]
					if not id in rooms[region].hits[key]:rooms[region].hits[key].append(id)
			if command.get("interact",false):A.interact(world)
			if commands.has(id):
				for key in ["attack","skill","dodge","heal","interact"]:commands[id].erase(key)
		for region in rooms:
			var room: Dictionary=rooms[region]
			for enemy in room.enemies:
				if enemy.hp<=0:continue
				var nearest: int=0;var distance: float=INF
				for id in room.members:
					if not profiles.has(id) or profiles[id].kingdom.adventure.hero.defeated:continue
					var run: Dictionary=profiles[id].kingdom.adventure.run
					var next: float=Vector2(run.x-enemy.x,run.y-enemy.y).length()
					if next<distance:distance=next;nearest=id
				if nearest==0:continue
				var world: Dictionary=profiles[nearest];var run: Dictionary=world.kingdom.adventure.run
				var enemies: Array=run.enemies;run.enemies=[enemy]
				A.enemy_phase(world);run.enemies=enemies
		sequence+=1
		if sequence%2==0:broadcast(false)
	if city_time>=1.0:
		city_time-=1.0
		for id in profiles:
			var world: Dictionary=profiles[id];world.tick+=1
			K.tick(world)
		broadcast(true)

func broadcast(force_full: bool=true):
	if not multiplayer.is_server():return
	var now:=Time.get_ticks_msec()
	var include_world:=force_full or now-int(full_state_time)>=1000
	if include_world:full_state_time=now
	var players: Array=[]
	for id in profiles:
		var world: Dictionary=profiles[id];var run: Dictionary=world.kingdom.adventure.run
		players.append({"id":id,"region":REG.current(world),"active":run.get("active",false),"x":run.get("x",240),"y":run.get("y",1260),"facing":run.get("facing",[0,-1000]),"swing":run.get("swing",0),"dash":run.get("dash",0),"hero":world.kingdom.adventure.hero.duplicate(true),"profile":preload("res://legacy/scripts/equipment_3d_profile.gd").sample(world)})
	for id in profiles:
		var world: Dictionary=profiles[id]
		var snapshot: Dictionary={"sequence":sequence,"players":players,"run":world.kingdom.adventure.run.duplicate(true)}
		var payload: Dictionary=world.duplicate(true) if include_world else {}
		if id==multiplayer.get_unique_id():receive_state(snapshot,payload)
		elif id in multiplayer.get_peers():receive_state.rpc_id(id,snapshot,payload)

@rpc("authority","reliable")
func receive_state(snapshot: Dictionary,world: Dictionary):
	if not multiplayer.is_server() and multiplayer.get_remote_sender_id()!=1:return
	packet=snapshot
	if not world.is_empty():private_view=world
	elif not private_view.is_empty() and not snapshot.get("run",{}).is_empty():
		private_view.kingdom.adventure.run=snapshot.run.duplicate(true)
		for row in snapshot.get("players",[]):
			if int(row.id)==multiplayer.get_unique_id():private_view.kingdom.adventure.hero=row.hero.duplicate(true)
	if DisplayServer.get_name()!="headless":view.present(snapshot);hud.refresh()

@rpc("any_peer","reliable")
func request_action(key: String,args: Dictionary):
	if multiplayer.is_server():perform(multiplayer.get_remote_sender_id(),key,args)

func action(key: String,args: Dictionary={}):
	if multiplayer.is_server():perform(multiplayer.get_unique_id(),key,args)
	else:request_action.rpc_id(1,key,args)

func perform(id: int,key: String,args: Dictionary) -> bool:
	if not profiles.has(id) or args.size()>8:return false
	var world: Dictionary=profiles[id];var accepted: bool=false
	match key:
		"region":accepted=enter_region(id,str(args.get("region","")))
		"home":
			if A.can_travel(world) or world.kingdom.adventure.hero.defeated:leave_room(id);accepted=A.exit(world)
		"class":accepted=R.switch(world,str(args.get("class","")))
		"specialize":accepted=R.specialize(world,str(args.get("specialization","")))
		"equip":accepted=H.equip(world,str(args.get("slot","")),int(args.get("id",0)))
		"train":accepted=R.train(world,int(args.get("index",-1)))
		"reset":accepted=R.reset(world)
		"allocate":accepted=R.allocate(world,args.get("attributes",{}))
		"claim":accepted=K.claim(world,str(args.get("quest","")))
		"build":
			var kind:=str(args.get("kind",""));var cell:=int(args.get("cell",-1))
			if not K.valid_site(world,kind,cell):
				cell=-1
				for candidate in range(world.cells.size()):
					if K.valid_site(world,kind,candidate):cell=candidate;break
			accepted=cell>=0 and K.begin_build(world,kind,cell)>0
		"upgrade":accepted=K.upgrade(world,int(args.get("id",0)))
		"move_building":accepted=K.move(world,int(args.get("id",0)),int(args.get("cell",-1)))
		"worker":accepted=K.assign(world,int(args.get("worker",0)),int(args.get("building",0)))
		"recruit":accepted=K.recruit(world)
		"collect":accepted=not preload("res://legacy/scripts/estate.gd").collect(world,int(args.get("id",0))).is_empty()
		"gather_job":accepted=preload("res://legacy/scripts/colony.gd").start(world,int(args.get("worker",0)),str(args.get("resource","")))
		"gather_collect":accepted=preload("res://legacy/scripts/colony.gd").collect(world,int(args.get("worker",0)))
		"gather_release":accepted=preload("res://legacy/scripts/colony.gd").release(world,int(args.get("worker",0)))
		"craft":accepted=I.queue(world,str(args.get("recipe","")),int(args.get("building",0)))
	broadcast(true);return accepted

