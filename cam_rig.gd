extends Node3D

@onready var camera3d = $Pitch/Camera3D
@onready var pitch_node = $Pitch

#const MIN_PITCH
#const MAX_PITCH
const MIN_DISTANCE = 30
const MAX_DISTANCE = 400
const ZOOM_FACTOR = 0.9
const CAM_SPEED = 1.0
const ORBIT_SPEED = 0.005

var yaw = deg_to_rad(0)
var pitch = deg_to_rad(-45)
var distance = 100.0

func _process(delta):
	var direction = Input.get_vector("cam_left", "cam_right", "cam_forward", "cam_backward")	# Get a 2d vector based on which keys are being pressed
	var world_direction = global_transform.basis.x * direction.x + global_transform.basis.z * direction.y		# Multiply relative position of the camera (taking into account rotation) by the global directional key presses
	position += world_direction * CAM_SPEED * delta * distance		# Move the camera's position
	
func _unhandled_input(event):
	if event.is_action_pressed("zoom_in"):
		distance = distance * ZOOM_FACTOR
	if event.is_action_pressed("zoom_out"):
		distance = distance / ZOOM_FACTOR
	distance = clamp(distance, MIN_DISTANCE, MAX_DISTANCE)
	camera3d.position.z = distance
	if event is InputEventMouseMotion and Input.is_action_pressed("orbit_start"): 
			yaw -= event.relative.x * ORBIT_SPEED
			pitch -= event.relative.y * ORBIT_SPEED
			pitch = clamp(pitch, deg_to_rad(-85), deg_to_rad(-15))
			rotation.y = yaw
			pitch_node.rotation.x = pitch
		
