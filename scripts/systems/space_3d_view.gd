extends SubViewportContainer
## Realtime 3D star system with procedural planets, station and flyable ship.
signal scan_requested
signal exit_requested
var viewport: SubViewport
var root_3d: Node3D
var camera: Camera3D
var ship: Node3D
var body_nodes: Array[Dictionary] = []
var elapsed := 0.0
var velocity := Vector3.ZERO
var configured := false

func _ready() -> void:
	stretch = true
	viewport = SubViewport.new()
	viewport.size = Vector2i(1280, 720)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.own_world_3d = true
	add_child(viewport)
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("020711")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("819ab8")
	environment.ambient_light_energy = 0.5
	world.environment = environment
	viewport.add_child(world)
	root_3d = Node3D.new()
	viewport.add_child(root_3d)
	camera = Camera3D.new()
	camera.current = true
	camera.fov = 65.0
	root_3d.add_child(camera)
	var sunlight := DirectionalLight3D.new()
	sunlight.rotation_degrees = Vector3(-35, -30, 0)
	sunlight.light_energy = 1.1
	root_3d.add_child(sunlight)
	_add_starfield()

func configure(system_data: Dictionary) -> void:
	if not is_node_ready():
		await ready
	_build_system(system_data)
	configured = true

func _add_starfield() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 842991
	var mesh := SphereMesh.new()
	mesh.radius = 0.055
	mesh.height = 0.11
	mesh.radial_segments = 6
	mesh.rings = 4
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color("b8d8f5")
	material.emission_enabled = true
	material.emission = Color("83bff0")
	material.emission_energy_multiplier = 1.3
	for i in range(300):
		var star := MeshInstance3D.new()
		star.mesh = mesh
		star.material_override = material
		star.position = Vector3(rng.randf_range(-180, 180), rng.randf_range(-100, 100), rng.randf_range(-180, 180))
		root_3d.add_child(star)

func _build_system(system_data: Dictionary) -> void:
	for item in body_nodes:
		var old_pivot: Node3D = item.pivot
		if is_instance_valid(old_pivot):
			old_pivot.queue_free()
	body_nodes.clear()
	for child in root_3d.get_children():
		if child.name.begins_with("Generated"):
			child.queue_free()
	var star := MeshInstance3D.new()
	star.name = "GeneratedStar"
	var star_mesh := SphereMesh.new()
	star_mesh.radius = 3.1
	star_mesh.height = 6.2
	star.mesh = star_mesh
	var star_mat := StandardMaterial3D.new()
	star_mat.albedo_color = Color("ffe4b1")
	star_mat.emission_enabled = true
	star_mat.emission = Color("ffb75b")
	star_mat.emission_energy_multiplier = 4.0
	star.material_override = star_mat
	root_3d.add_child(star)
	var star_light := OmniLight3D.new()
	star_light.name = "GeneratedStarLight"
	star_light.light_color = Color("ffd39a")
	star_light.light_energy = 5.0
	star_light.omni_range = 140.0
	root_3d.add_child(star_light)
	var station := _make_station()
	station.name = "GeneratedStation"
	station.position = Vector3(11, 0, -10)
	root_3d.add_child(station)
	var bodies: Array = system_data.get("bodies", [])
	for index in range(bodies.size()):
		var body: Dictionary = bodies[index]
		var orbit_radius := maxf(14.0, float(body.get("orbit", 120.0)) * 0.08)
		var radius := clampf(float(body.get("radius", 5.0)) * 0.2, 0.5, 2.8)
		var orbit := MeshInstance3D.new()
		orbit.name = "GeneratedOrbit%d" % index
		var orbit_mesh := TorusMesh.new()
		orbit_mesh.inner_radius = orbit_radius - 0.035
		orbit_mesh.outer_radius = orbit_radius + 0.035
		orbit.mesh = orbit_mesh
		orbit.material_override = _flat_material(Color(0.25, 0.48, 0.68, 0.3))
		root_3d.add_child(orbit)
		var pivot := Node3D.new()
		pivot.name = "GeneratedPivot%d" % index
		root_3d.add_child(pivot)
		var planet := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = radius
		sphere.height = radius * 2.0
		sphere.radial_segments = 48
		sphere.rings = 32
		planet.mesh = sphere
		planet.position.x = orbit_radius
		planet.material_override = _planet_material(int(body.get("kind", index)), int(body.get("id", index)))
		pivot.add_child(planet)
		if bool(body.get("has_rings", false)):
			var ring := MeshInstance3D.new()
			var ring_mesh := TorusMesh.new()
			ring_mesh.inner_radius = radius * 1.3
			ring_mesh.outer_radius = radius * 2.0
			ring.mesh = ring_mesh
			ring.rotation_degrees.x = 70.0
			ring.material_override = _flat_material(Color("c9b895", 0.7))
			planet.add_child(ring)
		body_nodes.append({"pivot": pivot, "planet": planet, "phase": float(body.get("phase", 0.0)), "speed": float(body.get("speed", 0.01))})
	ship = _make_ship()
	ship.name = "GeneratedPlayerShip"
	ship.position = Vector3(0, 0, 18)
	root_3d.add_child(ship)
	velocity = Vector3.ZERO
	camera.position = ship.position + Vector3(0, 5.5, 12)
	camera.look_at(ship.position + Vector3(0, 0, -8), Vector3.UP)

