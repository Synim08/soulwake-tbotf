extends RefCounted
## Genera una sala del Sendero y valida la geometría que se guarda en campaña.

const VERSION := 2
const CROSSING_VERSION := 3
const GROVE_VERSION := 4
const DUO_CROSSING_VERSION := 5
const HEALTH := [36, 40]
const CROSSING_HEALTH := [40]
const FIELD := Rect2(54, 85, 1044, 486)
const ARRIVAL := Vector2(120, 390)
const ENEMY_RADIUS := 19.0
const GRID := Vector2i(29, 18)
const CELL := Vector2i(36, 27)
const MAX_ATTEMPTS := 6
const MAX_RECTANGLES := 32
const GROUP_ALERT_DISTANCE := 150.0
const SHOT_RADIUS := 6.0
const MIN_OPEN_CELLS := 180

static func generate(seed_value: int, crossing: bool = false) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value ^ 0x315f6a2d
	if crossing:
		rng.seed = seed_value ^ 0x4d17b635
	for _attempt in MAX_ATTEMPTS:
		var room := _build_room(
			Vector2i(rng.randi_range(12, 16), rng.randi_range(6, 10)),
			rng.randi_range(5, 8),
			Vector2i(rng.randi_range(2, 6), rng.randi_range(11, 15)),
			rng.randi_range(23, 27),
			rng.randi_range(6, 7),
			rng.randi_range(4, 5),
			rng.randi_range(-1, 1),
			1 if rng.randi_range(0, 1) == 0 else -1,
			rng.randi_range(0, 2) == 0,
			crossing
		)
		if validate(room, true, crossing):
			return room
	# El plano de respaldo usa las mismas reglas con parámetros conocidos.
	return _build_room(Vector2i(14, 9), 6, Vector2i(4, 13), 26, 7, 5, 0, 1, false, crossing)

