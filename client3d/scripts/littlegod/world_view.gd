extends Node3D

const C=preload("res://legacy/scripts/adventure_3d_coordinates.gd")
const MAPS={"wildwood":"res://legacy/scripts/wildwood_map.gd","iron_hills":"res://legacy/scripts/iron_hills_map.gd","ashen_desert":"res://legacy/scripts/ashen_desert_map.gd","sanctuary":"res://legacy/scripts/sanctuary_map.gd"}
var session
var stage: Node3D
var local_region: String=""
var actors: Dictionary={}
var monsters: Dictionary={}
var trees: Dictionary={}
var city_nodes: Dictionary={}
var city_positions: Dictionary={}
var city_workers: Dictionary={}
var city_signature: String=""
var worker_signature: String=""
var animation_clock: float=0.0
var known_enemies: Dictionary={}
var known_enemy_hp: Dictionary={}
var known_player_state: Dictionary={}
var loot_nodes: Dictionary={}
var floating_texts: Array[Dictionary]=[]
var model_script=preload("res://legacy/scripts/modular_3d_actor.gd")

func _ready():
	set_process_unhandled_input(true)
	stage=Node3D.new();stage.name="LivingWorld3D";session.level.get_node("Environment").add_child(stage)
	var arena=session.level.get_node_or_null("Environment/Arena")
	if arena:arena.visible=false
	build_region("wildwood")

func _process(delta: float):
	animation_clock+=delta
	for id in city_workers:
		var worker: Node3D=city_workers[id]
		if not is_instance_valid(worker):continue
		var body=worker.get_node_or_null("Body")
		if body:body.position.y=.78+sin(animation_clock*4.2+float(id))*.035
		var arm=worker.get_node_or_null("WorkArm")
		if arm:arm.rotation.x=sin(animation_clock*5.0+float(id))*.32
	for row in floating_texts.duplicate():
		row.time+=delta;row.node.position.y=row.origin.y+.45*(1.0-(row.time/row.duration))
		var tint: Color=row.node.modulate;tint.a=clampf(1.0-row.time/row.duration,0,1);row.node.modulate=tint
		if row.time>=row.duration:
			if is_instance_valid(row.node):row.node.queue_free()
			floating_texts.erase(row)
	for id in monsters:
		var monster: Node3D=monsters[id];var state:=str(monster.get_meta("enemy_state","idle"));var body=monster.get_node_or_null("Body")
		if body:body.position.y=.68+sin(animation_clock*(7.0 if state=="chase" else 3.0)+float(id))*.06
		for index in range(4):
			var leg=monster.get_node_or_null("Leg_%d"%index)
			if leg:leg.rotation.z=sin(animation_clock*8.0+float(index%2)*PI)*(.38 if state=="chase" else .06)
		var tell=monster.get_node_or_null("Telegraph")
		if tell:
			tell.visible=state=="windup"
			if tell.visible:tell.scale=Vector3.ONE*(.9+.16*sin(animation_clock*11.0))
	for id in loot_nodes:
		var drop: Node3D=loot_nodes[id]
		if is_instance_valid(drop):drop.position.y=.25+sin(animation_clock*2.7+float(id))* .09;drop.rotation.y=animation_clock*.7

func _floating_text(point: Vector3,value: String,color: Color):
	var node:=Label3D.new();node.text=value;node.font_size=30;node.pixel_size=.012;node.modulate=color;node.billboard=BaseMaterial3D.BILLBOARD_ENABLED;node.position=point;stage.add_child(node)
	floating_texts.append({"node":node,"origin":point,"time":0.0,"duration":.9})

func map_to_world(point: Vector2)->Vector3:return Vector3(point.x/40.0-12.0,0.0,point.y/40.0-18.0)

