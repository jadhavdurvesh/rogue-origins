extends Control
## Scrollable in-game survey, society, market, faction, and route inspector.

signal advance_requested(days: int)
signal close_requested
signal surface_requested

const WORLD_SIM := preload("res://scripts/simulation/world_simulator.gd")
const NPC := preload("res://scripts/simulation/npc_simulator.gd")
const PLANET_PREVIEW := preload("res://scripts/ui/planet_3d_preview.gd")

var title_label: Label
var planet_label: Label
var society_label: Label
var condition_label: Label
var economy_label: Label
var industry_label: Label
var residents_label: Label
var faction_label: Label
var trade_label: Label
var events_label: Label
var companies_label: Label
var households_label: Label
var planet_preview: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.position = Vector2(650, 16)
	panel.size = Vector2(610, 688)
	panel.custom_minimum_size = Vector2(610, 688)
	add_child(panel)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.012, 0.025, 0.048, 0.96)
	panel_style.border_color = Color(0.25, 0.55, 0.76, 0.55)
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(10)
	panel_style.content_margin_left = 12.0
	panel_style.content_margin_right = 12.0
	panel_style.content_margin_top = 10.0
	panel_style.content_margin_bottom = 10.0
	panel.add_theme_stylebox_override("panel", panel_style)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	panel.add_child(root)
	var header := HBoxContainer.new()
	root.add_child(header)
	var eyebrow := Label.new()
	eyebrow.text = "FIELD INTELLIGENCE   /   PLANETARY DOSSIER"
	eyebrow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	eyebrow.add_theme_font_size_override("font_size", 11)
	eyebrow.add_theme_color_override("font_color", Color("83c9ed"))
	header.add_child(eyebrow)
	var live := Label.new()
	live.text = "●  LIVE DATA"
	live.add_theme_font_size_override("font_size", 10)
	live.add_theme_color_override("font_color", Color("81d6b2"))
	header.add_child(live)

	title_label = Label.new()
	title_label.add_theme_font_size_override("font_size", 24)
	title_label.add_theme_color_override("font_color", Color("e7f4ff"))
	root.add_child(title_label)
	planet_preview = SubViewportContainer.new()
	planet_preview.set_script(PLANET_PREVIEW)
	planet_preview.custom_minimum_size = Vector2(560, 220)
	planet_preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(planet_preview)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(scroll)

	var stack := VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation", 8)
	scroll.add_child(stack)

	planet_label = _add_section(stack, "PLANETARY SURVEY")
	society_label = _add_section(stack, "SETTLEMENT & SOCIETY")
	condition_label = _add_section(stack, "SIMULATION STATUS")
	economy_label = _add_section(stack, "MARKET CONDITIONS")
	industry_label = _add_section(stack, "INDUSTRIAL BASE")
	faction_label = _add_section(stack, "FACTION & POLITICS")
	trade_label = _add_section(stack, "TRADE NETWORK")
	residents_label = _add_section(stack, "NOTABLE RESIDENTS")
	companies_label = _add_section(stack, "COMPANIES & EMPLOYMENT")
	households_label = _add_section(stack, "HOUSEHOLD WELL-BEING")
	events_label = _add_section(stack, "RECENT EVENTS")

	var actions := HBoxContainer.new()
	root.add_child(actions)
	var surface_button := Button.new()
	surface_button.text = "3D Surface Survey"
	surface_button.pressed.connect(func(): surface_requested.emit())
	actions.add_child(surface_button)
	var day_button := Button.new()
	day_button.text = "Advance 1 Day"
	day_button.pressed.connect(func(): advance_requested.emit(1))
	actions.add_child(day_button)
	var month_button := Button.new()
	month_button.text = "Advance 30 Days"
	month_button.pressed.connect(func(): advance_requested.emit(30))
	actions.add_child(month_button)
	var year_button := Button.new()
	year_button.text = "Advance 1 Year"
	year_button.pressed.connect(func(): advance_requested.emit(365))
	actions.add_child(year_button)
	var close_button := Button.new()
	close_button.text = "Return"
	close_button.pressed.connect(func(): close_requested.emit())
	actions.add_child(close_button)


