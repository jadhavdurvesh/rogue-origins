extends Node2D

signal scan_requested

@export var acceleration := 520.0
@export var max_speed := 310.0
@export var drag := 0.985

var velocity := Vector2.ZERO


func _process(delta: float) -> void:
	var input_vector := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if input_vector.length_squared() > 0.0:
		velocity += input_vector.normalized() * acceleration * delta
	velocity *= pow(drag, delta * 60.0)
	if velocity.length() > max_speed:
		velocity = velocity.normalized() * max_speed
	position += velocity * delta
	rotation = lerp_angle(rotation, velocity.angle() + PI * 0.5, minf(delta * 7.0, 1.0)) if velocity.length() > 8.0 else rotation
	queue_redraw()
	if Input.is_action_just_pressed("scan"):
		scan_requested.emit()


func _draw() -> void:
	var points := PackedVector2Array([
		Vector2(0, -18), Vector2(12, 13), Vector2(0, 8), Vector2(-12, 13)
	])
	draw_colored_polygon(points, Color("d9f2ff"))
	draw_polyline(PackedVector2Array([Vector2(-7, 8), Vector2(-12, 17), Vector2(0, 13), Vector2(12, 17), Vector2(7, 8)]), Color("5bbbe8"), 2.0)
