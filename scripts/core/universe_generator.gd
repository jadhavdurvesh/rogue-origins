class_name UniverseGenerator
extends RefCounted
## Deterministic generation for an unbounded coordinate-based galaxy.

const STAR_NAMES: Array[String] = [
	"Aster", "Borealis", "Cygnus", "Damar", "Erebus", "Fallow",
	"Helion", "Ilyra", "Junon", "Kestrel", "Lyra", "Morrow",
	"Nyx", "Orpheus", "Pavo", "Quillon", "Rhea", "Solis",
	"Talos", "Umbra", "Vega", "Warden", "Xanthe", "Yarrow", "Zenith"
]
const BODY_NAMES: Array[String] = [
	"Vesper", "Nacre", "Orison", "Thalos", "Mira", "Calder",
	"Iskra", "Aven", "Serein", "Tarn", "Cinder", "Oriel",
	"Pelagos", "Rime", "Sable", "Eidolon", "Neris", "Koru"
]
const SECTOR_SIZE := 1800.0
const SYSTEMS_PER_SECTOR := 14


static func galaxy_systems(seed: int, count: int = 90, radius: float = 900.0) -> Array[Dictionary]:
	# Kept for compatibility with old saves/tools; new maps should use generate_sector().
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var systems: Array[Dictionary] = []
	for i in range(count):
		var angle := rng.randf_range(0.0, TAU)
		var distance := sqrt(rng.randf()) * radius
		var pos := Vector2(cos(angle), sin(angle)) * distance
		var system_seed := int(rng.randi())
		systems.append(_system_record(seed, 0, 0, i, pos, system_seed, rng))
	return systems


static func generate_sector(universe_seed: int, sector_x: int, sector_y: int, systems_per_sector: int = SYSTEMS_PER_SECTOR) -> Array[Dictionary]:
	var sector_seed := _coordinate_seed(universe_seed, sector_x, sector_y)
	var rng := RandomNumberGenerator.new()
	rng.seed = sector_seed
	var systems: Array[Dictionary] = []
	var safe_count := clampi(systems_per_sector, 1, 64)
	for index in range(safe_count):
		var local_position := Vector2(
			rng.randf_range(60.0, SECTOR_SIZE - 60.0),
			rng.randf_range(60.0, SECTOR_SIZE - 60.0)
		)
		var absolute_position := Vector2(sector_x * SECTOR_SIZE, sector_y * SECTOR_SIZE) + local_position
		var system_seed := int(rng.randi())
		systems.append(_system_record(universe_seed, sector_x, sector_y, index, absolute_position, system_seed, rng))
	return systems


static func star_system(seed: int, planet_count: int = -1) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var count := planet_count if planet_count > 0 else rng.randi_range(2, 9)
	var primary_radius := rng.randf_range(28.0, 45.0)
	var star_count := 2 if rng.randf() < 0.24 else 1
	var stars: Array[Dictionary] = []
	stars.append({
		"name": "%s A" % _generated_name(rng, STAR_NAMES),
		"class": rng.randi_range(0, 4),
		"radius": primary_radius,
		"offset": Vector2.ZERO,
		"luminosity": rng.randf_range(0.65, 1.4)
	})
	if star_count == 2:
		var companion_radius := primary_radius * rng.randf_range(0.35, 0.78)
		var separation := rng.randf_range(22.0, 52.0)
		stars.append({
			"name": "%s B" % _generated_name(rng, STAR_NAMES),
			"class": rng.randi_range(0, 4),
			"radius": companion_radius,
			"offset": Vector2(separation, 0.0),
			"luminosity": rng.randf_range(0.08, 0.55)
		})
	var bodies: Array[Dictionary] = []
	for i in range(count):
		var orbit := 125.0 + float(i) * 86.0 + rng.randf_range(-12.0, 12.0)
		var moon_count := rng.randi_range(0, 4)
		var moons: Array[Dictionary] = []
		for moon_index in range(moon_count):
			moons.append({
				"id": moon_index,
				"orbit": rng.randf_range(1.7, 3.4) * float(moon_index + 1),
				"radius": rng.randf_range(1.1, 2.8),
				"phase": rng.randf_range(0.0, TAU),
				"speed": rng.randf_range(0.8, 2.4) / float(moon_index + 1)
			})
		bodies.append({
			"id": i,
			"name": "%s %s" % [_generated_name(rng, BODY_NAMES), _roman(i + 1)],
			"orbit": orbit,
			"radius": rng.randf_range(9.0, 22.0),
			"phase": rng.randf_range(0.0, TAU),
			"speed": rng.randf_range(0.08, 0.28) / sqrt(1.0 + float(i)),
			"kind": rng.randi_range(0, 4),
			"moon_count": moon_count,
			"moons": moons,
			"has_rings": rng.randf() < 0.12,
			"scanned": false
		})
	var belts: Array[Dictionary] = []
	if rng.randf() < 0.72:
		var belt_orbit := rng.randf_range(220.0, 420.0)
		belts.append({
			"orbit": belt_orbit,
			"width": rng.randf_range(12.0, 36.0),
			"density": rng.randf_range(0.2, 1.0),
			"seed": int(rng.randi())
		})
	var comets: Array[Dictionary] = []
	var comet_count := rng.randi_range(0, 3)
	for comet_index in range(comet_count):
		comets.append({
			"orbit": rng.randf_range(330.0, 520.0),
			"eccentricity": rng.randf_range(0.45, 0.82),
			"phase": rng.randf_range(0.0, TAU),
			"speed": rng.randf_range(0.012, 0.035),
			"radius": rng.randf_range(2.0, 4.0)
		})
	return {
		"seed": seed,
		"stars": stars,
		"star_radius": primary_radius,
		"star_class": int(stars[0]["class"]),
		"star_count": star_count,
		"bodies": bodies,
		"asteroid_belts": belts,
		"comets": comets
	}


static func _system_record(universe_seed: int, sector_x: int, sector_y: int, index: int, position: Vector2, system_seed: int, rng: RandomNumberGenerator) -> Dictionary:
	return {
		"id": "%d:%d:%d" % [sector_x, sector_y, index],
		"sector_x": sector_x,
		"sector_y": sector_y,
		"index": index,
		"universe_seed": universe_seed,
		"name": "%s %02d" % [_generated_name(rng, STAR_NAMES), rng.randi_range(1, 99)],
		"position": position,
		"seed": system_seed,
		"star_class": rng.randi_range(0, 4),
		"planet_count": rng.randi_range(2, 10)
	}


static func _generated_name(rng: RandomNumberGenerator, names: Array[String]) -> String:
	var prefix: String = names[rng.randi_range(0, names.size() - 1)]
	var suffix := ["", "", "", " Prime", " Minor", " Reach", " Drift", " Station"][rng.randi_range(0, 7)]
	return prefix + suffix


static func _coordinate_seed(universe_seed: int, x: int, y: int) -> int:
	var value: int = universe_seed
	value = int((value ^ (x * 374761393)) * 668265263) & 0x7fffffff
	value = int((value ^ (y * 1274126177)) * 2246822519) & 0x7fffffff
	return maxi(value, 1)


static func _roman(value: int) -> String:
	var numerals := ["I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X"]
	return numerals[clampi(value - 1, 0, numerals.size() - 1)]
