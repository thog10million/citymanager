extends Node3D

@onready var infolabel = $CanvasLayer/InfoPanel/VBoxContainer/InfoLabel
@onready var crosssectionbar = $CanvasLayer/InfoPanel/VBoxContainer/CrossSectionBar
@onready var numberrow = $CanvasLayer/InfoPanel/VBoxContainer/NumberRow
@onready var infopanel = $CanvasLayer/InfoPanel


const STREET_LENGTH = 100.0
const PIXELS_PER_FOOT = 3.0

var element_colors = {
	"sidewalk": Color(0.7, 0.7, 0.68),
	"parking": Color(0.35, 0.35, 0.4),
	"car_lane": Color(0.2, 0.2, 0.2),
	"bike_lane": Color(0.2, 0.6, 0.35),
	"bus_lane": Color(0.75, 0.2, 0.2),
	"turn_lane": Color(0.3, 0.3, 0.3),
	"median": Color(0.4, 0.55, 0.3),
}

var element_heights = {
	"sidewalk": 2,
	"parking": 1,
	"car_lane": 1,
	"bike_lane": 1,
	"bus_lane": 1,
	"turn_lane": 1,
	"median": 2,
}

var arterial = [
	{"type": "sidewalk", "width": 10.0},
	{"type": "parking", "width": 8.0},
	{"type": "car_lane", "width": 11.0},
	{"type": "car_lane", "width": 11.0},
	{"type": "car_lane", "width": 11.0},
	{"type": "car_lane", "width": 11.0},
	{"type": "parking", "width": 8.0},
	{"type": "sidewalk", "width": 10.0},
]

var arterial_rebuilt = [
	{"type": "sidewalk", "width": 10.0},
	{"type": "parking", "width": 8.0},
	{"type": "bike_lane", "width": 6.0},
	{"type": "car_lane", "width": 11.0},
	{"type": "turn_lane", "width": 10.0},
	{"type": "car_lane", "width": 11.0},
	{"type": "bike_lane", "width": 6.0},
	{"type": "parking", "width": 8.0},
	{"type": "sidewalk", "width": 10.0},
]

var local = [
	{"type": "sidewalk", "width": 10.0},
	{"type": "parking", "width": 9.0},
	{"type": "car_lane", "width": 11.0},
	{"type": "car_lane", "width": 11.0},
	{"type": "parking", "width": 9.0},
	{"type": "sidewalk", "width": 10.0},
]

var streets = [
	{"name": "Arterial", "cross_section": arterial, "z": -60},
	{"name": "Rebuilt", "cross_section": arterial_rebuilt, "z": 60}
]

var nodes = []

var segments = []

const LOT_WIDTH = 40.0
const LOT_DEPTH = 135.0

func make_lots(segment_index):
	var segment = segments[segment_index]
	var a = nodes[segment["a"]]		# where the street starts
	var b = nodes[segment["b"]]		# where it ends 
	var direction = (b - a).normalized()		# Get directionm from a to b
	var length = a.distance_to(b)		# Length a to b
	var start = get_node_setback(segment["a"], direction)
	var end = length - get_node_setback(segment["b"], direction)
	
	var step = total_width(segment["cross_section"])/2 + LOT_DEPTH/2	# Step from center of road to middle of this lot
	print(step)
	
	var across = Vector2(-direction.y, direction.x)		# Flips a vector 90 degrees
	var along = start
	while along + LOT_WIDTH <= end:
		var center = a + direction * (along + LOT_WIDTH / 2) + across * -step	# Starting from node center, step down and then to the side. Adds 2 vectors, one of which moves up/down and one of which moves to the side
		make_box(Vector3(LOT_DEPTH, 1.0, LOT_WIDTH - 2), Vector3(center.x, 0.5, center.y), Color(0.45, 0.6, 0.35))
		along += LOT_WIDTH
		
func generate_grid(columns, rows, x_spacing, y_spacing):
	for row in rows:
		for column in columns:
			nodes.append(Vector2(column*x_spacing, row*y_spacing))
			var node_id = columns * row + column
			if column < columns - 1:
				segments.append({"name": "Test", "a": node_id, "b": node_id + 1, "cross_section": arterial})
			if row < rows - 1:
				segments.append({"name": "Test", "a": node_id, "b": node_id + columns, "cross_section": local})
				
			
			
		
