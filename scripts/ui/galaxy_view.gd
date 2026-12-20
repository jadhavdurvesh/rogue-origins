extends Node2D
## Infinite galaxy chart. Only nearby sectors are generated and retained.

signal system_selected(system: Dictionary)

const GENERATOR := preload("res://scripts/core/universe_generator.gd")
const SECTOR_SIZE := 1800.0
const SYSTEMS_PER_SECTOR := 14
const STAR_COLORS := [
	Color("fff1c2"), Color("b9d7ff"), Color("ffd1a3"),
	Color("ff9d80"), Color("d9c7ff")
]

var universe_seed := 20261219
var systems: Array[Dictionary] = []
var selected_id := ""
var map_scale := 0.22
var camera_world := Vector2.ZERO
var dragging := false
var drag_origin := Vector2.ZERO
var last_mouse := Vector2.ZERO
var drag_moved := false
var loaded_sector_signature := ""
var nebula_clouds: Array[Dictionary] = []
var starfield_seed := 0


func configure_world(seed_value: int) -> void:
	universe_seed = seed_value
	camera_world = Vector2.ZERO
	map_scale = 0.22
	starfield_seed = universe_seed
	_build_nebulae()
	_refresh_sectors()
	queue_redraw()


func _build_nebulae() -> void:
	nebula_clouds.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = universe_seed ^ 0x51A7
	for i in range(22):
		nebula_clouds.append({
			"position": Vector2(rng.randf_range(-11000.0, 11000.0), rng.randf_range(-8500.0, 8500.0)),
			"radius": rng.randf_range(280.0, 1150.0),
			"color": [Color("315c9a"), Color("653b83"), Color("277e8b"), Color("a05b73")][rng.randi_range(0, 3)],
			"alpha": rng.randf_range(0.025, 0.075)
		})


func system_count() -> int:
	return systems.size()


func _refresh_sectors() -> void:
	var viewport := get_viewport_rect().size
	var half_world := viewport * 0.5 / map_scale
	var min_x := floori((camera_world.x - half_world.x) / SECTOR_SIZE) - 1
	var max_x := floori((camera_world.x + half_world.x) / SECTOR_SIZE) + 1
	var min_y := floori((camera_world.y - half_world.y) / SECTOR_SIZE) - 1
	var max_y := floori((camera_world.y + half_world.y) / SECTOR_SIZE) + 1
	# Keep a hard bound on generated sectors at extreme zoom levels.
	max_x = mini(max_x, min_x + 13)
	max_y = mini(max_y, min_y + 13)
	var signature := "%d:%d:%d:%d:%d" % [universe_seed, min_x, min_y, max_x, max_y]
	if signature == loaded_sector_signature:
		return
	loaded_sector_signature = signature
	systems.clear()
	for sector_y in range(min_y, max_y + 1):
		for sector_x in range(min_x, max_x + 1):
			var sector_systems: Array[Dictionary] = GENERATOR.generate_sector(universe_seed, sector_x, sector_y, SYSTEMS_PER_SECTOR)
			systems.append_array(sector_systems)


