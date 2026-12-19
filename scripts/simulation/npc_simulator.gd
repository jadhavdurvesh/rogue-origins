class_name NPCSimulator
extends RefCounted
## Important residents are individually simulated; the rest of a settlement remains aggregated.

const FIRST_NAMES: Array[String] = [
	"Ada", "Amir", "Anika", "Arin", "Bela", "Cass", "Dara", "Eli",
	"Esme", "Farah", "Ivo", "Juno", "Kavi", "Lena", "Mara", "Niko",
	"Orin", "Rhea", "Sana", "Tarin", "Uma", "Vik", "Wren", "Yara"
]
const SURNAMES: Array[String] = [
	"Arden", "Basu", "Chen", "Dane", "Eren", "Frost", "Gale", "Hale",
	"Ilyan", "Jain", "Kade", "Lorne", "Miro", "Nadir", "Orlov", "Sen"
]
const OCCUPATIONS: Array[String] = [
	"farmer", "engineer", "miner", "medic", "trader", "technician",
	"administrator", "researcher", "teacher", "unemployed"
]


static func create_population(seed_value: int, total_population: int, max_tracked: int = 36) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var count := mini(max_tracked, maxi(8, int(sqrt(float(total_population)) * 0.7)))
	var agents: Array[Dictionary] = []
	for i in range(count):
		var first: String = FIRST_NAMES[rng.randi_range(0, FIRST_NAMES.size() - 1)]
		var last: String = SURNAMES[rng.randi_range(0, SURNAMES.size() - 1)]
		var occupation: String = OCCUPATIONS[rng.randi_range(0, OCCUPATIONS.size() - 1)]
		var contacts: Array[int] = []
		if i > 0:
			contacts.append(rng.randi_range(0, i - 1))
		agents.append({
			"id": i,
			"name": "%s %s" % [first, last],
			"age": rng.randi_range(18, 78),
			"occupation": occupation,
			"employer": "Independent" if occupation == "unemployed" else _employer_for(occupation),
			"credits": rng.randf_range(20.0, 500.0),
			"needs": {
				"food": rng.randf_range(0.12, 0.42),
				"water": rng.randf_range(0.08, 0.36),
				"health": rng.randf_range(0.08, 0.32),
				"social": rng.randf_range(0.1, 0.52),
				"safety": rng.randf_range(0.05, 0.25),
				"purpose": rng.randf_range(0.08, 0.4)
			},
			"mood": rng.randf_range(52.0, 92.0),
			"goal": "build a better life",
			"contacts": contacts
		})
	return agents


static func simulate_day(agents: Array, economy: Dictionary) -> void:
	var shortages: Dictionary = economy.get("shortages", {})
	for agent_variant in agents:
		if not agent_variant is Dictionary:
			continue
		var agent: Dictionary = agent_variant
		var needs: Dictionary = agent.get("needs", {})
		needs["food"] = _update_need(float(needs.get("food", 0.2)), float(shortages.get("food", 0.0)), 0.035)
		needs["water"] = _update_need(float(needs.get("water", 0.2)), float(shortages.get("water", 0.0)), 0.05)
		needs["health"] = _update_need(float(needs.get("health", 0.2)), float(shortages.get("medicine", 0.0)), 0.012)
		needs["social"] = clampf(float(needs.get("social", 0.2)) + 0.008, 0.0, 1.0)
		needs["safety"] = _update_need(float(needs.get("safety", 0.2)), _max_shortage(shortages), 0.004)
		needs["purpose"] = clampf(float(needs.get("purpose", 0.2)) + (0.012 if str(agent.get("occupation", "")) == "unemployed" else -0.006), 0.0, 1.0)
		agent["needs"] = needs
		var occupation := str(agent.get("occupation", "unemployed"))
		var salary := _daily_salary(occupation)
		agent["credits"] = maxf(0.0, float(agent.get("credits", 0.0)) + salary - 1.5)
		var unmet_total := 0.0
		for need_value in needs.values():
			unmet_total += float(need_value)
		agent["mood"] = clampf(100.0 - unmet_total / float(needs.size()) * 100.0, 0.0, 100.0)
		if float(needs.get("food", 0.0)) > 0.72 or float(needs.get("water", 0.0)) > 0.72:
			agent["goal"] = "secure essential supplies"
		elif occupation == "unemployed":
			agent["goal"] = "find meaningful work"
		elif float(needs.get("social", 0.0)) > 0.68:
			agent["goal"] = "visit a trusted contact"
		elif float(needs.get("purpose", 0.0)) > 0.68:
			agent["goal"] = "learn a new skill"
		else:
			agent["goal"] = "work and maintain relationships"


static func average_mood(agents: Array) -> float:
	if agents.is_empty():
		return 70.0
	var total := 0.0
	for agent_variant in agents:
		if agent_variant is Dictionary:
			total += float(agent_variant.get("mood", 70.0))
	return total / float(agents.size())


static func _update_need(current: float, shortage: float, daily_drift: float) -> float:
	var relief := (1.0 - clampf(shortage, 0.0, 1.0)) * daily_drift * 1.8
	return clampf(current + daily_drift - relief, 0.0, 1.0)


static func _max_shortage(shortages: Dictionary) -> float:
	var maximum := 0.0
	for value in shortages.values():
		maximum = maxf(maximum, float(value))
	return maximum


static func _daily_salary(occupation: String) -> float:
	match occupation:
		"engineer", "researcher", "medic": return 4.2
		"administrator", "trader": return 3.6
		"technician", "teacher": return 3.2
		"miner", "farmer": return 2.8
		_: return 0.0


static func _employer_for(occupation: String) -> String:
	match occupation:
		"farmer": return "Agricultural Cooperative"
		"engineer", "technician": return "Planetary Works"
		"miner": return "Resource Combine"
		"medic": return "Public Health Service"
		"trader": return "Independent Exchange"
		"researcher": return "Institute of Applied Sciences"
		"teacher": return "Civic Learning Network"
		_: return "Civil Administration"
