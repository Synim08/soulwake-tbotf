extends RefCounted
## Dibuja un plano del Sendero en la misma cuadrícula de píxeles que el bosque.

const PIXEL := 4
const WIDTH := 288
const HEIGHT := 156
const WOODS := 0
const GROUND := 1
const COVER := 2
const INK := Color("#142521")
const SHADE := Color("#1a302b")
const CANOPY := Color("#2d4938")
const CANOPY_LIGHT := Color("#3e5840")
const GRASS := Color("#3a503e")
const GRASS_LIGHT := Color("#465943")
const GRASS_EDGE := Color("#304639")
const DIRT_EDGE := Color("#5f533a")
const DIRT := Color("#756448")
const DIRT_LIGHT := Color("#827052")
const STONE_EDGE := Color("#293b39")
const STONE := Color("#53645d")
const STONE_LIGHT := Color("#84928a")
const WOOD_EDGE := Color("#332b24")
const WOOD := Color("#65503c")
const WOOD_LIGHT := Color("#927253")

static func draw_room(canvas: Node2D, plan: Dictionary, has_fork: bool = true, zone: String = "") -> void:
	if plan.is_empty():
		return
	var mask := _floor_mask(plan)
	var rng := RandomNumberGenerator.new()
	rng.seed = _decoration_seed(plan)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2(PIXEL, PIXEL))
	_draw_ground(canvas, mask)
	_draw_understory(canvas, mask, rng)
	_draw_ground_details(canvas, mask, rng)
	for data: Array in plan.covers:
		var rect := _logical_rect(data)
		if rect.size.x >= rect.size.y * 2.2 and zone != "stones":
			_draw_trunk(canvas, rect)
		elif zone == "grove":
			_draw_stump(canvas, rect)
		else:
			_draw_boulders(canvas, rect, rng)
			if zone == "stones":
				var mark := rect.get_center().floor()
				canvas.draw_rect(Rect2(mark + Vector2(-1, -2), Vector2(3, 1)), Color("#91c2a7"))
				canvas.draw_rect(Rect2(mark + Vector2(0, -1), Vector2(1, 3)), Color("#699a82"))
	_draw_waystones(canvas, Vector2(120, 390), Color("#a78a66"))
	_draw_waystones(canvas, _point(plan.river), Color("#77b9a8") if has_fork else Color("#cfa576"))
	if has_fork:
		_draw_waystones(canvas, _point(plan.edge), Color("#cfa576"))
	canvas.draw_set_transform(Vector2.ZERO)

static func draw_camp(canvas: Node2D, at: Vector2) -> void:
	canvas.draw_colored_polygon(PackedVector2Array([at + Vector2(-28, 8), at + Vector2(-12, -24),
		at + Vector2(8, -24), at + Vector2(22, 8)]), Color("#4b3d32"))
	canvas.draw_colored_polygon(PackedVector2Array([at + Vector2(-24, 6), at + Vector2(-11, -21),
		at + Vector2(6, -21), at + Vector2(18, 6)]), Color("#846749"))
	canvas.draw_colored_polygon(PackedVector2Array([at + Vector2(-10, 6), at + Vector2(1, -18),
		at + Vector2(13, 6)]), Color("#312e2b"))
	canvas.draw_rect(Rect2(at + Vector2(20, -3), Vector2(12, 10)), Color("#76563a"))
	canvas.draw_rect(Rect2(at + Vector2(20, -3), Vector2(12, 3)), Color("#b58b56"))

static func draw_root_island(canvas: Node2D) -> void:
	var base := Vector2(556, 322)
	var left := PackedVector2Array([base, base + Vector2(-18, 8), base + Vector2(-38, 12), base + Vector2(-58, 31)])
	var right := PackedVector2Array([base, base + Vector2(22, 4), base + Vector2(38, -5), base + Vector2(58, -11)])
	var lower := PackedVector2Array([base, base + Vector2(6, 23), base + Vector2(26, 44)])
	for root in [left, right, lower]:
		canvas.draw_polyline(root, WOOD_EDGE, 16.0)
		canvas.draw_polyline(root, WOOD, 9.0)
		canvas.draw_polyline(root, WOOD_LIGHT, 3.0)
	canvas.draw_rect(Rect2(base - Vector2(18, 15), Vector2(36, 23)), WOOD_EDGE)
	canvas.draw_rect(Rect2(base - Vector2(14, 12), Vector2(28, 15)), WOOD_LIGHT)
	canvas.draw_rect(Rect2(base - Vector2(8, 9), Vector2(16, 9)), WOOD)

