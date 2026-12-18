extends RefCounted
# Existing simulation units remain authoritative; Godot's horizontal plane is X/Z.
const UNITS_PER_METER := 40.0
static func world_to_3d(point: Vector2, height: float = 0.0) -> Vector3:
	return Vector3(point.x / UNITS_PER_METER, height, point.y / UNITS_PER_METER)
static func world_from_3d(point: Vector3) -> Vector2:
	return Vector2(point.x * UNITS_PER_METER, point.z * UNITS_PER_METER)
static func direction_to_3d(direction: Vector2) -> Vector3:
	return Vector3(direction.x, 0.0, direction.y)
static func obstacle_to_3d(rect: Rect2, height: float = 2.0) -> Dictionary:
	return {"center": world_to_3d(rect.get_center(), height / 2.0), "size": Vector3(rect.size.x / UNITS_PER_METER, height, rect.size.y / UNITS_PER_METER)}
