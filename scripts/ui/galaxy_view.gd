extends Node2D
## Click a star to enter its system. The map uses generated positions, not world coordinates.

signal system_selected(system: Dictionary)

var systems: Array[Dictionary] = []
var selected_id: int = -1
var map_scale: float = 1.0
var map_offset := Vector2.ZERO

const STAR_COLORS := [
	Color("fff1c2"), Color("b9d7ff"), Color("ffd1a3"),
	Color("ff9d80"), Color("d9c7ff")
]


func configure(generated_systems: Array[Dictionary]) -> void:
	systems = generated_systems
	queue_redraw()


func _draw() -> void:
	var center := get_viewport_rect().size * 0.5 + map_offset
	for ring in range(1, 5):
		draw_arc(center, 130.0 * ring * map_scale, 0.0, TAU, 128, Color(0.15, 0.24, 0.38, 0.20), 1.0)
	for system in systems:
		var point: Vector2 = center + system.position * 0.48 * map_scale
		var color: Color = STAR_COLORS[int(system.star_class) % STAR_COLORS.size()]
		var radius := 3.4 if int(system.id) == selected_id else 2.2
		draw_circle(point, radius + 4.0, Color(color, 0.08))
		draw_circle(point, radius, color)
		if int(system.id) == selected_id:
			draw_arc(point, 10.0, 0.0, TAU, 32, Color(0.5, 0.85, 1.0), 1.5)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var center := get_viewport_rect().size * 0.5 + map_offset
		var nearest: Dictionary = {}
		var nearest_distance := 18.0
		for system in systems:
			var point: Vector2 = center + system.position * 0.48 * map_scale
			var distance := point.distance_to(event.position)
			if distance < nearest_distance:
				nearest_distance = distance
				nearest = system
		if not nearest.is_empty():
			selected_id = int(nearest.id)
			system_selected.emit(nearest)
			queue_redraw()
