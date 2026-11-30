extends RefCounted
## Geometría y arte de las rutas de la expedición en tiempo real.

const Zones = preload("res://realtime/route_zones.gd")
const BRIDGE := 0
const ROCKY_BANK := 1
const OPEN_LINDE := 0
const NARROW_LINDE := 1
const MIXED_LINDE := 2
const LINDE_MASK := 1 << 1
const MIXED_MASK := 12
const MIXED_JUMPER_HP := 36
const MIXED_JUMPER_SPAWN := Vector2(580, 407)

const BRIDGE_STREAM := Rect2(604, 85, 32, 195)
const BRIDGE_DECK := Rect2(592, 152, 56, 80)
const BRIDGE_WATER: Array[Rect2] = [Rect2(604, 85, 32, 67), Rect2(604, 232, 32, 48)]
const BANK_ROCKS: Array[Rect2] = [Rect2(572, 136, 56, 100), Rect2(636, 216, 24, 40)]
const LINDE_ROCKS: Array[Rect2] = [Rect2(644, 462, 160, 22), Rect2(628, 552, 180, 19)]
const SPITTER_COVER := Rect2(455, 306, 58, 65)

static func draw_spitter_cover(canvas: Node2D) -> void:
	_draw_rock_bank(canvas, SPITTER_COVER)

static func draw_trial_cover(canvas: Node2D) -> void:
	for obstacle in Zones.TRIAL_COVER:
		_draw_rock_bank(canvas, obstacle)

static func draw_lookout_walls(canvas: Node2D, niche_open: bool) -> void:
	var walls := Zones.LOOKOUT_WALLS + Zones.LOOKOUT_NICHE_WALLS
	if not niche_open:
		walls.append(Zones.LOOKOUT_SEAL)
	_draw_masonry(canvas, walls)
	var rune := Zones.LOOKOUT_RUNE
	canvas.draw_rect(Rect2(rune + Vector2(-10, -15), Vector2(20, 16)), Color("#39474f"))
	canvas.draw_rect(Rect2(rune + Vector2(-7, -17), Vector2(14, 5)), Color("#6d797d"))
	canvas.draw_rect(Rect2(rune + Vector2(-2, -12), Vector2(4, 8)), Color("#6eafaa"))

static func draw_ridge_walls(canvas: Node2D) -> void:
	_draw_masonry(canvas, Zones.RIDGE_WALLS)

static func _draw_masonry(canvas: Node2D, walls: Array[Rect2]) -> void:
	for wall: Rect2 in walls:
		canvas.draw_rect(wall, Color("#242d36"))
		canvas.draw_rect(Rect2(wall.position + Vector2(2, 2), Vector2(wall.size.x - 4, 6)), Color("#717b7c"))
		for row_y in range(int(wall.position.y) + 9, int(wall.end.y) - 2, 8):
			for column_x in range(int(wall.position.x) + 3 + (row_y % 3) * 2, int(wall.end.x) - 3, 18):
				var width := mini(15, int(wall.end.x) - column_x - 2)
				canvas.draw_rect(Rect2(column_x, row_y, width, 5), Color("#515b62"))

static func draw_slope(canvas: Node2D) -> void:
	for bounds in Zones.SLOPE_COVER:
		var corner := bounds.position
		var width := bounds.size.x
		var height := bounds.size.y
		# Las caras de roca coinciden con la cobertura física.
		canvas.draw_colored_polygon(PackedVector2Array([
			corner + Vector2(0, 20), corner + Vector2(8, 20), corner + Vector2(8, 8),
			corner + Vector2(20, 8), corner + Vector2(20, 0), corner + Vector2(width - 24, 0),
			corner + Vector2(width - 24, 8), corner + Vector2(width - 8, 8),
			corner + Vector2(width - 8, 16), corner + Vector2(width, 16),
			corner + Vector2(width, height - 8), corner + Vector2(width - 12, height - 8),
			corner + Vector2(width - 12, height), corner + Vector2(8, height),
			corner + Vector2(8, height - 8), corner + Vector2(0, height - 8),
		]), Color("#212932"))
		canvas.draw_rect(Rect2(corner + Vector2(12, 12), Vector2(width - 24, height - 24)), Color("#535e65"))
		canvas.draw_rect(Rect2(corner + Vector2(20, 4), Vector2(width - 48, 8)), Color("#798482"))
		canvas.draw_rect(Rect2(corner + Vector2(12, 12), Vector2(width - 32, 8)), Color("#667273"))
		canvas.draw_rect(Rect2(corner + Vector2(width - 20, 20), Vector2(12, height - 32)), Color("#39464d"))
		canvas.draw_rect(Rect2(corner + Vector2(20, height - 16), Vector2(width - 44, 4)), Color("#394349"))
		canvas.draw_rect(Rect2(corner + Vector2(width * 0.5 - 8, 18), Vector2(12, 4)), Color("#354148"))
		canvas.draw_rect(Rect2(corner + Vector2(width * 0.5 + 4, 22), Vector2(8, 4)), Color("#354148"))

