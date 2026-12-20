extends Control
## Procedural illustrated planet portrait used by the planetary survey UI.

var planet_data: Dictionary = {}


func configure(data: Dictionary) -> void:
	planet_data = data.duplicate(true)
	queue_redraw()


func _draw() -> void:
	var size := get_rect().size
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var center := Vector2(size.x * 0.5, size.y * 0.57)
	var radius := minf(size.y * 0.34, size.x * 0.17)
	var kind := int(planet_data.get("kind", 0))
	var biome := str(planet_data.get("biome", "temperate")).to_lower()
	var base_colors := [
		Color("5c9bbd"), Color("c18c65"), Color("6c9c72"),
		Color("a69c91"), Color("927dbb"), Color("6d8290")
	]
	var surface: Color = base_colors[posmod(kind, base_colors.size())]
	if biome.contains("ice") or biome.contains("tundra"):
		surface = Color("a9cbd9")
	elif biome.contains("desert") or biome.contains("arid"):
		surface = Color("c69a68")
	elif biome.contains("ocean") or biome.contains("water"):
		surface = Color("397eaa")
	elif biome.contains("forest") or biome.contains("temperate"):
		surface = Color("558a68")
	var rng := RandomNumberGenerator.new()
	rng.seed = int(planet_data.get("id", 31)) + int(planet_data.get("seed", 0))
	for i in range(34):
		var x := fposmod(float(i * 127 + 19), size.x)
		var y := fposmod(float(i * 83 + 41), size.y)
		draw_circle(Vector2(x, y), 0.7 + float(i % 3) * 0.35, Color("b9d8ef", 0.24))
	var rings := bool(planet_data.get("has_rings", false)) or kind == 4
	if rings:
		draw_arc(center, radius * 1.48, 0.08, PI - 0.08, 100, Color("c6b7a2", 0.56), 7.0)
		draw_arc(center, radius * 1.62, 0.08, PI - 0.08, 100, Color("91a9bc", 0.28), 2.0)
	for layer in range(5):
		draw_circle(center, radius + 5.0 + float(layer) * 5.0, Color(0.35, 0.72, 1.0, 0.025 - float(layer) * 0.003))
	draw_circle(center, radius, surface)
	for patch in range(28):
		var angle := rng.randf_range(0.0, TAU)
		var distance := sqrt(rng.randf()) * radius * 0.78
		var point := center + Vector2(cos(angle), sin(angle)) * distance
		var patch_radius := rng.randf_range(2.0, maxf(3.0, radius * 0.13))
		var patch_color := surface.lightened(rng.randf_range(0.08, 0.32)) if patch % 2 == 0 else surface.darkened(rng.randf_range(0.08, 0.24))
		draw_circle(point, patch_radius, Color(patch_color, 0.65))
	draw_circle(center + Vector2(radius * 0.48, radius * 0.05), radius * 0.84, Color(0.015, 0.025, 0.055, 0.58))
	draw_arc(center, radius + 1.5, -1.25, 1.25, 90, Color("bceeff", 0.9), 2.0)
	draw_arc(center, radius + 3.0, -1.35, 1.1, 90, Color("77c9f3", 0.34), 5.0)
	if rings:
		draw_arc(center, radius * 1.48, PI + 0.08, TAU - 0.08, 100, Color("d7c5a8", 0.72), 7.0)
	draw_string(ThemeDB.fallback_font, Vector2(18, 26), "PLANETARY IMAGING / SURVEY FEED", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("8eb3cf"))
	draw_string(ThemeDB.fallback_font, Vector2(18, size.y - 17), "BIOME: %s" % biome.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("a9c9df"))
	draw_string(ThemeDB.fallback_font, Vector2(size.x - 18, size.y - 17), "CLASS %02d" % kind, HORIZONTAL_ALIGNMENT_RIGHT, -1, 11, Color("a9c9df"))
