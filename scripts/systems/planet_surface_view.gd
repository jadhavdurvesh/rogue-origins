extends SubViewportContainer
## Procedural 3D surface survey with terrain, habitats, solar arrays and rover.
signal exit_requested
var viewport: SubViewport
var world_root: Node3D
var camera: Camera3D
var noise := FastNoiseLite.new()
var data: Dictionary = {}
var yaw := 0.0
var pitch := -0.24
var mouse_look := false

func _ready() -> void:
	stretch = true
	viewport = SubViewport.new()
	viewport.size = Vector2i(1280, 720)
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("07152b")
	sky_mat.sky_horizon_color = Color("9b7965")
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("8da4bf")
	env.ambient_light_energy = 0.45
	world.environment = env
	viewport.add_child(world)
	world_root = Node3D.new()
	viewport.add_child(world_root)
	camera = Camera3D.new()
	camera.current = true
	camera.fov = 68
	world_root.add_child(camera)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, -25, 0)
	sun.light_energy = 1.5
	sun.shadow_enabled = true
	world_root.add_child(sun)

func configure(planet_data: Dictionary) -> void:
	if not is_node_ready():
		await ready
	data = planet_data.duplicate(true)
	_generate()

func _generate() -> void:
	for child in world_root.get_children():
		if child != camera and child is not DirectionalLight3D:
			child.queue_free()
	noise.seed = int(data.get("seed", data.get("id", 77)))
	noise.frequency = 0.018
	noise.fractal_octaves = 4
	var vertices := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var resolution := 96
	var extent := 90.0
	var biome := str(data.get("biome", "temperate")).to_lower()
	var low := Color("3b5e48")
	var high := Color("8b9461")
	if biome.contains("ice") or biome.contains("tundra"):
		low = Color("637c8c"); high = Color("d5e0e6")
	elif biome.contains("desert") or biome.contains("arid"):
		low = Color("8a6444"); high = Color("d1ad77")
	elif biome.contains("volcanic"):
		low = Color("352d31"); high = Color("a84c30")
	for z in range(resolution + 1):
		for x in range(resolution + 1):
			var px := (float(x) / resolution - 0.5) * extent
			var pz := (float(z) / resolution - 0.5) * extent
			var h := noise.get_noise_2d(px, pz) * 4.2 + noise.get_noise_2d(px * 2.8, pz * 2.8)
			vertices.append(Vector3(px, h, pz))
			colors.append(low.lerp(high, clampf((h + 4.0) / 10.0, 0, 1)))
	for z in range(resolution):
		for x in range(resolution):
			var a := z * (resolution + 1) + x
			var b := a + 1
			var c := a + resolution + 1
			var d := c + 1
			indices.append_array(PackedInt32Array([a,c,b,b,c,d]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var terrain_mesh := ArrayMesh.new()
	terrain_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var terrain := MeshInstance3D.new()
	terrain.mesh = terrain_mesh
	var terrain_mat := StandardMaterial3D.new()
	terrain_mat.vertex_color_use_as_albedo = true
	terrain_mat.roughness = 1.0
	terrain.material_override = terrain_mat
	world_root.add_child(terrain)
	_add_outpost(Vector3(0, _height(0,0), 0))
	_add_rover(Vector3(10, _height(10,7), 7))
	var rng := RandomNumberGenerator.new()
	rng.seed = noise.seed + 991
	for i in range(75):
		var x := rng.randf_range(-42,42)
		var z := rng.randf_range(-42,42)
		if Vector2(x,z).length() < 12: continue
		var rock := MeshInstance3D.new()
		var rock_mesh := SphereMesh.new()
		rock_mesh.radius = 1.0
		rock_mesh.height = 1.5
		rock_mesh.radial_segments = 8
		rock_mesh.rings = 5
		rock.mesh = rock_mesh
		var s := rng.randf_range(0.3,1.7)
		rock.scale = Vector3(s*1.4,s*0.8,s)
		rock.position = Vector3(x,_height(x,z)+s*0.4,z)
		rock.rotation.y = rng.randf_range(0,TAU)
		rock.material_override = _mat(Color("77766e"),0.95)
		world_root.add_child(rock)
	camera.position = Vector3(0, 5, 22)
	_update_camera()

func _height(x: float,z: float) -> float:
	return noise.get_noise_2d(x,z)*4.2 + noise.get_noise_2d(x*2.8,z*2.8)

func _add_outpost(pos: Vector3) -> void:
	var site := Node3D.new()
	site.position = pos
	world_root.add_child(site)
	var pad := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 7
	cylinder.bottom_radius = 7
	cylinder.height = 0.2
	pad.mesh = cylinder
	pad.position.y = 0.12
	pad.material_override = _mat(Color("687985"),0.7)
	site.add_child(pad)
	for offset in [Vector3(-13,0,-12),Vector3(13,0,-10),Vector3(0,0,-22)]:
		var building := Node3D.new()
		building.position = Vector3(offset.x,_height(offset.x,offset.z),offset.z)
		site.add_child(building)
		var base := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(6,3.2,5)
		base.mesh = box
		base.position.y = 1.6
		base.material_override = _mat(Color("8498a8"),0.65)
		building.add_child(base)
		var dome := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 2.3
		sphere.height = 2.3
		dome.mesh = sphere
		dome.scale = Vector3(1.2,0.55,1)
		dome.position.y = 3.0
		dome.material_override = _mat(Color("5b9fbd"),0.3,true)
		building.add_child(dome)
		var solar := MeshInstance3D.new()
		var panel := BoxMesh.new()
		panel.size = Vector3(4,0.12,2)
		solar.mesh = panel
		solar.position = Vector3(0,1.1,4)
		solar.material_override = _mat(Color("243c59"),0.22)
		building.add_child(solar)

func _add_rover(pos: Vector3) -> void:
	var rover := Node3D.new()
	rover.position = pos + Vector3(0,0.65,0)
	world_root.add_child(rover)
	var body := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(2.3,0.65,3.2)
	body.mesh = box
	body.material_override = _mat(Color("bdc6ca"),0.55)
	rover.add_child(body)
	for x in [-1.15,1.15]:
		for z in [-1.0,1.0]:
			var wheel := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.5
			cyl.bottom_radius = 0.5
			cyl.height = 0.32
			wheel.mesh = cyl
			wheel.rotation_degrees.z = 90
			wheel.position = Vector3(x,-0.25,z)
			wheel.material_override = _mat(Color("222b34"),0.9)
			rover.add_child(wheel)

func _mat(color: Color, rough: float, transparent := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	if transparent: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m

func _process(delta: float) -> void:
	var input := Vector2(Input.get_action_strength("move_right")-Input.get_action_strength("move_left"),Input.get_action_strength("move_down")-Input.get_action_strength("move_up"))
	var forward := Vector3(-sin(yaw),0,-cos(yaw))
	var right := Vector3(cos(yaw),0,-sin(yaw))
	camera.position += (right*input.x+forward*input.y)*18.0*delta
	if Input.is_key_pressed(KEY_Q): camera.position.y += 18.0*delta
	if Input.is_key_pressed(KEY_E): camera.position.y -= 18.0*delta
	_update_camera()

func _update_camera() -> void:
	camera.rotation = Vector3(pitch,yaw,0)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("back"): exit_requested.emit()
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT: mouse_look = event.pressed
	if event is InputEventMouseMotion and mouse_look:
		yaw -= event.relative.x*0.003
		pitch = clampf(pitch-event.relative.y*0.003,-1.1,0.25)
		_update_camera()
