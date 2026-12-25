extends Node3D

@export_group("Movement")
@export var move_speed: float = 25.0
@export var pan_smoothing: float = 10.0
@export var map_bounds: Vector2 = Vector2(200.0, 200.0) # Max X and Z limits

@export_group("Zoom")
@export var zoom_speed: float = 3.0
@export var min_zoom: float = 5.0
@export var max_zoom: float = 80.0
@export var zoom_smoothing: float = 10.0

@export_group("Rotation")
@export var mouse_sensitivity: float = 0.005
@export var key_rotate_speed: float = 2.0
@export var min_pitch_deg: float = -80.0 # Looking almost straight down
@export var max_pitch_deg: float = -15.0 # Shallow horizon angle

@onready var pitch_pivot: Node3D = $PitchPivot
@onready var camera: Camera3D = $PitchPivot/Camera3D

var target_position: Vector3
var target_zoom: float
var is_orbiting: bool = false

func _ready() -> void:
	target_position = position
	target_zoom = camera.position.z

func _unhandled_input(event: InputEvent) -> void:
	# Scroll wheel zoom
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			target_zoom = clamp(target_zoom - zoom_speed, min_zoom, max_zoom)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			target_zoom = clamp(target_zoom + zoom_speed, min_zoom, max_zoom)
		
		# Middle mouse button to orbit
		elif event.button_index == MOUSE_BUTTON_MIDDLE:
			is_orbiting = event.pressed
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if is_orbiting else Input.MOUSE_MODE_VISIBLE

	# Mouse drag rotation
	if event is InputEventMouseMotion and is_orbiting:
		rotate_y(-event.relative.x * mouse_sensitivity)
		pitch_pivot.rotate_x(-event.relative.y * mouse_sensitivity)
		pitch_pivot.rotation.x = clamp(
			pitch_pivot.rotation.x,
			deg_to_rad(min_pitch_deg),
			deg_to_rad(max_pitch_deg)
		)

func _process(delta: float) -> void:
	handle_movement(delta)
	handle_key_rotation(delta)
	
	# Smoothly interpolate position and zoom
	position = position.lerp(target_position, pan_smoothing * delta)
	camera.position.z = lerpf(camera.position.z, target_zoom, zoom_smoothing * delta)

func handle_movement(delta: float) -> void:
	var input_dir := Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		input_dir.y -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		input_dir.y += 1
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		input_dir.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		input_dir.x += 1

	if input_dir != Vector2.ZERO:
		input_dir = input_dir.normalized()
		# Move relative to the camera's Y rotation, ignoring pitch
		var forward := transform.basis.z
		var right := transform.basis.x
		var move_dir := (forward * input_dir.y + right * input_dir.x).normalized()
		
		# Scale movement speed slightly based on zoom level (faster when zoomed out)
		var zoom_factor := clampf(target_zoom / 20.0, 0.5, 3.0)
		target_position += move_dir * move_speed * zoom_factor * delta
		
		# Keep camera inside city boundaries
		target_position.x = clamp(target_position.x, -map_bounds.x, map_bounds.x)
		target_position.z = clamp(target_position.z, -map_bounds.y, map_bounds.y)

func handle_key_rotation(delta: float) -> void:
	var rot_dir := 0.0
	if Input.is_key_pressed(KEY_Q):
		rot_dir += 1.0
	if Input.is_key_pressed(KEY_E):
		rot_dir -= 1.0
		
	if rot_dir != 0.0:
		rotate_y(rot_dir * key_rotate_speed * delta)