func draw_segment(a_index, b_index, cross_section):
	var a_coords = nodes[a_index]
	var b_coords = nodes[b_index]
	var direction = (b_coords - a_coords).normalized()		# A pair of numbers like those on a unit circle with radius 1, used to determine a direction
	var a_trim = get_node_setback(a_index, direction)
	var b_trim = get_node_setback(b_index, direction)
	var a = a_coords + direction * a_trim
	var b = b_coords - direction * b_trim
	
	var across = Vector2(-direction.y, direction.x)		# What direction "across" is so we know which direction to draw elements in
	var midpoint = (a + b) / 2.0		# Point halfway between two ends
	var length = a.distance_to(b)	# How long segment is
	var offset = -total_width(cross_section) / 2.0		# Start drawing the road to the side so that the center of the road is where we draw it
	for element in cross_section:
		var width = element["width"]
		var box = MeshInstance3D.new()
		var shape = BoxMesh.new()
		var height = element_heights[element["type"]]
		var strip_center = midpoint + across * (offset + width / 2.0)
		shape.size = Vector3(width, height, length)
		box.mesh = shape
		box.position = Vector3(strip_center.x, height / 2.0, strip_center.y)
		box.rotation.y = atan2(direction.x, direction.y)		
		var mat = StandardMaterial3D.new()
		mat.albedo_color = element_colors[element["type"]]
		box.material_override = mat
		add_child(box)
		offset += width
	
func sidewalk_width(cross_section):
	var width = 0.0
	for element in cross_section:
		if element["type"] == "sidewalk":
			width = element["width"]
	return width
	
func make_box(box_size, box_position, color):
	var box = BoxMesh.new()
	var mesh_instance = MeshInstance3D.new()
	box.size = box_size
	mesh_instance.mesh = box
	mesh_instance.position = box_position
	var mat = StandardMaterial3D.new()
	mat.albedo_color = color
	mesh_instance.material_override = mat
	add_child(mesh_instance)
	
func draw_corner(node_position, cross_section_ns, cross_section_ew, x_sign, z_sign):
	var sidewalk_x = sidewalk_width(cross_section_ns)
	var sidewalk_z = sidewalk_width(cross_section_ew)
	var offset_x = (total_width(cross_section_ns) - sidewalk_x) / 2.0
	var offset_z = (total_width(cross_section_ew) - sidewalk_z) / 2.0
	var box_size = Vector3(sidewalk_x, element_heights["sidewalk"], sidewalk_z)
	var box_position = Vector3(node_position.x + offset_x * x_sign, element_heights["sidewalk"] / 2.0, node_position.y + offset_z * z_sign)
	make_box(box_size, box_position, element_colors["sidewalk"])
	
func draw_side_strip(node_position, cross_section_ns, cross_section_ew, z_sign):
	var sidewalk_z = sidewalk_width(cross_section_ew)
	var offset_z = (total_width(cross_section_ew)) / 2.0
	var box_size = Vector3(total_width(cross_section_ns), element_heights["sidewalk"], sidewalk_z)
	var box_position = Vector3(node_position.x, element_heights["sidewalk"] / 2.0, node_position.y + (offset_z - sidewalk_z/2) * z_sign)
	make_box(box_size, box_position, element_colors["sidewalk"])
	
func draw_side_strip_ew(node_position, cross_section_ns, cross_section_ew, x_sign):
	var sidewalk_x = sidewalk_width(cross_section_ns)
	var offset_x = (total_width(cross_section_ns)) / 2.0
	var box_size = Vector3(sidewalk_x, element_heights["sidewalk"], total_width(cross_section_ew))
	var box_position = Vector3(node_position.x + (offset_x - sidewalk_x/2) * x_sign, element_heights["sidewalk"] / 2.0, node_position.y)
	make_box(box_size, box_position, element_colors["sidewalk"])
	
	
func draw_pavement(node_position, arms):
	var width_ns = 0.0
	var width_ew = 0.0
	var height = element_heights["car_lane"]
	for side in ["north", "south"]:
		if arms.has(side): 
			width_ns = max(width_ns, total_width(arms[side]["cross_section"]))
	for side in ["east", "west"]:
		if arms.has(side): 
			width_ew = max(width_ew, total_width(arms[side]["cross_section"]))
	if width_ns > 0 and width_ew > 0:
		var box_size = Vector3(width_ns, height, width_ew)
		var box_position = Vector3(node_position.x, height / 2.0, node_position.y)
		make_box(box_size, box_position, element_colors["car_lane"])


func draw_intersection(node_index):
	var node_position = nodes[node_index]
	var arms = get_arms(node_index)

	# Making the sidewalk corners
	var corners = [
		["south", "east", 1, 1],
		["south", "west", -1, 1],
		["north", "east", 1, -1],
		["north", "west", -1, -1],
	]
	
	for corner in corners:
		var arm_ns = corner[0]
		var arm_ew = corner[1]
		var arm_xsign = corner[2]
		var arm_ysign = corner[3]
		if arms.has(arm_ns) and arms.has(arm_ew):
			draw_corner(node_position, arms[arm_ns]["cross_section"], arms[arm_ew]["cross_section"], arm_xsign, arm_ysign)

	var cross_section_ew
	var cross_section_ns
	var z_sign
	var x_sign
	
	# Pick the streets to measure from, and which side is empty
	if arms.has("east"):
		cross_section_ew = arms["east"]["cross_section"]
		x_sign = -1
	else:
		cross_section_ew = arms["west"]["cross_section"]
		x_sign = 1
	if arms.has("south"):
		cross_section_ns = arms["south"]["cross_section"]
		z_sign = -1
	else:
		cross_section_ns = arms["north"]["cross_section"]
		z_sign = 1

	# Draw a strip on each side with no street
	if not arms.has("north") or not arms.has("south"):
		draw_side_strip(node_position, cross_section_ns, cross_section_ew, z_sign)
	if not arms.has("east") or not arms.has("west"):
		draw_side_strip_ew(node_position, cross_section_ns, cross_section_ew, x_sign)
		
	# Making the pavement in the middle	
	draw_pavement(node_position, arms)
	
	

