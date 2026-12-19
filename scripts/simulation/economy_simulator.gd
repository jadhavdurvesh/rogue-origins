class_name EconomySimulator
extends RefCounted
## Daily settlement economy. Prices and shortages emerge from stock, production and demand.

const GOODS: Array[String] = ["food", "water", "energy", "ore", "components", "medicine", "luxuries"]
const BASE_PRICES := {
	"food": 2.0, "water": 1.2, "energy": 2.8, "ore": 4.0,
	"components": 12.0, "medicine": 18.0, "luxuries": 24.0
}
const DAILY_NEED := {
	"food": 0.055, "water": 0.09, "energy": 0.025, "ore": 0.0008,
	"components": 0.0004, "medicine": 0.0003, "luxuries": 0.0001
}


static func create_economy(seed_value: int, population: int, model: String) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var stocks: Dictionary = {}
	var prices: Dictionary = {}
	for good in GOODS:
		var daily_demand := maxf(1.0, float(population) * float(DAILY_NEED[good]))
		stocks[good] = daily_demand * rng.randf_range(12.0, 28.0)
		prices[good] = float(BASE_PRICES[good])
	return {
		"model": model,
		"currency": _currency_for_model(model),
		"stockpiles": stocks,
		"prices": prices,
		"shortages": {},
		"daily_demand": {},
		"daily_production": {},
		"treasury": rng.randf_range(5000.0, 20000.0),
		"tax_rate": rng.randf_range(0.04, 0.18),
		"market_activity": 0.5
	}


static func simulate_day(economy: Dictionary, population: int, industries: Dictionary) -> void:
	var stocks: Dictionary = economy.get("stockpiles", {})
	var prices: Dictionary = economy.get("prices", {})
	var shortage_map: Dictionary = {}
	var demand_map: Dictionary = {}
	var production_map: Dictionary = {}
	var output := _production_for_day(stocks, industries)
	var market_turnover := 0.0
	var total_shortage := 0.0
	for good in GOODS:
		var demand := maxf(1.0, float(population) * float(DAILY_NEED[good]))
		var produced := float(output.get(good, 0.0))
		var available := maxf(0.0, float(stocks.get(good, 0.0))) + produced
		var served := minf(available, demand)
		var shortage := clampf((demand - served) / demand, 0.0, 1.0)
		stocks[good] = maxf(0.0, available - served)
		shortage_map[good] = shortage
		demand_map[good] = demand
		production_map[good] = produced
		total_shortage += shortage
		var base_price := float(BASE_PRICES[good])
		var inventory_days := float(stocks[good]) / demand
		var market_pressure := clampf(shortage * 2.8 - maxf(0.0, inventory_days - 12.0) * 0.018, -0.35, 2.8)
		var target_price := _target_price(str(economy.get("model", "market")), base_price, market_pressure)
		var previous_price := float(prices.get(good, base_price))
		prices[good] = lerpf(previous_price, target_price, 0.12)
		market_turnover += served * float(prices[good])
	economy["stockpiles"] = stocks
	economy["prices"] = prices
	economy["shortages"] = shortage_map
	economy["daily_demand"] = demand_map
	economy["daily_production"] = production_map
	economy["treasury"] = float(economy.get("treasury", 0.0)) + market_turnover * float(economy.get("tax_rate", 0.08))
	economy["market_activity"] = clampf(1.0 - total_shortage / float(GOODS.size()), 0.0, 1.0)


static func _production_for_day(stocks: Dictionary, industries: Dictionary) -> Dictionary:
	var food := float(industries.get("farms", 0)) * 18.0
	var water := float(industries.get("water_works", 0)) * 25.0
	var energy := float(industries.get("power_plants", 0)) * 30.0
	var ore := float(industries.get("mines", 0)) * 8.0
	var ore_available := float(stocks.get("ore", 0.0)) + ore
	var energy_available := float(stocks.get("energy", 0.0)) + energy
	var fabrication := float(industries.get("fabricators", 0))
	var components := minf(fabrication * 3.0, ore_available * 0.025, energy_available * 0.03)
	var medical := minf(float(industries.get("medical_labs", 0)) * 1.5, components * 0.15 + 0.1)
	var luxury := float(industries.get("workshops", 0)) * 0.7
	return {
		"food": food,
		"water": water,
		"energy": energy,
		"ore": ore,
		"components": components,
		"medicine": medical,
		"luxuries": luxury
	}


static func _target_price(model: String, base_price: float, pressure: float) -> float:
	match model:
		"planned":
			return base_price
		"cooperative":
			return base_price * clampf(1.0 + pressure * 0.22, 0.82, 1.65)
		"guild":
			return base_price * 1.28 * clampf(1.0 + pressure * 0.55, 0.8, 2.5)
		"subsistence":
			return base_price * 0.35
		_:
			return base_price * clampf(1.0 + pressure * 0.48, 0.65, 3.2)


static func _currency_for_model(model: String) -> String:
	match model:
		"subsistence": return "ration-credit"
		"guild": return "trade-mark"
		"cooperative": return "common-credit"
		"planned": return "state-credit"
		_: return "crown"


static func average_shortage(economy: Dictionary) -> float:
	var shortages: Dictionary = economy.get("shortages", {})
	if shortages.is_empty():
		return 0.0
	var total := 0.0
	for value in shortages.values():
		total += float(value)
	return total / float(shortages.size())
