extends SceneTree
func _initialize():
	for key in ["temple_ruin","watchtower","brazier"]:
		var scene=load("res://assets/three_d/medieval/"+key+".tscn").instantiate()
		assert(scene is Node3D and scene.get_child_count()>5)
		for child in scene.get_children():
			assert(child is MeshInstance3D and child.mesh!=null)
			assert(child.mesh.get_aabb().size.x>0 and child.mesh.get_aabb().size.y>0)
		scene.free()
	print("Medieval environment: all three original scenes load with valid mesh bounds")
	quit()
