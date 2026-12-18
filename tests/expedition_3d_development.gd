extends SceneTree
var scene
var checks={}
func _initialize():call_deferred("run")
func run():
	scene=load("res://scenes/three_d/expedition_development.tscn").instantiate();root.add_child(scene);current_scene=scene;await process_frame;scene.set_physics_process(false)
	var w=scene.world;var r=w.kingdom.adventure.run;var a=load("res://scripts/adventure.gd");var p=Vector2(r.x,r.y)
	a.step(w,{"move":Vector2.RIGHT});checks.move=r.x>p.x
	var enemy=r.enemies[0];r.x=enemy.x;r.y=enemy.y+45;var hp=enemy.hp;var xp=w.kingdom.adventure.hero.xp
	for n in range(60):a.step(w,{"attack":true,"target_id":enemy.id})
	checks.real_damage=enemy.hp<hp;checks.real_death=enemy.hp==0;checks.real_xp=w.kingdom.adventure.hero.xp>xp;checks.real_loot=not r.loot.is_empty()
	for l in r.loot:
		r.x=l.x;r.y=l.y;a.interact(w,int(l.id))
	checks.pickup=r.picked>0;checks.valid_before_return=Persistence.validate(w)
	scene.command("return");checks.returned=not r.active and scene.frozen;checks.saved=not Persistence.load_world("user://3d-development-return.json").is_empty()
	print("3D_SLICE ",JSON.stringify(checks));quit(1 if checks.values().has(false) else 0)
