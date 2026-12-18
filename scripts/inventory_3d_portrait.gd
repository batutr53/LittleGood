extends SubViewportContainer
var world: Dictionary
@onready var actor = $Viewport/Stage/Actor
func _ready() -> void:
	actor.character_class = str(world.kingdom.adventure.hero.get("class", "warrior"))
	# The child is configured before it enters the tree in create().
	actor.apply_world(world)
static func create(world_data: Dictionary, extent: Vector2) -> SubViewportContainer:
	var node = load("res://scenes/three_d/inventory_portrait.tscn").instantiate()
	node.world = world_data
	node.custom_minimum_size = extent
	node.get_node("Viewport/Stage/Actor").character_class = str(world_data.kingdom.adventure.hero.get("class", "warrior"))
	return node
