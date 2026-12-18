extends Node3D
# Visual study driven by the existing Wildwood map, not yet a playable scene.
const MAP = preload("res://scripts/wildwood_map.gd")
const COORD = preload("res://scripts/adventure_3d_coordinates.gd")
func _ready() -> void:
	# Map obstacles are visualized from the same source rectangles as the 2D simulation.
	var stone = StandardMaterial3D.new(); stone.albedo_color = Color("657265")
	for rect in MAP.solids(true):
		if rect.size.x < 30 and rect.size.y < 30: continue # Trees are drawn separately.
		var spec = COORD.obstacle_to_3d(rect, 1.5)
		var wall = MeshInstance3D.new(); var block = BoxMesh.new(); block.size = spec.size; block.material = stone
		wall.mesh = block; wall.position = spec.center; add_child(wall)
	for point in MAP.trees():
		var tree = Node3D.new()
		tree.position = COORD.world_to_3d(point)
		add_child(tree)
		var trunk = MeshInstance3D.new()
		var cylinder = CylinderMesh.new(); cylinder.top_radius = 0.12; cylinder.bottom_radius = 0.18; cylinder.height = 1.1
		trunk.mesh = cylinder; trunk.position.y = 0.55; tree.add_child(trunk)
		var crown = MeshInstance3D.new()
		var cone = CylinderMesh.new(); cone.top_radius = 0.0; cone.bottom_radius = 0.65; cone.height = 1.6
		var material = StandardMaterial3D.new(); material.albedo_color = Color("416f4c"); cone.material = material
		crown.mesh = cone; crown.position.y = 1.55; tree.add_child(crown)
