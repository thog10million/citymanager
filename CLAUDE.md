# City management game (Godot 4, GDScript)

A 3D city-management game in the spirit of Cities: Skylines / SimCity, with one big difference: the city already exists and the player *manages* it (as mayor and manager) instead of building it. First level is Minneapolis-inspired.

This file was written on Dec 31, 2026 from a long design and learning session in claude.ai. The code in the repo is the source of truth. If this file and the code disagree, trust the code and tell Oliver the doc is stale.

## How to work with Oliver (read this first)

Oliver is not an experienced programmer. His background is politics, policy research, GIS (QGIS, ArcGIS) and field organizing. He knows planning and street design far better than he knows code. He is building this game to learn, so the goal is that he understands and can write the code, not just that the code works.

- **He writes, you review.** Give a goal and a small spec ("what has to be true when it works"), name the Godot classes or functions to look up, and let him write it. Review what he pastes. Give hints in steps ("hint", then "bigger hint"). Only give a full solution if he asks for it or is clearly overwhelmed.
- **Design before code.** Settle the data model and the decision in words first. His policy knowledge is the valuable part.
- **Small steps, test after each.** One change at a time. He gets overwhelmed by long multi-part answers (he has said "this is too complicated" when given several changes at once).
- **Predict before running.** Ask him what the output should be before he runs it. Wrong predictions teach the most.
- **Explain with concrete numbers.** "Walk through it" with real values from his data works much better than abstract rules.
- **Don't rewrite his code unprompted.** Point at the bug, say why, and let him fix it. Ask before refactoring.
- **Text-only explanations.** No diagrams or ASCII art.
- **Tone:** plain and direct. Don't pile on. If he asks for a rename or a tiny change, do only that.

Mistakes he has hit more than once (check for these first when something breaks):
1. `return` indented inside a loop, so it exits after the first item.
2. Quotes vs. variable: `"arterial"` (text) where he meant `arterial` (the list), and the reverse.
3. A method called with nothing before the dot, so it runs on the script's own node (`queue_free()`, `add_theme_constant_override()`). Whatever is before the dot is who does the action.
4. `Vector2` vs `Vector3` (2D map y becomes 3D z), and `rotation` in radians.
5. Integer division: `height / 2` is 0 for whole numbers. Use `/ 2.0`.
6. Variable scope: things declared inside an `if` or loop vanish after it.
7. Reading a key from the class instead of the event or object (`InputEventMouseMotion.relative` vs `event.relative`).
8. Computing a value and not assigning it (`distance * FACTOR` instead of `distance = ...`).

## Game concept (decisions Oliver has made)

- The player is both **mayor** (politics, council, reelection every 4 years) and **manager** (running departments, the budget, projects).
- Citywide policy needs a council majority. Policy within one district needs that district's council member. The mayor can publicly support or oppose proposals.
- **Voters react to their own preferences and material conditions**, not abstract truth. Example: low-density residents oppose upzoning, high-density residents favor it.
- **Policy areas:** police, fire, housing and homelessness, streets and transit (including climate), revenue (including pensions), parks and rec, economic development.
- **Actors:** interest groups, chamber of commerce, neighborhoods, media, community organizations, unions, developers, other governments. Demographics are data, not an actor.
- **Events** happen (protests, a tenant union forms, downtown offices empty, an encampment forms, a failing mall, transit incidents). Prefer events that grow out of simulation state, with a few scripted anchors plus weighted random ones.
- **Map layers** (pollution, homelessness, income, building age, rent burden, approval, and so on). All visible from the start. **No commissioning studies.** Layers change over time (a time scrubber / change view), not side-by-side compare views.
- **Ideal operating situation:** the player has full information. Difficulty comes from tradeoffs, limited money and political capital, lag between action and result, outside shocks, and needing council votes.
- **Predesigned levels** of varying difficulty (for example uniform low density with disconnected roads).
- **Buildings** are individually simulated: age, use, tenure, condition, residents, jobs, value, units, lot size. Keep use (house, shop, industrial, and so on) and tenure (owned, rental) as separate fields.
- Keep **data separate from drawing**: simulation reads data, never meshes.

## Units and conventions

- **1 Godot unit = 1 foot.** Everything is in feet.
- Map data is 2D (`Vector2`). **2D y maps to 3D z**, with height in the middle: `Vector3(p.x, height, p.y)`.
- "South" is +y and "north" is -y in the node data. East is +x.
- American cities only. Use US numbers and practice (not European or Chinese).

## Street data model

- **nodes:** a list of `Vector2` positions. A node's id is its index in the list.
- **segments:** dictionaries `{"name", "a", "b", "cross_section"}`, where `a` and `b` are node indices.
- **Cross-section:** an ordered list of elements from one property line to the other (sidewalks included). Each element is `{"type": ..., "width": ...}`. **Widths must sum exactly to the right-of-way** (use `is_equal_approx`). Right-of-way is fixed per segment, so widening requires buying land.
- **Element types and width limits (ft):** car_lane 8–12, parking 7–10, bike_lane 5–8, bus_lane 10–13, turn_lane 8–12, median min 2 (no max), sidewalk min 6 (no max).
- Protected bike lanes need extra buffer space (3 ft proposed, not confirmed). Sidewalk features (trees, benches, shelters, cafe seating) are "upgrades" that each need a minimum sidewalk width; table still to be defined.
- Presets in the code now: an 80 ft four-lane `arterial`, an 80 ft `arterial_rebuilt` (bike lanes and a turn lane), and a 60 ft `local` street.
- **Projects:** a street change should be a data record (which segments, new cross-section, cost, duration, status). Whole-corridor projects later; one segment at a time first.