func _make_ship() -> Node3D:
	var result := Node3D.new()
	var hull := MeshInstance3D.new()
	var hull_mesh := BoxMesh.new()
	hull_mesh.size = Vector3(1.25, 0.45, 2.8)
	hull.mesh = hull_mesh
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color("b9d7eb")
	metal.metallic = 0.72
	metal.roughness = 0.3
	hull.material_override = metal
	result.add_child(hull)
	for side in [-1.0, 1.0]:
		var wing := MeshInstance3D.new()
		var wing_mesh := BoxMesh.new()
		wing_mesh.size = Vector3(1.2, 0.12, 1.1)
		wing.mesh = wing_mesh
		wing.position = Vector3(side * 0.9, 0, 0.4)
		wing.material_override = metal
		result.add_child(wing)
		var engine := MeshInstance3D.new()
		var engine_mesh := SphereMesh.new()
		engine_mesh.radius = 0.17
		engine.mesh = engine_mesh
		engine.position = Vector3(side * 0.35, 0, 1.5)
		engine.material_override = _emissive_material(Color("4dcaff"))
		result.add_child(engine)
	var nose := MeshInstance3D.new()
	var nose_mesh := CylinderMesh.new()
	nose_mesh.top_radius = 0.0
	nose_mesh.bottom_radius = 0.46
	nose_mesh.height = 1.2
	nose.mesh = nose_mesh
	nose.rotation_degrees.x = 90
	nose.position.z = -1.75
	nose.material_override = metal
	result.add_child(nose)
	return result

func _make_station() -> Node3D:
	var result := Node3D.new()
	var ring := MeshInstance3D.new()
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 1.7
	ring_mesh.outer_radius = 2.2
	ring.mesh = ring_mesh
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color("8fa9bb")
	metal.metallic = 0.8
	metal.roughness = 0.35
	ring.material_override = metal
	result.add_child(ring)
	var hub := MeshInstance3D.new()
	var hub_mesh := CylinderMesh.new()
	hub_mesh.top_radius = 0.48
	hub_mesh.bottom_radius = 0.48
	hub_mesh.height = 2.6
	hub.mesh = hub_mesh
	hub.material_override = metal
	result.add_child(hub)
	for i in range(4):
		var arm := MeshInstance3D.new()
		var arm_mesh := BoxMesh.new()
		arm_mesh.size = Vector3(0.35, 0.35, 2.0)
		arm.mesh = arm_mesh
		arm.rotation_degrees.y = float(i) * 90
		arm.material_override = metal
		result.add_child(arm)
	return result

func _planet_material(kind: int, seed_value: int) -> StandardMaterial3D:
	var palettes := [[Color("245a88"),Color("559a77")],[Color("9d6848"),Color("d7ad73")],[Color("315e86"),Color("6e9f9a")],[Color("696c75"),Color("b8b1a5")],[Color("66578d"),Color("ad8eaa")]]
	var colors: Array = palettes[posmod(kind, palettes.size())]
	var material := StandardMaterial3D.new()
	material.albedo_color = colors[0].lerp(colors[1], float(posmod(seed_value, 100)) / 100.0)
	material.roughness = 0.9
	return material

func _flat_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if color.a < 1.0 else BaseMaterial3D.TRANSPARENCY_DISABLED
	return material

func _emissive_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 3.0
	return material

func _process(delta: float) -> void:
	if not configured or ship == null:
		return
	elapsed += delta
	for item in body_nodes:
		var pivot: Node3D = item.pivot
		pivot.rotation.y = float(item.phase) + elapsed * float(item.speed) * 0.7
		var planet: Node3D = item.planet
		planet.rotate_y(delta * 0.12)
	var input_vector := Vector2(Input.get_action_strength("move_right") - Input.get_action_strength("move_left"), Input.get_action_strength("move_down") - Input.get_action_strength("move_up"))
	var direction := Vector3(input_vector.x, 0, input_vector.y)
	if direction.length_squared() > 0:
		velocity += direction.normalized() * 22.0 * delta
	velocity *= pow(0.985, delta * 60.0)
	if velocity.length() > 34:
		velocity = velocity.normalized() * 34
	ship.position += velocity * delta
	if velocity.length() > 0.6:
		ship.rotation.y = lerp_angle(ship.rotation.y, atan2(-velocity.x, -velocity.z), minf(delta * 3.5, 1.0))
	camera.position = camera.position.lerp(ship.position + Vector3(0, 5.5, 12), minf(delta * 2.8, 1.0))
	camera.look_at(ship.position + Vector3(0, 0, -8), Vector3.UP)
	if Input.is_action_just_pressed("scan"):
		scan_requested.emit()
	if Input.is_action_just_pressed("back"):
		exit_requested.emit()

func get_ship_position() -> Vector3:
	return ship.position if ship != null else Vector3.ZERO
