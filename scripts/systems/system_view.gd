extends Node2D

signal body_selected(body: Dictionary)

var system_data: Dictionary = {}
var elapsed := 0.0
var selected_body_id := -1
var starfield: Array[Vector2] = []
var star_colors := [
	Color("fff1c2"), Color("b9d7ff"), Color("ffd1a3"),
	Color("ff9d80"), Color("d9c7ff")
]


func configure(data: Dictionary) -> void:
	system_data = data
	elapsed = 0.0
	selected_body_id = -1
	_build_starfield()
	queue_redraw()


func _build_starfield() -> void:
	starfield.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(system_data.get("seed", 777))
	for i in range(180):
		starfield.append(Vector2(rng.randf_range(0.0, 1280.0), rng.randf_range(0.0, 720.0)))


func _process(delta: float) -> void:
	elapsed += delta
	queue_redraw()


func _draw() -> void:
	if system_data.is_empty():
		return
	var center := get_viewport_rect().size * 0.5
	for i in range(starfield.size()):
		var p := starfield[i]
		draw_circle(p, 0.6 + float(i % 3) * 0.25, Color("a8c9e8", 0.22 + float(i % 4) * 0.06))
	var stars: Array = system_data.get("stars", [])
	if stars.is_empty():
		stars = [{"class": int(system_data.get("star_class", 0)), "radius": float(system_data.get("star_radius", 34.0)), "offset": Vector2.ZERO}]
	# A faint navigation grid anchors the orbital chart.
	for ring in range(1, 7):
		draw_arc(center, float(ring) * 120.0, 0.0, TAU, 160, Color("263e5d", 0.16), 1.0)
	for belt in system_data.get("asteroid_belts", []):
		var belt_radius: float = float(belt.get("orbit", 300.0))
		var width: float = float(belt.get("width", 20.0))
		var density: float = float(belt.get("density", 0.5))
		draw_arc(center, belt_radius - width * 0.5, 0.0, TAU, 180, Color(0.75, 0.69, 0.53, 0.12 + density * 0.18), 2.0)
		draw_arc(center, belt_radius + width * 0.5, 0.0, TAU, 180, Color(0.75, 0.69, 0.53, 0.08 + density * 0.12), 1.0)
	for comet in system_data.get("comets", []):
		var phase: float = float(comet.get("phase", 0.0)) + elapsed * float(comet.get("speed", 0.02))
		var orbit: float = float(comet.get("orbit", 400.0))
		var eccentricity: float = float(comet.get("eccentricity", 0.6))
		var comet_point := center + Vector2(cos(phase) * orbit * (1.0 - eccentricity), sin(phase) * orbit * 0.58)
		draw_line(comet_point, comet_point - Vector2(cos(phase), sin(phase)) * 22.0, Color(0.55, 0.82, 1.0, 0.55), 1.2)
		draw_circle(comet_point, float(comet.get("radius", 3.0)), Color("d9f3ff"))
	for body in system_data.get("bodies", []):
		var orbit: float = float(body.orbit)
		draw_arc(center, orbit, 0.0, TAU, 128, Color(0.22, 0.32, 0.48, 0.38), 1.0)
		var angle: float = float(body.phase) + elapsed * float(body.speed)
		var point := center + Vector2(cos(angle), sin(angle)) * orbit
		var body_color := _body_color(int(body.kind))
		if bool(body.get("has_rings", false)):
			draw_arc(point, float(body.radius) * 1.6, 0.0, TAU, 36, Color(body_color, 0.6), 2.0)
		draw_circle(point, float(body.radius) + 3.0, Color(body_color, 0.12))
		draw_circle(point, float(body.radius), body_color)
		if float(body.radius) > 5.0:
			draw_arc(point, float(body.radius) * 0.78, -1.1, 1.1, 24, Color("e5f3ff", 0.35), 1.0)
		for moon in body.get("moons", []):
			var moon_angle: float = float(moon.phase) + elapsed * float(moon.speed)
			var moon_point := point + Vector2(cos(moon_angle), sin(moon_angle)) * float(moon.orbit) * 2.1
			draw_circle(moon_point, float(moon.radius), Color("c8d6e5"))
		if int(body.id) == selected_body_id:
			draw_arc(point, float(body.radius) + 7.0, 0.0, TAU, 36, Color("9de7ff"), 1.5)
			draw_line(point + Vector2(0, -float(body.radius) - 14.0), point + Vector2(0, -float(body.radius) - 34.0), Color("9de7ff", 0.7), 1.0)
			draw_string(ThemeDB.fallback_font, point + Vector2(10, -float(body.radius) - 36.0), str(body.get("name", "WORLD")).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, 160, 11, Color("b9dfff"))
	for star in stars:
		var star_color: Color = star_colors[int(star.get("class", 0)) % star_colors.size()]
		var star_point: Vector2 = center + star.get("offset", Vector2.ZERO)
		var star_radius := float(star.get("radius", 30.0))
		for glow in range(5, 0, -1):
			draw_circle(star_point, star_radius + float(glow) * 9.0, Color(star_color, 0.018 * float(6 - glow)))
		draw_circle(star_point, star_radius + 13.0, Color(star_color, 0.08))
		draw_circle(star_point, star_radius, star_color)
		draw_circle(star_point, star_radius * 0.65, Color(1.0, 0.98, 0.9))
		draw_circle(star_point, star_radius * 0.65, Color(1.0, 0.97, 0.82))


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