func build_region(region: String):
	if local_region==region:return
	local_region=region
	session.selected_id=0;session.selected_building_id=0;city_signature="";worker_signature=""
	monsters.clear();trees.clear();city_nodes.clear();city_positions.clear();city_workers.clear();loot_nodes.clear();known_enemy_hp.clear();known_enemies.clear();floating_texts.clear()
	for child in stage.get_children():child.queue_free()
	var map=load(MAPS.get(region,MAPS.wildwood))
	var shader_material:=ShaderMaterial.new();shader_material.shader=load("res://legacy/assets/three_d/terrain.gdshader")
	var tones={"wildwood":[Color("405b36"),Color("586d3f")],"iron_hills":[Color("565852"),Color("777366")],"ashen_desert":[Color("aa8354"),Color("d3ad71")],"sanctuary":[Color("354c4b"),Color("68756b")]}
	var palette=tones.get(region,tones.wildwood);shader_material.set_shader_parameter("grass_color",palette[0]);shader_material.set_shader_parameter("soil_color",palette[1])
	var constants: Dictionary=map.get_script_constant_map();var map_size: Vector2=constants.get("SIZE",Vector2(960,1440))
	var plane:=MeshInstance3D.new();var plane_mesh:=PlaneMesh.new();plane_mesh.size=map_size/40.0;plane.mesh=plane_mesh;plane.material_override=shader_material;plane.position=Vector3.ZERO;stage.add_child(plane)
	var stone:=StandardMaterial3D.new();stone.albedo_color=Color("68665c");stone.roughness=.94
	var solids:Array=map.solids(load("res://legacy/scripts/parallel_play.gd").boss_locked(session.private_view) if not session.private_view.is_empty() else false)
	var edge_width: float=map_size.x-100.0;var edge_height: float=map_size.y-100.0
	for rect: Rect2 in solids:
		if rect.size.x<30 and rect.size.y<30:continue
		if (rect.size.x>=edge_width or rect.size.y>=edge_height) and minf(rect.size.x,rect.size.y)<40:continue
		var height: float=.8 if minf(rect.size.x,rect.size.y)<40 else 1.3
		var wall:=MeshInstance3D.new();var box:=BoxMesh.new();box.size=Vector3(maxf(rect.size.x/40.0,.25),height,maxf(rect.size.y/40.0,.25));wall.mesh=box;wall.position=map_to_world(rect.get_center())+Vector3(0,height/2,0);wall.material_override=stone;stage.add_child(wall)
	if region=="wildwood" and ResourceLoader.exists("res://legacy/assets/three_d/environment/oak.glb"):
		for point: Vector2 in map.trees():
			var tree=load("res://legacy/assets/three_d/environment/oak.glb").instantiate();tree.position=map_to_world(point);tree.scale=Vector3.ONE*2.0;tree.rotation.y=fmod(point.x+point.y,TAU);stage.add_child(tree);trees[str(point)]=tree
	var landmark: Vector2=constants.get("LANDMARK",Vector2.ZERO)
	if ResourceLoader.exists("res://legacy/assets/three_d/environment/temple.glb") and landmark!=Vector2.ZERO:
		var temple=load("res://legacy/assets/three_d/environment/temple.glb").instantiate();temple.position=map_to_world(landmark);temple.scale=Vector3.ONE*3.5;stage.add_child(temple)

func make_actor(cls: String,profile: Dictionary)->Node3D:
	var actor=Node3D.new();actor.set_script(model_script);actor.character_class=cls;actor.scale=Vector3.ONE*.78;return actor