static func draw_mojon(canvas: Node2D, rune: Vector2, niche: Vector2, open: bool, used: bool) -> void:
	canvas.draw_rect(Rect2(rune + Vector2(-13, -21), Vector2(26, 30)), STONE_EDGE)
	canvas.draw_rect(Rect2(rune + Vector2(-10, -18), Vector2(20, 24)), STONE)
	var glow := Color("#9be1c4") if open else Color("#548d7e")
	canvas.draw_rect(Rect2(rune + Vector2(-2, -11), Vector2(4, 13)), glow)
	canvas.draw_rect(Rect2(rune + Vector2(-6, -7), Vector2(12, 4)), glow)
	canvas.draw_rect(Rect2(niche + Vector2(-15, -16), Vector2(30, 24)), STONE_EDGE)
	canvas.draw_rect(Rect2(niche + Vector2(-10, -11), Vector2(20, 14)), Color("#1d332d") if open else STONE)
	if open and not used:
		canvas.draw_rect(Rect2(niche + Vector2(-4, -7), Vector2(8, 8)), glow)

static func _draw_stump(canvas: Node2D, area: Rect2) -> void:
	canvas.draw_rect(area, WOOD_EDGE)
	canvas.draw_rect(area.grow(-1), WOOD)
	canvas.draw_rect(area.grow(-2), WOOD_LIGHT)
	var center := area.get_center().floor()
	canvas.draw_rect(Rect2(center - Vector2(2, 1), Vector2(4, 2)), WOOD)
	canvas.draw_rect(Rect2(center - Vector2(1, 0), Vector2(2, 1)), WOOD_EDGE)

static func draw_grove_details(canvas: Node2D, trunk: Rect2, cache: Vector2, broken: bool, claimed: bool) -> void:
	if broken:
		for offset: float in [10, 42, 82]:
			var chip := Rect2(trunk.position + Vector2(8, offset), Vector2(16, 8))
			canvas.draw_rect(chip, WOOD)
			canvas.draw_rect(Rect2(chip.position, Vector2(10, 3)), WOOD_LIGHT)
	else:
		canvas.draw_rect(trunk, WOOD_EDGE)
		canvas.draw_rect(trunk.grow(-4), WOOD)
		canvas.draw_rect(Rect2(trunk.position + Vector2(5, 8), Vector2(6, trunk.size.y - 16)), WOOD_LIGHT)
		for offset in range(16, int(trunk.size.y) - 8, 20):
			canvas.draw_rect(Rect2(trunk.position + Vector2(15, offset), Vector2(8, 12)), WOOD_EDGE)
		canvas.draw_rect(Rect2(trunk.position + Vector2(6, trunk.size.y - 12), Vector2(24, 8)), WOOD_LIGHT)
		canvas.draw_rect(Rect2(trunk.position + Vector2(12, trunk.size.y - 10), Vector2(12, 4)), WOOD)
	canvas.draw_rect(Rect2(cache + Vector2(-15, -12), Vector2(30, 24)), WOOD_EDGE)
	canvas.draw_rect(Rect2(cache + Vector2(-12, -9), Vector2(24, 18)), WOOD)
	if not claimed:
		canvas.draw_rect(Rect2(cache + Vector2(-12, -9), Vector2(24, 5)), WOOD_LIGHT)
		canvas.draw_rect(Rect2(cache + Vector2(-3, -5), Vector2(6, 8)), Color("#c4a16a"))

static func _floor_mask(plan: Dictionary) -> PackedByteArray:
	var mask := PackedByteArray()
	mask.resize(WIDTH * HEIGHT)
	for floor_data: Array in plan.floors:
		_rasterize(mask, _logical_rect(floor_data), GROUND)
	for wall_data: Array in plan.walls:
		_rasterize(mask, _logical_rect(wall_data), WOODS)
	for cover_data: Array in plan.covers:
		_rasterize(mask, _logical_rect(cover_data), COVER)
	return mask

static func _logical_rect(data: Array) -> Rect2:
	return Rect2(Vector2(data[0], data[1]) / PIXEL, Vector2(data[2], data[3]) / PIXEL)

static func _point(data: Array) -> Vector2:
	return Vector2(float(data[0]), float(data[1]))