### Capacity numbers (people per hour)

These are **maximum capacities, not demand.** Demand will come later from the buildings.
- Car lane: **1,200**.
- Bike lane: **2,000** flat for now. Derived from the Davis, CA study (2,600 bikes/hr per 3.3 ft, used as a lower bound) times 0.5 because everything is assumed signalized, about 1,970 at 5 ft. Later it should scale with width, 5 to 8 ft.
- Sidewalk: **15,000** flat for now (11 ft standard). Later scale with effective width, after trees and furniture.
- Parking: counted as spaces, not throughput. Turn lane and median add nothing yet.
- **Buses come from services, not from the lane.** `bus_types`: minibus 30, standard 80, articulated 120 passengers. A service is `{"bus_type", "per_hour"}`. Bus capacity = sum over services of per_hour × bus-type capacity. The player will set `per_hour`.
- A bus lane is infrastructure. **80 buses/hr per lane is a *capacity*, not a hard cap:** going over it should reduce line speed (planned: congestion ratio = total buses per hour ÷ 80). The speed penalty curve is not decided yet.
- `capacity_by_mode(cross_section, services)` returns `{"car", "bike", "walk", "bus"}`.

## Code layout (as of Dec 30, 2026)

Main script (`streetview.gd` on the root Node3D):
- **Data:** `element_colors`, `element_heights` (sidewalk and median 2, the rest 1; currently used directly as feet of thickness in 3D and times 10 as pixels in the tooltip), `arterial`, `arterial_rebuilt`, `local`, `nodes`, `segments`, `corners`.
- **Streets:** `draw_segment(a_index, b_index, cross_section)` draws a segment as one box per element. It trims each end by `get_node_setback`, which is half the width of the widest perpendicular street at that node. Strips are placed along an "across" vector (the 90-degree turn of the segment direction), and rotated with `atan2`.
- **Intersections:** `get_arms(node_index)` returns a dictionary keyed by "north", "south", "east" or "west" with the segment leaving the node that way. `draw_intersection(node_index)` calls `draw_pavement(node_position, arms)` and `draw_corner(...)` for each corner whose two arms exist. Helpers: `make_box(size, position, color)`, `sidewalk_width(cross_section)`, `total_width(cross_section)`.
- **Tooltip:** a CanvasLayer holds InfoPanel > VBoxContainer > (InfoLabel, NumberRow, CrossSectionBar). `street_info(street)` fills it with colored rectangles at `PIXELS_PER_FOOT` and a width number above each. `_unhandled_input` turns a left-click release into a ray, intersects the y=0 plane, and calls `click_street(point)`.
- **Old code still present:** `draw_street`, the `streets` list and `STREET_LENGTH`. **`click_street` still checks the old `streets` list, so clicking the new segments does nothing.**

Camera (separate script on `CameraRig`): CameraRig > Pitch > Camera3D. Pan with WASD or arrows (Input Map actions `cam_*`), mouse wheel zoom (`zoom_in` / `zoom_out`) changing `distance`, middle-mouse orbit (`orbit_start`) changing yaw and pitch (pitch clamped about -85 to -15 degrees). Pan speed should scale with distance.

Validation and capacity functions (`total_width`, `fits_row`, `element_ok`, `cross_section_ok`, `capacity_by_mode`, with `limits`, `bus_types` and test services) were written in a scratch scene and may not be merged into the main script yet.

The project is meant to be edited on two computers through Git (GitHub Desktop). `.godot/` is ignored.

## Known gaps and roadmap

1. **Click detection for segments.** Transform the click point into each segment's own frame (along and across its direction) and test it against its half-length and half-width.
2. **Diagonals and many-arm intersections.** `get_arms` and the corner table assume four compass directions and right angles. Generalize: sort arms by angle and draw corners between neighboring arms. Trimming assumes perpendicular crossings.
3. **Curves.** Start with chains of short straight segments joined by degree-2 nodes. Later, ribbon meshes to fix the wedge gaps at joints.
4. **T intersections and ends:** the through-street's sidewalk has a gap where no street meets it, and missing sidewalks generally.
5. **Building the first level.** It is a hand-designed Minneapolis-inspired map (from Oliver's sketch): two street grids with different block sizes, curving streets that fan out near the middle, diagonal arterials converging on one big multi-arm hub, highways and a river, and a non-grid patch where roads don't form a grid (a lake, hills, or irregular area). Plan: author the network in QGIS (street type as an attribute), export it (GeoJSON), and read it into `nodes` and `segments`. Use a small parametrized grid generator for the grids.
6. **Then:** buildings placed along streets (an earlier prototype scanned candidate lots along each edge and rejected any that overlapped), demand and capacity use, map layers, voters, council, budget, events.