func present(snapshot: Dictionary):
	var own: Dictionary=session.private_view
	if own.is_empty():return
	var region=str(own.kingdom.adventure.run.get("region","wildwood"));build_region(region)
	var local_id=multiplayer.get_unique_id();var player_data: Dictionary={}
	for row in snapshot.get("players",[]):
		var id=int(row.id)
		if str(row.region)!=region:continue
		var player=session.level.players_container.get_node_or_null(str(id))
		if not player:continue
		var position=map_to_world(Vector2(float(row.x),float(row.y)))+Vector3(0,.4,0)
		player.position=player.position.lerp(position,.82)
		player_data[id]=row
		if not actors.has(id):
			var avatar=make_actor(str(row.hero.get("class","warrior")),row.profile);player.add_child(avatar);actors[id]=avatar
		var avatar: Node3D=actors[id]
		avatar.position=Vector3.ZERO;avatar.character_class=str(row.hero.get("class","warrior"));avatar.apply_profile(row.profile)
		var facing=row.get("facing",[0,-1000]);if facing.size()==2:avatar.rotation.y=Vector2(float(facing[0]),float(facing[1])).angle()+PI/2
		var previous: Vector2=known_enemies.get("player_%d"%id,Vector2(float(row.x),float(row.y)))
		avatar.moving=1.0 if previous.distance_to(Vector2(float(row.x),float(row.y)))>.5 else 0.0
		known_enemies["player_%d"%id]=Vector2(float(row.x),float(row.y))
		var state: Dictionary=known_player_state.get(id,{"swing":0,"dash":0,"hp":int(row.hero.hp),"xp":int(row.hero.xp)})
		if int(row.swing)>int(state.swing):avatar.cue("Attack")
		if int(row.dash)>int(state.dash):avatar.cue("Dodge")
		if int(row.hero.hp)<int(state.hp):_floating_text(player.position+Vector3(0,2.3,0),"−%d"%[int(state.hp)-int(row.hero.hp)],Color("ff7067"))
		if int(row.hero.xp)>int(state.xp):_floating_text(player.position+Vector3(0,2.65,0),"+%d XP"%[int(row.hero.xp)-int(state.xp)],Color("ffe38a"))
		avatar.defeated=bool(row.hero.get("defeated",false));known_player_state[id]={"swing":int(row.swing),"dash":int(row.dash),"hp":int(row.hero.hp),"xp":int(row.hero.xp)}
	for id in actors.keys():
		if not player_data.has(id):
			if is_instance_valid(actors[id]):actors[id].queue_free()
			actors.erase(id)
	var run: Dictionary=own.kingdom.adventure.run
	var active: bool=bool(run.get("active",false))
	_update_city(own,active)
	var live_ids: Dictionary={}
	var report=session.private_view.get("kingdom",{}).get("adventure",{}).get("run",{}).get("enemies",[])
	for enemy in report:
		var id=int(enemy.id);live_ids[id]=true
		if not monsters.has(id):monsters[id]=_spawn_monster(str(enemy.kind))
		var monster: Node3D=monsters[id];var destination:=map_to_world(Vector2(float(enemy.x),float(enemy.y)));monster.position=monster.position.lerp(destination,.48);monster.visible=active and int(enemy.hp)>0;monster.set_meta("enemy_state",str(enemy.get("state","idle")))
		var ratio=clampf(float(enemy.hp)/maxf(_enemy_max(enemy.kind),1),0,1)
		monster.scale=Vector3.ONE*(1.0 if not str(enemy.kind).contains("heart") else 1.7)
		if monster.has_node("Vitals/Fill"):monster.get_node("Vitals/Fill").scale.x=ratio
		var previous_hp:=int(known_enemy_hp.get(id,int(enemy.hp)))
		if int(enemy.hp)<previous_hp:_floating_text(monster.position+Vector3(0,2.2,0),"−%d"%[previous_hp-int(enemy.hp)],Color("ffe1ad"))
		known_enemy_hp[id]=int(enemy.hp)
	for id in monsters.keys():
		if not live_ids.has(id):monsters[id].queue_free();monsters.erase(id);known_enemy_hp.erase(id)
	for id in monsters:
		var ring=monsters[id].get_node_or_null("SelectionRing")
		if ring:ring.visible=int(id)==session.selected_id and monsters[id].visible
	_sync_loot(run)

