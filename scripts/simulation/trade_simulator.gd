class_name TradeSimulator
extends RefCounted
## Inter-settlement trade. Cargo moves only when a route has spare capacity and both markets benefit.

const TRADE_GOODS: Array[String] = ["food", "water", "energy", "fuel", "volatile", "ore", "components", "medicine", "luxuries"]


static func create_route(from_world: String, to_world: String, seed_value: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = _mix_seed(seed_value, _stable_hash(from_world) ^ _stable_hash(to_world))
	return {
		"id": "%s<->%s" % [from_world, to_world],
		"from": from_world,
		"to": to_world,
		"capacity_per_day": rng.randf_range(12.0, 45.0),
		"tariff": rng.randf_range(0.01, 0.12),
		"total_units_moved": 0.0,
		"last_cargo": "No cargo yet",
		"active": true
	}


static func simulate_day(worlds: Dictionary, routes: Array) -> void:
	for route_index in range(routes.size()):
		var route: Dictionary = routes[route_index]
		if not bool(route.get("active", true)):
			continue
		var from_id := str(route.get("from", ""))
		var to_id := str(route.get("to", ""))
		if not worlds.has(from_id) or not worlds.has(to_id):
			continue
		var from_world: Dictionary = worlds[from_id]
		var to_world: Dictionary = worlds[to_id]
		var from_settlement: Dictionary = from_world.get("settlement", {})
		var to_settlement: Dictionary = to_world.get("settlement", {})
		if from_settlement.is_empty() or to_settlement.is_empty():
			continue
		var from_economy: Dictionary = from_settlement.get("economy", {})
		var to_economy: Dictionary = to_settlement.get("economy", {})
		var moved := _move_best_good(from_economy, to_economy, float(route.get("capacity_per_day", 0.0)))
		var source_is_from := true
		if moved.is_empty():
			moved = _move_best_good(to_economy, from_economy, float(route.get("capacity_per_day", 0.0)))
			source_is_from = false
		if not moved.is_empty():
			var good := str(moved.get("good", ""))
			var units := float(moved.get("units", 0.0))
			var unit_price := float(moved.get("price", 0.0))
			var tariff := float(route.get("tariff", 0.0))
			if source_is_from:
				from_economy["treasury"] = float(from_economy.get("treasury", 0.0)) + units * unit_price
				to_economy["treasury"] = maxf(0.0, float(to_economy.get("treasury", 0.0)) - units * unit_price * (1.0 + tariff))
				route["last_cargo"] = "%s %.1f units %s -> %s" % [good, units, from_id, to_id]
			else:
				to_economy["treasury"] = float(to_economy.get("treasury", 0.0)) + units * unit_price
				from_economy["treasury"] = maxf(0.0, float(from_economy.get("treasury", 0.0)) - units * unit_price * (1.0 + tariff))
				route["last_cargo"] = "%s %.1f units %s -> %s" % [good, units, to_id, from_id]
			route["total_units_moved"] = float(route.get("total_units_moved", 0.0)) + units
		from_settlement["economy"] = from_economy
		to_settlement["economy"] = to_economy
		from_world["settlement"] = from_settlement
		to_world["settlement"] = to_settlement
		worlds[from_id] = from_world
		worlds[to_id] = to_world
		routes[route_index] = route


static func _move_best_good(source: Dictionary, destination: Dictionary, capacity: float) -> Dictionary:
	var source_stock: Dictionary = source.get("stockpiles", {})
	var destination_stock: Dictionary = destination.get("stockpiles", {})
	var source_demand: Dictionary = source.get("daily_demand", {})
	var destination_demand: Dictionary = destination.get("daily_demand", {})
	var source_prices: Dictionary = source.get("prices", {})
	var destination_prices: Dictionary = destination.get("prices", {})
	var best_good := ""
	var best_score := 0.0
	var best_units := 0.0
	var best_price := 0.0
	for good in TRADE_GOODS:
		var daily_source := maxf(1.0, float(source_demand.get(good, 1.0)))
		var daily_destination := maxf(1.0, float(destination_demand.get(good, 1.0)))
		var surplus := maxf(0.0, float(source_stock.get(good, 0.0)) - daily_source * 9.0)
		var target_need := maxf(0.0, daily_destination * 14.0 - float(destination_stock.get(good, 0.0)))
		var units := minf(capacity, surplus * 0.2, target_need * 0.7)
		var export_price := float(source_prices.get(good, 1.0))
		var import_price := float(destination_prices.get(good, 1.0))
		var score := (import_price - export_price) * units
		if units > 0.1 and score > best_score:
			best_good = good
			best_score = score
			best_units = units
			best_price = export_price
	if best_good.is_empty():
		return {}
	source_stock[best_good] = float(source_stock.get(best_good, 0.0)) - best_units
	destination_stock[best_good] = float(destination_stock.get(best_good, 0.0)) + best_units
	source["stockpiles"] = source_stock
	destination["stockpiles"] = destination_stock
	return {"good": best_good, "units": best_units, "price": best_price}


static func _stable_hash(value: String) -> int:
	var result := 2166136261
	for character in value.to_utf8_buffer():
		result = int((result ^ int(character)) * 16777619) & 0x7fffffff
	return result


static func _mix_seed(seed_value: int, salt: int) -> int:
	var mixed: int = (seed_value * 1664525 + salt * 1013904223) & 0x7fffffff
	return maxi(mixed, 1)
