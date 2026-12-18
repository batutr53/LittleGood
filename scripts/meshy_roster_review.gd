extends Node3D
# Asset inspection only; the gameplay actor is the same one used by inventory.
func _ready() -> void:
	for actor in [$Warrior,$Priest,$Mage,$Rogue]:
		var profile := {"class":actor.character_class,"specialization":"archer" if actor.character_class=="rogue" else actor.character_class,"parts": {},"weapon":{"id":1},"shield":{"id":1 if actor.character_class in ["warrior","priest"] else 0}}
		for slot in preload("res://scripts/equipment_3d_profile.gd").BODY_SLOTS:
			profile.parts[slot] = {"variant":"heavy"}
		actor.apply_profile(profile)

func action(clip: String) -> void:
	for actor in [$Warrior,$Priest,$Mage,$Rogue]:
		actor.defeated = clip == "Death"
		actor.moving = 1.0 if clip == "Running" else 0.0
		actor.cue(clip)
