extends RefCounted
## El plano guarda los parámetros que comparten el terreno, los obstáculos y el encuentro.

const Zones = preload("res://realtime/route_zones.gd")
const RouteArt = preload("res://realtime/route_layout.gd")
const VERSION := 1
const RIVER_NAMES := ["puente y fuente", "vado y fuente", "rodeo y fuente"]
const EDGE_NAMES := ["combate en claro rocoso", "combate en garganta"]

static func generate(seed_value: int, narrow_allowed: bool) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value ^ 0x6b49c17
	var crossing := rng.randi_range(0, RIVER_NAMES.size() - 1)
	var river := [crossing, rng.randi_range(130, 164) * 4, rng.randi_range(78, 105) * 4, rng.randi_range(-5, 5) * 4, rng.randi_range(55, 69) * 4]
	var edge := [rng.randi_range(0, 1) if narrow_allowed else 0, rng.randi_range(126, 153) * 4, rng.randi_range(79, 106) * 4, rng.randi_range(35, 50) * 4]
	return {"v": VERSION, "river": river, "edge": edge}

static func validate(plan: Variant) -> bool:
	return plan is Dictionary and plan.get("v") == VERSION \
		and _valid_parameters(plan.get("river"), [[0, 2, 1], [520, 656, 4], [312, 420, 4], [-20, 20, 4], [220, 276, 4]]) \
		and _valid_parameters(plan.get("edge"), [[0, 1, 1], [504, 612, 4], [316, 424, 4], [140, 200, 4]])

static func _valid_parameters(parameters: Variant, bounds: Array) -> bool:
	if not parameters is Array or parameters.size() != bounds.size():
		return false
	for index in bounds.size():
		var value: Variant = parameters[index]
		var limit: Array = bounds[index]
		if (not value is int and not value is float) or not is_finite(float(value)) or value < limit[0] or value > limit[1] or fposmod(float(value), limit[2]) != 0.0:
			return false
	return true

static func river_gap(parameters: Array) -> Rect2:
	var mode := int(parameters[0])
	var opening_y := 457.0 if mode == 2 else float(parameters[2]) - 52.0
	var opening_height := 114.0 if mode == 2 else 104.0
	return Rect2(float(parameters[1]) - 28.0, opening_y, 56.0, opening_height)

static func river_walls(parameters: Array) -> Array[Rect2]:
	var gap := river_gap(parameters)
	var walls: Array[Rect2] = [Rect2(gap.position.x, 173, gap.size.x, gap.position.y - 173)]
	walls.append(Rect2(gap.position.x + float(parameters[3]), 85, gap.size.x, 88))
	if int(parameters[0]) != 2:
		walls.append(Rect2(gap.position.x, gap.end.y, gap.size.x, 571.0 - gap.end.y))
	return walls

static func edge_walls(parameters: Array) -> Array[Rect2]:
	var x := float(parameters[1])
	var y := float(parameters[2])
	var length := float(parameters[3])
	if int(parameters[0]) == 1:
		return [Rect2(x, y - 80, length, 28), Rect2(x + 16, y + 52, length, 28)]
	return [Rect2(x - 70, y - 40, 64, 72), Rect2(x + length - 30, y + 36, 76, 36)]

static func spring(parameters: Array) -> Vector2:
	return Vector2(float(parameters[1]) + 135.0, float(parameters[4]))

static func edge_enemy(parameters: Array) -> Vector2:
	return Vector2(float(parameters[1]) + 94.0, float(parameters[2]))

static func edge_extra(parameters: Array) -> Vector2:
	return Vector2(float(parameters[1]) - 112.0, float(parameters[2]) + 105.0)

static func draw_river(canvas: Node2D, parameters: Array) -> void:
	var gap := river_gap(parameters)
	var crossing := gap.get_center()
	var west := crossing - Vector2(108, 0)
	var east := crossing + Vector2(90, 0)
	RouteArt._draw_trail(canvas, PackedVector2Array([Zones.ARRIVAL, Vector2(258, 390), west, east, spring(parameters), Zones.NEXT_GATE]))
	for wall in river_walls(parameters):
		canvas.draw_rect(wall, Color("#294c48"))
		canvas.draw_rect(Rect2(wall.position + Vector2(5, 0), wall.size - Vector2(10, 0)), Color("#37655e"))
		for row in range(int(wall.position.y) + 8, int(wall.end.y) - 2, 12):
			canvas.draw_rect(Rect2(wall.position.x + 8 + (row % 19), row, 15, 2), Color("#558778"))
	match int(parameters[0]):
		0:
			canvas.draw_rect(gap.grow(8.0), Color("#4d3d2c"))
			for row in range(int(gap.position.y), int(gap.end.y), 8):
				canvas.draw_rect(Rect2(gap.position.x - 6, row, gap.size.x + 12, 6), Color("#94724e"))
		1:
			canvas.draw_rect(gap, Color("#678c78"))
			for row in range(int(gap.position.y) + 8, int(gap.end.y), 12):
				canvas.draw_rect(Rect2(gap.position.x + (row % 17), row, 26, 6), Color("#829485"))
		2:
			canvas.draw_rect(Rect2(gap.position, Vector2(gap.size.x, 18)), Color("#67715c"))
	var at := spring(parameters)
	canvas.draw_rect(Rect2(at - Vector2(18, 10), Vector2(36, 20)), Color("#425e55"))
	canvas.draw_rect(Rect2(at - Vector2(12, 6), Vector2(24, 12)), Color("#81bbad"))

static func draw_edge(canvas: Node2D, parameters: Array) -> void:
	var encounter := edge_enemy(parameters)
	RouteArt._draw_trail(canvas, PackedVector2Array([Zones.ARRIVAL, Vector2(274, 392), Vector2(370, encounter.y), encounter, Vector2(801, encounter.y), Zones.NEXT_GATE]))
	for wall in edge_walls(parameters):
		RouteArt._draw_rock_bank(canvas, wall)
