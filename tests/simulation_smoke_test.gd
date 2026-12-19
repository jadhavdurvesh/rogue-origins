extends SceneTree

const WORLDS := preload("res://scripts/simulation/world_simulator.gd")
const GENERATOR := preload("res://scripts/core/universe_generator.gd")


func _initialize() -> void:
	var system := GENERATOR.star_system(123456, 7)
	assert(system.has("bodies"), "Generated system must contain orbital bodies.")
	assert(system.bodies.size() == 7, "Requested body count must be preserved.")
	var world_a := WORLDS.create_world(123456, system.bodies[0])
	var world_b := WORLDS.create_world(123456, system.bodies[0])
	assert(world_a.identity == world_b.identity, "World identity must be deterministic.")
	assert(world_a.planet.type == world_b.planet.type, "Planet type must be deterministic.")
	assert(world_a.planet.resources == world_b.planet.resources, "Resource distribution must be deterministic.")
	if not world_a.settlement.is_empty():
		var initial_day := int(world_a.elapsed_days)
		var initial_mood := 0.0
		if not world_a.settlement.notable_residents.is_empty():
			initial_mood = float(world_a.settlement.notable_residents[0].mood)
		world_a = WORLDS.advance_days(world_a, 45)
		assert(int(world_a.elapsed_days) == initial_day + 45, "Simulation calendar must advance.")
		assert(world_a.settlement.economy.prices.has("food"), "Settlement economy must maintain food prices.")
		assert(world_a.settlement.civilization.has("stability"), "Civilization must track stability.")
		assert(world_a.settlement.notable_residents.size() > 0, "Settlements must contain named NPCs.")
		print("Simulation test passed: ", WORLDS.describe_world(world_a))
		print(WORLDS.describe_society(world_a))
		print(WORLDS.describe_condition(world_a))
		if not world_a.settlement.notable_residents.is_empty():
			assert(float(world_a.settlement.notable_residents[0].mood) >= 0.0)
			assert(initial_mood >= 0.0)
	else:
		world_a = WORLDS.advance_days(world_a, 45)
		assert(int(world_a.elapsed_days) == 45, "Unsettled world calendar must advance.")
		print("Simulation test passed: uninhabited world generation and calendar.")
	print("ROGUE ORIGINS SIMULATION SMOKE TEST: PASS")
	quit(0)
