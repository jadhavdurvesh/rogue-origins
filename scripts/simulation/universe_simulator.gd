class_name UniverseSimulator
extends RefCounted
## Coordinates time across visited worlds, local trade routes and multi-world factions.

const WORLD := preload("res://scripts/simulation/world_simulator.gd")
const TRADE := preload("res://scripts/simulation/trade_simulator.gd")
const FACTION := preload("res://scripts/simulation/faction_simulator.gd")


static func ensure_faction(factions: Dictionary, system_seed: int, faction_index: int) -> String:
	var faction_id := "%d:faction:%d" % [system_seed, faction_index]
	if not factions.has(faction_id):
		factions[faction_id] = FACTION.create_faction(system_seed, faction_index)
	return faction_id


static func register_world(worlds: Dictionary, factions: Dictionary, routes: Array, system_seed: int, body: Dictionary) -> String:
	var world_id := "%s:%s" % [str(system_seed), str(body.get("id", 0))]
	if worlds.has(world_id):
		return world_id
	var faction_index := posmod(int(body.get("id", 0)), 3)
	var faction_id := ensure_faction(factions, system_seed, faction_index)
	var world: Dictionary = WORLD.create_world(system_seed, body, faction_id)
	worlds[world_id] = world
	if not world.get("settlement", {}).is_empty():
		for other_id_variant in worlds.keys():
			var other_id := str(other_id_variant)
			if other_id == world_id:
				continue
			var other: Dictionary = worlds[other_id]
			if int(other.get("system_seed", -1)) != system_seed:
				continue
			if other.get("settlement", {}).is_empty():
				continue
			var pair_key := _route_key(world_id, other_id)
			if not _route_exists(routes, pair_key):
				routes.append(TRADE.create_route(world_id, other_id, system_seed))
	return world_id


static func advance_days(days: int, worlds: Dictionary, factions: Dictionary, routes: Array) -> void:
	var safe_days := clampi(days, 0, 3650)
	for day in range(safe_days):
		for world_id in worlds.keys():
			var world: Dictionary = worlds[world_id]
			worlds[world_id] = WORLD.advance_days(world, 1)
		TRADE.simulate_day(worlds, routes)
		for faction_id in factions.keys():
			var faction: Dictionary = factions[faction_id]
			faction["days_into_month"] = int(faction.get("days_into_month", 0)) + 1
			if int(faction["days_into_month"]) >= 30:
				FACTION.simulate_month(faction, worlds)
				faction["days_into_month"] = 0
			factions[faction_id] = faction


static func route_summaries_for_world(world_id: String, routes: Array) -> Array[String]:
	var summaries: Array[String] = []
	for route_variant in routes:
		if not route_variant is Dictionary:
			continue
		var route: Dictionary = route_variant
		if str(route.get("from", "")) == world_id or str(route.get("to", "")) == world_id:
			summaries.append("%s • %s • capacity %.1f/day • cargo: %s" % [
				str(route.get("from", "?")),
				str(route.get("to", "?")),
				float(route.get("capacity_per_day", 0.0)),
				str(route.get("last_cargo", "none"))
			])
	return summaries


static func _route_key(first: String, second: String) -> String:
	var endpoints := [first, second]
	endpoints.sort()
	return "%s<->%s" % [endpoints[0], endpoints[1]]


static func _route_exists(routes: Array, route_id: String) -> bool:
	for route_variant in routes:
		if route_variant is Dictionary:
			var route: Dictionary = route_variant
			if _route_key(str(route.get("from", "")), str(route.get("to", ""))) == route_id:
				return true
	return false
