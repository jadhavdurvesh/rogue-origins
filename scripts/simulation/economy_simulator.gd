class_name EconomySimulator
extends RefCounted
## Daily settlement economy with input-constrained production and scarcity-sensitive prices.

const GOODS: Array[String] = ["food", "water", "energy", "fuel", "volatile", "ore", "components", "medicine", "luxuries"]
const BASE_PRICES := {
	"food": 2.0, "water": 1.2, "energy": 2.8, "fuel": 5.0, "volatile": 3.5, "ore": 4.0,
	"components": 12.0, "medicine": 18.0, "luxuries": 24.0
}
const DAILY_NEED := {
	"food": 0.055, "water": 0.09, "energy": 0.025, "fuel": 0.0012, "volatile": 0.00005,
	"ore": 0.0008, "components": 0.0004, "medicine": 0.0003, "luxuries": 0.0001
}


static func create_economy(seed_value: int, population: int, model: String) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var stocks: Dictionary = {}
	var prices: Dictionary = {}
	var demands: Dictionary = {}
	for good in GOODS:
		var daily_demand := maxf(1.0, float(population) * float(DAILY_NEED[good]))
		stocks[good] = daily_demand * rng.randf_range(12.0, 28.0)
		prices[good] = float(BASE_PRICES[good])
		demands[good] = daily_demand
	return {
		"model": model,
		"currency": _currency_for_model(model),
		"stockpiles": stocks,
		"prices": prices,
		"shortages": {},
		"daily_demand": demands,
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
	var production_map := _production_for_day(stocks, industries)
	var market_turnover := 0.0
	var total_shortage := 0.0
	for good in GOODS:
		var demand := maxf(1.0, float(population) * float(DAILY_NEED[good]))
		var produced := float(production_map.get(good, 0.0))
		var available := maxf(0.0, float(stocks.get(good, 0.0))) + produced
		var served := minf(available, demand)
		var shortage := clampf((demand - served) / demand, 0.0, 1.0)
		stocks[good] = maxf(0.0, available - served)
		shortage_map[good] = shortage
		demand_map[good] = demand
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
	# Production inputs are consumed first. Net outputs are credited once by simulate_day.
	var fuel_stock := float(stocks.get("fuel", 0.0))
	var volatile_stock := float(stocks.get("volatile", 0.0))
	var volatile_reserves := float(industries.get("volatile_reserves", 0.0))
	var extractor_capacity := float(industries.get("volatile_extractors", 0)) * 5.5
	var extracted_volatiles := minf(extractor_capacity, volatile_reserves)
	industries["volatile_reserves"] = maxf(0.0, volatile_reserves - extracted_volatiles)
	var available_volatiles := volatile_stock + extracted_volatiles
	var refinery_capacity := float(industries.get("refineries", 0)) * 4.2
	var refined_fuel := minf(refinery_capacity, available_volatiles * 0.5)
	var volatile_used := refined_fuel * 2.0
	stocks["volatile"] = maxf(0.0, available_volatiles - volatile_used)
	var fuel_available := fuel_stock + refined_fuel
	var energy_stock := float(stocks.get("energy", 0.0))
	var water_stock := float(stocks.get("water", 0.0))
	var ore_stock := float(stocks.get("ore", 0.0))
	var components_stock := float(stocks.get("components", 0.0))

	var power_units := minf(float(industries.get("power_plants", 0)) * 30.0, fuel_available * 14.0)
	var remaining_fuel := maxf(0.0, fuel_available - power_units / 14.0)
	stocks["fuel"] = 0.0
	var available_energy := energy_stock + power_units

	var water_units := minf(float(industries.get("water_works", 0)) * 25.0, available_energy / 0.08)
	var water_energy_cost := water_units * 0.08
	var available_water := water_stock + water_units
	var energy_after_water := maxf(0.0, available_energy - water_energy_cost)

	var food_units := minf(
		float(industries.get("farms", 0)) * 18.0,
		available_water / 0.45,
		energy_after_water / 0.04
	)
	var farm_water_cost := food_units * 0.45
	var farm_energy_cost := food_units * 0.04
	var energy_after_farms := maxf(0.0, energy_after_water - farm_energy_cost)

	var ore_units := minf(float(industries.get("mines", 0)) * 8.0, energy_after_farms / 0.2)
	var mine_energy_cost := ore_units * 0.2
	var available_ore := ore_stock + ore_units
	var energy_after_mining := maxf(0.0, energy_after_farms - mine_energy_cost)

	var components_units := minf(
		float(industries.get("fabricators", 0)) * 3.0,
		available_ore / 0.35,
		energy_after_mining / 0.3
	)
	var factory_ore_cost := components_units * 0.35
	var factory_energy_cost := components_units * 0.3
	var available_components := components_stock + components_units

	var medicine_units := minf(float(industries.get("medical_labs", 0)) * 1.5, available_components / 0.4)
	var medicine_component_cost := medicine_units * 0.4
	var luxury_units := minf(
		float(industries.get("workshops", 0)) * 0.7,
		maxf(0.0, available_components - medicine_component_cost) / 0.12
	)
	var luxury_component_cost := luxury_units * 0.12
	var component_cost := medicine_component_cost + luxury_component_cost
	var total_energy_cost := water_energy_cost + farm_energy_cost + mine_energy_cost + factory_energy_cost

	# Existing stores cover any production-input deficit; net production covers the rest.
	stocks["water"] = maxf(0.0, water_stock - maxf(0.0, farm_water_cost - water_units))
	stocks["energy"] = maxf(0.0, energy_stock - maxf(0.0, total_energy_cost - power_units))
	stocks["ore"] = maxf(0.0, ore_stock - maxf(0.0, factory_ore_cost - ore_units))
	stocks["components"] = maxf(0.0, components_stock - maxf(0.0, component_cost - components_units))

	return {
		"food": food_units,
		"water": maxf(0.0, water_units - farm_water_cost),
		"energy": maxf(0.0, power_units - total_energy_cost),
		"fuel": remaining_fuel,
		"ore": maxf(0.0, ore_units - factory_ore_cost),
		"components": maxf(0.0, components_units - component_cost),
		"medicine": medicine_units,
		"luxuries": luxury_units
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
