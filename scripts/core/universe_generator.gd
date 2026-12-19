class_name UniverseGenerator
extends RefCounted
## Stateless deterministic generation. A system is fully determined by its seed.

const STAR_NAMES: Array[String] = [
	"Aster", "Borealis", "Cygnus", "Damar", "Erebus", "Fallow",
	"Helion", "Ilyra", "Junon", "Kestrel", "Lyra", "Morrow"
]

const BODY_NAMES: Array[String] = [
	"Vesper", "Nacre", "Orison", "Thalos", "Mira", "Calder",
	"Iskra", "Aven", "Serein", "Tarn", "Cinder", "Oriel"
]


static func galaxy_systems(seed: int, count: int = 90, radius: float = 900.0) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var systems: Array[Dictionary] = []
	for i in range(count):
		var angle := rng.randf_range(0.0, TAU)
		var distance := sqrt(rng.randf()) * radius
		var pos := Vector2(cos(angle), sin(angle)) * distance
		var system_seed := int(rng.randi())
		systems.append({
			"id": i,
			"name": "%s %02d" % [STAR_NAMES[rng.randi_range(0, STAR_NAMES.size() - 1)], i + 1],
			"position": pos,
			"seed": system_seed,
			"star_class": rng.randi_range(0, 4),
			"planet_count": rng.randi_range(2, 9)
		})
	return systems


static func star_system(seed: int, planet_count: int = -1) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var count := planet_count if planet_count > 0 else rng.randi_range(2, 9)
	var star_radius := rng.randf_range(28.0, 45.0)
	var bodies: Array[Dictionary] = []
	for i in range(count):
		var orbit := 105.0 + float(i) * 78.0 + rng.randf_range(-12.0, 12.0)
		bodies.append({
			"id": i,
			"name": "%s %s" % [BODY_NAMES[rng.randi_range(0, BODY_NAMES.size() - 1)], _roman(i + 1)],
			"orbit": orbit,
			"radius": rng.randf_range(9.0, 22.0),
			"phase": rng.randf_range(0.0, TAU),
			"speed": rng.randf_range(0.08, 0.28) / sqrt(1.0 + float(i)),
			"kind": rng.randi_range(0, 4),
			"scanned": false
		})
	return {
		"seed": seed,
		"star_radius": star_radius,
		"star_class": rng.randi_range(0, 4),
		"bodies": bodies
	}


static func _roman(value: int) -> String:
	var numerals := ["I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX"]
	return numerals[clampi(value - 1, 0, numerals.size() - 1)]