func _sync_loot(run: Dictionary):
	var alive: Dictionary={}
	for entry in run.get("loot",[]):
		if entry.get("taken",false):continue
		var id=int(entry.id);alive[id]=true
		if not loot_nodes.has(id) or not is_instance_valid(loot_nodes.get(id)):
			var root:=Node3D.new();root.name="Loot_%d"%id;var mesh:=MeshInstance3D.new();var orb:=SphereMesh.new();orb.radius=.2;orb.height=.4;mesh.mesh=orb
			var material:=StandardMaterial3D.new();material.albedo_color=Color("edc873") if str(entry.get("recipe",""))!="" else Color("7fd3ad");material.emission_enabled=true;material.emission=material.albedo_color;material.emission_energy_multiplier=.7;material.metallic=.35;mesh.material_override=material;root.add_child(mesh)
			var label:=Label3D.new();label.text=str(entry.get("recipe",entry.get("resource","Drop"))).replace("_"," ").capitalize();label.font_size=18;label.pixel_size=.009;label.position.y=.45;label.modulate=Color("fff0c7");root.add_child(label);stage.add_child(root);loot_nodes[id]=root
		var drop: Node3D=loot_nodes[id];drop.position=map_to_world(Vector2(float(entry.x),float(entry.y)))
	for id in loot_nodes.keys():
		if not alive.has(id):loot_nodes[id].queue_free();loot_nodes.erase(id)

func _unhandled_input(event: InputEvent):
	var screen:=Vector2.ZERO
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:screen=event.position
	elif event is InputEventScreenTouch and event.pressed:screen=event.position
	else:return
	var camera:=get_viewport().get_camera_3d()
	if not camera:return
	var origin:=camera.project_ray_origin(screen);var direction:=camera.project_ray_normal(screen)
	var hit=Plane(Vector3.UP,0.0).intersects_ray(origin,direction)
	if hit is Vector3:
		if session.move_building_id>0:
			var cell:=_cell_near(Vector2(hit.x,hit.z),true)
			if cell>=0:
				session.action("move_building",{"id":session.move_building_id,"cell":cell});session.move_building_id=0;session.selected_building_id=0;session.hud._close_page()
		elif not session.private_view.kingdom.adventure.run.get("active",false):_select_building_near(Vector2(hit.x,hit.z))
		else:_select_enemy_near(Vector2(hit.x,hit.z))

func _update_city(world: Dictionary,expedition: bool):
	if expedition:
		city_signature="";worker_signature=""
		for id in city_nodes:
			if is_instance_valid(city_nodes[id]):city_nodes[id].queue_free()
		city_nodes.clear();city_positions.clear()
		for id in city_workers:
			if is_instance_valid(city_workers[id]):city_workers[id].queue_free()
		city_workers.clear();session.selected_building_id=0
		return
	var key:=str(world.settlements[0].cell)+str(world.kingdom.buildings.map(func(building):return [int(building.id),str(building.kind),int(building.cell),int(building.level)]))
	if city_signature!=key:
		city_signature=key
		for id in city_nodes:
			if is_instance_valid(city_nodes[id]):city_nodes[id].queue_free()
		city_nodes.clear();city_positions.clear()
		for building in world.kingdom.buildings:
			var point:=_city_point(world,int(building.cell));var node:=_make_building(world,building);node.position=point;stage.add_child(node)
			city_nodes[int(building.id)]=node;city_positions[int(building.id)]=Vector2(point.x,point.z)
	var jobs: Dictionary=world.get("colony",{}).get("jobs",{});var job_key: Array=[]
	for worker in world.kingdom.workers:
		var job: Dictionary=jobs.get(str(int(worker.id)),{});job_key.append([int(worker.id),int(worker.get("building",0)),str(job.get("resource","")),int(job.get("cell",-1))])
	var next_worker_signature:=str(job_key)
	if worker_signature!=next_worker_signature:
		worker_signature=next_worker_signature
		for id in city_workers:
			if is_instance_valid(city_workers[id]):city_workers[id].queue_free()
		city_workers.clear()
		for worker in world.kingdom.workers:
			var id:=int(worker.id);var actor:=_make_worker(worker,world);actor.position=_worker_position(worker,world);stage.add_child(actor);city_workers[id]=actor
	var estate=load("res://legacy/scripts/estate.gd")
	for building in world.kingdom.buildings:
		if not city_nodes.has(int(building.id)):continue
		var state=estate.collection_state(world,int(building.id));var marker=city_nodes[int(building.id)].get_node_or_null("ReadyMarker")
		if marker:marker.visible=str(state.get("code",""))=="ready" or bool(state.get("built",false))

