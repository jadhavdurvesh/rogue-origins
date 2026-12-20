extends SceneTree

const GENERATOR := preload("res://scripts/core/universe_generator.gd")
const PLANETS := preload("res://scripts/worlds/planet_generator.gd")
const WORLDS := preload("res://scripts/simulation/world_simulator.gd")
const ECONOMY := preload("res://scripts/simulation/economy_simulator.gd")
const NPC := preload("res://scripts/simulation/npc_simulator.gd")
const FACTION := preload("res://scripts/simulation/faction_simulator.gd")
const TRADE := preload("res://scripts/simulation/trade_simulator.gd")
const BUSINESS := preload("res://scripts/simulation/business_simulator.gd")
const HOUSEHOLD := preload("res://scripts/simulation/household_simulator.gd")


func _initialize() -> void:
	_test_infinite_generation()
	_test_planet_generation()
	_test_world_simulation()
	_test_business_and_households()
	_test_trade()
	_test_faction()
	print("ROGUE ORIGINS SIMULATION TESTS: PASS")
	quit(0)


func _test_infinite_generation() -> void:
	var sector_a := GENERATOR.generate_sector(2026, -3, 8)
	var sector_b := GENERATOR.generate_sector(2026, -3, 8)
	var sector_c := GENERATOR.generate_sector(2026, -2, 8)
	assert(sector_a.size() == GENERATOR.SYSTEMS_PER_SECTOR)
	assert(sector_a == sector_b, "A sector must reproduce exactly from its coordinates and universe seed.")
	assert(sector_a != sector_c, "Different sector coordinates must generate different systems.")
	var system := GENERATOR.star_system(123456789, 8)
	assert(system.bodies.size() == 8)
	assert(system.stars.size() >= 1 and system.stars.size() <= 2)
	assert(system.has("asteroid_belts") and system.has("comets"))
	for body in system.bodies:
		assert(body.moons.size() == body.moon_count)
	print("PASS: deterministic sectors and expanded star systems")


func _test_planet_generation() -> void:
	var body := {"id": 4, "name": "Test World", "kind": 3}
	var first := PLANETS.generate_planet(7654321, body)
	var second := PLANETS.generate_planet(7654321, body)
	assert(first == second, "Planet characteristics must remain stable across visits.")
	assert(first.radius_km > 0.0)
	assert(first.gravity_g > 0.0)
	assert(first.resources.has("rare_metals"))
	print("PASS: deterministic planetary generation")


func _test_world_simulation() -> void:
	var system := GENERATOR.star_system(123456, 7)
	var world_a := WORLDS.create_world(123456, system.bodies[0])
	var world_b := WORLDS.create_world(123456, system.bodies[0])
	assert(world_a.identity == world_b.identity)
	assert(world_a.planet == world_b.planet)
	var starting_day := int(world_a.elapsed_days)
	world_a = WORLDS.advance_days(world_a, 45)
	assert(int(world_a.elapsed_days) == starting_day + 45)
	if not world_a.settlement.is_empty():
		assert(world_a.settlement.economy.prices.has("food"))
		assert(world_a.settlement.civilization.has("stability"))
		assert(world_a.settlement.notable_residents.size() > 0)
	print("PASS: world calendar, settlement, economy and resident persistence")


func _test_business_and_households() -> void:
	var industries := {"farms": 4, "mines": 2, "fabricators": 2}
	var companies := BUSINESS.create_companies(443322, industries, 5000, "market")
	assert(companies.size() == 3, "Each active industry should have a company record.")
	var households := HOUSEHOLD.create_households(223344, 5000, companies)
	assert(households.size() == 12, "Population must be grouped into household cohorts.")
	var before := HOUSEHOLD.wellbeing(households)
	var economy := ECONOMY.create_economy(9988, 5000, "market")
	economy["daily_production"] = {"food": 150.0, "ore": 20.0, "components": 6.0}
	economy["daily_demand"] = {"food": 120.0, "ore": 8.0, "components": 2.0}
	companies[0]["cash"] = 20000.0
	BUSINESS.simulate_day(companies, economy)
	HOUSEHOLD.simulate_day(households, economy, companies)
	assert(float(companies[0].get("revenue", 0.0)) >= 0.0)
	assert(HOUSEHOLD.wellbeing(households) >= 0.0 and HOUSEHOLD.wellbeing(households) <= 1.0)
	assert(before >= 0.0 and before <= 1.0)
	print("PASS: company ledgers, payroll and household cohorts")


func _test_trade() -> void:
	var source_economy := {
		"stockpiles": {"food": 1000.0},
		"daily_demand": {"food": 1.0},
		"prices": {"food": 1.0},
		"treasury": 1000.0
	}
	var destination_economy := {
		"stockpiles": {"food": 0.0},
		"daily_demand": {"food": 10.0},
		"prices": {"food": 12.0},
		"treasury": 1000.0
	}
	var worlds := {
		"A": {"settlement": {"economy": source_economy}},
		"B": {"settlement": {"economy": destination_economy}}
	}
	var routes: Array = [{
		"from": "A", "to": "B", "active": true,
		"capacity_per_day": 10.0, "tariff": 0.05,
		"total_units_moved": 0.0, "last_cargo": "none"
	}]
	TRADE.simulate_day(worlds, routes)
	var source_stock: Dictionary = worlds.A.settlement.economy.stockpiles
	var destination_stock: Dictionary = worlds.B.settlement.economy.stockpiles
	assert(float(source_stock.food) < 1000.0, "Exports must reduce source inventory.")
	assert(float(destination_stock.food) > 0.0, "Imports must increase destination inventory.")
	assert(float(routes[0].total_units_moved) > 0.0, "A profitable route must move cargo.")
	print("PASS: trade cargo flow and market inventory changes")


func _test_faction() -> void:
	var faction := FACTION.create_faction(998877, 1)
	var economy := ECONOMY.create_economy(123, 2000, "market")
	var residents := NPC.create_population(456, 2000)
	var worlds := {
		"world": {
			"settlement": {
				"faction_id": faction.id,
				"population": 2000,
				"economy": economy,
				"notable_residents": residents
			}
		}
	}
	FACTION.simulate_month(faction, worlds)
	assert(int(faction.member_population) == 2000)
	assert(int(faction.months_elapsed) == 1)
	assert(float(faction.stability) >= 0.03 and float(faction.stability) <= 0.99)
	print("PASS: faction-level population, economy and stability aggregation")
