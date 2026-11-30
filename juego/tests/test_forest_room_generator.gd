extends SceneTree

const ForestRoom = preload("res://realtime/forest_room.gd")
const SEED_COUNT := 384

func _initialize() -> void:
	var started := Time.get_ticks_msec()
	var shapes := {}
	var crossing_shapes := {}
	var most_walls := 0
	for seed_value in SEED_COUNT:
		var room := ForestRoom.generate(seed_value)
		var encoded := JSON.stringify(room)
		if not _check(ForestRoom.validate(JSON.parse_string(encoded)), "La semilla %d no sobrevivió al guardado." % seed_value):
			return
		if not _check(encoded == JSON.stringify(ForestRoom.generate(seed_value)), "La semilla %d cambió el plano." % seed_value):
			return
		shapes[JSON.stringify(room.floors)] = true
		var crossing := ForestRoom.generate(seed_value, true)
		var duo := ForestRoom.generate_crossing_duo(seed_value)
		var encoded_duo := JSON.stringify(duo)
		if not _check(ForestRoom.validate(JSON.parse_string(encoded_duo), true, true), "El paso del dúo conserva dos accesos en la semilla %d." % seed_value):
			return
		if not _check(encoded_duo == JSON.stringify(ForestRoom.generate_crossing_duo(seed_value)), "El plano del dúo es determinista en la semilla %d." % seed_value):
			return
		if not _check((duo.defender[1] == duo.spawns[0][1]) == ((seed_value & 1) == 0), "La semilla alterna entre cubrir un acceso y ocupar ambos."):
			return
		var shooter := Vector2(duo.spawns[0][0], duo.spawns[0][1])
		var defender := ForestRoom.extra_spawn(duo)
		var line_start := Vector2(defender.x - ForestRoom.CELL.x * 2, shooter.y)
		for wall: Array in duo.walls:
			var obstacle := Rect2(wall[0], wall[1], wall[2], wall[3]).grow(ForestRoom.SHOT_RADIUS)
			if not _check(not ForestRoom._crosses_rect(line_start, shooter, obstacle), "El escupidor tiene tiro libre por su acceso en la semilla %d." % seed_value):
				return
		var grove := ForestRoom.generate_grove(seed_value)
		if not _check(ForestRoom.validate(JSON.parse_string(JSON.stringify(grove))), "La Arboleda es transitable con el atajo cerrado para la semilla %d." % seed_value):
			return
		var roots := ForestRoom.generate_sendero_terrain(seed_value, false)
		var sunken := ForestRoom.generate_sendero_terrain(seed_value, true)
		if not _check(ForestRoom.validate(roots) and ForestRoom.validate(sunken), "Los dos claros nuevos conservan sus recorridos en la semilla %d." % seed_value):
			return
		for plan: Dictionary in [room, crossing, grove, roots, sunken]:
			if not _check(ForestRoom.extra_spawn(plan) != Vector2.ZERO, "La semilla %d debe tener acceso al puesto del enemigo adicional." % seed_value):
				return
		var support := ForestRoom.extra_spawn(grove)
		var guard := Vector2(grove.spawns[1][0], grove.spawns[1][1])
		var front := Vector2(grove.spawns[0][0], grove.spawns[0][1])
		if not _check(support.distance_to(guard) <= ForestRoom.GROUP_ALERT_DISTANCE and front.distance_to(guard) <= ForestRoom.GROUP_ALERT_DISTANCE, "El escupidor debe oír a los dos compañeros en cada Arboleda."):
			return
		for wall: Array in grove.walls + [grove.shortcut]:
			var obstacle := Rect2(wall[0], wall[1], wall[2], wall[3]).grow(ForestRoom.SHOT_RADIUS)
			if not _check(not ForestRoom._crosses_rect(guard, support, obstacle) and not ForestRoom._crosses_rect(guard, support.move_toward(ForestRoom.ARRIVAL, 55), obstacle), "El escupidor necesita tiro libre a la tejedora y su aproximación."):
				return
		var encoded_crossing := JSON.stringify(crossing)
		if not _check(ForestRoom.validate(JSON.parse_string(encoded_crossing), true, true), "El paso de la semilla %d debe conservar sus dos flancos." % seed_value):
			return
		if not _check(encoded_crossing == JSON.stringify(ForestRoom.generate(seed_value, true)), "El paso de la semilla %d cambió su plano." % seed_value):
			return
		crossing_shapes[JSON.stringify(crossing.floors)] = true
		most_walls = maxi(most_walls, room.walls.size())
	if not _check(shapes.size() > SEED_COUNT / 2.0, "La mayoría de las semillas debe producir un perfil de suelo distinto."):
		return
	if not _check(crossing_shapes.size() > SEED_COUNT / 2.0, "El paso del tronco debe variar entre semillas."):
		return
	var blocked_exit := ForestRoom.generate(18)
	blocked_exit.river = blocked_exit.edge.duplicate()
	if not _check(not ForestRoom.validate(blocked_exit), "Las dos salidas no pueden compartir posición."):
		return
	var covered_arrival := ForestRoom.generate(63)
	var at_entrance := [90, 382, 36, 27]
	covered_arrival.covers.append(at_entrance)
	covered_arrival.walls.append(at_entrance)
	if not _check(not ForestRoom.validate(covered_arrival), "La entrada no puede quedar tras una cobertura."):
		return
	var invalid_spawn := ForestRoom.generate(152)
	invalid_spawn.spawns[1] = [1.0e30, 0]
	if not _check(not ForestRoom.validate(invalid_spawn), "Las apariciones deben caer dentro del campo."):
		return
	print("Sendero: %d semillas, %d claros y %d pasos distintos, hasta %d paredes en el claro. %d ms." % [SEED_COUNT, shapes.size(), crossing_shapes.size(), most_walls, Time.get_ticks_msec() - started])
	quit()

func _check(condition: bool, detail: String) -> bool:
	if not condition:
		push_error(detail)
		quit(1)
	return condition
