extends Node3D
# Development vertical slice. Uses the existing expedition simulation and private fixture.
const A=preload("res://scripts/adventure.gd")
const C=preload("res://scripts/adventure_3d_coordinates.gd")
var world:Dictionary
var models={}
var loot_models={}
var clock=0.0
var pending={}
var camera:Camera3D
var status:Label
var selected=0
var frozen=false
func mesh(parent,shape,point,color):
	var n=MeshInstance3D.new();n.mesh=shape;n.position=point;var mat=StandardMaterial3D.new();mat.albedo_color=color;n.material_override=mat;parent.add_child(n);return n
func _ready():
	world=Persistence.load_world("res://tests/fixtures/planet-v085e2.json")
	load("res://scripts/parallel_play.gd").ensure(world)
	if world.kingdom.adventure.run.get("active",false):A.exit(world)
	world.kingdom.adventure.run={}
	if world.kingdom.adventure.has("regions"):world.kingdom.adventure.regions.stored.erase("wildwood")
	if not A.enter(world,false,"wildwood"):push_error("Could not enter fixture expedition");return
	var sun=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-55,-25,0);sun.shadow_enabled=true;add_child(sun)
	var env=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("8ba8b4");env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color("bac9cf");env.environment.ambient_light_energy=.7;add_child(env)
	var ground=BoxMesh.new();ground.size=Vector3(24,.2,36);mesh(self,ground,Vector3(12,-.1,18),Color("557b50"))
	for rect in load("res://scripts/wildwood_map.gd").solids(load("res://scripts/parallel_play.gd").boss_locked(world)):
		if rect.size.x<30 and rect.size.y<30:continue
		var spec=C.obstacle_to_3d(rect,1.3);var box=BoxMesh.new();box.size=spec.size;mesh(self,box,spec.center,Color("667365"))
	for point in load("res://scripts/wildwood_map.gd").trees():
		var trunk=CylinderMesh.new();trunk.top_radius=.12;trunk.bottom_radius=.18;trunk.height=1.3;mesh(self,trunk,C.world_to_3d(point,.65),Color("735442"))
		for tier in range(3):
			var crown=CylinderMesh.new();crown.top_radius=0; crown.bottom_radius=.85-tier*.18;crown.height=1.3;mesh(self,crown,C.world_to_3d(point,1.3+tier*.55),Color("416b49").lightened(tier*.04))
	# Decorative structures stay outside the walkable collision footprints.
	for row in [["watchtower",Vector3(2,0,23)],["temple_ruin",Vector3(10.75,0,10.1)],["brazier",Vector3(5,0,33)],["brazier",Vector3(7.5,0,33)]]:
		var prop=load("res://assets/third_party/quaternius/village/Blacksmith.fbx").instantiate() if row[0]=="watchtower" else load("res://assets/three_d/medieval/"+row[0]+".tscn").instantiate();prop.position=row[1];add_child(prop)
	models[0]=load("res://scenes/three_d/knight_candidate.tscn").instantiate();add_child(models[0])
	for e in world.kingdom.adventure.run.enemies:models[int(e.id)]=actor(Color("875b49"),true)
	camera=Camera3D.new();camera.fov=55;add_child(camera);camera.make_current()
	var layer=CanvasLayer.new();add_child(layer);var panel=VBoxContainer.new();panel.position=Vector2(16,16);layer.add_child(panel)
	status=Label.new();panel.add_child(status)
	for item in [["Attack / Space","attack"],["Skill / Q","skill"],["Dodge / Shift","dodge"],["Potion / F","heal"],["Collect / E","interact"],["Next target / Tab","target"],["Return safely","return"]]:
		var key=item[1];var b=Button.new();b.text=item[0];b.custom_minimum_size=Vector2(180,40);panel.add_child(b);b.pressed.connect(func():command(key))
	var note=Label.new();note.text="3D DEVELOPMENT SLICE · placeholder meshes\nWASD to move · real expedition rules · private save";panel.add_child(note)
func actor(color,enemy):
	var root=Node3D.new();add_child(root)
	var torso=BoxMesh.new();torso.size=Vector3(.65,.45,1.1);mesh(root,torso,Vector3(0,.65,0),color)
	var head=BoxMesh.new();head.size=Vector3(.4,.4,.5);mesh(root,head,Vector3(0,.8,-.65),color.lightened(.15))
	for x in [-.23,.23]:
		for z in [-.35,.35]:
			var leg=BoxMesh.new();leg.size=Vector3(.16,.55,.18);mesh(root,leg,Vector3(x,.28,z),color.darkened(.2))
	for x in [-.14,.14]:
		var ear=PrismMesh.new();ear.size=Vector3(.15,.25,.2);mesh(root,ear,Vector3(x,1.08,-.6),color)
	var muzzle=BoxMesh.new();muzzle.size=Vector3(.28,.2,.35);mesh(root,muzzle,Vector3(0,.72,-.96),Color("343c40"))
	return root

func command(key):
	if key=="target":
		var enemies=world.kingdom.adventure.run.enemies.filter(func(e):return e.hp>0)
		if not enemies.is_empty():
			var ids=enemies.map(func(e):return int(e.id));selected=ids[(ids.find(selected)+1)%ids.size()]
	elif key=="interact":A.interact(world)
	elif key=="return":
		if A.exit(world):frozen=true;Persistence.save_world(world,"user://3d-development-return.json");status.text="Returned · collected cargo delivered · private save written"
	else:pending[key]=true
func _unhandled_input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		var keys={KEY_SPACE:"attack",KEY_Q:"skill",KEY_SHIFT:"dodge",KEY_F:"heal",KEY_E:"interact",KEY_TAB:"target"}
		if keys.has(event.keycode):command(keys[event.keycode]);get_viewport().set_input_as_handled()
func _physics_process(delta):
	if world.is_empty() or frozen:return
	clock+=minf(delta,.2)
	var direction=Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W))).limit_length(1)
	while clock>=.05:
		clock-=.05;var input=pending.duplicate();input.move=direction;input.target_id=selected
		if Input.is_physical_key_pressed(KEY_SPACE):input.attack=true
		A.step(world,input);pending.clear()
	var r=world.kingdom.adventure.run;var h=world.kingdom.adventure.hero;models[0].position=C.world_to_3d(Vector2(r.x,r.y));models[0].rotation.y=atan2(-float(r.facing[0]),-float(r.facing[1]));models[0].moving=direction.length();models[0].swing=float(r.swing);models[0].defeated=h.defeated
	for e in r.enemies:
		var n=models[int(e.id)];n.position=C.world_to_3d(Vector2(e.x,e.y));n.scale=Vector3.ONE*(1.3 if int(e.id)==selected else 1.0);n.rotation.z=PI*.5 if e.hp<=0 else sin(r.clock*.02)*.12 if e.state=="windup" else 0
	for l in r.loot:
		if not loot_models.has(l.id):
			var gem=SphereMesh.new();gem.radius=.16;gem.height=.32;loot_models[l.id]=mesh(self,gem,C.world_to_3d(Vector2(l.x,l.y),.3),Color("f2d47e"))
		loot_models[l.id].visible=not l.taken
	var focus=models[0].position;camera.position=focus+Vector3(0,9,12);camera.look_at(focus+Vector3(0,.6,0))
	status.text="Wildwood 3D\nHP %s · XP %s · loot %s\nTarget %s"%[h.hp,h.xp,r.picked,selected]
