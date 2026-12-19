extends Node2D

signal body_selected(body: Dictionary)

var system_data: Dictionary = {}
var elapsed := 0.0
var selected_body_id := -1
var star_colors := [
	Color("fff1c2"), Color("b9d7ff"), Color("ffd1a3"),
	Color("ff9d80"), Color("d9c7ff")
]


func configure(data: Dictionary) -> void:
	system_data = data
	elapsed = 0.0
	queue_redraw()


func _process(delta: float) -> void:
	elapsed += delta
	queue_redraw()


func _draw() -> void:
	if system_data.is_empty():
		return
	var center := get_viewport_rect().size * 0.5
	var star_radius: float = float(system_data.get("star_radius", 34.0))
	var star_color: Color = star_colors[int(system_data.get("star_class", 0)) % star_colors.size()]
	for body in system_data.get("bodies", []):
		var orbit: float = body.orbit
		draw_arc(center, orbit, 0.0, TAU, 128, Color(0.22, 0.32, 0.48, 0.38), 1.0)
		var angle: float = float(body.phase) + elapsed * float(body.speed)
		var point := center + Vector2(cos(angle), sin(angle)) * orbit
		var body_color := _body_color(int(body.kind))
		draw_circle(point, float(body.radius) + 3.0, Color(body_color, 0.12))
		draw_circle(point, float(body.radius), body_color)
		if int(body.id) == selected_body_id:
			draw_arc(point, float(body.radius) + 7.0, 0.0, TAU, 36, Color("9de7ff"), 1.5)
	draw_circle(center, star_radius + 13.0, Color(star_color, 0.08))
	draw_circle(center, star_radius, star_color)
	draw_circle(center, star_radius * 0.65, Color(1.0, 0.97, 0.82))


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if system_data.is_empty():
			return
		var center := get_viewport_rect().size * 0.5
		var closest: Dictionary = {}
		var best := 35.0
		for body in system_data.get("bodies", []):
			var angle: float = float(body.phase) + elapsed * float(body.speed)
			var point := center + Vector2(cos(angle), sin(angle)) * float(body.orbit)
			var distance := point.distance_to(event.position)
			if distance < best:
				best = distance
				closest = body
		if not closest.is_empty():
			selected_body_id = int(closest.id)
			body_selected.emit(closest)
			queue_redraw()


func _body_color(kind: int) -> Color:
	var colors := [Color("77b8d8"), Color("d49d70"), Color("86c59a"), Color("c4b6a5"), Color("b98fcf")]
	return colors[kind % colors.size()]