func get_arms(node_index):
	var arms = {}
	for segment in segments:		# Get direction
		var direction = Vector2.ZERO
		if node_index == segment["a"]:
			direction = (nodes[segment["b"]]-nodes[segment["a"]]).normalized()
		elif node_index == segment["b"]:
			direction = (nodes[segment["a"]]-nodes[segment["b"]]).normalized()
		else: 
			continue
		if direction.x > 0.5:		# ID cardinal direction
			arms["east"] = segment
		elif direction.x < -0.5:
			arms["west"] = segment
		elif direction.y > 0.5:
			arms["south"] = segment
		elif direction.y < -0.5:
			arms["north"] = segment
		else: 
			continue
	return arms
			
				
func get_node_setback(node_index: int, seg_direction: Vector2) -> float: # how far is it from the middle of this intersection to the edge of the street crossing it?
	var perp_width = 0.0
	for seg in segments:
		if seg["a"] == node_index or seg["b"] == node_index:		# Only fire if the segments actually share a node (they connect at an intersection)
			var other_direction = (nodes[seg["b"]] - nodes[seg["a"]]).normalized()		# Finds the "unit circle" direction of the intersecting street
			if abs(seg_direction.dot(other_direction)) < 0.5:		# Checks for perpendicularity; if result is 0 they are perpendicular
				perp_width = max(perp_width, total_width(seg["cross_section"]))		# Compare the streets widths to see which is wider and set that to perp_width
	return perp_width / 2

func _ready():
	#for street in streets:
	#	draw_street(street["cross_section"], street["z"])
	generate_grid(4, 3, 330.0, 660.0)
	for segment in segments:
		draw_segment(segment["a"], segment["b"], segment["cross_section"])
	for i in range(nodes.size()): draw_intersection(i)
	make_lots(1)
		
func _unhandled_input(event):
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		var camera = get_viewport().get_camera_3d()
		var origin = camera.project_ray_origin(event.position)
		var direction = camera.project_ray_normal(event.position)
		var hit = Plane(Vector3.UP, 0).intersects_ray(origin, direction)
		var street = null
		if hit != null:
			street = click_street(hit)
		street_info(street)
		
func click_street(point):
	for street in streets:
		var half_width = total_width(street["cross_section"]) / 2
		if abs(point.x) <= half_width and abs(point.z - street["z"]) <= STREET_LENGTH / 2 :
			return street
	return null
	
func street_info(street):
	if street != null:
		infolabel.text = street["name"]
		infopanel.visible = true
		for rectangle in crosssectionbar.get_children():
			rectangle.queue_free()
		for widthlabel in numberrow.get_children():
			widthlabel.queue_free()
		for element in street["cross_section"]:
			var rectangle = ColorRect.new()
			rectangle.color = element_colors[element["type"]]
			rectangle.custom_minimum_size = Vector2(PIXELS_PER_FOOT * element["width"], element_heights[element["type"]] * 10)
			rectangle.size_flags_vertical = Control.SIZE_SHRINK_END 
			var widthlabel = Label.new()
			widthlabel.custom_minimum_size = Vector2(PIXELS_PER_FOOT * element["width"], 10)
			widthlabel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			widthlabel.text = str(roundi(element["width"]))		## Convert element widths to strings after rounding 
			widthlabel.add_theme_color_override("font_color", Color.BLACK)
			crosssectionbar.add_child(rectangle)
			numberrow.add_child(widthlabel)
	else: infopanel.visible = false
	

func total_width(cross_section):
	var total = 0
	for element in cross_section:
		total += element["width"]
	return total		# Returns total width of street + sidewalks
	
	
func draw_street(cross_section, z_offset):
	var offset = -total_width(cross_section) / 2.0
	for element in cross_section:
		var width = element["width"]
		var box = MeshInstance3D.new()
		var shape = BoxMesh.new()
		var height = element_heights[element["type"]] * 0.1
		shape.size = Vector3(width, height, STREET_LENGTH)
		box.mesh = shape
		box.position = Vector3(offset + width / 2.0, height / 2.0, z_offset)
		var mat = StandardMaterial3D.new()
		mat.albedo_color = element_colors[element["type"]]
		box.material_override = mat
		add_child(box)
		offset += width
