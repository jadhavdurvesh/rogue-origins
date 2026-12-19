class_name WorldSimulator
extends RefCounted
## Combines planet conditions, settlements, economies, named residents and government.

const PLANETS := preload("res://scripts/worlds/planet_generator.gd")
const ECONOMY := preload("res://scripts/simulation/economy_simulator.gd")
const NPC := preload("res://scripts/simulation/npc_simulator.gd")
const CIVILIZATION := preload("res://scripts/simulation/civilization_simulator.gd")
const BUSINESS := preload("res://scripts/simulation/business_simulator.gd")
const HOUSEHOLD := preload("res://scripts/simulation/household_simulator.gd")
const ECONOMIC_MODELS: Array[String] = ["market", "planned", "cooperative", "guild", "subsistence"]
const SETTLEMENT_PREFIXES: Array[String] = ["New", "Port", "Free", "Upper", "Dawn", "Haven", "Central"]


static func create_world(system_seed: int, body: Dictionary, faction_id: String = "") -> Dictionary:
	var planet: Dictionary = PLANETS.generate_planet(system_seed, body)
	var seed_value := _mix_seed(system_seed, int(body.get("id", 0)) + 900)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var settlement: Dictionary = {}
	if float(planet.get("habitability", 0.0)) > 0.42 and rng.randf() < 0.72:
		settlement = _create_settlement(seed_value, planet, rng)
		settlement["faction_id"] = faction_id
	return {
		"identity": "%s:%s" % [str(system_seed), str(body.get("id", 0))],
		"system_seed": system_seed,
		"faction_id": faction_id,
		"planet": planet,
		"elapsed_days": 0,
		"settlement": settlement,
		"events": []
	}


static func advance_days(world: Dictionary, days: int) -> Dictionary:
	var safe_days := clampi(days, 0, 3650)
	var settlement: Dictionary = world.get("settlement", {})
	if settlement.is_empty():
		world["elapsed_days"] = int(world.get("elapsed_days", 0)) + safe_days
		return world
	var economy: Dictionary = settlement.get("economy", {})
	var industries: Dictionary = settlement.get("industries", {})
	var agents: Array = settlement.get("notable_residents", [])
	var civilization: Dictionary = settlement.get("civilization", {})
	var companies: Array = settlement.get("companies", [])
	var households: Array = settlement.get("households", [])
	var population := int(settlement.get("population", 0))
	var month_progress := int(settlement.get("days_into_month", 0))
	var events: Array = settlement.get("recent_events", [])
	for day in range(safe_days):
		ECONOMY.simulate_day(economy, population, industries)
		BUSINESS.simulate_day(companies, economy)
		HOUSEHOLD.simulate_day(households, economy, companies)
		NPC.simulate_day(agents, economy)
		month_progress += 1
		world["elapsed_days"] = int(world.get("elapsed_days", 0)) + 1
		if month_progress >= 30:
			CIVILIZATION.simulate_month(civilization, economy, agents, households)
			var mood := NPC.average_mood(agents)
			var household_wellbeing := HOUSEHOLD.wellbeing(households)
			var market_health := float(economy.get("market_activity", 0.5))
			var previous_population := population
			if mood > 72.0 and market_health > 0.65 and household_wellbeing > 0.62:
				population = maxi(1, roundi(float(population) * 1.0006))
			elif mood < 35.0 or household_wellbeing < 0.32 or EconomySimulator.average_shortage(economy) > 0.78:
				population = maxi(1, roundi(float(population) * 0.998))
			if population != previous_population:
				events.append("Population changed from %d to %d." % [previous_population, population])
			if mood < 28.0:
				events.append("Public discontent rises amid deteriorating living conditions.")
			if float(civilization.get("stability", 0.7)) < 0.25:
				events.append("Government legitimacy crisis: local institutions are under pressure.")
			while events.size() > 10:
				events.pop_front()
			month_progress = 0
	settlement["population"] = population
	settlement["economy"] = economy
	settlement["notable_residents"] = agents
	settlement["civilization"] = civilization
	settlement["companies"] = companies
	settlement["households"] = households
	settlement["days_into_month"] = month_progress
	settlement["recent_events"] = events
	world["settlement"] = settlement
	return world


static func describe_world(world: Dictionary) -> String:
	var planet: Dictionary = world.get("planet", {})
	return "%s • %s • %0.1f°C • %0.2fg • %s" % [
		str(planet.get("name", "World")),
		str(planet.get("type", "unknown")).capitalize(),
		float(planet.get("surface_temperature_c", 0.0)),
		float(planet.get("gravity_g", 1.0)),
		str(planet.get("biome", "unknown")).capitalize()
	]