func _worker_position(worker: Dictionary,world: Dictionary)->Vector3:
	var id:=int(worker.id);var point:=Vector3(-6,0,13.5)
	var jobs=world.get("colony",{}).get("jobs",{})
	if jobs.has(str(id)):point=_city_point(world,int(jobs[str(id)].cell))
	elif int(worker.get("building",0))>0 and city_positions.has(int(worker.building)):
		var building: Vector2=city_positions[int(worker.building)];var offset=Vector2(sin(float(id)*2.3),cos(float(id)*2.3))*1.65;point=Vector3(building.x+offset.x,0,building.y+offset.y)
	else:point+=Vector3(sin(float(id)*2.3)*1.6,0,cos(float(id)*2.3)*1.6)
	return point

func _make_worker(worker: Dictionary,world: Dictionary)->Node3D:
	var root:=Node3D.new();root.name="CreatureWorker_%d"%int(worker.id)
	var skin:=StandardMaterial3D.new();skin.albedo_color=Color("a57d59");skin.roughness=.8
	var tunic:=StandardMaterial3D.new();tunic.albedo_color=Color("54644c");tunic.roughness=.9
	var leather:=StandardMaterial3D.new();leather.albedo_color=Color("4b3527");leather.roughness=.85
	var gold:=StandardMaterial3D.new();gold.albedo_color=Color("c99a53");gold.metallic=.35
	var torso:=MeshInstance3D.new();torso.name="Body";var capsule:=CapsuleMesh.new();capsule.radius=.32;capsule.height=1.25;torso.mesh=capsule;torso.position.y=.78;torso.material_override=tunic;root.add_child(torso)
	var head:=MeshInstance3D.new();var sphere:=SphereMesh.new();sphere.radius=.3;sphere.height=.6;head.mesh=sphere;head.position=Vector3(0,1.58,-.05);head.material_override=skin;root.add_child(head)
	for side in [-1,1]:
		var ear:=MeshInstance3D.new();var cone:=CylinderMesh.new();cone.bottom_radius=.13;cone.top_radius=.015;cone.height=.38;ear.mesh=cone;ear.position=Vector3(.32*side,1.62,0);ear.rotation.z=deg_to_rad(-25*side);ear.material_override=skin;root.add_child(ear)
	var hat:=MeshInstance3D.new();var cap:=CylinderMesh.new();cap.top_radius=.05;cap.bottom_radius=.31;cap.height=.24;hat.mesh=cap;hat.position.y=1.91;hat.material_override=leather;root.add_child(hat)
	var arm:=MeshInstance3D.new();arm.name="WorkArm";var limb:=CapsuleMesh.new();limb.radius=.11;limb.height=.62;arm.mesh=limb;arm.position=Vector3(.4,1.05,-.1);arm.rotation.z=-.45;arm.material_override=skin;root.add_child(arm)
	var eye_material:=StandardMaterial3D.new();eye_material.albedo_color=Color("241c16");eye_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	for side in [-1,1]:
		var eye:=MeshInstance3D.new();var dot:=SphereMesh.new();dot.radius=.035;dot.height=.07;eye.mesh=dot;eye.position=Vector3(.1*side,1.62,-.32);eye.material_override=eye_material;root.add_child(eye)
	var tool:=Node3D.new();tool.name="Tool";tool.position=Vector3(.55,1.05,-.1);arm.add_child(tool)
	var handle:=MeshInstance3D.new();var bar:=BoxMesh.new();bar.size=Vector3(.07,.72,.07);handle.mesh=bar;handle.material_override=leather;tool.add_child(handle)
	var head_tool:=MeshInstance3D.new();var block:=BoxMesh.new();block.size=Vector3(.38,.18,.14);head_tool.mesh=block;head_tool.position.y=.32;head_tool.material_override=gold;tool.add_child(head_tool)
	var label_node:=Label3D.new();label_node.text=str(worker.get("name","İşçi"));label_node.font_size=24;label_node.pixel_size=.009;label_node.position.y=2.2;label_node.modulate=Color("e9ddb9");root.add_child(label_node)
	return root