func show_world(world: Dictionary, faction: Dictionary = {}, route_summaries: Array = []) -> void:
	if title_label == null:
		return
	var planet: Dictionary = world.get("planet", {})
	title_label.text = str(planet.get("name", "UNNAMED WORLD")).to_upper()
	planet_preview.configure(planet)
	var resources: Dictionary = planet.get("resources", {})
	planet_label.text = WORLD_SIM.describe_world(world) + "\nAtmosphere: %s • Water: %d%% • Biosphere: %s • Moons: %d\nResources: Fe %d%% • Rare metals %d%% • Silicates %d%% • Volatiles %d%%" % [
		str(planet.get("atmosphere", "unknown")),
		roundi(float(planet.get("water_coverage", 0.0)) * 100.0),
		"detected" if bool(planet.get("biosphere", false)) else "not detected",
		int(planet.get("moon_count", 0)),
		roundi(float(resources.get("iron", 0.0)) * 100.0),
		roundi(float(resources.get("rare_metals", 0.0)) * 100.0),
		roundi(float(resources.get("silicates", 0.0)) * 100.0),
		roundi(float(resources.get("volatiles", 0.0)) * 100.0)
	]

	var settlement: Dictionary = world.get("settlement", {})
	if settlement.is_empty():
		society_label.text = "No permanent settlement. This world is a candidate for future colonisation."
		condition_label.text = "Local day %d • No active population or market simulation." % int(world.get("elapsed_days", 0))
		economy_label.text = "No active market."
		industry_label.text = "No industrial facilities."
		faction_label.text = "No local political administration."
		trade_label.text = "No active commercial routes."
		residents_label.text = "No notable residents."
		companies_label.text = "No companies or formal employment recorded."
		households_label.text = "No household cohorts recorded."
		events_label.text = "No recorded events."
		return

	var economy: Dictionary = settlement.get("economy", {})
	var civilization: Dictionary = settlement.get("civilization", {})
	var shortages: Dictionary = economy.get("shortages", {})
	var prices: Dictionary = economy.get("prices", {})
	var stockpiles: Dictionary = economy.get("stockpiles", {})
	var industries: Dictionary = settlement.get("industries", {})
	var residents: Array = settlement.get("notable_residents", [])
	var companies: Array = settlement.get("companies", [])
	var households: Array = settlement.get("households", [])

	society_label.text = WORLD_SIM.describe_society(world) + "\nLocal government: %s • legitimacy %d%% • tax %d%%" % [
		str(civilization.get("name", "Local government")),
		roundi(float(civilization.get("legitimacy", 0.0)) * 100.0),
		roundi(float(economy.get("tax_rate", 0.0)) * 100.0)
	]
	condition_label.text = WORLD_SIM.describe_condition(world)

	var market_lines := PackedStringArray()
	for good in ["food", "water", "energy", "fuel", "volatile", "ore", "components", "medicine", "luxuries"]:
		var shortage := float(shortages.get(good, 0.0))
		var stock := float(stockpiles.get(good, 0.0))
		var price := float(prices.get(good, 0.0))
		market_lines.append("%-11s %9.1f stock • %7.2f %s • shortage %d%%" % [
			good.capitalize(), stock, price, str(economy.get("currency", "credits")),
			roundi(shortage * 100.0)
		])
	economy_label.text = "\n".join(market_lines)

	var industry_lines := PackedStringArray()
	for industry in industries.keys():
		industry_lines.append("%s: %d" % [str(industry).replace("_", " ").capitalize(), int(industries[industry])])
	industry_label.text = " • ".join(industry_lines)

	if faction.is_empty():
		faction_label.text = "No faction affiliation recorded."
	else:
		var faction_events: Array = faction.get("recent_events", [])
		faction_label.text = "%s\n%s • %s\nTreasury %0.0f • Research %0.2f • Military strength %d%%\n%s" % [
			str(faction.get("name", "Faction")),
			str(faction.get("government", "unknown")).capitalize(),
			str(faction.get("ideology", "unknown")),
			float(faction.get("treasury", 0.0)),
			float(faction.get("research_level", 0.0)),
			roundi(float(faction.get("military_strength", 0.0)) * 100.0),
			"Latest political event: %s" % str(faction_events.back()) if not faction_events.is_empty() else "No recent political events."
		]

	trade_label.text = "\n".join(PackedStringArray(route_summaries)) if not route_summaries.is_empty() else "No established routes. Nearby settlements may establish trade when discovered."

	var company_summary := BusinessSimulator.summary(companies)
	var company_lines := PackedStringArray()
	company_lines.append("%d active / %d registered • %d jobs • daily net profit %.1f" % [int(company_summary.active), int(company_summary.count), int(company_summary.jobs), float(company_summary.daily_profit)])
	for company_index in range(mini(6, companies.size())):
		var company: Dictionary = companies[company_index]
		company_lines.append("%s • %s • %s\nWorkers %d • Cash %.1f • Debt %.1f • Daily profit %.1f • %s" % [
			str(company.get("name", "Company")),
			str(company.get("industry", "industry")).replace("_", " ").capitalize(),
			str(company.get("ownership", "independent")),
			int(company.get("employees", 0)),
			float(company.get("cash", 0.0)),
			float(company.get("debt", 0.0)),
			float(company.get("profit", 0.0)),
			str(company.get("status", "operating")).capitalize()
		])
	companies_label.text = "\n".join(company_lines)

	var household_summary := HouseholdSimulator.summary(households)
	var household_lines := PackedStringArray()
	household_lines.append("Well-being %.0f%% • food security %.0f%% • financial stress %.0f%%" % [
		float(household_summary.wellbeing) * 100.0,
		float(household_summary.food_security) * 100.0,
		float(household_summary.financial_stress) * 100.0
	])
	for cohort_variant in households:
		var cohort: Dictionary = cohort_variant
		household_lines.append("%s: %d residents • employed %d%% • savings %.1f • food %d%% • stress %d%%" % [
			str(cohort.get("label", "Cohort")),
			int(cohort.get("population", 0)),
			roundi(float(cohort.get("employment_rate", 0.0)) * 100.0),
			float(cohort.get("average_savings", 0.0)),
			roundi(float(cohort.get("food_security", 0.0)) * 100.0),
			roundi(float(cohort.get("financial_stress", 0.0)) * 100.0)
		])
	households_label.text = "\n".join(household_lines)

	var resident_lines := PackedStringArray()
	for index in range(mini(6, residents.size())):
		var resident: Dictionary = residents[index]
		resident_lines.append("%s — %s • %s\nGoal: %s • Mood %d%% • Credits %0.1f" % [
			str(resident.get("name", "Resident")),
			str(resident.get("occupation", "unknown")).capitalize(),
			str(resident.get("employer", "Independent")),
			str(resident.get("goal", "unknown")),
			roundi(float(resident.get("mood", 0.0))),
			float(resident.get("credits", 0.0))
		])
	residents_label.text = "\n".join(resident_lines)

	var world_events: Array = settlement.get("recent_events", [])
	events_label.text = "\n".join(PackedStringArray(world_events)) if not world_events.is_empty() else "No recorded civic events."


func _add_section(parent: VBoxContainer, heading: String) -> Label:
	var group := VBoxContainer.new()
	group.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(group)
	var title := Label.new()
	title.text = "—  " + heading
	title.add_theme_color_override("font_color", Color("8bcfff"))
	title.add_theme_font_size_override("font_size", 14)
	group.add_child(title)
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.custom_minimum_size = Vector2(540, 18)
	group.add_child(label)
	return label
