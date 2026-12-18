extends SceneTree
func _initialize():
	for job in ["warrior","priest","mage","rogue"]:
		var model=load("res://assets/three_d/original/"+job+".tscn").instantiate()
		assert(model.has_node("Torso") and model.has_node("RightArm/Weapon") and model.has_node("LeftLeg"))
		model.set_script(load("res://scripts/original_3d_actor.gd"));root.add_child(model);model.moving=1;model.swing=100;model._process(.05)
		assert(absf(model.get_node("RightArm").rotation.x)>1)
		model.queue_free()
	print("Original 3D class model load, limb hierarchy and swing checks passed for all four classes")
	quit()
