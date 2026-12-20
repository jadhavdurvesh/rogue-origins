extends Node2D

enum ViewMode { GALAXY, SYSTEM, FLIGHT, PLANET, SURFACE }

const GENERATOR := preload("res://scripts/core/universe_generator.gd")
const SAVES := preload("res://scripts/core/save_manager.gd")
const UNIVERSE := preload("res://scripts/simulation/universe_simulator.gd")
const GALAXY_SCENE := preload("res://scripts/ui/galaxy_view.gd")
const SYSTEM_SCENE := preload("res://scripts/systems/system_view.gd")
const SHIP_SCENE := preload("res://scripts/systems/ship_controller.gd")
const SPACE_3D_SCENE := preload("res://scripts/systems/space_3d_view.gd")
const SURFACE_SCENE := preload("res://scripts/systems/planet_surface_view.gd")
const DASHBOARD_SCENE := preload("res://scripts/ui/planet_dashboard.gd")

var mode: ViewMode = ViewMode.GALAXY
var world_seed: int = 20261219
var galaxy_systems: Array[Dictionary] = []
var current_system: Dictionary = {}
var current_system_meta: Dictionary = {}
var discoveries: Array[String] = []
var world_cache: Dictionary = {}
var faction_cache: Dictionary = {}
var trade_routes: Array = []
var active_world_id := ""
var galaxy_view: Variant
var system_view: Variant
var ship: Variant
var space_3d: Variant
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
	var saved_factions: Variant = saved.get("factions", {})
	if saved_factions is Dictionary:
		faction_cache = saved_factions
	var saved_routes: Variant = saved.get("trade_routes", [])
	if saved_routes is Array:
		trade_routes = saved_routes
	galaxy_systems = []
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

	space_3d = SubViewportContainer.new()
	space_3d.set_script(SPACE_3D_SCENE)
	space_3d.scan_requested.connect(_on_scan_requested)
	space_3d.exit_requested.connect(_exit_3d_flight)
	space_3d.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	space_3d.visible = false
	space_3d.set_process(false)
	add_child(space_3d)

	space_3d = SubViewportContainer.new()
	space_3d.set_script(SPACE_3D_SCENE)
	space_3d.scan_requested.connect(_on_scan_requested)
	space_3d.exit_requested.connect(_exit_3d_flight)
	space_3d.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	space_3d.visible = false
	space_3d.set_process(false)
	add_child(space_3d)

	surface_view = SubViewportContainer.new()
	surface_view.set_script(SURFACE_SCENE)
	surface_view.exit_requested.connect(_exit_surface_view)
	surface_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	surface_view.visible = false
	add_child(surface_view)

	dashboard = Control.new()
	dashboard.set_script(DASHBOARD_SCENE)
	dashboard.advance_requested.connect(_on_days_requested)
	dashboard.surface_requested.connect(_on_surface_requested)
	dashboard.close_requested.connect(_close_planet_dashboard)
	dashboard.visible = false
	add_child(dashboard)


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(22, 18)
	panel.custom_minimum_size = Vector2(440, 146)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.018, 0.035, 0.065, 0.88)
	panel_style.border_color = Color(0.25, 0.55, 0.76, 0.55)
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(10)
	panel_style.content_margin_left = 16.0
	panel_style.content_margin_right = 16.0
	panel_style.content_margin_top = 10.0
	panel_style.content_margin_bottom = 10.0
	panel.add_theme_stylebox_override("panel", panel_style)
	layer.add_child(panel)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 4)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(stack)
	var logo := TextureRect.new()
	logo.texture = load("res://art/rogue_origins_logo.svg")
	logo.custom_minimum_size = Vector2(300, 54)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(logo)
	hud = Label.new()
	hud.add_theme_font_size_override("font_size", 17)
	hud.add_theme_color_override("font_color", Color("e4f3ff"))
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(hud)
	detail = Label.new()
	detail.add_theme_font_size_override("font_size", 12)
	detail.add_theme_color_override("font_color", Color("a9c7df"))
	detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(detail)
	hint = Label.new()
	hint.add_theme_font_size_override("font_size", 11)
	hint.add_theme_color_override("font_color", Color("80a7c6"))
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(hint)

	var status_panel := PanelContainer.new()
	status_panel.position = Vector2(1010, 18)
	status_panel.custom_minimum_size = Vector2(248, 58)
	status_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var status_style := StyleBoxFlat.new()
	status_style.bg_color = Color(0.018, 0.035, 0.065, 0.82)
	status_style.border_color = Color(0.25, 0.55, 0.76, 0.4)
	status_style.set_border_width_all(1)
	status_style.set_corner_radius_all(8)
	status_style.content_margin_left = 12.0
	status_style.content_margin_right = 12.0
	status_style.content_margin_top = 7.0
	status_style.content_margin_bottom = 7.0
	status_panel.add_theme_stylebox_override("panel", status_style)
	layer.add_child(status_panel)
	var status := Label.new()
	status.text = "UNIVERSE SIMULATION   /   ONLINE\nSEED  %d   •   LOCAL SAVE" % world_seed
	status.add_theme_font_size_override("font_size", 11)
	status.add_theme_color_override("font_color", Color("9dbbd3"))
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_panel.add_child(status)

	var footer := Label.new()
	footer.text = "ROGUE ORIGINS     /     A LIVING UNIVERSE"
	footer.position = Vector2(22, 687)
	footer.add_theme_font_size_override("font_size", 11)
	footer.add_theme_color_override("font_color", Color("617f9c"))
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(footer)
	var controls := Label.new()
	controls.text = "SCROLL  ZOOM     •     DRAG  PAN     •     CLICK  SELECT     •     ESC  BACK"
	controls.position = Vector2(760, 687)
	controls.add_theme_font_size_override("font_size", 10)
	controls.add_theme_color_override("font_color", Color("617f9c"))
	controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(controls)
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
	space_3d.visible = false
	space_3d.set_process(false)
	galaxy_view.configure_world(world_seed)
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
	space_3d.visible = false
	space_3d.set_process(false)
	_update_hud()


