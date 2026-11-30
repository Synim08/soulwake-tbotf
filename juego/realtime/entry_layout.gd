extends RefCounted

const Zones = preload("res://realtime/route_zones.gd")
const RouteArt = preload("res://realtime/route_layout.gd")
# Positions stay in separate bands so the first encounter and the two exits
# remain reachable while the trunk is intact.
const BOUNDS := {
	"trunk_x": Vector2i(480, 552),
	"trunk_y": Vector2i(252, 364),
	"rocks_x": Vector2i(304, 416),
	"gate_y": Vector2i(272, 412),
	"exit_y": Vector2i(316, 424),
	"spawn_shift": Vector2i(-16, 16),
}

static func generate(seed_value: int, previous_route: int = -1) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value ^ 0x2ea94c1
	var direction := rng.randi_range(0, 1) if previous_route < 0 else 1 - previous_route
	var plan := {"v": 2, "route": direction}
	for key in BOUNDS:
		var bounds: Vector2i = BOUNDS[key]
		plan[key] = rng.randi_range(bounds.x / 4, bounds.y / 4) * 4
	return plan

static func validate(plan: Variant) -> bool:
	if not plan is Dictionary or (plan.get("v") != 1 and plan.get("v") != 2):
		return false
	if plan.v == 2 and plan.get("route") != 0 and plan.get("route") != 1:
		return false
	if plan.size() != BOUNDS.size() + int(plan.v):
		return false
	for key in BOUNDS:
		var value: Variant = plan.get(key)
		var bounds: Vector2i = BOUNDS[key]
		if (not value is int and not value is float) or not is_finite(float(value)) or value < bounds.x or value > bounds.y or fposmod(float(value), 4.0) != 0.0:
			return false
	return true

static func trunk(plan: Dictionary) -> Rect2:
	return Rect2(float(plan.trunk_x), float(plan.trunk_y), 152, 38)

static func rocks(plan: Dictionary) -> Array[Rect2]:
	if north_route(plan):
		return [Rect2(float(plan.rocks_x), 444, 80, 44), Rect2(712, 475, 108, 40)]
	return [Rect2(float(plan.rocks_x), 224, 80, 44), Rect2(712, 490, 108, 32)]

static func north_route(plan: Dictionary) -> bool:
	return plan.get("route", 0) == 1

static func passage_y(plan: Dictionary) -> float:
	var log := trunk(plan)
	return log.position.y - 48.0 if north_route(plan) else log.end.y + 48.0

static func gate(plan: Dictionary) -> Vector2:
	return Vector2(987, float(plan.gate_y))

static func extraction(plan: Dictionary) -> Vector2:
	return Vector2(796, float(plan.exit_y))

static func spawn(plan: Dictionary, index: int) -> Vector2:
	var shift := float(plan.spawn_shift)
	if north_route(plan):
		match index:
			0: return Vector2(304 + shift, 347 + shift)
			1: return Vector2(406 - shift, 286 + shift)
		return Vector2(float(plan.trunk_x) + 68, passage_y(plan))
	match index:
		0: return Vector2(314 + shift, 421 - shift)
		1: return Vector2(433 - shift, 488 + shift)
	return Vector2(float(plan.trunk_x) + 68, float(plan.trunk_y) + 97)

static func draw_ground(canvas: Node2D, plan: Dictionary) -> void:
	var log := trunk(plan)
	var bend_y := passage_y(plan)
	var approach_y := 347.0 if north_route(plan) else 400.0
	RouteArt._draw_trail(canvas, PackedVector2Array([Zones.ARRIVAL, Vector2(304, approach_y),
		Vector2(log.position.x - 50, bend_y), Vector2(log.end.x + 40, bend_y), extraction(plan), gate(plan)]))
	for rock in rocks(plan):
		RouteArt._draw_rock_bank(canvas, rock)