static func describe_society(world: Dictionary) -> String:
	var settlement: Dictionary = world.get("settlement", {})
	if settlement.is_empty():
		return "No permanent settlement is present. The world remains available for future survey, colonisation and ecological simulation."
	var economy: Dictionary = settlement.get("economy", {})
	var prices: Dictionary = economy.get("prices", {})
	var civilization: Dictionary = settlement.get("civilization", {})
	var agents: Array = settlement.get("notable_residents", [])
	return "%s • %s economy • %s government • %s residents • %d notable NPCs • food %0.2f %s" % [
		str(settlement.get("name", "Settlement")),
		str(economy.get("model", "market")).capitalize(),
		str(civilization.get("government", "council")).capitalize(),
		str(settlement.get("population", 0)),
		agents.size(),
		float(prices.get("food", 0.0)),
		str(economy.get("currency", "credits"))
	]


static func describe_condition(world: Dictionary) -> String:
	var settlement: Dictionary = world.get("settlement", {})
	if settlement.is_empty():
		return "Local date: day %d • No settlement simulation" % int(world.get("elapsed_days", 0))
	var economy: Dictionary = settlement.get("economy", {})
	var civ: Dictionary = settlement.get("civilization", {})
	var agents: Array = settlement.get("notable_residents", [])
	return "Day %d • supply health %0.0f%% • resident mood %0.0f%% • government stability %0.0f%% • technology %0.2f" % [
		int(world.get("elapsed_days", 0)),
		float(economy.get("market_activity", 0.0)) * 100.0,
		NPC.average_mood(agents),
		float(civ.get("stability", 0.0)) * 100.0,
		float(civ.get("technology_level", 0.0))
	]


static func _create_settlement(seed_value: int, planet: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var population := rng.randi_range(450, 4200) + roundi(float(planet.get("habitability", 0.5)) * 9000.0)
	var model: String = ECONOMIC_MODELS[rng.randi_range(0, ECONOMIC_MODELS.size() - 1)]
	var body_name := str(planet.get("name", "World"))
	var prefix: String = SETTLEMENT_PREFIXES[rng.randi_range(0, SETTLEMENT_PREFIXES.size() - 1)]
	var industries := {
		"farms": maxi(1, roundi(float(population) * 0.055 * 1.2 / 18.0)),
		"water_works": maxi(1, roundi(float(population) * 0.09 * 1.2 / 25.0)),
		"power_plants": maxi(1, roundi(float(population) * 0.025 * 1.5 / 30.0)),
		"refineries": maxi(1, roundi(float(population) * 0.025 * 1.5 / 30.0)),
		"volatile_extractors": maxi(1, roundi(float(population) * 0.0018)),
		"volatile_reserves": float(population) * 4.0 * float(planet.get("resources", {}).get("volatiles", 0.0)),
		"mines": maxi(1, roundi(float(planet.get("resources", {}).get("iron", 0.2)) * 6.0)),
		"fabricators": maxi(1, roundi(float(population) * 0.0004 * 1.7 / 3.0)),
		"medical_labs": maxi(1, roundi(float(population) * 0.0003 * 2.0 / 1.5)),
		"workshops": rng.randi_range(1, 5)
	}
	var economy: Dictionary = ECONOMY.create_economy(_mix_seed(seed_value, 44), population, model)
	var civilization: Dictionary = CIVILIZATION.create_civilization(_mix_seed(seed_value, 71), model)
	var companies: Array[Dictionary] = BUSINESS.create_companies(_mix_seed(seed_value, 123), industries, population, model)
	var households: Array[Dictionary] = HOUSEHOLD.create_households(_mix_seed(seed_value, 456), population, companies)
	civilization["tax_rate"] = float(economy.get("tax_rate", 0.08))
	return {
		"name": "%s %s" % [prefix, body_name],
		"population": population,
		"economic_model": model,
		"industries": industries,
		"economy": economy,
		"civilization": civilization,
		"notable_residents": NPC.create_population(_mix_seed(seed_value, 98), population),
		"companies": companies,
		"households": households,
		"days_into_month": 0,
		"recent_events": []
	}


static func _mix_seed(seed_value: int, salt: int) -> int:
	var mixed: int = (seed_value * 1664525 + salt * 1013904223) & 0x7fffffff
	return maxi(mixed, 1)