func _on_body_selected(body: Dictionary) -> void:
	active_world_id = UNIVERSE.register_world(
		world_cache, faction_cache, trade_routes,
		int(current_system_meta.seed), body
	)
	mode = ViewMode.PLANET
	system_view.visible = false
	system_view.set_process(false)
	system_view.set_process_input(false)
	dashboard.visible = true
	_refresh_dashboard()
	_save_all()
	_update_hud()


func _refresh_dashboard() -> void:
	if active_world_id.is_empty() or not world_cache.has(active_world_id):
		return
	var world: Dictionary = world_cache[active_world_id]
	var faction: Dictionary = UNIVERSE.get_faction_for_world(world, faction_cache)
	var routes: Array[String] = UNIVERSE.route_summaries_for_world(active_world_id, trade_routes)
	dashboard.show_world(world, faction, routes)


func _on_surface_requested() -> void:
	if active_world_id.is_empty() or not world_cache.has(active_world_id):
		return
	var world: Dictionary = world_cache[active_world_id]
	mode = ViewMode.SURFACE
	dashboard.visible = false
	surface_view.configure(world.get("planet", {}))
	surface_view.visible = true
	surface_view.set_process(true)
	_update_hud()


func _exit_surface_view() -> void:
	if mode != ViewMode.SURFACE:
		return
	mode = ViewMode.PLANET
	surface_view.visible = false
	surface_view.set_process(false)
	dashboard.visible = true
	_update_hud()


func _on_days_requested(days: int) -> void:
	if active_world_id.is_empty() or not world_cache.has(active_world_id):
		return
	UNIVERSE.advance_days(days, world_cache, faction_cache, trade_routes)
	_refresh_dashboard()
	_save_all()


func _save_all() -> void:
	SAVES.save_game({
		"save_version": 2,
		"seed": world_seed,
		"discoveries": discoveries,
		"worlds": world_cache,
		"factions": faction_cache,
		"trade_routes": trade_routes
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


func _exit_3d_flight() -> void:
	if mode != ViewMode.FLIGHT:
		return
	mode = ViewMode.SYSTEM
	space_3d.visible = false
	space_3d.set_process(false)
	system_view.visible = true
	system_view.set_process(true)
	system_view.set_process_input(true)
	_update_hud()


func _on_scan_requested() -> void:
	if mode != ViewMode.FLIGHT:
		return
	var nearest: Dictionary = {}
	var best := INF
	var ship_distance := space_3d.get_ship_position().length()
	for body in current_system.get("bodies", []):
		var distance: float = absf(float(body.orbit) * 0.08 - ship_distance)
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
	_save_all()


func _discovery_key(body: Dictionary) -> String:
	return "%s:%s" % [str(current_system_meta.seed), str(body.id)]


func _update_hud() -> void:
	match mode:
		ViewMode.GALAXY:
			hud.text = "GALAXY CHART"
			detail.text = "Infinite coordinate-based galaxy • %d nearby systems loaded" % galaxy_view.system_count()
			hint.text = "Click a star to inspect its system."
		ViewMode.SYSTEM:
			hud.text = str(current_system_meta.get("name", "STAR SYSTEM"))
			detail.text = "%d orbital bodies • seed %s" % [current_system.get("bodies", []).size(), str(current_system_meta.get("seed", ""))]
			hint.text = "Click a world to inspect its society. ENTER to pilot."
		ViewMode.FLIGHT:
			hud.text = "FLIGHT CONTROL"
			detail.text = "Discovery archive: %d records" % discoveries.size()
			hint.text = "WASD / arrows to fly • SPACE to scan • ESC to system view"
		ViewMode.PLANET:
			hud.text = "WORLD SIMULATION"
			detail.text = "%d worlds • %d factions • %d trade routes are persisted" % [
				world_cache.size(), faction_cache.size(), trade_routes.size()
			]
			hint.text = "Advance simulation time in the planetary dashboard. ESC returns."


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("back"):
		if mode == ViewMode.SURFACE:
			_exit_surface_view()
		elif mode == ViewMode.PLANET:
			_close_planet_dashboard()
		elif mode == ViewMode.FLIGHT:
			_exit_3d_flight()
		elif mode == ViewMode.SYSTEM:
			_show_galaxy()
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ENTER and mode == ViewMode.SYSTEM:
		mode = ViewMode.FLIGHT
		system_view.visible = false
		system_view.set_process(false)
		system_view.set_process_input(false)
		ship.visible = false
		ship.set_process(false)
		space_3d.configure(current_system)
		space_3d.visible = true
		space_3d.set_process(true)
		_update_hud()