static func _rasterize(mask: PackedByteArray, area: Rect2, value: int) -> void:
	var x_from := clampi(ceili(area.position.x - 0.5), 0, WIDTH)
	var x_to := clampi(ceili(area.end.x - 0.5), 0, WIDTH)
	var y_from := clampi(ceili(area.position.y - 0.5), 0, HEIGHT)
	var y_to := clampi(ceili(area.end.y - 0.5), 0, HEIGHT)
	for y in range(y_from, y_to):
		for x in range(x_from, x_to):
			mask[y * WIDTH + x] = value

static func _decoration_seed(plan: Dictionary) -> int:
	var seed_value := 1512
	# Las coordenadas se convierten a enteros al calcular la semilla para
	# que el JSON no cambie la decoración al volver a abrir la sala.
	for data: Array in plan.floors:
		for coordinate in data:
			seed_value = (seed_value * 37 + int(coordinate)) & 0x7fffffff
	return seed_value

static func _cell(mask: PackedByteArray, x: int, y: int) -> int:
	if x < 0 or x >= WIDTH or y < 0 or y >= HEIGHT:
		return WOODS
	return mask[y * WIDTH + x]

static func _draw_ground(canvas: Node2D, mask: PackedByteArray) -> void:
	var bands := _path_bands(mask)
	for y in range(HEIGHT):
		var from_x := 0
		var last := Color.TRANSPARENT
		for x in range(WIDTH):
			var swatch := _terrain_tone(mask, bands, x, y)
			if swatch != last:
				if x > from_x:
					canvas.draw_rect(Rect2(from_x, y, x - from_x, 1), last)
				from_x = x
				last = swatch
		canvas.draw_rect(Rect2(from_x, y, WIDTH - from_x, 1), last)

static func _path_bands(mask: PackedByteArray) -> PackedFloat32Array:
	var distances := PackedFloat32Array()
	distances.resize(WIDTH * HEIGHT)
	for x in range(WIDTH):
		var start := -1
		for y in range(HEIGHT + 1):
			var on_floor := _cell(mask, x, y) != WOODS
			if on_floor and start < 0:
				start = y
			if not on_floor and start >= 0:
				var middle := (start + y - 1) * 0.5
				var half_width := maxf(1.0, (y - start) * 0.5)
				for row in range(start, y):
					distances[row * WIDTH + x] = absf(row - middle) / half_width
				start = -1
	return distances

static func _terrain_tone(mask: PackedByteArray, bands: PackedFloat32Array, x: int, y: int) -> Color:
	var noise := sin(x * 0.17 + cos(y * 0.15) * 1.8) + cos(y * 0.2 - x * 0.09)
	if _cell(mask, x, y) == WOODS:
		return SHADE if noise > 0.38 else INK
	if (_cell(mask, x - 2, y) == WOODS or _cell(mask, x + 2, y) == WOODS
			or _cell(mask, x, y - 2) == WOODS or _cell(mask, x, y + 2) == WOODS):
		return GRASS_EDGE
	var trail := bands[y * WIDTH + x]
	if trail < 0.36 + noise * 0.038:
		return DIRT_LIGHT if noise > 0.68 else DIRT
	if trail < 0.45 + noise * 0.045:
		return DIRT_EDGE
	return GRASS_LIGHT if noise > 0.16 else GRASS

static func _draw_understory(canvas: Node2D, mask: PackedByteArray, rng: RandomNumberGenerator) -> void:
	for y in range(6, HEIGHT + 5, 9):
		for x in range(2, WIDTH + 4, 10):
			var at := Vector2i(x + rng.randi_range(-3, 3), y + rng.randi_range(-3, 3))
			if _cell(mask, at.x, at.y) != WOODS:
				continue
			var width := rng.randi_range(7, 13)
			var height := rng.randi_range(4, 8)
			_draw_canopy(canvas, mask, at, width, height)

static func _draw_canopy(canvas: Node2D, mask: PackedByteArray, at: Vector2i, width: int, height: int) -> void:
	for row in range(-height, height + 1):
		var run_x := -1
		var y := at.y + row
		if y < 0 or y >= HEIGHT:
			continue
		var taper := roundi(width * sqrt(maxf(0.0, 1.0 - pow(float(row) / height, 2.0))))
		var right := mini(WIDTH, at.x + taper + 1)
		for x in range(maxi(0, at.x - taper), right + 1):
			var paintable := x < right and _cell(mask, x, y) == WOODS
			if paintable and run_x < 0:
				run_x = x
			if not paintable and run_x >= 0:
				var shade := CANOPY_LIGHT if row < -height * 0.25 else CANOPY
				if row >= height * 0.6:
					shade = SHADE
				canvas.draw_rect(Rect2(run_x, y, x - run_x, 1), shade)
				run_x = -1

