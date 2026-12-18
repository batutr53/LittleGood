extends RefCounted
# Read-only presentation adapter. Item ownership and equip rules remain in Hero/RPG.
const BODY_SLOTS = ["head", "armor", "hands", "legs", "feet"]
static func sample(world: Dictionary) -> Dictionary:
	var hero: Dictionary = world.get("kingdom", {}).get("adventure", {}).get("hero", {})
	var cls: String = str(hero.get("class", "warrior"))
	var profile: Dictionary = {"class": cls, "specialization":str(world.get("rpg",{}).get("progression",{}).get(cls,{}).get("specialization",cls)), "parts": {}, "weapon": {}, "shield": {}}
	var extra: Dictionary = world.get("rpg", {}).get("loadouts", {}).get(cls, {})
	for slot in BODY_SLOTS + ["weapon", "shield"]:
		var id: int = int(hero.get("equipment", {}).get(slot, extra.get(slot, 0)))
		var owned: Dictionary = load("res://legacy/scripts/industry.gd").item(world, id) if id > 0 else {}
		var recipe: String = str(owned.get("recipe", ""))
		var state: Dictionary = load("res://legacy/scripts/armory.gd").state(world, id)
		var entry: Dictionary = {"id": id if not owned.is_empty() else 0, "recipe": recipe,
			"variant": "light" if recipe == "leather_armor" else "heavy",
			"normal": int(state.normal), "rebirth": int(state.rebirth), "element": str(state.element)}
		if slot in BODY_SLOTS: profile.parts[slot] = entry
		else: profile[slot] = entry
	return profile
