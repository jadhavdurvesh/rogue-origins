extends Node2D

enum ViewMode { GALAXY, SYSTEM, FLIGHT, PLANET }

const GENERATOR := preload("res://scripts/core/universe_generator.gd")
const SAVES := preload("res://scripts/core/save_manager.gd")
const WORLD_SIM := preload("res://scripts/simulation/world_simulator.gd")
const GALAXY_SCENE := preload("res://scripts/ui/galaxy_view.gd")
const SYSTEM_SCENE := preload("res://scripts/systems/system_view.gd")
const SHIP_SCENE := preload("res://scripts/systems/ship_controller.gd")
const DASHBOARD_SCENE := preload("res://scripts/ui/planet_dashboard.gd")

var mode: ViewMode = ViewMode.GALAXY
var world_seed: int = 20261219
var galaxy_systems: Array[Dictionary] = []
var current_system: Dictionary = {}
var current_system_meta: Dictionary = {}
var discoveries: Array[String] = []
var world_cache: Dictionary = {}
var active_world_id := ""
var galaxy_view: Variant
var system_view: Variant
var ship: Variant
var dashboard: Variant
var hud: Label
var detail: Label
var hint: Label


func _ready() -> void:
	var saved := SAVES.load_game()
	world_seed = int(saved.get("seed", world_seed))
	discoveries.assign(saved.get("discoveries", []))
	var saved_worlds: Variant = saved.get("worlds", {})
	if saved_worlds is Dictionary:
		world_cache = saved_worlds
	galaxy_systems = GENERATOR.galaxy_systems(world_seed)
	_build_views()
	_build_hud()
	_show_galaxy()


func _build_views() -> void:
	galaxy_view = Node2D.new()
	galaxy_view.set_script(GALAXY_SCENE)
	galaxy_view.system_selected.connect(_on_system_selected)
	add_child(galaxy_view)

	system_view = Node2D.new()
	system_view.set_script(SYSTEM_SCENE)
	system_view.body_selected.connect(_on_body_selected)
	system_view.visible = false
	system_view.set_process(false)
	system_view.set_process_input(false)
	add_child(system_view)

	ship = Node2D.new()
	ship.set_script(SHIP_SCENE)
	ship.scan_requested.connect(_on_scan_requested)
	ship.visible = false
	ship.set_process(false)
	add_child(ship)

	dashboard = Control.new()
	dashboard.set_script(DASHBOARD_SCENE)
	dashboard.advance_requested.connect(_on_days_requested)
	dashboard.close_requested.connect(_close_planet_dashboard)
	dashboard.visible = false
	add_child(dashboard)


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(20, 18)
	panel.custom_minimum_size = Vector2(390, 110)
	layer.add_child(panel)
	var stack := VBoxContainer.new()
	panel.add_child(stack)
	hud = Label.new()
	hud.add_theme_font_size_override("font_size", 21)
	stack.add_child(hud)
	detail = Label.new()
	detail.add_theme_color_override("font_color", Color("a9c7df"))
	stack.add_child(detail)
	hint = Label.new()
	hint.add_theme_color_override("font_color", Color("85a7c3"))
	stack.add_child(hint)
	var footer := Label.new()
	footer.text = "ROGUE ORIGINS   •   LIVING UNIVERSE SIMULATION"
	footer.position = Vector2(20, 680)
	footer.add_theme_font_size_override("font_size", 12)
	footer.add_theme_color_override("font_color", Color("617a98"))
	layer.add_child(footer)
	_update_hud()


func _show_galaxy() -> void:
	mode = ViewMode.GALAXY
	dashboard.visible = false
	galaxy_view.visible = true
	galaxy_view.set_process_input(true)
	system_view.visible = false
	system_view.set_process(false)
	system_view.set_process_input(false)
	ship.visible = false
	ship.set_process(false)
	galaxy_view.configure(galaxy_systems)
	_update_hud()


func _on_system_selected(meta: Dictionary) -> void:
	current_system_meta = meta
	current_system = GENERATOR.star_system(int(meta.seed), int(meta.planet_count))
	system_view.configure(current_system)
	mode = ViewMode.SYSTEM
	dashboard.visible = false
	galaxy_view.visible = false
	galaxy_view.set_process_input(false)
	system_view.visible = true
	system_view.set_process(true)
	system_view.set_process_input(true)
	ship.visible = false
	ship.set_process(false)
	_update_hud()