func _city_point(world: Dictionary,cell: int)->Vector3:
	var layout=load("res://legacy/scripts/settlement_layout.gd");var anchor=layout.point(world,int(load("res://legacy/scripts/kingdom.gd").home(world).cell));var point=layout.point(world,cell)
	return Vector3(-6.0+(point.x-anchor.x)*.025,0.0,13.5+(point.y-anchor.y)*.025)

func _make_building(world: Dictionary,data: Dictionary)->Node3D:
	var root:=Node3D.new();root.name="Building_%d_%s"%[int(data.id),str(data.kind)]
	var definitions=load("res://legacy/scripts/kingdom.gd").buildings();var info: Dictionary=definitions.get(str(data.kind),{})
	var colors={"lumber":Color("705137"),"farm":Color("91804b"),"quarry":Color("77776e"),"mine":Color("545b63"),"townhall":Color("66533f"),"barracks":Color("695047"),"forge":Color("614c46"),"temple":Color("777263"),"storage":Color("786147"),"house":Color("80634a")};var base_color: Color=colors.get(str(data.kind),Color("75634f"))
	var stone:=StandardMaterial3D.new();stone.albedo_color=Color("4c4942");stone.roughness=.94
	var wall_material:=StandardMaterial3D.new();wall_material.albedo_color=base_color;wall_material.roughness=.86
	var roof_material:=StandardMaterial3D.new();roof_material.albedo_color=base_color.darkened(.28);roof_material.roughness=.9
	var platform:=MeshInstance3D.new();var plinth:=BoxMesh.new();plinth.size=Vector3(2.5,.18,2.5);platform.mesh=plinth;platform.position.y=.09;platform.material_override=stone;root.add_child(platform)
	var walls:=MeshInstance3D.new();var box:=BoxMesh.new();box.size=Vector3(1.92,1.45,1.92);walls.mesh=box;walls.position.y=.9;walls.material_override=wall_material;root.add_child(walls)
	var roof:=MeshInstance3D.new();var prism:=PrismMesh.new();prism.size=Vector3(2.25,.95,2.25);roof.mesh=prism;roof.position.y=2.05;roof.material_override=roof_material;root.add_child(roof)
	if str(data.kind) in ["barracks","training_ground"] and ResourceLoader.exists("res://legacy/assets/three_d/environment/barracks.glb"):
		walls.queue_free();roof.queue_free();var model=load("res://legacy/assets/three_d/environment/barracks.glb").instantiate();model.scale=Vector3.ONE*1.35;model.position.y=.12;root.add_child(model)
	elif str(data.kind) in ["temple","sanctuary"] and ResourceLoader.exists("res://legacy/assets/three_d/environment/temple.glb"):
		walls.queue_free();roof.queue_free();var model=load("res://legacy/assets/three_d/environment/temple.glb").instantiate();model.scale=Vector3.ONE*1.2;model.position.y=.12;root.add_child(model)
	var label_node:=Label3D.new();label_node.text=_building_name(info,str(data.kind))+" · "+str(int(data.level));label_node.position.y=2.9;label_node.font_size=32;label_node.pixel_size=.008;label_node.modulate=Color("f1e1bd");root.add_child(label_node)
	var state=load("res://legacy/scripts/estate.gd").collection_state(world,int(data.id));var marker:=MeshInstance3D.new();marker.name="ReadyMarker";var orb:=SphereMesh.new();orb.radius=.16;orb.height=.32;marker.mesh=orb;marker.position=Vector3(0,3.35,0);var glow:=StandardMaterial3D.new();glow.albedo_color=Color("ffdb80");glow.emission_enabled=true;glow.emission=Color("ffb52e");glow.emission_energy_multiplier=2;marker.material_override=glow;marker.visible=str(state.code)=="ready" or bool(state.built);root.add_child(marker)
	var ring:=MeshInstance3D.new();ring.name="SelectionRing";var torus:=TorusMesh.new();torus.inner_radius=1.25;torus.outer_radius=1.42;ring.mesh=torus;ring.position.y=.21;ring.material_override=glow;ring.visible=int(data.id)==session.selected_building_id;root.add_child(ring)
	return root

