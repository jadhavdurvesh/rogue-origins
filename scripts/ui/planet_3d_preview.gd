extends SubViewportContainer
## Real-time 3D planetary globe with procedural biome shader, atmosphere, rings and lighting.

var viewport: SubViewport
var planet_root: Node3D
var planet: MeshInstance3D
var clouds: MeshInstance3D
var atmosphere: MeshInstance3D
var data: Dictionary = {}
var rotation_speed := 0.12


func _ready() -> void:
	stretch = true
	_build_scene()


func configure(planet_data: Dictionary) -> void:
	data = planet_data.duplicate(true)
	if not is_node_ready():
		await ready
	_apply_planet_data()


func _process(delta: float) -> void:
	if planet != null:
		planet.rotate_y(delta * rotation_speed)
	if clouds != null:
		clouds.rotate_y(delta * rotation_speed * 1.18)


func _build_scene() -> void:
	viewport = SubViewport.new()
	viewport.size = Vector2i(1120, 420)
	viewport.own_world_3d = true
	viewport.transparent_bg = false
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)

	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("061326")
	sky_material.sky_horizon_color = Color("142944")
	sky_material.ground_bottom_color = Color("030812")
	sky_material.ground_horizon_color = Color("0b1728")
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("8aa9d1")
	environment.ambient_light_energy = 0.38
	world.environment = environment
	viewport.add_child(world)

	planet_root = Node3D.new()
	viewport.add_child(planet_root)
	var camera := Camera3D.new()
	camera.position = Vector3(0.0, 0.35, 5.8)
	camera.fov = 38.0
	camera.look_at(Vector3.ZERO)
	planet_root.add_child(camera)
	var key_light := DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-24.0, -32.0, -18.0)
	key_light.light_energy = 1.65
	key_light.shadow_enabled = true
	planet_root.add_child(key_light)
	var fill := OmniLight3D.new()
	fill.position = Vector3(-3.0, 1.0, 2.0)
	fill.light_color = Color("397bb8")
	fill.light_energy = 0.42
	fill.omni_range = 8.0
	planet_root.add_child(fill)

	planet = MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 1.55
	sphere.height = 3.1
	sphere.radial_segments = 96
	sphere.rings = 64
	planet.mesh = sphere
	planet.material_override = _make_surface_material()
	planet_root.add_child(planet)

	clouds = MeshInstance3D.new()
	var cloud_sphere := SphereMesh.new()
	cloud_sphere.radius = 1.574
	cloud_sphere.height = 3.148
	cloud_sphere.radial_segments = 96
	cloud_sphere.rings = 64
	clouds.mesh = cloud_sphere
	var cloud_material := StandardMaterial3D.new()
	cloud_material.albedo_color = Color(0.72, 0.85, 0.96, 0.12)
	cloud_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cloud_material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	cloud_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	cloud_material.roughness = 0.9
	clouds.material_override = cloud_material
	planet_root.add_child(clouds)

	atmosphere = MeshInstance3D.new()
	var atmosphere_sphere := SphereMesh.new()
	atmosphere_sphere.radius = 1.64
	atmosphere_sphere.height = 3.28
	atmosphere_sphere.radial_segments = 96
	atmosphere_sphere.rings = 64
	atmosphere.mesh = atmosphere_sphere
	var atmosphere_material := StandardMaterial3D.new()
	atmosphere_material.albedo_color = Color(0.24, 0.66, 1.0, 0.12)
	atmosphere_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	atmosphere_material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	atmosphere_material.cull_mode = BaseMaterial3D.CULL_FRONT
	atmosphere_material.emission_enabled = true
	atmosphere_material.emission = Color("123c70")
	atmosphere_material.emission_energy_multiplier = 0.65
	atmosphere.mesh = atmosphere_sphere
	atmosphere.material_override = atmosphere_material
	planet_root.add_child(atmosphere)

	_apply_planet_data()


func _make_surface_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec3 ocean_color : source_color = vec3(0.08, 0.28, 0.48);
uniform vec3 land_color : source_color = vec3(0.25, 0.43, 0.28);
uniform vec3 highland_color : source_color = vec3(0.48, 0.50, 0.42);
uniform vec3 ice_color : source_color = vec3(0.78, 0.87, 0.92);
uniform float water_level = 0.48;
uniform float seed_value = 1.0;
float hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}
float noise3(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x),
		mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x),
		mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z);
}
void fragment() {
	vec3 p = normalize(VERTEX) * 4.0 + vec3(seed_value * 0.17);
	float n = noise3(p) * 0.58 + noise3(p * 2.4) * 0.28 + noise3(p * 5.7) * 0.14;
	float latitude = abs(UV.y - 0.5) * 2.0;
	vec3 color = mix(ocean_color, land_color, smoothstep(water_level - 0.04, water_level + 0.04, n));
	color = mix(color, highland_color, smoothstep(0.67, 0.84, n) * 0.55);
	color = mix(color, ice_color, smoothstep(0.76, 0.96, latitude + n * 0.12));
	ALBEDO = color;
	ROUGHNESS = 0.86;
	METALLIC = 0.02;
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	return material


func _apply_planet_data() -> void:
	if planet == null:
		return
	var material := planet.material_override as ShaderMaterial
	if material == null:
		return
	var biome := str(data.get("biome", "temperate")).to_lower()
	var palette := {
		"ocean": [Color("103c66"), Color("367c78"), Color("b4c6b1")],
		"water": [Color("103c66"), Color("367c78"), Color("b4c6b1")],
		"desert": [Color("5d3a25"), Color("c28c52"), Color("e0b77b")],
		"arid": [Color("62412e"), Color("b77c49"), Color("d9b17b")],
		"ice": [Color("244d70"), Color("86b5c9"), Color("d7e7ed")],
		"tundra": [Color("315a70"), Color("829da0"), Color("d1dce0")],
		"forest": [Color("102d42"), Color("2e694b"), Color("92a36a")],
		"temperate": [Color("174d77"), Color("4b8258"), Color("b5a878")],
		"volcanic": [Color("251b25"), Color("9b3826"), Color("e18a45")],
		"gas": [Color("433d70"), Color("a27b9c"), Color("d8c29d")]
	}
	var colors: Array = palette.get(biome, palette["temperate"])
	material.set_shader_parameter("ocean_color", colors[0])
	material.set_shader_parameter("land_color", colors[1])
	material.set_shader_parameter("highland_color", colors[2])
	material.set_shader_parameter("water_level", clampf(float(data.get("water_coverage", 0.42)), 0.12, 0.82))
	material.set_shader_parameter("seed_value", float(data.get("seed", data.get("id", 1))))
	rotation_speed = 0.06 + float(int(data.get("id", 1)) % 8) * 0.012
	clouds.visible = bool(data.get("atmosphere", "none") != "none")
	atmosphere.visible = clouds.visible