static func generate_crossing_duo(seed_value: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value ^ 0x347dea8
	var narrow := (seed_value & 1) == 0
	var trunk_cell := Vector2i(rng.randi_range(11, 14), rng.randi_range(8, 9))
	var upper := trunk_cell.y - 2
	var lower := trunk_cell.y + 3
	var beetle_row := upper if rng.randi_range(0, 1) == 0 else lower
	var shooter_row := beetle_row if narrow else upper + lower - beetle_row

	var floor_cells := _new_mask()
	_paint(floor_cells, Rect2i(0, 8, 9, 7))
	_paint(floor_cells, Rect2i(6, 4, trunk_cell.x - 4, 12))
	_paint(floor_cells, Rect2i(trunk_cell.x + 5, 4, 23 - trunk_cell.x, 12))
	if narrow:
		_paint(floor_cells, Rect2i(trunk_cell.x, upper - 1, 5, 3))
		_paint(floor_cells, Rect2i(trunk_cell.x, lower - 1, 5, 3))
		_paint(floor_cells, Rect2i(trunk_cell.x, trunk_cell.y, 5, 2))
	else:
		_paint(floor_cells, Rect2i(trunk_cell.x, 4, 5, 12))
	var covers := [_world_rect(Rect2i(trunk_cell, Vector2i(5, 2)))]
	var walls := _packed_rectangles(floor_cells, 0)
	walls.append_array(covers)
	return {
		"v": DUO_CROSSING_VERSION,
		"floors": _packed_rectangles(floor_cells, 1),
		"walls": walls,
		"covers": covers,
		"spawns": [_world_point(Vector2i(trunk_cell.x + (3 if narrow else 1), shooter_row))],
		"defender": _world_point(Vector2i(trunk_cell.x, beetle_row)),
		"river": _world_point(Vector2i(26, 6)),
		"edge": _world_point(Vector2i(26, 13)),
	}

static func generate_grove(seed_value: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value ^ 0x63a79f1
	var upper := rng.randi_range(0, 1) == 0
	var bend := rng.randi_range(0, 1)
	var floor_cells := _new_mask()
	_paint(floor_cells, Rect2i(0, 8, 7, 6))
	_paint(floor_cells, Rect2i(5, 2, 7, 14))
	_paint(floor_cells, Rect2i(16, 2, 12, 14))
	_paint(floor_cells, Rect2i(11, 2 + bend if upper else 13, 6, 4))
	_paint(floor_cells, Rect2i(11, 8, 6, 4))
	var cover_cell := Vector2i(19, 9)
	var covers := [_world_rect(Rect2i(cover_cell, Vector2i.ONE))]
	var walls := _packed_rectangles(floor_cells, 0)
	walls.append_array(covers)
	return {
		"v": GROVE_VERSION,
		"floors": _packed_rectangles(floor_cells, 1),
		"walls": walls,
		"covers": covers,
		"spawns": [
			_world_point(Vector2i(17 + bend, 5 if upper else 13)),
			_world_point(Vector2i(21 + bend, 6 if upper else 12)),
		],
		"river": _world_point(Vector2i(26, 7)),
		"edge": _world_point(Vector2i(26, 12)),
		"shortcut": _world_rect(Rect2i(13 + bend, 8, 1, 4)),
		"cache": _world_point(Vector2i(23 + bend, 13 if upper else 4)),
	}

static func generate_sendero_terrain(seed_value: int, sunken: bool) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value ^ (0x633b4 if sunken else 0x64ca2)
	var bend := rng.randi_range(0, 1)
	var floor_cells := _new_mask()
	_paint(floor_cells, Rect2i(0, 8, 7, 6))
	_paint(floor_cells, Rect2i(5, 3, 23, 13))
	var covers: Array = []
	if sunken:
		covers = [
			_world_rect(Rect2i(11 + bend, 7, 9, 1)),
			_world_rect(Rect2i(11, 11 + bend, 8, 1)),
			_world_rect(Rect2i(20, 9 + bend, 1, 1)),
		]
	else:
		for row in range(7 - bend, 11):
			for column in range(12, 16 + bend):
				floor_cells[_index(Vector2i(column, row))] = 0
		covers = [_world_rect(Rect2i(20, 8 + bend, 1, 1))]
	var walls := _packed_rectangles(floor_cells, 0)
	walls.append_array(covers)
	return {
		"v": VERSION,
		"floors": _packed_rectangles(floor_cells, 1),
		"walls": walls,
		"covers": covers,
		"spawns": [
			_world_point(Vector2i(8 + rng.randi_range(0, 1), 7 + rng.randi_range(0, 3))),
			_world_point(Vector2i(23, 8 + bend if not sunken else 9 + bend)),
		],
		"river": _world_point(Vector2i(26, 6)),
		"edge": _world_point(Vector2i(26, 13)),
	}

static func grove_shortcut(room: Dictionary) -> Rect2:
	return _rect_from_array(room.shortcut)

static func grove_cache(room: Dictionary) -> Vector2:
	return Vector2(float(room.cache[0]), float(room.cache[1]))

static func _build_room(hall: Vector2i, bend_column: int, exit_rows: Vector2i,
		exit_column: int, hall_width: int, hall_height: int, hall_offset: int, alcove_side: int,
		second_cover: bool, crossing: bool) -> Dictionary:
	var floor_cells := _new_mask()
	var entrance := _cell_at(ARRIVAL)
	var bend := Vector2i(bend_column, entrance.y)
	var outer_hall := Vector2i(hall.x - 3, hall.y + hall_offset)
	var junction := Vector2i(hall.x + 4, hall.y)
	var river := Vector2i(exit_column, exit_rows.x)
	var edge := Vector2i(exit_column, exit_rows.y)

	# Se reserva una ruta continua y una zona despejada al entrar.
	_paint(floor_cells, Rect2i(Vector2i(1, entrance.y - 2), Vector2i(5, 5)))
	_carve_link(floor_cells, entrance, bend)
	_carve_link(floor_cells, bend, Vector2i(bend.x, outer_hall.y))
	_carve_link(floor_cells, Vector2i(bend.x, outer_hall.y), outer_hall)
	_carve_link(floor_cells, outer_hall, hall)
	_carve_link(floor_cells, hall, junction)
	var fork_column := mini(exit_column - 1, junction.x + 2)
	var fork := Vector2i(fork_column, junction.y)
	_carve_link(floor_cells, junction, fork)
	for target: Vector2i in [river, edge]:
		var turn := Vector2i(fork_column, target.y)
		_carve_link(floor_cells, fork, turn)
		_carve_link(floor_cells, turn, target)

	# Los perfiles y una terraza lateral ensanchan partes distintas del camino.
	for y in range(-hall_height, hall_height + 1):
		var width := hall_width - maxi(0, absi(y) - (hall_height - 2))
		_paint(floor_cells, Rect2i(hall + Vector2i(-width, y), Vector2i(2 * width + 1, 1)))
	var alcove_row := clampi(outer_hall.y + (hall_height + 1) * alcove_side, 2, GRID.y - 3)
	var alcove := Vector2i(bend.x, alcove_row)
	_carve_link(floor_cells, Vector2i(bend.x, outer_hall.y), alcove)
	_carve_link(floor_cells, alcove, Vector2i(hall.x - 2, alcove_row))
	_carve_link(floor_cells, Vector2i(hall.x - 2, alcove_row), hall + Vector2i(-2, 0))

	var melee := Vector2i(hall.x - 4, outer_hall.y)
	var ranged := Vector2i(hall.x + 3, hall.y)
	_paint(floor_cells, Rect2i(melee - Vector2i.ONE, Vector2i(3, 3)))
	_paint(floor_cells, Rect2i(ranged - Vector2i.ONE, Vector2i(3, 3)))
	var covers: Array = [_world_rect(Rect2i(hall, Vector2i.ONE))]
	var spawns := [_world_point(melee), _world_point(ranged)]
	if crossing:
		var trunk := Rect2i(hall + Vector2i(-3, -1 + hall_offset), Vector2i(5, 2))
		covers = [_world_rect(trunk)]
		spawns = [_world_point(ranged)]
	elif second_cover:
		covers.append(_world_rect(Rect2i(hall + Vector2i(-2, -2 * alcove_side), Vector2i.ONE)))

	var walls := _packed_rectangles(floor_cells, 0)
	walls.append_array(covers)
	return {
		"v": CROSSING_VERSION if crossing else VERSION,
		"floors": _packed_rectangles(floor_cells, 1),
		"walls": walls,
		"covers": covers,
		"spawns": spawns,
		"river": _world_point(river),
		"edge": _world_point(edge),
	}

static func validate(room: Dictionary, check_connectivity: bool = true, crossing: bool = false) -> bool:
	var versions := [CROSSING_VERSION, DUO_CROSSING_VERSION] if crossing else [1, VERSION, GROVE_VERSION]
	if not _is_whole(room.get("v")) or int(room.v) not in versions:
		return false
	var floors := _decode_rectangles(room.get("floors"))
	var walls := _decode_rectangles(room.get("walls"))
	var covers := _decode_rectangles(room.get("covers"))
	if floors.is_empty() or walls.is_empty() or covers.is_empty():
		return false
	var open_cells := 0
	for index in floors.size():
		if walls[index] != int(floors[index] == 0 or covers[index] == 1) or (covers[index] == 1 and floors[index] == 0):
			return false
		if walls[index] == 0:
			open_cells += 1
	if int(room.v) != 1 and open_cells < MIN_OPEN_CELLS:
		return false
	var cover_boxes: Array = room.covers
	for rectangle: Variant in cover_boxes:
		if not room.walls.has(rectangle):
			return false

	var spawns: Variant = room.get("spawns")
	var health := CROSSING_HEALTH if crossing else HEALTH
	if not spawns is Array or spawns.size() != health.size():
		return false
	var anchors: Array[Vector2] = [ARRIVAL]
	for value: Variant in [room.get("river"), room.get("edge")] + spawns:
		if not _is_point(value):
			return false
		anchors.append(Vector2(float(value[0]), float(value[1])))
	var shooter := anchors[-1]
	if int(room.v) == DUO_CROSSING_VERSION:
		var defender: Variant = room.get("defender")
		if not _is_point(defender):
			return false
		var position := Vector2(float(defender[0]), float(defender[1]))
		if position.distance_to(shooter) > GROUP_ALERT_DISTANCE:
			return false
		anchors.append(position)
	var grove := int(room.v) == GROVE_VERSION
	if grove:
		var curtain := _decode_rectangles([room.get("shortcut")])
		if curtain.is_empty() or not _is_point(room.get("cache")) or grove_shortcut(room).size != Vector2(CELL * Vector2i(1, 4)):
			return false
		for index in walls.size():
			if curtain[index] == 1 and walls[index] == 1:
				return false
			walls[index] = maxi(walls[index], curtain[index])
	if anchors[1].distance_to(anchors[2]) <= 90.0:
		return false
	for i in range(1, anchors.size()):
		for j in range(i):
			var minimum := 205.0 if j == 0 and i >= 3 else 70.0
			if anchors[i].distance_to(anchors[j]) < minimum:
				return false

	for point in anchors:
		if not FIELD.grow(-ENEMY_RADIUS).has_point(point):
			return false
		for rectangle: Variant in room.walls:
			if _rect_from_array(rectangle).grow(ENEMY_RADIUS).has_point(point):
				return false
	if not check_connectivity:
		return true

	var connected := _walkable_component(walls, _cell_at(ARRIVAL))
	for point in anchors:
		if connected[_index(_cell_at(point))] == 0:
			return false
		# La mayoría de anclas caen en el centro de una celda. Comprobar también
		# el punto real conserva la validez de la entrada y de los guardados.
		var center_data := _world_point(_cell_at(point))
		var center := Vector2(center_data[0], center_data[1])
		for rectangle: Variant in room.walls:
			if _crosses_rect(point, center, _rect_from_array(rectangle).grow(ENEMY_RADIUS)):
				return false
	if crossing and not _has_two_flanks(cover_boxes, connected):
		return false
	if grove:
		var cache := grove_cache(room)
		if not FIELD.grow(-ENEMY_RADIUS).has_point(cache) or connected[_index(_cell_at(cache))] == 0 or anchors[1].distance_to(cache) <= 84.0:
			return false
	return _has_cover_between_anchors(cover_boxes, connected, shooter)

static func _has_two_flanks(covers: Array, connected: PackedByteArray) -> bool:
	if covers.size() != 1:
		return false
	var trunk := _rect_from_array(covers[0])
	if trunk.size != Vector2(CELL * Vector2i(5, 2)):
		return false
	var start := _cell_at(trunk.position)
	var finish := _cell_at(trunk.end)
	for row: int in [start.y - 2, finish.y + 1]:
		if row <= 0 or row >= GRID.y - 1 or start.x < 2 or finish.x > GRID.x - 3:
			return false
		for column in range(start.x - 2, finish.x + 2):
			if connected[_index(Vector2i(column, row))] == 0:
				return false
	return true

static func extra_spawn(room: Dictionary) -> Vector2:
	if int(room.v) == DUO_CROSSING_VERSION:
		return Vector2(float(room.defender[0]), float(room.defender[1]))
	var walls := _decode_rectangles(room.walls)
	if int(room.v) == GROVE_VERSION:
		var shortcut := grove_shortcut(room).grow(ENEMY_RADIUS)
		for index in walls.size():
			var point := _world_point(Vector2i(index % GRID.x, index / GRID.x))
			if shortcut.has_point(Vector2(point[0], point[1])):
				walls[index] = 1
	var connected := _walkable_component(walls, _cell_at(ARRIVAL))
	var occupied: Array = room.spawns + [room.river, room.edge]
	# El puesto adicional forma grupo con el tirador del plano.
	var ranged_data: Array = room.spawns[-1]
	var ranged := Vector2(ranged_data[0], ranged_data[1])
	var front_data: Array = room.spawns[0]
	var front := Vector2(front_data[0], front_data[1])
	var preferred := ranged.move_toward(ARRIVAL, 100.0)
	var blockers: Array[Rect2] = []
	for wall: Array in room.walls:
		blockers.append(_rect_from_array(wall))
	if int(room.v) == GROVE_VERSION:
		blockers.append(grove_shortcut(room))
	var best_coverage := -1
	var selected := Vector2.ZERO
	var best_distance := INF
	for index in connected.size():
		if connected[index] == 0:
			continue
		var coordinates := _world_point(Vector2i(index % GRID.x, index / GRID.x))
		var point := Vector2(coordinates[0], coordinates[1])
		if point.distance_to(ARRIVAL) < 235.0:
			continue
		var clear := true
		for reserved: Array in occupied:
			if point.distance_to(Vector2(reserved[0], reserved[1])) < 90.0:
				clear = false
				break
		if not clear:
			continue
		var coverage := 0
		if point.distance_to(ranged) <= GROUP_ALERT_DISTANCE:
			coverage = 1
			var approach := point.move_toward(ARRIVAL, 55.0)
			var visible := true
			for obstacle in blockers:
				if _crosses_rect(ranged, point, obstacle.grow(SHOT_RADIUS)) or _crosses_rect(ranged, approach, obstacle.grow(SHOT_RADIUS)):
					visible = false
					break
			if visible:
				coverage = 2
		var distance := point.distance_squared_to(preferred) + 0.4 * point.distance_squared_to(front)
		if coverage > best_coverage or (coverage == best_coverage and distance < best_distance):
			selected = point
			best_coverage = coverage
			best_distance = distance
	return selected

static func _new_mask() -> PackedByteArray:
	var cells := PackedByteArray()
	cells.resize(GRID.x * GRID.y)
	return cells

static func _index(cell: Vector2i) -> int:
	return cell.x + cell.y * GRID.x

static func _cell_at(point: Vector2) -> Vector2i:
	return Vector2i(((point - FIELD.position) / Vector2(CELL)).floor())

static func _world_point(cell: Vector2i) -> Array:
	var center := FIELD.position + Vector2(cell * CELL) + Vector2(CELL) * 0.5
	return [center.x, center.y]

static func _world_rect(cells: Rect2i) -> Array:
	var origin := Vector2i(FIELD.position) + cells.position * CELL
	var extent := cells.size * CELL
	return [origin.x, origin.y, extent.x, extent.y]

static func _rect_from_array(rectangle: Array) -> Rect2:
	return Rect2(float(rectangle[0]), float(rectangle[1]), float(rectangle[2]), float(rectangle[3]))

static func _carve_link(cells: PackedByteArray, start: Vector2i, finish: Vector2i) -> void:
	var elbow := Vector2i(finish.x, start.y)
	var left := Vector2i(mini(start.x, elbow.x), start.y)
	var top := Vector2i(elbow.x, mini(elbow.y, finish.y))
	_paint(cells, Rect2i(left - Vector2i.ONE, Vector2i(absi(start.x - elbow.x) + 3, 4)))
	_paint(cells, Rect2i(top - Vector2i.ONE, Vector2i(4, absi(elbow.y - finish.y) + 3)))

static func _paint(cells: PackedByteArray, area: Rect2i) -> void:
	var drawn := area.intersection(Rect2i(Vector2i.ZERO, GRID))
	for y in range(drawn.position.y, drawn.end.y):
		for x in range(drawn.position.x, drawn.end.x):
			cells[y * GRID.x + x] = 1

static func _packed_rectangles(cells: PackedByteArray, value: int) -> Array:
	var remaining := cells.duplicate()
	var result: Array = []
	for y in GRID.y:
		for x in GRID.x:
			if remaining[y * GRID.x + x] != value:
				continue
			var width := 1
			while x + width < GRID.x and remaining[y * GRID.x + x + width] == value:
				width += 1
			var height := 1
			while y + height < GRID.y:
				var next_row := (y + height) * GRID.x + x
				var end := next_row + width
				while next_row < end and remaining[next_row] == value:
					next_row += 1
				if next_row < end:
					break
				height += 1
			for marked_y in range(y, y + height):
				for marked_x in range(x, x + width):
					remaining[marked_y * GRID.x + marked_x] = 2
			result.append(_world_rect(Rect2i(x, y, width, height)))
	return result

static func _is_whole(value: Variant) -> bool:
	return _is_finite_number(value) and floorf(float(value)) == float(value)

static func _is_finite_number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value))

