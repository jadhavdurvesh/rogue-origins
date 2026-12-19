extends Control
## In-game surface and society inspector for a selected world.

signal advance_requested(days: int)
signal close_requested

const WORLD_SIM := preload("res://scripts/simulation/world_simulator.gd")

var title_label: Label
var planet_label: Label
var society_label: Label
var condition_label: Label
var economy_label: Label
var industry_label: Label
var residents_label: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.position = Vector2(760, 18)
	panel.custom_minimum_size = Vector2(500, 650)
	add_child(panel)

	var stack := VBoxContainer.new()
	panel.add_child(stack)

	title_label = Label.new()
	title_label.add_theme_font_size_override("font_size", 23)
	stack.add_child(title_label)

	planet_label = _add_section(stack, "PLANETARY SURVEY")
	society_label = _add_section(stack, "SETTLEMENT & SOCIETY")
	condition_label = _add_section(stack, "SIMULATION STATUS")
	economy_label = _add_section(stack, "MARKET CONDITIONS")
	industry_label = _add_section(stack, "INDUSTRIAL BASE")
	residents_label = _add_section(stack, "NOTABLE RESIDENTS")

	var actions := HBoxContainer.new()
	stack.add_child(actions)
	var day_button := Button.new()
	day_button.text = "Advance 1 Day"
	day_button.pressed.connect(func(): advance_requested.emit(1))
	actions.add_child(day_button)
	var month_button := Button.new()
	month_button.text = "Advance 30 Days"
	month_button.pressed.connect(func(): advance_requested.emit(30))
	actions.add_child(month_button)
	var close_button := Button.new()
	close_button.text = "Return to System"
	close_button.pressed.connect(func(): close_requested.emit())
	actions.add_child(close_button)


func show_world(world: Dictionary) -> void:
	if title_label == null:
		return
	var planet: Dictionary = world.get("planet", {})
	title_label.text = str(planet.get("name", "UNNAMED WORLD")).to_upper()
	planet_label.text = WORLD_SIM.describe_world(world)
	var settlement: Dictionary = world.get("settlement", {})
	if settlement.is_empty():
		society_label.text = "No permanent settlement has been recorded."
		condition_label.text = "Day %d • uninhabited world" % int(world.get("elapsed_days", 0))
		economy_label.text = "No active market."
		industry_label.text = "No industrial facilities."
		residents_label.text = "No notable residents."
		return

	var economy: Dictionary = settlement.get("economy", {})
	var civilization: Dictionary = settlement.get("civilization", {})
	var shortages: Dictionary = economy.get("shortages", {})
	var prices: Dictionary = economy.get("prices", {})
	var stockpiles: Dictionary = economy.get("stockpiles", {})
	var industries: Dictionary = settlement.get("industries", {})
	var residents: Array = settlement.get("notable_residents", [])

	society_label.text = WORLD_SIM.describe_society(world) + "\n%s • legitimacy %d%%" % [
		str(civilization.get("name", "Local government")),
		roundi(float(civilization.get("legitimacy", 0.0)) * 100.0)
	]
	condition_label.text = WORLD_SIM.describe_condition(world)

	var market_lines := PackedStringArray()
	for good in ["food", "water", "energy", "ore", "components", "medicine", "luxuries"]:
		var shortage := float(shortages.get(good, 0.0))
		var stock := float(stockpiles.get(good, 0.0))
		var price := float(prices.get(good, 0.0))
		market_lines.append("%s: %.1f stock • %.2f %s • shortage %d%%" % [
			good.capitalize(), stock, price, str(economy.get("currency", "credits")),
			roundi(shortage * 100.0)
		])
	economy_label.text = "\n".join(market_lines)

	var industry_lines := PackedStringArray()
	for industry in industries.keys():
		industry_lines.append("%s: %d" % [str(industry).replace("_", " ").capitalize(), int(industries[industry])])
	industry_label.text = " • ".join(industry_lines)

	var resident_lines := PackedStringArray()
	for index in range(mini(5, residents.size())):
		var resident: Dictionary = residents[index]
		resident_lines.append("%s — %s\nGoal: %s • Mood %d%%" % [
			str(resident.get("name", "Resident")),
			str(resident.get("occupation", "unknown")).capitalize(),
			str(resident.get("goal", "unknown")),
			roundi(float(resident.get("mood", 0.0)))
		])
	residents_label.text = "\n".join(resident_lines)


func _add_section(parent: VBoxContainer, heading: String) -> Label:
	var label := Label.new()
	label.text = heading
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(455, 38)
	label.add_theme_color_override("font_color", Color("b9d7ff"))
	parent.add_child(label)
	return label
