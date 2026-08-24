class_name FlyCam
extends Camera3D
## Simple fly camera for inspecting generated levels (task6, Phase 1).
## WASD = move, Space/Shift = up/down, Ctrl = boost, Esc = release mouse.

const SPEED := 12.0
const BOOST_MULT := 4.0
const SENS := 0.002

var _look_enabled := true


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and _look_enabled:
		rotate_y(-event.relative.x * SENS)
		rotate_x(-event.relative.y * SENS)
		rotation.x = clampf(rotation.x, deg_to_rad(-89), deg_to_rad(89))
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE):
		_look_enabled = not _look_enabled
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if not _look_enabled else Input.MOUSE_MODE_CAPTURED


func _physics_process(delta: float) -> void:
	var dir := Vector3.ZERO
	if Input.is_key_pressed(KEY_W):
		dir.z -= 1
	if Input.is_key_pressed(KEY_S):
		dir.z += 1
	if Input.is_key_pressed(KEY_A):
		dir.x -= 1
	if Input.is_key_pressed(KEY_D):
		dir.x += 1
	if Input.is_key_pressed(KEY_SPACE):
		dir.y += 1
	if Input.is_key_pressed(KEY_SHIFT):
		dir.y -= 1
	dir = dir.normalized()
	var speed := SPEED * (BOOST_MULT if Input.is_key_pressed(KEY_CTRL) else 1.0)
	global_position += global_transform.basis * dir * speed * delta
