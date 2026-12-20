class_name CivilizationSimulator
extends RefCounted
## A lightweight political and technological layer for each settled world.

const GOVERNMENTS: Array[String] = [
	"civic assembly", "corporate directorate", "technocratic council",
	"constitutional republic", "hereditary compact", "communal federation"
]


static func create_civilization(seed_value: int, economic_model: String) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var government: String = GOVERNMENTS[rng.randi_range(0, GOVERNMENTS.size() - 1)]
	return {
		"name": "The %s" % government.capitalize(),
		"government": government,
		"economic_model": economic_model,
		"stability": rng.randf_range(0.62, 0.91),
		"legitimacy": rng.randf_range(0.48, 0.88),
		"technology_level": rng.randf_range(0.15, 0.9),
		"research_progress": rng.randf_range(0.0, 1.0),
		"tax_rate": rng.randf_range(0.04, 0.2),
		"laws": {
			"public_health": rng.randf() > 0.25,
			"universal_education": rng.randf() > 0.4,
			"open_migration": rng.randf() > 0.55,
			"resource_regulation": rng.randf() > 0.35
		},
		"political_events": []
	}


static func simulate_month(civilization: Dictionary, economy: Dictionary, agents: Array, households: Array = []) -> void:
	var economic_health := float(economy.get("market_activity", 0.5))
	var resident_mood := NPCSimulator.average_mood(agents) / 100.0
	var pressure := EconomySimulator.average_shortage(economy)
	var household_wellbeing := HouseholdSimulator.wellbeing(households) if not households.is_empty() else resident_mood
	var stability := float(civilization.get("stability", 0.7))
	var legitimacy := float(civilization.get("legitimacy", 0.65))
	stability += (economic_health - 0.62) * 0.035
	stability += (resident_mood - 0.58) * 0.018
	stability += (household_wellbeing - 0.58) * 0.02
	stability -= pressure * 0.025
	legitimacy += (resident_mood - 0.6) * 0.012
	legitimacy += (household_wellbeing - 0.6) * 0.018
	legitimacy -= pressure * 0.01
	civilization["stability"] = clampf(stability, 0.05, 0.99)
	civilization["legitimacy"] = clampf(legitimacy, 0.05, 0.99)
	var stocks: Dictionary = economy.get("stockpiles", {})
	var research_input := minf(float(stocks.get("energy", 0.0)), float(stocks.get("components", 0.0)) * 4.0)
	if research_input > 0.0 and economic_health > 0.45:
		civilization["research_progress"] = float(civilization.get("research_progress", 0.0)) + research_input * 0.0008
	if float(civilization.get("research_progress", 0.0)) >= 1.0:
		civilization["research_progress"] = float(civilization.get("research_progress", 0.0)) - 1.0
		civilization["technology_level"] = minf(10.0, float(civilization.get("technology_level", 0.1)) + 0.025)
