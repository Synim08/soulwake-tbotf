extends SceneTree

const Campaign = preload("res://realtime/campaign.tscn")
const Route = preload("res://realtime/exploration.tscn")
const Layout = preload("res://realtime/route_layout.gd")
const Store = preload("res://realtime/expedition_store.gd")
const Fork = preload("res://realtime/route_fork.gd")
const GRID := 8.0
const DIRECTIONS := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]

class ScratchStore extends Store:
	func path() -> String:
		return "user://soulwake_layout_test_%d.json" % OS.get_process_id()

var checks := 0
var failures := 0
var store := ScratchStore.new()

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)

func _arena_with_seed(seed_value: int):
	var arena = Route.instantiate()
	arena.campaign_route = true
	arena.layout_seed = seed_value
	root.add_child(arena)
	arena.set_physics_process(false)
	return arena

func _connected_floor(arena) -> Array[Vector2i]:
	var field: Rect2 = arena.FIELD.grow(-arena.PLAYER_RADIUS)
	var start := Vector2i((Vector2(arena.ENTRANCE) / GRID).round())
	var visited := {start: true}
	var queue: Array[Vector2i] = [start]
	var cursor := 0
	while cursor < queue.size():
		var cell := queue[cursor]
		cursor += 1
		for direction in DIRECTIONS:
			var next: Vector2i = cell + direction
			if visited.has(next):
				continue
			var point := Vector2(next) * GRID
			if field.has_point(point) and arena._slide(Vector2(cell) * GRID, Vector2(direction) * GRID, arena.PLAYER_RADIUS) == point:
				visited[next] = true
				queue.append(next)
	return queue

func _reachable(arena, floor_cells: Array[Vector2i], target: Vector2, reach: float) -> bool:
	for cell in floor_cells:
		var point := Vector2(cell) * GRID
		if point.distance_to(target) <= reach and not arena._path_blocked(point, target):
			return true
	return false

func _check_variant(seed_value: int, legacy) -> void:
	var variant := Layout.variants(seed_value)
	var label := "Semilla %d (%s)" % [seed_value, variant]
	var arena = _arena_with_seed(seed_value)
	var floor_cells := _connected_floor(arena)
	_check(arena.route_obstacles == Layout.obstacles(variant) and not arena.route_obstacles.is_empty(), label + " construye los obstáculos seleccionados.")
	_check(arena.spring_position() == Layout.spring(variant.x) and arena.enemies[Fork.EDGE_ENEMY].position == Layout.edge_spawn(variant.y), label + " coloca la fuente y el encuentro en sus variantes.")
	_check(arena.player == legacy.player and arena.EXTRACTION_POINT == legacy.EXTRACTION_POINT and arena.enemies[0].position == legacy.enemies[0].position and arena.enemies[1].position == legacy.enemies[1].position and arena.enemies[arena.BOSS_INDEX].position == legacy.enemies[legacy.BOSS_INDEX].position, label + " conserva la entrada, el primer encuentro, la extracción y el guardián.")
	var interaction_points := {"cartel de la Ribera": arena.RIVER_SIGN, "cartel de la Linde": arena.EDGE_SIGN, "fuente": arena.spring_position(), "extracción": arena.EXTRACTION_POINT}
	for name_at in interaction_points:
		_check(_reachable(arena, floor_cells, interaction_points[name_at], 38.0), label + " permite alcanzar " + name_at + ".")
	for index in arena.enemies.size():
		_check(_reachable(arena, floor_cells, arena.enemies[index].position, 65.0), label + " permite acercarse con línea de visión al enemigo %d." % index)
	_check(arena._path_blocked(arena.RIVER_SIGN, arena.spring_position(), arena.PLAYER_RADIUS) == (variant.x == 1), label + " distingue el cruce directo del rodeo de la Ribera.")
	_check(arena._path_blocked(Vector2(700, 438), arena.enemies[Fork.EDGE_ENEMY].position, arena.PLAYER_RADIUS) == (variant.y == 1), label + " distingue el acercamiento al claro y al paso estrecho.")
	for obstacle in arena.route_obstacles:
		var left := Vector2(obstacle.position.x - arena.PLAYER_RADIUS - 4.0, obstacle.get_center().y)
		var right := Vector2(obstacle.end.x + arena.PLAYER_RADIUS + 4.0, left.y)
		_check(arena._path_blocked(left, right) and arena._slide(left, right - left, arena.PLAYER_RADIUS).x < obstacle.get_center().x, label + " bloquea visión y movimiento a través del terreno.")

	var first_state := Store.fresh()
	first_state.active_run = arena.snapshot_run()
	_check(first_state.active_run.layout_seed == seed_value and store.write(first_state), label + " guarda la semilla activa.")
	var saved: Dictionary = store.read()
	_check(typeof(saved.active_run.layout_seed) == TYPE_INT, label + " conserva la semilla como entero al leer JSON.")
	var resumed = _arena_with_seed(-1)
	resumed.restore_run(saved.active_run)
	_check(resumed.layout_seed == seed_value and resumed.route_obstacles == arena.route_obstacles and resumed.spring_position() == arena.spring_position() and resumed.enemies[Fork.EDGE_ENEMY].position == arena.enemies[Fork.EDGE_ENEMY].position, label + " reconstruye el mismo mapa al reanudar.")
	resumed.free()
	_check_zones(arena, label)
	arena.free()