func _on_body_selected(body: Dictionary) -> void:
	active_world_id = "%s:%s" % [str(current_system_meta.seed), str(body.id)]
	if not world_cache.has(active_world_id):
		world_cache[active_world_id] = WORLD_SIM.create_world(int(current_system_meta.seed), body)
	mode = ViewMode.PLANET
	system_view.visible = false
	system_view.set_process(false)
	system_view.set_process_input(false)
	dashboard.visible = true
	dashboard.show_world(world_cache[active_world_id])
	_update_hud()


func _on_days_requested(days: int) -> void:
	if active_world_id.is_empty() or not world_cache.has(active_world_id):
		return
	var world: Dictionary = world_cache[active_world_id]
	world = WORLD_SIM.advance_days(world, days)
	world_cache[active_world_id] = world
	dashboard.show_world(world)
	SAVES.save_game({
		"seed": world_seed,
		"discoveries": discoveries,
		"worlds": world_cache
	})


func _close_planet_dashboard() -> void:
	if mode != ViewMode.PLANET:
		return
	mode = ViewMode.SYSTEM
	dashboard.visible = false
	system_view.visible = true
	system_view.set_process(true)
	system_view.set_process_input(true)
	_update_hud()


func _on_scan_requested() -> void:
	if mode != ViewMode.FLIGHT:
		return
	var nearest: Dictionary = {}
	var best := INF
	for body in current_system.get("bodies", []):
		var distance: float = absf(float(body.orbit) - ship.position.distance_to(get_viewport_rect().size * 0.5))
		if distance < best:
			best = distance
			nearest = body
	if nearest.is_empty():
		hint.text = "No detectable body in range."
		return
	var key := _discovery_key(nearest)
	if not discoveries.has(key):
		discoveries.append(key)
		detail.text = "DISCOVERY REGISTERED: %s" % nearest.name
	else:
		detail.text = "%s is already in your survey archive." % nearest.name
	hint.text = "Discovery saved locally."
	SAVES.save_game({"seed": world_seed, "discoveries": discoveries, "worlds": world_cache})


func _discovery_key(body: Dictionary) -> String:
	return "%s:%s" % [str(current_system_meta.seed), str(body.id)]


func _update_hud() -> void:
	match mode:
		ViewMode.GALAXY:
			hud.text = "GALAXY CHART"
			detail.text = "%d star systems in this generated region" % galaxy_systems.size()
			hint.text = "Click a star to inspect its system."
		ViewMode.SYSTEM:
			hud.text = str(current_system_meta.get("name", "STAR SYSTEM"))
			detail.text = "%d orbital bodies • seed %s" % [current_system.get("bodies", []).size(), str(current_system_meta.get("seed", ""))]
			hint.text = "Click a planet to inspect its world and society. ENTER to pilot."
		ViewMode.FLIGHT:
			hud.text = "FLIGHT CONTROL"
			detail.text = "Discovery archive: %d records" % discoveries.size()
			hint.text = "WASD / arrows to fly • SPACE to scan • ESC to system view"
		ViewMode.PLANET:
			hud.text = "WORLD SIMULATION"
			detail.text = "The world advances on demand; economic and civic conditions evolve."
			hint.text = "Advance time in the planetary dashboard or press ESC to return."


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("back"):
		if mode == ViewMode.PLANET:
			_close_planet_dashboard()
		elif mode == ViewMode.FLIGHT:
			mode = ViewMode.SYSTEM
			ship.visible = false
			ship.set_process(false)
			system_view.visible = true
			system_view.set_process(true)
			system_view.set_process_input(true)
			_update_hud()
		elif mode == ViewMode.SYSTEM:
			_show_galaxy()
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ENTER and mode == ViewMode.SYSTEM:
		mode = ViewMode.FLIGHT
		system_view.visible = false
		system_view.set_process(false)
		system_view.set_process_input(false)
		ship.visible = true
		ship.set_process(true)
		ship.position = get_viewport_rect().size * 0.5 + Vector2(0, -90)
		ship.velocity = Vector2.ZERO
		_update_hud()
