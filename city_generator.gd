extends Node3D

const COLS = 7
const ROWS = 7
const SPACING = 20.0
const JITTER = 0.0
const DROP_CHANCE = 0.1
const ARTERIAL_COL = 3
const ROAD_COLOR = Color(0.2, 0.2, 0.2)
const LINE_COLOR = Color(0.9, 0.75, 0.2)
const LOCAL_WIDTH = 4.0
const ARTERIAL_WIDTH = 9.0
const SIDEWALK_WIDTH = 1
const SIDEWALK_COLOR = Color(0.65, 0.65, 0.62)
const LOT_GAP = 0.5
const SCAN = 1.0

var road_types = {
	"local": {"width": LOCAL_WIDTH, "lanes": 2},
	"arterial": {"width": ARTERIAL_WIDTH, "lanes": 4},
}

var building_types = {
	"house": {"size": 3.5, "min_h": 2.0, "max_h": 3.5, "setback": 1.0, "color": Color(0.8, 0.72, 0.6)},
	"shop": {"size": 4.5, "min_h": 3.0, "max_h": 4.5, "setback": 0.2, "color": Color(0.85, 0.55, 0.4)},
	"apartment": {"size": 5.0, "min_h": 8.0, "max_h": 14.0, "setback": 0.5, "color": Color(0.6, 0.65, 0.8)},
	"office": {"size": 5.0, "min_h": 12.0, "max_h": 20.0, "setback": 1.0, "color": Color(0.5, 0.7, 0.75)},
}

var uses_on = {
	"local": ["house"],
	"arterial": ["shop", "apartment", "office"],
}

var nodes = []
var edges = []
var buildings = []
var rng = RandomNumberGenerator.new()

func _ready():
	rng.seed = 12345
	generate_network()
	var widest = []
	for p in nodes:
		widest.append(0.0)
	for edge in edges:
		var w = road_types[edge[2]]["width"]
		widest[edge[0]] = max(widest[edge[0]], w)
		widest[edge[1]] = max(widest[edge[1]], w)
	for i in range(nodes.size()):
		if widest[i] > 0:
			draw_intersection(nodes[i], widest[i])
	for edge in edges:
		draw_road(nodes[edge[0]], nodes[edge[1]], edge[2])
	#place_buildings()

func generate_network():
	var half_w = (COLS - 1) * SPACING / 2.0
	var half_h = (ROWS - 1) * SPACING / 2.0
	for row in range(ROWS):
		for col in range(COLS):
			var x = col * SPACING - half_w + rng.randf_range(-JITTER, JITTER)
			var y = row * SPACING - half_h + rng.randf_range(-JITTER, JITTER)
			nodes.append(Vector2(x, y))
	for row in range(ROWS):
		for col in range(COLS):
			var i = row * COLS + col
			if col < COLS - 1 and rng.randf() > DROP_CHANCE:
				edges.append([i, i + 1, "local"])
			if row < ROWS - 1:
				if col == ARTERIAL_COL:
					edges.append([i, i + COLS, "arterial"])
				elif rng.randf() > DROP_CHANCE:
					edges.append([i, i + COLS, "local"])

func corridor(kind):
	return road_types[kind]["width"] / 2.0 + SIDEWALK_WIDTH

func place_buildings():
	for edge in edges:
		var a = nodes[edge[0]]
		var b = nodes[edge[1]]
		var half = corridor(edge[2])
		var dir = (b - a).normalized()
		var length = a.distance_to(b)
		var options = uses_on[edge[2]]
		for side in [-1, 1]:
			var normal = Vector2(-dir.y, dir.x) * side
			var t = 0.0
			while t < length:
				var use = options[rng.randi() % options.size()]
				var info = building_types[use]
				var offset = half + info["setback"] + info["size"] / 2.0
				var center = a + dir * t + normal * offset
				if lot_is_free(center, info["size"]):
					add_building(center, dir, use)
					t += info["size"] + LOT_GAP
				else:
					t += SCAN

func lot_is_free(center, size):
	for edge in edges:
		var a = nodes[edge[0]]
		var b = nodes[edge[1]]
		var half = corridor(edge[2])
		var closest = Geometry2D.get_closest_point_to_segment(center, a, b)
		if center.distance_to(closest) < half + size / 2.0 + 0.1:
			return false
	for other in buildings:
		if center.distance_to(other["pos"]) < (size + other["size"]) / 2.0 + LOT_GAP:
			return false
	return true

func add_building(center, dir, use):
	var info = building_types[use]
	var height = rng.randf_range(info["min_h"], info["max_h"])
	buildings.append({"pos": center, "size": info["size"], "use": use, "height": height})
	var node = MeshInstance3D.new()
	var shape = BoxMesh.new()
	shape.size = Vector3(info["size"], height, info["size"])
	node.mesh = shape
	node.position = Vector3(center.x, height / 2.0, center.y)
	node.rotation.y = -atan2(dir.y, dir.x)
	var tint = rng.randf_range(0.85, 1.1)
	node.material_override = make_material(info["color"] * tint)
	add_child(node)

func draw_road(a, b, kind):
	var width = road_types[kind]["width"]
	make_strip(a, b, width + SIDEWALK_WIDTH * 2.0, 0.06, 0.03, SIDEWALK_COLOR)
	make_strip(a, b, width, 0.1, 0.05, ROAD_COLOR)
	if kind != "local":
		make_strip(a, b, 0.3, 0.02, 0.105, LINE_COLOR)

func make_strip(a, b, width, thickness, y, color):
	var length = a.distance_to(b)
	var mid = (a + b) / 2.0
	var angle = atan2(b.y - a.y, b.x - a.x)
	var strip = MeshInstance3D.new()
	var shape = BoxMesh.new()
	shape.size = Vector3(length, thickness, width)
	strip.mesh = shape
	strip.position = Vector3(mid.x, y, mid.y)
	strip.rotation.y = -angle
	strip.material_override = make_material(color)
	add_child(strip)

func draw_intersection(p, width):
	make_disc(p, width / 2.0 + SIDEWALK_WIDTH, 0.06, 0.03, SIDEWALK_COLOR)
	make_disc(p, width / 2.0, 0.12, 0.06, ROAD_COLOR)

func make_disc(p, radius, height, y, color):
	var disc = MeshInstance3D.new()
	var shape = CylinderMesh.new()
	shape.top_radius = radius
	shape.bottom_radius = radius
	shape.height = height
	disc.mesh = shape
	disc.position = Vector3(p.x, y, p.y)
	disc.material_override = make_material(color)
	add_child(disc)

func make_material(color):
	var mat = StandardMaterial3D.new()
	mat.albedo_color = color
	return mat