const BRIDGE_SPRING := Vector2(676, 187)
const BANK_SPRING := Vector2(676, 171)
const OPEN_ENCOUNTER := Vector2(740, 520)
const NARROW_ENCOUNTER := Vector2(756, 518)

const DIRT_EDGE := Color("#63583d")
const DIRT := Color("#78684a")
const STONE_SHADOW := Color("#283b37")
const STONE_MID := Color("#536358")
const STONE_LIGHT := Color("#718070")
const MOSS := Color("#4d674e")

static func variants(seed_value: int) -> Vector2i:
	return Vector2i(seed_value & 1, (seed_value & LINDE_MASK) >> 1)

static func spring(variant: int) -> Vector2:
	return BANK_SPRING if variant == ROCKY_BANK else BRIDGE_SPRING

static func edge_spawn(variant: int) -> Vector2:
	return NARROW_ENCOUNTER if variant == NARROW_LINDE else OPEN_ENCOUNTER

static func obstacles(layout: Vector2i) -> Array[Rect2]:
	var barriers: Array[Rect2] = []
	barriers.append_array(BANK_ROCKS if layout.x == ROCKY_BANK else BRIDGE_WATER)
	if layout.y == NARROW_LINDE:
		barriers.append_array(LINDE_ROCKS)
	return barriers

static func draw_ground(canvas: Node2D, layout: Vector2i) -> void:
	draw_river(canvas, layout.x)
	draw_edge(canvas, layout.y)

static func draw_river(canvas: Node2D, variant: int) -> void:
	if variant == ROCKY_BANK:
		_draw_rocky_bank(canvas)
	else:
		_draw_bridge(canvas)

static func draw_edge(canvas: Node2D, variant: int) -> void:
	_draw_linde(canvas, variant)

static func _draw_bridge(canvas: Node2D) -> void:
	var trail := PackedVector2Array([
		Vector2(516, 228), Vector2(548, 216), Vector2(572, 192),
		Vector2(652, 188), BRIDGE_SPRING,
	])
	_draw_trail(canvas, trail)
	canvas.draw_rect(BRIDGE_STREAM, Color("#304e4e"))
	canvas.draw_rect(BRIDGE_STREAM.grow(-4.0), Color("#386263"))
	for y in range(96, 280, 12):
		var ripple_x := 608 + (y / 12 % 3) * 4
		canvas.draw_rect(Rect2(ripple_x, y, 12, 2), Color("#598580"))
		canvas.draw_rect(Rect2(624, y + 4, 4, 2), Color("#467270"))
	canvas.draw_rect(BRIDGE_DECK, Color("#42362b"))
	for y in range(int(BRIDGE_DECK.position.y) + 4, int(BRIDGE_DECK.end.y) - 3, 8):
		canvas.draw_rect(Rect2(592, y, 56, 6), Color("#8d6d4d") if y % 16 == 4 else Color("#786247"))
		canvas.draw_rect(Rect2(596, y, 48, 1), Color("#a1845b"))
		canvas.draw_rect(Rect2(604, y + 2, 2, 2), Color("#534537"))
		canvas.draw_rect(Rect2(634, y + 2, 2, 2), Color("#534537"))
	for y in [152, 228]:
		canvas.draw_rect(Rect2(588, y, 64, 4), Color("#534537"))
		canvas.draw_rect(Rect2(592, y - 3, 4, 9), Color("#8d6d4d"))
		canvas.draw_rect(Rect2(644, y - 3, 4, 9), Color("#8d6d4d"))

static func _draw_rocky_bank(canvas: Node2D) -> void:
	var trail := PackedVector2Array([
		Vector2(516, 216), Vector2(548, 248), Vector2(572, 276), Vector2(680, 276),
		Vector2(684, 244), Vector2(684, 204), BANK_SPRING,
	])
	_draw_trail(canvas, trail)
	for bounds in BANK_ROCKS:
		_draw_rock_bank(canvas, bounds)