static func _is_point(value: Variant) -> bool:
	return value is Array and value.size() == 2 and _is_finite_number(value[0]) and _is_finite_number(value[1])

static func _decode_rectangles(rectangles: Variant) -> PackedByteArray:
	if not rectangles is Array or rectangles.is_empty() or rectangles.size() > MAX_RECTANGLES:
		return PackedByteArray()
	var cells := _new_mask()
	for value: Variant in rectangles:
		if not value is Array or value.size() != 4 or not value.all(_is_whole):
			return PackedByteArray()
		var rect := _rect_from_array(value)
		if not FIELD.encloses(rect) or rect.size.x < CELL.x or rect.size.y < CELL.y:
			return PackedByteArray()
		var origin := Vector2i(rect.position - FIELD.position)
		var extent := Vector2i(rect.size)
		if origin % CELL != Vector2i.ZERO or extent % CELL != Vector2i.ZERO:
			return PackedByteArray()
		var area := Rect2i(origin / CELL, extent / CELL)
		for y in range(area.position.y, area.end.y):
			for x in range(area.position.x, area.end.x):
				var index := y * GRID.x + x
				if cells[index] == 1:
					return PackedByteArray()
				cells[index] = 1
	return cells

static func _walkable_component(walls: PackedByteArray, start: Vector2i) -> PackedByteArray:
	# Los obstáculos se alinean a la rejilla. El radio del enemigo supera
	# ambas medias celdas y es menor que ambas celdas enteras. Comprobar las
	# ocho vecinas reproduce el margen de los rectángulos del juego.
	var clear := _new_mask()
	for y in range(1, GRID.y - 1):
		for x in range(1, GRID.x - 1):
			var index := x + y * GRID.x
			if walls[index - GRID.x - 1] + walls[index - GRID.x] + walls[index - GRID.x + 1] + walls[index - 1] + walls[index] + walls[index + 1] + walls[index + GRID.x - 1] + walls[index + GRID.x] + walls[index + GRID.x + 1] == 0:
				clear[index] = 1
	var connected := _new_mask()
	var first := _index(start)
	if clear[first] == 0:
		return connected
	var queue := PackedInt32Array([first])
	connected[first] = 1
	var read := 0
	while read < queue.size():
		var index := queue[read]
		read += 1
		for step in [-1, 1, -GRID.x, GRID.x]:
			var next: int = index + step
			if clear[next] == 1 and connected[next] == 0:
				connected[next] = 1
				queue.append(next)
	return connected

static func _has_cover_between_anchors(covers: Array, connected: PackedByteArray, ranged: Vector2) -> bool:
	for value: Variant in covers:
		var cover := _rect_from_array(value)
		for index in connected.size():
			if connected[index] == 0:
				continue
			var coords := _world_point(Vector2i(index % GRID.x, index / GRID.x))
			var point := Vector2(coords[0], coords[1])
			var distance := point.distance_to(ranged)
			if distance >= 90.0 and distance <= 230.0 and _crosses_rect(point, ranged, cover):
				return true
	return false

static func _crosses_rect(from: Vector2, to: Vector2, bounds: Rect2) -> bool:
	var motion := to - from
	var start := 0.0
	var finish := 1.0
	for axis in [0, 1]:
		if is_zero_approx(motion[axis]):
			if from[axis] < bounds.position[axis] or from[axis] >= bounds.end[axis]:
				return false
		else:
			var near := (bounds.position[axis] - from[axis]) / motion[axis]
			var far := (bounds.end[axis] - from[axis]) / motion[axis]
			start = maxf(start, minf(near, far))
			finish = minf(finish, maxf(near, far))
			if start >= finish:
				return false
	return true