static func _draw_ground_details(canvas: Node2D, mask: PackedByteArray, rng: RandomNumberGenerator) -> void:
	for feature in range(580):
		var x := rng.randi_range(2, WIDTH - 4)
		var y := rng.randi_range(2, HEIGHT - 4)
		if _cell(mask, x, y) != GROUND or _cell(mask, x + 2, y) != GROUND:
			continue
		if feature % 7 == 0:
			canvas.draw_rect(Rect2(x, y, 2, 1), Color("#596652"))
			canvas.draw_rect(Rect2(x + 1, y - 1, 1, 1), Color("#7a8272"))
		elif feature % 4 == 0:
			canvas.draw_rect(Rect2(x, y, 2, 1), Color("#52644a"))
			canvas.draw_rect(Rect2(x + 1, y - 1, 1, 1), Color("#657551"))
		else:
			canvas.draw_rect(Rect2(x, y, rng.randi_range(1, 2), 1), Color(0.12, 0.17, 0.13, 0.25))

static func _draw_trunk(canvas: Node2D, area: Rect2) -> void:
	var at := area.position.round()
	var width := roundi(area.size.x)
	var height := roundi(area.size.y)
	canvas.draw_rect(Rect2(at + Vector2(1, height - 3), Vector2(width - 2, 3)), Color("#3c382b"))
	canvas.draw_rect(Rect2(at + Vector2(0, 3), Vector2(width, height - 6)), WOOD_EDGE)
	canvas.draw_rect(Rect2(at + Vector2(2, 1), Vector2(width - 4, height - 4)), WOOD_EDGE)
	canvas.draw_rect(Rect2(at + Vector2(2, 3), Vector2(width - 4, height - 7)), WOOD)
	canvas.draw_rect(Rect2(at + Vector2(4, 2), Vector2(width - 9, 2)), WOOD_LIGHT)
	for offset in range(4, width - 10, 7):
		canvas.draw_rect(Rect2(at + Vector2(offset, 4 + (offset % 3)), Vector2(5, 1)), WOOD_EDGE)
		canvas.draw_rect(Rect2(at + Vector2(offset + 1, height - 5), Vector2(4, 1)), Color("#775c3d"))
	canvas.draw_rect(Rect2(at + Vector2(7, 0), Vector2(8, 2)), Color("#53634b"))
	canvas.draw_rect(Rect2(at + Vector2(25, 1), Vector2(5, 2)), Color("#53634b"))
	var grain := at + Vector2(width - 8, 2)
	canvas.draw_rect(Rect2(grain + Vector2(1, 0), Vector2(4, height - 5)), Color("#9d794e"))
	canvas.draw_rect(Rect2(grain + Vector2(0, 2), Vector2(6, height - 9)), WOOD_LIGHT)
	canvas.draw_rect(Rect2(grain + Vector2(2, 2), Vector2(2, height - 9)), Color("#6a4b34"))

static func _draw_boulders(canvas: Node2D, area: Rect2, rng: RandomNumberGenerator) -> void:
	canvas.draw_rect(area, STONE_EDGE)
	canvas.draw_rect(area.grow(-1.0), STONE)
	canvas.draw_rect(Rect2(area.position + Vector2(1, 1), Vector2(area.size.x - 2, 2)), STONE_LIGHT)
	for y in range(ceili(area.position.y) + 4, floori(area.end.y) - 1, 4):
		var offset := rng.randi_range(0, 3)
		for x in range(ceili(area.position.x) + 2 + offset, floori(area.end.x) - 2, 8):
			var width := minf(rng.randi_range(2, 5), area.end.x - x - 1)
			canvas.draw_rect(Rect2(x, y, width, 1), STONE_EDGE)
			if y + 1 < area.end.y - 1:
				canvas.draw_rect(Rect2(x + 1, y + 1, width - 1, 1), Color("#687870"))

static func _draw_waystones(canvas: Node2D, point: Vector2, accent: Color) -> void:
	var origin := (point / PIXEL).round()
	for offset in [-8, 8]:
		var at := origin + Vector2(offset - 2, -1)
		canvas.draw_rect(Rect2(at + Vector2(-1, 4), Vector2(6, 2)), SHADE)
		canvas.draw_rect(Rect2(at, Vector2(4, 5)), STONE_EDGE)
		canvas.draw_rect(Rect2(at + Vector2(1, 0), Vector2(2, 4)), STONE_LIGHT)
		canvas.draw_rect(Rect2(at + Vector2(1, 1), Vector2(2, 1)), accent)