func _check_zones(arena, label: String) -> void:
	var zones = arena.Zones
	arena.zone = zones.ENTRY
	arena._reset_positions()
	_check(arena.route_obstacles.is_empty() and not arena._enemy_available(arena.BOSS_INDEX), label + " aísla el primer encuentro en la entrada.")
	for zone_at in [zones.RIVER, zones.EDGE]:
		arena.zone = zone_at
		arena._reset_positions()
		var floor_cells := _connected_floor(arena)
		var point: Vector2 = arena.spring_position() if zone_at == zones.RIVER else arena.enemies[Fork.EDGE_ENEMY].position
		_check(_reachable(arena, floor_cells, point, 38.0) and _reachable(arena, floor_cells, zones.NEXT_GATE, 38.0), label + " permite jugar y salir del mapa " + zone_at)
		_check(not arena._enemy_available(0) and not arena._enemy_available(arena.BOSS_INDEX), label + " mantiene a los otros enemigos fuera del desvío.")
	arena.zone = zones.THRESHOLD
	arena._reset_positions()
	var threshold_floor := _connected_floor(arena)
	_check(_reachable(arena, threshold_floor, arena.EXTRACTION_POINT, 38.0) and _reachable(arena, threshold_floor, arena.enemies[arena.BOSS_INDEX].position, 65.0), label + " permite extraer o alcanzar al guardián en el umbral.")

func _check_enemy_detour() -> void:
	var arena = _arena_with_seed(1)
	var enemy: Dictionary = arena.enemies[Fork.EDGE_ENEMY]
	var origin := Vector2(530, 187)
	var player_goal := Vector2(644, 187)
	enemy.position = origin
	_check(arena._path_blocked(origin, player_goal, arena.ENEMY_RADIUS) and not arena._path_blocked(player_goal, player_goal, arena.PLAYER_RADIUS) and arena._path_blocked(player_goal, player_goal, arena.ENEMY_RADIUS), "La roca bloquea el recorrido directo y el destino necesita espacio adicional para el slime.")
	var stayed_clear := true
	for step in range(360):
		arena._move_enemy(Fork.EDGE_ENEMY, player_goal, 1.0 / 60.0, false)
		var point: Vector2 = enemy.position
		stayed_clear = stayed_clear and not arena._path_blocked(point, point, arena.ENEMY_RADIUS)
		if point.x > player_goal.x and point.distance_to(player_goal) < 6.0:
			break
	var final: Vector2 = enemy.position
	_check(stayed_clear and final.x > player_goal.x and final.distance_to(player_goal) < 6.0, "El slime rodea la roca y alcanza al jugador sin atravesar el terreno.")
	arena.free()

