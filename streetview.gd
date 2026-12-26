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
	"sidewalk": 20,
	"parking": 10,
	"car_lane": 10,
	"bike_lane": 10,
	"bus_lane": 10,
	"turn_lane": 10,
	"median": 20,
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

var nodes = [Vector2(0,0), Vector2(300,0), Vector2(-300, 0), Vector2(0, 300), Vector2(0, -300)]

var segments = [
	{"name": "Cedar Ave N", "a": 3, "b": 0, "cross_section": local},
	{"name": "Cedar Ave S", "a": 0, "b": 4, "cross_section": local},
	{"name": "Hennepin Ave", "a": 2, "b": 0, "cross_section": arterial},
	{"name": "Hennepin Ave", "a": 0, "b": 1, "cross_section": arterial}
]

func draw_segment(a, b, cross_section):
	var direction = (b - a).normalized()		# A pair of numbers like those on a unit circle with radius 1, used to determine a direction
	var sideways = Vector2(-direction.y, direction.x)
	var midpoint = (a + b) / 2.0		# Point halfway between two ends
	var length = a.distance_to(b)	# How long segment is
	var offset = -total_width(cross_section) / 2.0		# Start drawing the road to the side so that the center of the road is where we draw it
	for element in cross_section:
		var width = element["width"]
		var box = MeshInstance3D.new()
		var shape = BoxMesh.new()
		var height = element_heights[element["type"]] * 0.1
		var strip_center = midpoint + sideways * (offset + width / 2.0)
		shape.size = Vector3(width, height, length)
		box.mesh = shape
		box.position = Vector3(strip_center.x, height / 2.0, strip_center.y)
		box.rotation.y = atan2(direction.x, direction.y)		
		var mat = StandardMaterial3D.new()
		mat.albedo_color = element_colors[element["type"]]
		box.material_override = mat
		add_child(box)
		offset += width

func _ready():
	for street in streets:
		draw_street(street["cross_section"], street["z"])
	draw_segment(nodes[0], nodes[1], arterial)
	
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
			rectangle.custom_minimum_size = Vector2(PIXELS_PER_FOOT * element["width"], element_heights[element["type"]])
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
