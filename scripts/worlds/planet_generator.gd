class_name PlanetGenerator
extends RefCounted
## Generates repeatable physical and ecological properties from a system seed and body index.

const PLANET_TYPES: Array[String] = ["rocky", "desert", "oceanic", "terrestrial", "ice"]
const ATMOSPHERES: Array[String] = ["none", "thin carbon dioxide", "nitrogen-oxygen", "dense carbon dioxide", "methane-rich", "nitrogen"]
const BIOMES: Array[String] = ["barren", "polar", "arid", "temperate", "oceanic", "volcanic", "tundra", "tropical"]


static func generate_planet(system_seed: int, body: Dictionary) -> Dictionary:
	var body_id := int(body.get("id", 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = _mix_seed(system_seed, body_id + 1)
	var kind := clampi(int(body.get("kind", 0)), 0, PLANET_TYPES.size() - 1)
	var planet_type: String = PLANET_TYPES[kind]
	var radius_km := rng.randf_range(2400.0, 14500.0)
	var gravity := clampf(pow(radius_km / 6371.0, 0.9) * rng.randf_range(0.72, 1.24), 0.08, 2.8)
	var temperature := _temperature_for_type(kind, rng)
	var habitability := _habitability_for_type(kind, temperature, rng)
	var atmosphere: String = ATMOSPHERES[rng.randi_range(0, ATMOSPHERES.size() - 1)]
	var biome := _biome_for_type(kind, temperature, rng)
	var water := rng.randf_range(0.0, 1.0)
	if kind == 2:
		water = rng.randf_range(0.68, 1.0)
	elif kind == 4:
		water = rng.randf_range(0.12, 0.72)
	elif kind == 1:
		water = rng.randf_range(0.0, 0.18)
	var resources := {
		"iron": rng.randf_range(0.05, 1.0),
		"rare_metals": rng.randf_range(0.0, 0.72),
		"silicates": rng.randf_range(0.18, 1.0),
		"volatiles": rng.randf_range(0.0, 0.85),
		"water": water,
		"biomass": rng.randf_range(0.0, 0.95) * habitability
	}
	if kind == 1 or kind == 3:
		resources["silicates"] = maxf(float(resources["silicates"]), 0.55)
	if kind == 2 or kind == 4:
		resources["water"] = maxf(float(resources["water"]), 0.65)
	var life_chance := habitability * 0.62
	var biosphere := rng.randf() < life_chance
	return {
		"id": body_id,
		"name": str(body.get("name", "Unnamed World")),
		"type": planet_type,
		"radius_km": radius_km,
		"gravity_g": gravity,
		"day_length_hours": rng.randf_range(8.0, 180.0),
		"year_length_days": rng.randf_range(35.0, 1800.0),
		"surface_temperature_c": temperature,
		"atmosphere": atmosphere,
		"biome": biome,
		"water_coverage": water,
		"habitability": habitability,
		"biosphere": biosphere,
		"moon_count": rng.randi_range(0, 4),
		"resources": resources
	}


static func _temperature_for_type(kind: int, rng: RandomNumberGenerator) -> float:
	match kind:
		0: return rng.randf_range(-70.0, 180.0)
		1: return rng.randf_range(12.0, 95.0)
		2: return rng.randf_range(-8.0, 48.0)
		3: return rng.randf_range(-25.0, 42.0)
		_: return rng.randf_range(-190.0, -20.0)


static func _habitability_for_type(kind: int, temperature: float, rng: RandomNumberGenerator) -> float:
	var base := 0.12
	match kind:
		0: base = 0.18
		1: base = 0.24
		2: base = 0.72
		3: base = 0.78
		4: base = 0.16
	var temperature_penalty := clampf(absf(temperature - 15.0) / 150.0, 0.0, 0.65)
	return clampf(base + rng.randf_range(-0.16, 0.16) - temperature_penalty, 0.02, 0.98)


static func _biome_for_type(kind: int, temperature: float, rng: RandomNumberGenerator) -> String:
	if temperature < -35.0:
		return "polar"
	if temperature > 65.0:
		return "volcanic" if kind == 0 else "arid"
	if kind == 2:
		return "oceanic"
	if kind == 3:
		return "temperate" if rng.randf() > 0.35 else "tropical"
	if kind == 1:
		return "arid"
	if kind == 4:
		return "tundra"
	return BIOMES[rng.randi_range(0, BIOMES.size() - 1)]


static func _mix_seed(seed_value: int, salt: int) -> int:
	var mixed: int = (seed_value * 1664525 + salt * 1013904223) & 0x7fffffff
	return maxi(mixed, 1)