func _draw() -> void:
	var viewport := get_viewport_rect().size
	var center := viewport * 0.5
	# Procedural nebulae and layered stars add depth without external texture assets.
	for cloud in nebula_clouds:
		var cloud_point: Vector2 = center + (cloud.position - camera_world) * map_scale
		var cloud_radius: float = float(cloud.radius) * map_scale
		if cloud_point.distance_to(center) < maxf(viewport.x, viewport.y) + cloud_radius:
			for layer in range(5, 0, -1):
				draw_circle(cloud_point, cloud_radius * float(layer) / 3.0, Color(cloud.color, float(cloud.alpha) * (1.0 - float(layer) * 0.1)))
	var rng := RandomNumberGenerator.new()
	rng.seed = starfield_seed
	for index in range(260):
		var x := fposmod(float(index * 193 + 37), viewport.x)
		var y := fposmod(float(index * 317 + 91), viewport.y)
		var radius := rng.randf_range(0.45, 1.35)
		var alpha := rng.randf_range(0.16, 0.48)
		draw_circle(Vector2(x, y), radius, Color(0.65, 0.78, 0.94, alpha))
	var half_world := viewport * 0.5 / map_scale
	var min_x := floori((camera_world.x - half_world.x) / SECTOR_SIZE) - 1
	var max_x := floori((camera_world.x + half_world.x) / SECTOR_SIZE) + 1
	var min_y := floori((camera_world.y - half_world.y) / SECTOR_SIZE) - 1
	var max_y := floori((camera_world.y + half_world.y) / SECTOR_SIZE) + 1
	for sector_y in range(min_y, max_y + 1):
		for sector_x in range(min_x, max_x + 1):
			var world_origin := Vector2(sector_x, sector_y) * SECTOR_SIZE
			var screen_origin := center + (world_origin - camera_world) * map_scale
			var rect := Rect2(screen_origin, Vector2(SECTOR_SIZE, SECTOR_SIZE) * map_scale)
			draw_rect(rect, Color(0.12, 0.22, 0.36, 0.08), false, 1.0)
	for system in systems:
		var point: Vector2 = center + (system.position - camera_world) * map_scale
		if point.x < -10.0 or point.y < -10.0 or point.x > viewport.x + 10.0 or point.y > viewport.y + 10.0:
			continue
		var color: Color = STAR_COLORS[int(system.star_class) % STAR_COLORS.size()]
		var is_selected := str(system.id) == selected_id
		var radius := 4.0 if is_selected else 2.1
		draw_circle(point, radius + 8.0, Color(color, 0.035))
		draw_circle(point, radius + 4.5, Color(color, 0.09))
		draw_circle(point, radius, color)
		if map_scale > 0.3:
			draw_string(ThemeDB.fallback_font, point + Vector2(8, -7), str(system.get("name", "UNKNOWN")), HORIZONTAL_ALIGNMENT_LEFT, 150, 10, Color("a8bfd7", 0.8))
		if is_selected:
			draw_arc(point, 11.0, 0.0, TAU, 40, Color(0.5, 0.85, 1.0), 1.5)
	draw_line(Vector2(18, viewport.y - 42), Vector2(190, viewport.y - 42), Color("6e9abb", 0.55), 1.0)
	draw_string(ThemeDB.fallback_font, Vector2(18, viewport.y - 18), "GALACTIC SURVEY   /   ZOOM %.2fx   /   %d SYSTEMS IN MEMORY" % [map_scale, systems.size()], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("9bb6d0"))


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			_zoom_at(event.position, 1.18)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			_zoom_at(event.position, 1.0 / 1.18)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				dragging = true
				drag_origin = event.position
				last_mouse = event.position
				drag_moved = false
			else:
				dragging = false
				if not drag_moved:
					_select_at(event.position)
	elif event is InputEventMouseMotion and dragging:
		var delta := event.position - last_mouse
		if event.position.distance_to(drag_origin) > 5.0:
			drag_moved = true
		if drag_moved:
			camera_world -= delta / map_scale
			last_mouse = event.position
			_refresh_sectors()
			queue_redraw()


func _zoom_at(screen_position: Vector2, factor: float) -> void:
	var old_scale := map_scale
	var new_scale := clampf(old_scale * factor, 0.045, 0.72)
	if is_equal_approx(old_scale, new_scale):
		return
	var center := get_viewport_rect().size * 0.5
	var world_before := camera_world + (screen_position - center) / old_scale
	camera_world = world_before - (screen_position - center) / new_scale
	map_scale = new_scale
	_refresh_sectors()
	queue_redraw()


func _select_at(screen_position: Vector2) -> void:
	var center := get_viewport_rect().size * 0.5
	var closest: Dictionary = {}
	var best_distance := 15.0
	for system in systems:
		var point: Vector2 = center + (system.position - camera_world) * map_scale
		var distance := point.distance_to(screen_position)
		if distance < best_distance:
			best_distance = distance
			closest = system
	if not closest.is_empty():
		selected_id = str(closest.id)
		system_selected.emit(closest)
		queue_redraw()
