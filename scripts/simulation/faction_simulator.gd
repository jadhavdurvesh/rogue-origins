class_name FactionSimulator
extends RefCounted
## A faction spans settlements within a system. Distant empires can later span systems.

const NAMES: Array[String] = [
	"Meridian League", "Orion Compact", "Free Belt Assembly", "Helios Directorate",
	"Commonwealth of Aster", "Vesper Concord", "Frontier Syndicate", "Dawn Coalition",
	"Outer Systems Union", "Crown of Cygnus", "Independent Worlds", "Horizon Pact"
]
const IDEOLOGIES: Array[String] = [
	"commercial expansion", "collective welfare", "scientific progress",
	"resource security", "local autonomy", "military protection"
]


static func create_faction(system_seed: int, faction_index: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = _mix_seed(system_seed, faction_index + 700)
	var name_index := rng.randi_range(0, NAMES.size() - 1)
	return {
		"id": "%d:faction:%d" % [system_seed, faction_index],
		"name": NAMES[name_index],
		"ideology": IDEOLOGIES[rng.randi_range(0, IDEOLOGIES.size() - 1)],
		"government": ["federal council", "corporate board", "popular assembly", "security directorate"][rng.randi_range(0, 3)],
		"treasury": rng.randf_range(50000.0, 250000.0),
		"influence": rng.randf_range(0.25, 0.75),
		"stability": rng.randf_range(0.55, 0.92),
		"military_strength": rng.randf_range(0.1, 0.9),
		"research_level": rng.randf_range(0.1, 0.7),
		"trade_policy": ["open", "regulated", "protectionist"][rng.randi_range(0, 2)],
		"relations": {},
		"recent_events": [],
		"days_into_month": 0,
		"months_elapsed": 0
	}


static func advance_days(factions: Dictionary, worlds: Dictionary, days: int) -> void:
	for day in range(clampi(days, 0, 3650)):
		for faction_id in factions.keys():
			var faction: Dictionary = factions[faction_id]
			faction["days_into_month"] = int(faction.get("days_into_month", 0)) + 1
			if int(faction["days_into_month"]) >= 30:
				simulate_month(faction, worlds)
				faction["days_into_month"] = 0
			factions[faction_id] = faction


static func simulate_month(faction: Dictionary, worlds: Dictionary) -> void:
	var member_count := 0
	var total_population := 0
	var total_mood := 0.0
	var total_market := 0.0
	var total_shortage := 0.0
	for world_variant in worlds.values():
		if not world_variant is Dictionary:
			continue
		var world: Dictionary = world_variant
		var settlement: Dictionary = world.get("settlement", {})
		if settlement.is_empty() or str(settlement.get("faction_id", "")) != str(faction.get("id", "")):
			continue
		member_count += 1
		total_population += int(settlement.get("population", 0))
		var economy: Dictionary = settlement.get("economy", {})
		total_market += float(economy.get("market_activity", 0.5))
		total_shortage += EconomySimulator.average_shortage(economy)
		total_mood += NPCSimulator.average_mood(settlement.get("notable_residents", []))
	if member_count == 0:
		return
	var average_market := total_market / float(member_count)
	var average_mood := total_mood / float(member_count) / 100.0
	var average_shortage := total_shortage / float(member_count)
	var stability := float(faction.get("stability", 0.7))
	stability += (average_market - 0.55) * 0.045
	stability += (average_mood - 0.6) * 0.025
	stability -= average_shortage * 0.04
	faction["stability"] = clampf(stability, 0.03, 0.99)
	faction["influence"] = clampf(float(faction.get("influence", 0.5)) + (average_market - 0.5) * 0.008, 0.05, 0.99)
	faction["treasury"] = float(faction.get("treasury", 0.0)) + float(total_population) * average_market * 0.03
	faction["research_level"] = minf(10.0, float(faction.get("research_level", 0.1)) + average_market * 0.0008)
	faction["months_elapsed"] = int(faction.get("months_elapsed", 0)) + 1
	var events: Array = faction.get("recent_events", [])
	if float(faction["stability"]) < 0.28:
		events.append("Political crisis: member worlds demand reform.")
	elif average_shortage > 0.55:
		events.append("Supply emergency: emergency distribution measures debated.")
	elif average_market > 0.88 and average_mood > 0.75:
		events.append("Prosperity: public support for the governing compact rises.")
	while events.size() > 8:
		events.pop_front()
	faction["recent_events"] = events


static func describe(faction: Dictionary) -> String:
	return "%s • %s • %d member-world population • stability %d%% • influence %d%%" % [
		str(faction.get("name", "Unknown faction")),
		str(faction.get("ideology", "unknown")),
		int(faction.get("member_population", 0)),
		roundi(float(faction.get("stability", 0.0)) * 100.0),
		roundi(float(faction.get("influence", 0.0)) * 100.0)
	]


static func _mix_seed(seed_value: int, salt: int) -> int:
	var mixed: int = (seed_value * 1664525 + salt * 1013904223) & 0x7fffffff
	return maxi(mixed, 1)