static func _draw_linde(canvas: Node2D, variant: int) -> void:
	var trail := PackedVector2Array([
		Vector2(540, 462), Vector2(562, 478), Vector2(600, 512), Vector2(644, 518),
		Vector2(804, 518), Vector2(844, 482), Vector2(868, 422),
	])
	_draw_trail(canvas, trail)
	if variant == NARROW_LINDE:
		for bounds in LINDE_ROCKS:
			_draw_rock_bank(canvas, bounds)
	else:
		var center := OPEN_ENCOUNTER - Vector2(8, 4)
		for dy in range(-20, 21, 4):
			var radius := 60.0 - absf(dy) * 1.6
			canvas.draw_rect(Rect2(center + Vector2(-radius, dy), Vector2(2.0 * radius, 4)), DIRT_EDGE)
		for dy in range(-12, 13, 4):
			var radius := 54.0 - absf(dy) * 1.6
			canvas.draw_rect(Rect2(center + Vector2(-radius, dy), Vector2(2.0 * radius, 4)), DIRT)
		for offset in [Vector2(-30, -5), Vector2(28, 8), Vector2(48, -4), Vector2(-44, 6)]:
			canvas.draw_rect(Rect2(center + offset, Vector2(6, 3)), STONE_MID)

static func _draw_trail(canvas: Node2D, points: PackedVector2Array) -> void:
	for index in range(1, points.size()):
		var start := points[index - 1]
		var finish := points[index]
		var segments := maxi(1, ceili(start.distance_to(finish) / 4.0))
		for step in range(segments + 1):
			var point := start.lerp(finish, float(step) / segments).snapped(Vector2(4, 4))
			canvas.draw_rect(Rect2(point - Vector2(12, 12), Vector2(24, 24)), DIRT_EDGE)
	for index in range(1, points.size()):
		var start := points[index - 1]
		var finish := points[index]
		var segments := maxi(1, ceili(start.distance_to(finish) / 4.0))
		for step in range(segments + 1):
			var point := start.lerp(finish, float(step) / segments).snapped(Vector2(4, 4))
			canvas.draw_rect(Rect2(point - Vector2(8, 8), Vector2(16, 16)), DIRT)

static func _draw_rock_bank(canvas: Node2D, bounds: Rect2) -> void:
	canvas.draw_rect(bounds, STONE_SHADOW)
	var columns := maxi(1, roundi(bounds.size.x / 28.0))
	var rows := maxi(1, roundi(bounds.size.y / 26.0))
	var cell := Vector2(bounds.size.x / columns, bounds.size.y / rows)
	for row in rows:
		for column in columns:
			var shape := posmod(column * 7 + row * 3, 4)
			_draw_boulder(canvas, Rect2(bounds.position + Vector2(column, row) * cell, cell).grow(-1.0), shape)

static func _draw_boulder(canvas: Node2D, bounds: Rect2, shape: int) -> void:
	var p := bounds.position.round()
	var span := bounds.size.round()
	var lip := 5.0 + shape
	var side := span.x - 4.0
	var foot := span.y - 3.0
	canvas.draw_colored_polygon(PackedVector2Array([
		p + Vector2(0, lip), p + Vector2(3, lip), p + Vector2(3, 2),
		p + Vector2(span.x * 0.54, 2), p + Vector2(span.x * 0.54, 0),
		p + Vector2(side, 0), p + Vector2(side, 4), p + Vector2(span.x, 4),
		p + Vector2(span.x, foot - 2.0), p + Vector2(side, foot - 2.0),
		p + Vector2(side, span.y), p + Vector2(5, span.y), p + Vector2(5, foot),
		p + Vector2(0, foot),
	]), STONE_MID)
	canvas.draw_rect(Rect2(p + Vector2(5, 4), Vector2(side - 6.0, 3)), STONE_LIGHT)
	canvas.draw_rect(Rect2(p + Vector2(3, lip), Vector2(3, 4)), STONE_LIGHT)
	canvas.draw_rect(Rect2(p + Vector2(side - 2.0, 7), Vector2(3, foot - 8.0)), STONE_SHADOW)
	canvas.draw_rect(Rect2(p + Vector2(6, foot - 2.0), Vector2(side - 6.0, 2)), MOSS)
	if shape % 2 == 0:
		canvas.draw_rect(Rect2(p + Vector2(7, lip + 4.0), Vector2(4, 2)), MOSS)