func _building_name(info: Dictionary,fallback: String)->String:
	var raw=info.get("name",fallback)
	return str(raw[1]) if raw is Array and raw.size()>1 else str(raw)

func _select_building_near(point: Vector2) -> bool:
	var nearest:=INF;var target:=0
	for id in city_positions:
		var distance: float=city_positions[id].distance_to(point)
		if distance<nearest:nearest=distance;target=int(id)
	if target==0 or nearest>1.8:return false
	session.selected_building_id=target
	for id in city_nodes:
		var ring=city_nodes[id].get_node_or_null("SelectionRing");if ring:ring.visible=int(id)==target
	session.hud.show_building(target);return true

func _cell_near(point: Vector2,only_valid: bool)->int:
	var world=session.private_view;var target:=-1;var nearest:=INF;var K=load("res://legacy/scripts/kingdom.gd")
	for cell in range(world.cells.size()):
		if only_valid and not K.valid_site(world,str(world.kingdom.buildings.filter(func(building):return int(building.id)==session.move_building_id)[0].kind),cell,session.move_building_id):continue
		var location:=_city_point(world,cell);var distance:=Vector2(location.x,location.z).distance_to(point)
		if distance<nearest:nearest=distance;target=cell
	return target if nearest<1.8 else -1

func _select_enemy_near(point: Vector2) -> bool:
	var nearest:=INF;var target:=0
	for enemy in session.private_view.get("kingdom",{}).get("adventure",{}).get("run",{}).get("enemies",[]):
		if int(enemy.hp)<=0:continue
		var world=map_to_world(Vector2(float(enemy.x),float(enemy.y)));var distance: float=Vector2(world.x,world.z).distance_to(point)
		if distance<nearest:nearest=distance;target=int(enemy.id)
	if target==0 or nearest>1.15:return false
	session.selected_id=target
	for id in monsters:
		var ring=monsters[id].get_node_or_null("SelectionRing")
		if ring:ring.visible=int(id)==target and monsters[id].visible
	if session.hud:session.hud.refresh()
	return true
func _enemy_max(kind: String)->float:
	var data=load("res://legacy/scripts/adventure.gd").enemies().get(kind,{})
	return float(data.get("health",100))