func _check_campaign(legacy) -> void:
	var no_seed := Store.fresh()
	no_seed.erase("narrow_streak")
	no_seed.active_run = legacy.snapshot_run()
	_check(not no_seed.active_run.has("layout_seed") and store.write(no_seed), "Un guardado anterior a la generación sigue siendo válido.")
	var scene = Campaign.instantiate()
	scene.generate_sendero = false
	scene.store = store
	root.add_child(scene)
	scene.depart_button.pressed.emit()
	_check(scene.route.layout_seed == -1 and scene.route.route_obstacles.is_empty() and scene.route.spring_position() == scene.route.SPRING_POINT and scene.route.enemies[Fork.EDGE_ENEMY].position == scene.route.EDGE_ENCOUNTER, "Continuar un guardado antiguo conserva exactamente el mapa anterior.")
	scene.route._finish_route("retired")
	await process_frame

	var oracle := RandomNumberGenerator.new()
	var rolls: Array[int] = []
	for candidate in range(1, 1024):
		oracle.seed = candidate
		rolls.clear()
		for _round in 4:
			var roll := oracle.randi_range(0, Store.MAX_LAYOUT_SEED)
			if Layout.variants(roll).y == Layout.NARROW_LINDE and (roll & Layout.MIXED_MASK) != Layout.MIXED_MASK:
				rolls.append(roll)
		if rolls.size() == 4:
			scene.layout_rng.seed = candidate
			break
	_check(rolls.size() == 4, "La prueba simula cuatro sorteos que querían asignar el paso estrecho.")
	var expected_streaks := [0, 1, 2, 0]
	var saved_seed := -1
	for index in rolls.size():
		scene.depart_button.pressed.emit()
		var route = scene.route
		route.set_physics_process(false)
		saved_seed = rolls[index] & ~Layout.LINDE_MASK if expected_streaks[index] == 0 else rolls[index]
		_check(route.layout_seed == saved_seed and store.read().active_run.layout_seed == saved_seed and store.read().narrow_streak == expected_streaks[index], "La salida %d guarda su variante y limita la racha sin cambiar la Ribera." % (index + 1))
		if index == 0:
			for enemy in [0, 1]:
				route.combat.mark_defeated(enemy, route.enemies.size(), false)
				route.enemies[enemy].hp = 0
			route.choose_upgrade(route.upgrade_offer[0])
			route.player = route.EDGE_SIGN
			var interact := InputEventAction.new()
			interact.action = "exit_route"
			interact.pressed = true
			route._unhandled_input(interact)
			_check(route.zone == route.Zones.EDGE and route._is_spitter(Fork.EDGE_ENEMY), "La primera salida permite encontrar al escupidor desde el pueblo.")
		if index < rolls.size() - 1:
			route._finish_route("retired")
			await process_frame
	for bad_seed in [-1, Store.MAX_LAYOUT_SEED + 1, 1.5, "2"]:
		var malformed := store.read()
		malformed.active_run.layout_seed = bad_seed
		_check(not store.write(malformed) and store.read().active_run.layout_seed == saved_seed, "Una semilla inválida no sustituye el guardado activo.")
	scene.free()

func _run() -> void:
	if not OS.get_cmdline_user_args().has("--test-mode"):
		push_error("Ejecutar con -- --test-mode para aislar la partida.")
		quit(1)
		return
	var legacy = _arena_with_seed(-1)
	var combinations := {}
	for seed_value in range(4):
		var variant := Layout.variants(seed_value)
		combinations[variant] = true
		_check(variant == Layout.variants(seed_value) and variant.x in [0, 1] and variant.y in [0, 1], "La semilla %d elige dos variantes deterministas y válidas." % seed_value)
		_check_variant(seed_value, legacy)
	_check(combinations.size() == 4, "Las cuatro combinaciones de Ribera y Linde son posibles.")
	_check_enemy_detour()
	await _check_campaign(legacy)
	legacy.free()
	for suffix in ["", ".tmp", ".bak"]:
		var filename: String = store.path() + suffix
		if FileAccess.file_exists(filename):
			DirAccess.remove_absolute(filename)
	print("Variantes del sendero: %d comprobaciones, %d fallos." % [checks, failures])
	quit(1 if failures else 0)
