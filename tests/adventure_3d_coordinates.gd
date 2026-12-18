extends SceneTree
const C = preload("res://scripts/adventure_3d_coordinates.gd")
func _initialize():
	var maps = [preload("res://scripts/wildwood_map.gd"), preload("res://scripts/iron_hills_map.gd"), preload("res://scripts/ashen_desert_map.gd"), preload("res://scripts/sanctuary_map.gd")]
	var map = maps[0]
	var points = [map.START, map.LANDMARK, map.CHEST, map.HERBS, map.BOSS, Vector2(123.25, 765.75)]
	for point in points:
		assert(C.world_from_3d(C.world_to_3d(point)).is_equal_approx(point))
	for region in maps:
		for rect in region.solids(true):
			var box = C.obstacle_to_3d(rect)
			assert(C.world_from_3d(box.center).is_equal_approx(rect.get_center()))
			assert(is_equal_approx(box.size.x * C.UNITS_PER_METER, rect.size.x))
			assert(is_equal_approx(box.size.z * C.UNITS_PER_METER, rect.size.y))
	assert(C.direction_to_3d(Vector2.UP) == Vector3(0, 0, -1))
	print("3D coordinate mapping: landmarks and ", map.solids(true).size(), " existing collision footprints verified")
	quit()