func _spawn_monster(kind: String)->Node3D:
	var actor=Node3D.new();actor.name="Mob_%s"%kind;stage.add_child(actor)
	var colors={"wolf":Color("817765"),"thorn":Color("456044"),"spider":Color("322b38"),"thornheart":Color("754245"),"stone_crawler":Color("646a66"),"cave_stalker":Color("414d58"),"dune_stalker":Color("8d6748"),"dune_scorpion":Color("a46b42"),"ruin_sentinel":Color("77745e"),"sunward_warden":Color("a28a5c"),"sun_shade":Color("373945")}
	var c:Color=colors.get(kind,Color("687278"))
	var body:=MeshInstance3D.new();body.name="Body";var capsule:=CapsuleMesh.new();capsule.radius=.45;capsule.height=1.35;body.mesh=capsule;body.position.y=.68;var material:=StandardMaterial3D.new();material.albedo_color=c;material.roughness=.78;body.material_override=material;actor.add_child(body)
	var head:=MeshInstance3D.new();var ball:=SphereMesh.new();ball.radius=.28;ball.height=.56;head.mesh=ball;head.position=Vector3(0,1.22,-.24);head.material_override=material;actor.add_child(head)
	var glow:=StandardMaterial3D.new();glow.albedo_color=Color("ffb66b");glow.emission_enabled=true;glow.emission=Color("ff7c2f");glow.emission_energy_multiplier=1.8
	for side in [-1,1]:
		var eye:=MeshInstance3D.new();var orb:=SphereMesh.new();orb.radius=.055;orb.height=.11;eye.mesh=orb;eye.position=Vector3(.12*side,1.27,-.48);eye.material_override=glow;actor.add_child(eye)
	for i in 4:
		var leg:=MeshInstance3D.new();leg.name="Leg_%d"%i;var shape:=CapsuleMesh.new();shape.radius=.1;shape.height=.6;leg.mesh=shape;leg.position=Vector3(-.25 if i%2==0 else .25,.25,.22 if i<2 else -.22);leg.rotation.z=.25 if i%2==0 else -.25;leg.material_override=material;actor.add_child(leg)
	var vitals:=Node3D.new();vitals.name="Vitals";actor.add_child(vitals)
	var telegraph:=MeshInstance3D.new();telegraph.name="Telegraph";var warning_ring:=TorusMesh.new();warning_ring.inner_radius=.72;warning_ring.outer_radius=.84;telegraph.mesh=warning_ring;telegraph.position.y=.035;var warning_mat:=StandardMaterial3D.new();warning_mat.albedo_color=Color("f3644e");warning_mat.emission_enabled=true;warning_mat.emission=Color("d83226");warning_mat.emission_energy_multiplier=1.5;warning_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;telegraph.material_override=warning_mat;telegraph.visible=false;actor.add_child(telegraph)
	var ring:=MeshInstance3D.new();ring.name="SelectionRing";var torus:=TorusMesh.new();torus.inner_radius=.62;torus.outer_radius=.76;ring.mesh=torus;ring.position.y=.045;var selected_material:=StandardMaterial3D.new();selected_material.albedo_color=Color("f0c465");selected_material.emission_enabled=true;selected_material.emission=Color("ba7a22");selected_material.emission_energy_multiplier=1.25;selected_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;ring.material_override=selected_material;ring.visible=false;actor.add_child(ring)
	var back:=MeshInstance3D.new();var box:=BoxMesh.new();box.size=Vector3(1,.08,.05);back.mesh=box;back.position=Vector3(0,1.9,0);var dark:=StandardMaterial3D.new();dark.albedo_color=Color("251f20");back.material_override=dark;vitals.add_child(back)
	var fill:=MeshInstance3D.new();fill.name="Fill";fill.mesh=box;fill.position=Vector3(0,1.9,-.03);var hp:=StandardMaterial3D.new();hp.albedo_color=Color("cd5548");fill.material_override=hp;vitals.add_child(fill)
	if kind in ["stone_crawler","ruin_sentinel","sunward_warden","thornheart"] and ResourceLoader.exists("res://legacy/assets/three_d/characters/golem.glb"):
		var golem=load("res://legacy/assets/three_d/characters/golem.glb").instantiate();golem.scale=Vector3.ONE*1.3;actor.add_child(golem);body.visible=false;head.visible=false
	return actor

