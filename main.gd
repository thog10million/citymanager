extends Node3D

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

var width_limits = {
	"sidewalk": {"min": 2.0, "max": INF},		# Standard: 5ft
	"parking": {"min": 7.0, "max": 10.0},		# Standard: 8ft
	"bike_lane": {"min": 4.0, "max": 8.0},		# Standard: 5ft
	"car_lane": {"min": 9.0, "max": 12.0},		# Standard: 10ft
	"bus_lane": {"min": 10.0, "max": 13.0},		# Standard: 11ft
	"turn_lane": {"min": 9.0, "max": 12.0},		# Standard: 10ft
	"median": {"min": 2.0, "max": INF},			# Standard: 6ft
}

var bus_types = {
	"minibus": {"capacity": 30},
	"standard": {"capacity": 80},
	"articulated": {"capacity": 120}
}

var test_services = [		## Bus lines with data for bus type and frequency
	{"bus_type": "standard", "per_hour": 12.0},
	{"bus_type": "articulated", "per_hour": 6.0},
]

const CAR_LANE_CAPACITY = 1200		## Standard 10ft lane
const BIKE_LANE_CAPACITY = 2000		## Standard 5ft lane
const SIDEWALK_CAPACITY = 15000		## Standard 5ft sidewalk

func total_width(cross_section):
	var total = 0
	for element in cross_section:
		total += element["width"]
	return total		# Returns total width of street + sidewalks
	
func fits_row(cross_section, rightofway):
	return is_equal_approx(total_width(cross_section),rightofway) # Returns true or false
	
func _ready():
	print("Before: ", capacity_by_mode(arterial))		# No bus service so no second input
	print("After: ", capacity_by_mode(arterial_rebuilt, test_services))
	
func element_ok(element):
	var allowed = width_limits[element["type"]]
	return element["width"] >= allowed["min"] and element["width"] <= allowed["max"] #Returns true or false
	
func cross_section_ok(cross_section, row_width):
	for element in cross_section:		# Go thru each element in the cross-section...
		if not element_ok(element):		# Make sure each element is within its bounds...
			return false		# If not, return false.
	return fits_row(cross_section, row_width)		# If the above works out, check if the elements fit in the row
		
func capacity(cross_section):
	var total_capacity = 0
	for element in cross_section:
		if element["type"] == "car_lane":
			total_capacity += CAR_LANE_CAPACITY
		elif element["type"] == "bike_lane":
			total_capacity += BIKE_LANE_CAPACITY
		elif element["type"] == "sidewalk":
			total_capacity += SIDEWALK_CAPACITY
	return total_capacity
	
func capacity_by_mode(cross_section, services = []):
	var modes = {"car": 0.0, "bike": 0.0, "walk": 0.0, "bus": 0.0}
	for element in cross_section:
		if element["type"] == "car_lane":
			modes["car"] += CAR_LANE_CAPACITY
		elif element["type"] == "bike_lane":
			modes["bike"] += BIKE_LANE_CAPACITY
		elif element["type"] == "sidewalk":
			modes["walk"] += SIDEWALK_CAPACITY
	for service in services:
		var kind = bus_types[service["bus_type"]]		## Simply a lookup for the bus type
		modes["bus"] += service["per_hour"] * kind["capacity"]		## Service frequency times bus capacity
	return modes
	
