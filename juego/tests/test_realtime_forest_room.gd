extends SceneTree

const Campaign = preload("res://realtime/campaign.tscn")
const Store = preload("res://realtime/expedition_store.gd")
const Fork = preload("res://realtime/route_fork.gd")
const BranchLayout = preload("res://realtime/branch_layout.gd")
const EntryLayout = preload("res://realtime/entry_layout.gd")
const ForestRoom = preload("res://realtime/forest_room.gd")
const SenderoEvents = preload("res://realtime/sendero_events.gd")

class ScratchStore extends Store:
	var fail_next_write := false

	func path() -> String:
		return "user://soulwake_forest_room_test_%d.json" % OS.get_process_id()

	func write(state: Dictionary) -> bool:
		if fail_next_write:
			fail_next_write = false
			last_error = "Escritura de prueba interrumpida."
			return false
		return super.write(state)

var store := ScratchStore.new()
var campaign
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, message: String) -> bool:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)
	return condition

func _open_campaign(generate_sendero: bool = true, rng_seed: int = 23047, counter: bool = false, ice_trial: bool = true, weaver_trial: bool = true, enemy_prototypes: bool = true, paired_spitters: bool = true) -> bool:
	if is_instance_valid(campaign):
		root.remove_child(campaign)
		campaign.queue_free()
	campaign = Campaign.instantiate()
	campaign.store = store
	campaign.generate_sendero = generate_sendero
	campaign.ice_trial_enabled = ice_trial
	campaign.weaver_trial_enabled = weaver_trial
	campaign.enemy_prototypes_enabled = enemy_prototypes
	campaign.paired_spitters_enabled = paired_spitters
	root.add_child(campaign)
	campaign.layout_rng.seed = rng_seed
	if campaign.state.active_run.is_empty():
		_check(campaign.select_style("counter" if counter else "base"), "El ayuntamiento cambia la especialización.")
	campaign.depart_button.pressed.emit()
	if not _check(is_instance_valid(campaign.route), "El pueblo inicia o reanuda la expedición."):
		return false
	campaign.route.set_physics_process(false)
	return true

func _interact(at: Vector2) -> void:
	var route = campaign.route
	route.player = at
	var event := InputEventAction.new()
	event.action = "exit_route"
	event.pressed = true
	route._unhandled_input(event)

func _defeat(index: int) -> bool:
	var route = campaign.route
	var target: Vector2 = route.enemies[index].position
	var field: Rect2 = route.FIELD.grow(-route.PLAYER_RADIUS)
	for step in range(8):
		var direction := Vector2.from_angle(TAU * step / 8.0)
		var from := target - direction * 50.0
		if not field.has_point(from) or route._path_blocked(from, from, route.PLAYER_RADIUS) or route._path_blocked(from, target):
			continue
		route.enemies[index].hp = 1
		route.player = from
		route.attack_direction = direction
		route.attack_heavy = false
		route._resolve_attack()
		return _check(route.combat.defeated.has(index), "El enemigo %d se puede vencer desde suelo transitable." % index)
	return _check(false, "Hay una posición accesible para atacar al enemigo %d." % index)

func _complete_entry() -> bool:
	var route = campaign.route
	if not _defeat(0) or not _defeat(1):
		return false
	if not route.sendero_rooms.is_empty() and not _defeat(route._sendero_first_enemy()):
		return false
	if not _check(route.choose_upgrade(route.upgrade_offer[0]), "La entrada conserva su elección de mejora."):
		return false
	route._step_exploration(route.COMBAT_END_DELAY + 0.1)
	return true

func _check_room_populations(route) -> void:
	var zones = route.Zones
	var counts := {
		zones.ENTRY: 3, zones.FOREST: 3, zones.GROVE: 3, zones.CROSSING: 2, zones.STONES: 3,
		zones.RIVER: 1, zones.EDGE: 3 if route.mixed_linde else 2, zones.TRIAL: 3, zones.THRESHOLD: 2,
	}
	for room: String in counts:
		route.zone = room
		route._configure_zone()
		var population := 0
		for index in route.enemies.size():
			if route._enemy_in_zone(index):
				population += 1
				if index >= route._sendero_first_enemy():
					var at: Vector2 = route.enemies[index].home
					_check(not route._path_blocked(at, at, route.ENEMY_RADIUS), "El nuevo puesto queda libre en %s." % room)
		# Las expediciones nuevas suman un segundo escupidor por sala con pareja y la garza en Ribera.
		var expected: int = counts[room] + int(room in route.paired_spitter_rooms) + int(room == zones.RIVER and route.sendero_events.get("enemy_prototypes", false))
		_check(population == expected, "%s tiene la cantidad esperada de enemigos (%d de %d)." % [room, population, expected])
	route.zone = zones.ENTRY
	route._configure_zone()

func _check_branch_paths(route) -> void:
	var original: Dictionary = route.branch_layout
	var original_seed: int = route.layout_seed
	var river_styles := {}
	var edge_styles := {}
	var plans := {}
	for seed_value in range(128):
		var encoded := JSON.stringify(BranchLayout.generate(seed_value, true))
		var saved: Variant = JSON.parse_string(encoded)
		if not _check(BranchLayout.validate(saved) and encoded == JSON.stringify(BranchLayout.generate(seed_value, true)), "La semilla reproduce el plano de los dos desvíos."):
			break
		plans[JSON.stringify(saved)] = true
		route.branch_layout = saved
		route.layout_seed = seed_value
		route.zone = route.Zones.RIVER
		route._configure_zone()
		var gap := BranchLayout.river_gap(saved.river)
		var west := Vector2(gap.position.x - 40.0, gap.get_center().y)
		var east := Vector2(gap.end.x + 40.0, gap.get_center().y)
		_check(_path_clear(route, [route.Zones.ARRIVAL, Vector2(432, 390), Vector2(432, west.y), west, east, route.spring_position(), route.Zones.NEXT_GATE, route._ruins_gate()]), "Ribera conecta la entrada, la fuente y ambos carteles.")
		river_styles[saved.river[0]] = true
		edge_styles[saved.edge[0]] = true
		route.zone = route.Zones.EDGE
		route._configure_zone()
		var spawn := BranchLayout.edge_enemy(saved.edge)
		var spawn_approach := Vector2(360, spawn.y)
		var east_edge := Vector2(855, spawn.y)
		# El claro puede interponer una roca. El lado norte siempre deja rodearla.
		var approach_y := spawn.y if int(saved.edge[0]) == 1 else 200.0
		_check(_path_clear(route, [route.Zones.ARRIVAL, Vector2(360, approach_y), Vector2(spawn.x, approach_y), spawn]), "Linde permite llegar al encuentro.")
		_check(_path_clear(route, [spawn_approach, Vector2(360, 195), Vector2(995, 195), route.Zones.NEXT_GATE, route._ruins_gate()]), "Linde deja paso a los dos accesos.")
		_check(not route._path_blocked(east_edge, east_edge, route.PLAYER_RADIUS), "El claro deja espacio al este del combate.")
	_check(river_styles.size() == 3 and edge_styles.size() == 2 and plans.size() > 120, "Los desvíos combinan varios estilos y posiciones.")
	route.branch_layout = original
	route.layout_seed = original_seed
	route.zone = route.Zones.ENTRY
	route._configure_zone()

func _path_clear(route, points: Array) -> bool:
	for index in range(1, points.size()):
		if route._path_blocked(points[index - 1], points[index], route.PLAYER_RADIUS):
			return false
	return true

func _check_entry_paths(route) -> void:
	var original: Dictionary = route.entry_layout
	for seed_value in range(128):
		var plan := EntryLayout.generate(seed_value)
		route.entry_layout = plan
		route._configure_zone()
		var passage := EntryLayout.passage_y(plan)
		var way := [route.Zones.ARRIVAL, Vector2(420, passage), Vector2(756, passage), route._exit_position(), route._entry_gate()]
		_check(EntryLayout.validate(JSON.parse_string(JSON.stringify(plan))) and _path_clear(route, way), "La entrada conecta sus dos salidas con el tronco intacto.")
		for index in range(3):
			var at := EntryLayout.spawn(plan, index)
			_check(not route._path_blocked(at, at, route.ENEMY_RADIUS), "Los tres enemigos aparecen en suelo libre.")
	route.entry_layout = original
	route._configure_zone()

func _test_abandon_and_depart() -> void:
	if not _open_campaign():
		return
	var first: Dictionary = store.read().active_run
	campaign.route.restart()
	await process_frame

	if not _check(campaign.route == null and store.read().active_run.is_empty(), "Abandonar devuelve al pueblo y borra la expedición activa."):
		return
	campaign.depart_button.pressed.emit()
	if not _check(is_instance_valid(campaign.route), "Salir otra vez desde el pueblo inicia una expedición."):
		return
	var second: Dictionary = store.read().active_run
	_check(second.layout_seed != first.layout_seed and second.entry_layout.route != first.entry_layout.route,
		"La nueva expedición usa otra semilla y cambia de lado el camino de la Entrada.")
	campaign.route.restart()
	await process_frame

func _test_counter_departure() -> void:
	if not _open_campaign(true, 7150, true):
		return
	_check(campaign.route.counter_style and store.read().active_run.get("counter_style", false), "La casilla del pueblo inicia y guarda Contraataque.")
	if not _open_campaign():
		return
	_check(campaign.route.counter_style, "Al reanudar se conserva la especialización elegida.")
	var route = campaign.route
	if not _complete_entry():
		return
	for drop: Array in route.run_progress.drops.duplicate():
		route.player = Vector2(drop[1], drop[2])
		route._collect_experience()
	route.rage = 70.0
	route.fury = route.arma.fury()
	_interact(route._entry_gate())
	_check(route.rage == 70.0 and route.fury.is_empty(), "La ira pasa a la sala siguiente; un ataque de ira a medias, no.")
	route.rage = 0.0
	if not _check(route.zone == route.Zones.FOREST and route.fire_grass.size() == 3, "Contraataque encuentra la hierba y el charco en el claro generado."):
		return
	var water: Vector2 = route.fire_water
	if not _defeat(route._forest_first_enemy()):
		return
	var crystal: Array = route.run_progress.drops[0]
	route.player = Vector2(crystal[1], crystal[2])
	route._collect_experience()
	var embers: String = route.Upgrade.EMBER_HEAVY
	route.run_progress.v = route.RunProgress.ICE_VERSION  # la última versión con guion: el fuego sale primero
	_check(route._current_upgrade_offer().has(embers) and route.choose_upgrade(embers), "El primer nivel ofrece y guarda Contraataque de brasas.")
	if not _open_campaign():
		return
	route = campaign.route
	_check(route._level_upgrade(embers) and route.fire_water == water, "Reanudar conserva la mejora y reconstruye el mismo charco.")
	campaign.route.restart()
	await process_frame

# Las pruebas de hielo y tejedora se ofrecen una vez por perfil; las salidas anteriores ya las gastaron.
func _reset_trial(used_key: String) -> bool:
	var state := store.read()
	state.active_run = {}
	state[used_key] = false
	return _check(store.write(state), "Se prepara un perfil sin %s." % used_key)

func _test_ice_departure() -> void:
	if not _reset_trial("ice_trial_used") or not _open_campaign(true, 5710, false, true):
		return
	var route = campaign.route
	_check(route.run_progress.get("ice_trial", false) and store.read().get("ice_trial_used", false), "La primera salida guarda la prueba de hielo y consume su activación.")
	if not _open_campaign(true, 5711, false, true):
		return
	_check(campaign.route.run_progress.get("ice_trial", false), "Al reanudar se conserva la prueba.")
	campaign.route.restart()
	await process_frame
	if not _open_campaign(true, 5712, false, true):
		return
	_check(not campaign.route.run_progress.get("ice_trial", false), "La salida siguiente recupera las ofertas normales.")
	campaign.route.restart()
	await process_frame

func _test_weaver_departure() -> void:
	var rng := RandomNumberGenerator.new()
	var seed_value := 100
	rng.seed = seed_value
	while (rng.randi_range(0, Store.MAX_LAYOUT_SEED) & 4) == 0:
		seed_value += 1
		rng.seed = seed_value
	if not _reset_trial("weaver_trial_used") or not _open_campaign(true, seed_value, false, false, true):
		return
	var route = campaign.route
	var index: int = route._grove_guard_index() + 1
	_check((route.layout_seed & 4) != 0 and route.enemies[index].spec.get("weaver", false), "La próxima salida fuerza la tejedora aunque la semilla normalmente no la tenga.")
	var saved: Dictionary = store.read()
	_check(saved.get("weaver_trial_used", false) and saved.active_run.sendero_events.get("weaver_trial", false), "El mismo guardado registra el consumo y conserva la variante.")
	if not _open_campaign(true, seed_value + 1, false, false, true):
		return
	_check(campaign.route.enemies[index].spec.get("weaver", false), "Reanudar mantiene la tejedora.")
	campaign.route.restart()
	await process_frame
	if not _open_campaign(true, seed_value, false, false, true):
		return
	_check(not campaign.route.enemies[index].spec.get("weaver", false), "La siguiente salida vuelve a elegir la variante según la semilla.")
	campaign.route.restart()
	await process_frame

func _check_forest_duo(route, first: int, ranged: int) -> void:
	var jump_before: Dictionary = route.enemies[first].duplicate(true)
	var spit_before: Dictionary = route.enemies[ranged].duplicate(true)
	var walls: Array[Rect2] = route.route_obstacles.duplicate()
	var shots: Array[Dictionary] = route.projectiles.duplicate(true)
	var before: Vector2 = route.player
	var attacker: int = route.next_attacker
	var exploration: bool = route.exploration
	route.exploration = false
	route.route_obstacles.clear()
	var jumper: Dictionary = route.enemies[first]
	var spitter: Dictionary = route.enemies[ranged]
	jumper.position = Vector2(520, 360)
	route.player = jumper.position + Vector2(68, 0)
	route._start_enemy_attack(jumper, first, false)
	_check(jumper.short_leap and jumper.time == route.SLIME_SHORT_LEAP_TELL and route._landing_radius(first) == route.SLIME_SHORT_LEAP_RADIUS,
		"De cerca el saltador avisa con un salto corto y un área menor.")
	route.player = jumper.position + Vector2(128, 0)
	route._start_enemy_attack(jumper, first, false)
	_check(not jumper.short_leap and jumper.time > route.SLIME_SHORT_LEAP_TELL, "A distancia conserva el salto largo.")
	jumper.phase = "air"
	jumper.time = 0.13
	jumper.duration = 0.19
	jumper.from = jumper.position
	jumper.target = jumper.position
	spitter.position = Vector2(700, 350)
	spitter.phase = "chase"
	route.next_attacker = ranged
	var shot_origin: Vector2 = spitter.position
	route._step_enemies(0.04)
	_check(spitter.phase == "spit_tell" and spitter.position == shot_origin and jumper.phase == "air", "El escupidor apunta quieto mientras el saltador todavía va por el aire.")
	route._step_enemies(0.12)
	_check(jumper.phase == "recover" and jumper.time == route.SLIME_LONG_LEAP_RECOVERY and route.projectiles.size() == shots.size(),
		"El salto largo aterriza y queda expuesto antes del disparo.")
	spitter.time = 0.02
	route._step_enemies(0.03)
	route._step_enemies(0.1)
	var movement: Vector2 = spitter.position - shot_origin
	_check(spitter.phase == "recover" and movement.length() > 8.0 and absf(movement.normalized().dot(spitter.shot_direction)) < 0.05,
		"El escupidor se desplaza de lado durante su recuperación.")
	var origin := Vector2(500, 360)
	jumper.position = origin + Vector2(35, 0)
	route.player = origin + Vector2(100, 0)
	var hp_before: int = jumper.hp
	jumper.phase = "air"
	_check(not route._slime_spit_hits_jumper(origin, route.player, Vector2.RIGHT), "El proyectil pasa bajo un saltador en el aire.")
	jumper.phase = "recover"
	route.projectiles.clear()
	route.projectiles.append({"position": origin, "direction": Vector2.RIGHT, "time": 1.0, "slime_spit": true})
	route._step_projectiles(0.35)
	_check(route.projectiles.is_empty() and jumper.phase == "stun" and jumper.hp == hp_before and jumper.position.x > origin.x + 35, "El saltador en tierra intercepta el disparo y retrocede sin perder vida.")
	var old_water: Vector2 = route.fire_water
	route.fire_water = jumper.position
	spitter.position = route.fire_water + Vector2(65, 0)
	route.player = route.fire_water + Vector2(0, 75)
	route._enemy_impact(first)
	_check(route.wet_enemies.has(first) and route.wet_enemies.has(ranged) and route.player_wet_time > 0, "La salpicadura moja fuera del charco incluso si el salto falla.")
	route.fire_water = old_water
	route.wet_enemies.clear()
	route.player_wet_time = 0.0
	route.splash_time = 0.0
	route.enemies[first] = jump_before
	route.enemies[ranged] = spit_before
	route.route_obstacles.assign(walls)
	route.projectiles.assign(shots)
	route.player = before
	route.next_attacker = attacker
	route.exploration = exploration

func _check_weaver(route) -> void:
	var index: int = route._grove_guard_index() + 1
	var enemy: Dictionary = route.enemies[index]
	var original: Dictionary = enemy.duplicate(true)
	var original_player: Vector2 = route.player
	var walls: Array[Rect2] = route.route_obstacles.duplicate()
	_check(bool(enemy.spec.get("weaver", false)) == ((route.layout_seed & 4) == 0 or route.sendero_events.get("weaver_trial", false)), "La tejedora reemplaza al saltador extra en las variantes previstas.")
	route.route_obstacles.clear()
	var attackers := 0
	for ally in route.enemies.size():
		if ally != index and route._enemy_in_zone(ally) and &"damage" in route._enemy_roles(ally):
			attackers += 1
	_check(attackers >= 2 and route._can_add_weaver(route.Zones.GROVE), "La Arboleda reserva dos atacantes además de la tejedora.")
	var roster: Array = route.sendero_enemies.duplicate(true)
	route.sendero_enemies.clear()
	route.sendero_enemies.append({"zone": route.Zones.GROVE, "spitter": true})
	route.sendero_enemies.append({"zone": route.Zones.GROVE, "spitter": false, "weaver": true})
	route.sendero_enemies.append({"zone": route.Zones.STONES, "spitter": true})
	_check(not route._can_add_weaver(route.Zones.GROVE), "Un apoyo o un atacante de otra sala no completan la pareja requerida.")
	route.sendero_enemies.assign(roster)
	route.player = Vector2(400, 440)
	enemy.position = Vector2(300, 440)
	enemy.phase = "chase"
	enemy.time = 0.0
	route._step_weaver(index, 0.1, false)
	_check(enemy.phase == "chase" and route.player.distance_to(enemy.position) > 100, "La tejedora retrocede antes de intentar tejer cerca de Caelan.")
	enemy.position = Vector2(200, 440)
	route._step_weaver(index, 0.1, false)
	_check(enemy.phase == "weave" and route.player.distance_to(enemy.web_from) < 120, "Desde la retaguardia lanza la hebra hacia la pelea.")
	var blocker := Rect2(290, 366, 55, 41)
	route.route_obstacles.append(blocker)
	var lane: Dictionary = route._best_weaver_thread(Vector2(200, 440))
	_check(not lane.is_empty() and not route._path_blocked(lane.from, lane.to, 5.0) and Geometry2D.segment_intersects_segment(route.player, Vector2(200, 440), lane.from, lane.to) != null, "La hebra se ajusta al terreno y cruza el paso hacia la tejedora.")
	route.route_obstacles.clear()
	for y in [245.0, 375.0, 505.0]:
		route.player = Vector2(400, y)
		enemy.position = Vector2(200, y)
		var clear_lane: Dictionary = route._best_weaver_thread(enemy.position)
		if _check(not clear_lane.is_empty(), "La tejedora encuentra una hebra en un paso libre."):
			route._begin_weaver_thread(enemy, clear_lane)
			route._step_weaver(index, 0.75, true)
	_check(route.weaver_threads.size() == 3, "La tejedora puede mantener tres hebras a la vez.")
	var thread: Dictionary = route.weaver_threads[0]
	var middle: Vector2 = (thread.from + thread.to) * 0.5
	var across: Vector2 = (thread.to - thread.from).normalized().orthogonal()
	var jumper_index: int = route._grove_guard_index() - 1
	var jumper: Dictionary = route.enemies[jumper_index]
	var original_jumper: Dictionary = jumper.duplicate(true)
	route._trip_weaver_threads(middle + across * 12, middle - across * 12, jumper_index)
	_check(route.weaver_threads.size() == 2 and jumper.phase == "stun", "Un saltador en tierra rompe una hebra y tropieza sin quitar las demás.")
	thread = route.weaver_threads[0]
	middle = (thread.from + thread.to) * 0.5
	route.player = middle + across * 38
	var original_direction: Vector2 = route.attack_direction
	route.attack_direction = -across
	route._cut_weaver_threads(route.arma.LIGHT_FIRST_REACH, route.arma.LIGHT_FIRST_AIM_THRESHOLD)
	_check(route.weaver_threads.size() == 1, "Un ligero corta la hebra que tiene delante.")
	thread = route.weaver_threads[0]
	middle = (thread.from + thread.to) * 0.5
	route._trip_weaver_threads(middle + across * 12, middle - across * 12, -1)
	_check(route.weaver_threads.is_empty() and route.web_trip_time == route.WEAVER_THREAD_TRIP, "Cruzar una hebra hace tropezar a Caelan.")
	var was_counter: bool = route.counter_style
	var old_stamina: float = route.combat.stamina
	route.counter_style = true
	route.combat.stamina = route.Combat.STAMINA_MAX
	route.player = Vector2(300, 390)
	enemy.position = route.player + Vector2(95, 0)
	enemy.phase = "weaver_tug"
	enemy.shot_direction = Vector2.LEFT
	enemy.time = 0.01
	var hp: int = route.combat.hp
	_check(route._start_parry(), "Caelan puede preparar la parada contra el tirón.")
	route._step_weaver(index, 0.02, true)
	_check(enemy.phase == "stun" and route.combat.hp == hp and route.player.distance_to(enemy.position) < 70.0, "Parar el tirón acerca y aturde a la tejedora.")
	route._clear_parry()
	route.counter_style = was_counter
	route.combat.stamina = old_stamina
	route.web_trip_time = 0.0
	route.enemies[index] = original
	route.enemies[jumper_index] = original_jumper
	route.player = original_player
	route.attack_direction = original_direction
	route.route_obstacles.assign(walls)

func _test_generated() -> void:
	if not _open_campaign():
		return
	var route = campaign.route
	_check_room_populations(route)
	_check_branch_paths(route)
	_check_entry_paths(route)
	var saved: Dictionary = store.read()
	var plan: Dictionary = saved.get("active_run", {}).get("forest_room", {})
	var crossing_plan: Dictionary = saved.get("active_run", {}).get("forest_crossing", {})
	var new_plans: Dictionary = saved.get("active_run", {}).get("sendero_rooms", {})
	var branches: Dictionary = saved.active_run.get("branch_layout", {})
	_check(BranchLayout.validate(branches), "La expedición guarda los planos de Ribera y Linde.")
	if not _check(route.zone == route.Zones.ENTRY and not plan.is_empty() and not crossing_plan.is_empty() and new_plans.size() == 2, "Una expedición nueva guarda las cuatro salas al salir del pueblo."):
		return
	_interact(route._entry_gate())
	_check(route.zone == route.Zones.ENTRY, "La salida está cerrada antes de completar el primer encuentro.")
	var entry_plan: Dictionary = saved.active_run.entry_layout
	var trunk: Rect2 = route._trunk_bounds()
	route.player = Vector2(trunk.end.x + 24.0, trunk.get_center().y)
	route.attack_direction = Vector2.LEFT
	route.attack_heavy = true
	route._resolve_attack()
	_check(route.trunk_broken and store.read().active_run.trunk_broken, "El ataque pesado rompe el tronco generado.")
	if not _open_campaign(true, 440517):
		return
	route = campaign.route
	_check(route.trunk_broken and route._trunk_bounds() == trunk and route.entry_layout == entry_plan, "La entrada recupera el mismo plano y el tronco roto.")
	if not _complete_entry():
		return
	_check(route.run_progress.drops.size() == 3 and route.run_progress.xp == 0, "Derrotar al primer grupo deja tres cristales en el suelo.")
	for drop: Array in route.run_progress.drops.duplicate():
		route.player = Vector2(drop[1], drop[2])
		route._collect_experience()
	_check(route.run_progress.drops.is_empty() and route.run_progress.xp == 3, "Acercarse recoge cada cristal una vez.")
	_interact(route.RIVER_SIGN)
	_check(route.zone == route.Zones.ENTRY, "La ruta nueva pasa por el bosque antes de llegar a la Ribera.")
	store.fail_next_write = true
	_interact(route._entry_gate())
	_check(route.zone == route.Zones.ENTRY and store.read().active_run.zone == route.Zones.ENTRY, "Un fallo de guardado al cambiar de sala conserva la entrada.")
	_interact(route._entry_gate())
	if not _check(route.zone == route.Zones.FOREST, "El primer tramo conduce a la sala generada."):
		return
	route.combat.hp = 20
	_interact(SenderoEvents.CAMP)
	var camp_health := 20 + (roundi(route.combat.max_hp() * SenderoEvents.CAMP_HEAL) if SenderoEvents.camp_has_potion(route.layout_seed) else 0)
	_check(route.combat.hp == camp_health and store.read().active_run.sendero_events.get("camp_used", false), "El campamento concede y guarda la poción o la pista.")
	_interact(SenderoEvents.CAMP)
	_check(route.combat.hp == camp_health, "El campamento solo concede su recompensa una vez.")
	var first: int = route._forest_first_enemy()
	var ranged := first + 1
	if not _check(route._enemy_available(first) and route._enemy_available(ranged) and not route._enemy_available(0), "El claro activa sus propios enemigos."):
		return
	_check(not route._is_spitter(first) and route._is_spitter(ranged), "La sala distingue a su saltador del escupidor.")
	_check_forest_duo(route, first, ranged)
	_check(route._elemental_resistance(ranged, route.ELEMENT_FIRE) == 30 and route._elemental_resistance(first, route.ELEMENT_FIRE) == 0, "El escupidor del primer claro tiene resistencia propia al fuego.")
	var walls: Array = route.route_obstacles.duplicate()
	var river: Vector2 = route._forest_gate(Fork.RIVER)
	var edge: Vector2 = route._forest_gate(Fork.EDGE)
	_check(not walls.is_empty() and river.distance_to(edge) > 90.0, "Los obstáculos y los dos desvíos del plano se aplican en la sala.")
	var broken_state := store.read()
	broken_state.active_run.forest_room.v = 99
	_check(not store.write(broken_state) and store.read().active_run.forest_room == plan, "Un plano de versión desconocida no sustituye al guardado activo.")
	broken_state = store.read()
	broken_state.active_run.branch_layout.river[1] = 6
	_check(not store.write(broken_state) and store.read().active_run.branch_layout == branches, "Un río fuera del mapa no sustituye al guardado.")
	if not _defeat(first):
		return
	_check(store.read().active_run.combat.defeated.has(first), "La baja en la sala se guarda antes de salir.")
	if not _open_campaign(true, 305409):
		return
	route = campaign.route
	_check(route.zone == route.Zones.FOREST and store.read().active_run.forest_room == plan, "Reanudar recupera la misma sala con independencia del azar actual.")
	_check(route.route_obstacles == walls and route._forest_gate(Fork.RIVER) == river and route._forest_gate(Fork.EDGE) == edge, "Colisiones y carteles se conservan al volver a cargar la sala.")
	_check(not route._enemy_available(first) and route._enemy_available(ranged), "El enemigo derrotado no reaparece y el otro sigue disponible.")
	var crystal: Array = route.run_progress.drops[0]
	route.player = Vector2(crystal[1], crystal[2])
	store.fail_next_write = true
	route._collect_experience()
	_check(route.run_progress.xp == 3 and route.run_progress.drops.size() == 1, "Un fallo de guardado devuelve el cristal a su posición.")
	route._collect_experience()
	_check(route.run_progress.xp == 4 and route.run_progress.drops.is_empty() and route.upgrade_pending(), "El cuarto cristal abre la primera elección de nivel.")
	var level_offer: Array = route._current_upgrade_offer()
	if not _open_campaign(true, 19406):
		return
	route = campaign.route
	_check(route.upgrade_pending() and route._current_upgrade_offer() == level_offer, "Reanudar recupera la misma oferta pendiente.")
	store.fail_next_write = true
	_check(not route.choose_upgrade(level_offer[0]) and route._current_upgrade_offer() == level_offer, "Un fallo de guardado permite repetir la misma elección.")
	_check(route.choose_upgrade(level_offer[0]) and not route.upgrade_pending(), "Tomar una mejora por nivel permite volver al combate.")
	_check(route._level_upgrade(level_offer[0]) and store.read().active_run.run_progress.choices == [level_offer[0]], "La mejora elegida queda activa y guardada.")
	route.quiet_time = 0.0
	_interact(river)
	_check(route.zone == route.Zones.FOREST, "El paso del tronco espera a que termine el combate.")
	route._step_exploration(route.COMBAT_END_DELAY + 0.1)
	_interact(edge)
	_check(route.zone == route.Zones.FOREST, "La bifurcación queda después del paso del tronco.")
	store.fail_next_write = true
	_interact(river)
	_check(route.zone == route.Zones.FOREST and route.route_obstacles == walls, "Un fallo de guardado conserva el claro y sus colisiones.")
	_interact(river)
	if not _check(route.zone == route.Zones.GROVE, "El claro conduce a la Arboleda."):
		return
	var natural_bud: Vector2 = route.sap_bud
	_check(route._sap_bud_active() == ((route.layout_seed & 2) == 0), "La semilla determina si hay brote en la Arboleda.")
	var spitter_index: int = route._grove_guard_index()
	var jumper_index := spitter_index - 1
	var jumper: Dictionary = route.enemies[jumper_index]
	var spitter: Dictionary = route.enemies[spitter_index]
	var outside: Dictionary = route.enemies[spitter_index + 1]
	route.sap_bud = Vector2(420, 200)
	var positions := [jumper.position, spitter.position, outside.position]
	jumper.position = route.sap_bud + Vector2(70, 0)
	spitter.position = route.sap_bud + Vector2(0, 70)
	outside.position = route.sap_bud + Vector2(route.SAP_PULSE_RADIUS + 20, 0)
	jumper.hp = 20
	spitter.hp = 38
	outside.hp = 20
	route.quiet_time = 0.0
	route._step_sap_bud(route.SAP_PULSE_FIRST_DELAY - 0.1)
	_check(jumper.hp == 20, "El brote espera antes del primer pulso.")
	route._step_sap_bud(0.11)
	_check(jumper.hp == 27 and spitter.hp == 40 and outside.hp == 20, "El pulso cura el 20 % de vida máxima, con tope y dentro del radio.")
	_check(route._sap_speed(jumper_index) == 1.30 and route._sap_speed(spitter_index) == 1.30 and route._sap_speed(spitter_index + 1) == 1.0, "El mismo pulso acelera a ambos enemigos cercanos.")
	var start: Vector2 = jumper.position
	var goal := start + Vector2(0, 50)
	route._move_enemy(jumper_index, goal, 0.1, false)
	var sped_distance := start.distance_to(jumper.position)
	jumper.position = start
	route._step_sap_bud(route.SAP_HASTE_DURATION)
	route._move_enemy(jumper_index, goal, 0.1, false)
	_check(is_equal_approx(sped_distance, start.distance_to(jumper.position) * 1.30), "La savia acelera el movimiento real un 30 %.")
	jumper.position = start
	_check(route._sap_speed(jumper_index) == 1.0 and jumper.hp == 27, "La aceleración termina antes del próximo pulso.")
	route._step_sap_bud(route.SAP_PULSE_INTERVAL - route.SAP_HASTE_DURATION)
	_check(jumper.hp == 34, "El brote vuelve a curar después del intervalo.")
	jumper.position = positions[0]
	spitter.position = positions[1]
	outside.position = positions[2]
	for enemy: Dictionary in [jumper, spitter, outside]:
		enemy.hp = enemy.spec.hp
	route.sap_haste.clear()
	route.quiet_time = route.COMBAT_END_DELAY
	var grove_walls: Array[Rect2] = route.route_obstacles.duplicate()
	route.route_obstacles.clear()
	route.sap_bud = Vector2(104, 130)
	route.player = Vector2(74, 130)
	route.attack_direction = Vector2.RIGHT
	route.attack_heavy = true
	route._step_sap_bud(0.05)
	_check(route.sap_bud.x > 104 and route.sap_bud_flee_time > 0, "El brote huye al acercarse Caelan.")
	route._resolve_attack()
	_check(route._sap_bud_active(), "Un pesado durante la huida no derrota al brote.")
	for tick in 20:
		route._step_sap_bud(0.1)
	var resting_at: Vector2 = route.sap_bud
	route._step_sap_bud(0.1)
	_check(route.sap_bud_rest_time > 0 and route.sap_bud == resting_at, "El brote agotado se detiene.")
	route.player = resting_at - Vector2(30, 0)
	route.attack_heavy = false
	route._resolve_attack()
	_check(not route._sap_bud_active() and store.read().active_run.get("sendero_events", {}).get("sap_bud_broken", false), "Un ligero derrota al brote agotado y el guardado conserva la derrota.")
	route.route_obstacles.assign(grove_walls)
	route.sap_bud = natural_bud
	_check_weaver(route)
	var shortcut: Rect2 = route._trunk_bounds()
	var approach := shortcut.get_center()
	var west := Vector2(shortcut.position.x - 24, approach.y)
	var east := Vector2(shortcut.end.x + 24, approach.y)
	var cache := ForestRoom.grove_cache(new_plans[route.Zones.GROVE])
	_check(route._path_blocked(west, east, route.PLAYER_RADIUS), "El tronco bloquea el paso directo.")
	_interact(cache)
	_check(not route.grove_cache_found, "El escupidor vivo protege el alijo.")
	route.player = west
	route.attack_direction = Vector2.RIGHT
	route.attack_heavy = true
	route._resolve_attack()
	_check(route.grove_trunk_broken and not route._path_blocked(west, east, route.PLAYER_RADIUS), "El golpe pesado abre el atajo con las colisiones activas.")
	var guard_index: int = route._grove_guard_index()
	if not _defeat(guard_index):
		return
	_check(route.enemies[guard_index + 1].alert, "El enemigo adicional entra en combate al atacar al escupidor.")
	if not _defeat(guard_index - 1) or not _defeat(guard_index + 1):
		return
	var second_guard: int = route._second_spitter_index(route.Zones.GROVE)
	if second_guard >= 0 and not _defeat(second_guard):
		return
	route._step_exploration(route.COMBAT_END_DELAY + 0.1)
	_interact(cache)
	_check(route.grove_cache_found and store.read().active_run.get("grove_cache_found", false), "El alijo concede y guarda el Filo de raíz.")
	if not _open_campaign(true, 27781):
		return
	route = campaign.route
	_check(route.zone == route.Zones.GROVE and route.grove_cache_found and route.grove_trunk_broken and not route._path_blocked(west, east, route.PLAYER_RADIUS), "La reanudación conserva la recompensa y el atajo.")
	_interact(route._forest_gate(Fork.RIVER))
	if not _check(route.zone == route.Zones.CROSSING, "La Arboleda conduce al paso del tronco."):
		return
	var crossing_enemy: int = route._crossing_enemy()
	_check(route._enemy_available(crossing_enemy) and route._is_spitter(crossing_enemy) and not route._enemy_available(ranged), "El paso activa su propio escupidor.")
	var crossing_walls: Array = route.route_obstacles.duplicate()
	if not _defeat(crossing_enemy) or not _open_campaign(true, 37523):
		return
	route = campaign.route
	_check(route.zone == route.Zones.CROSSING and route.route_obstacles == crossing_walls and not route._enemy_available(crossing_enemy), "Reanudar conserva el tronco y el enemigo derrotado.")
	_interact(route._forest_gate(Fork.RIVER))
	if not _check(route.zone == route.Zones.STONES, "El paso lleva al Claro de los mojones antes de la bifurcación."):
		return
	_interact(SenderoEvents.NICHE)
	_check(not route.sendero_events.get("niche_used", false), "El nicho permanece cerrado hasta acertar el pulso.")
	route.player = SenderoEvents.MOJON - Vector2(48, 0)
	route.aim = Vector2.RIGHT
	route.combat.mana = 50
	_check(route._start_pulse() and route.sendero_events.get("mojon_open", false), "El pulso abre el nicho del Sendero.")
	_interact(SenderoEvents.NICHE)
	_check(route.combat.mana == 70.0 and store.read().active_run.sendero_events.get("niche_used", false), "El nicho recupera el maná y guarda su uso.")
	_interact(SenderoEvents.NICHE)
	_check(route.combat.mana == 70.0, "El nicho solo entrega su savia una vez.")
	_interact(route._forest_gate(Fork.EDGE))
	if not _check(route.zone == route.Zones.EDGE and route.branch == Fork.EDGE, "Fuera de combate se puede tomar un desvío con un enemigo vivo."):
		return
	saved = store.read()
	_check(saved.active_run.forest_room == plan and saved.active_run.forest_crossing == crossing_plan and saved.active_run.sendero_rooms == new_plans and saved.active_run.combat.defeated.has(first) and not saved.active_run.combat.defeated.has(ranged), "Los cuatro planos y sus encuentros se conservan al bifurcar.")
	var edge_walls: Array = route.route_obstacles.duplicate()
	var edge_spawn: Vector2 = route.enemies[Fork.EDGE_ENEMY].home
	if not _open_campaign(true, 24619):
		return
	route = campaign.route
	_check(route.zone == route.Zones.EDGE and route.route_obstacles == edge_walls and route.enemies[Fork.EDGE_ENEMY].home == edge_spawn, "Linde recupera sus rocas y la misma posición del encuentro.")
	# Retomar la misma semilla desde antes de elegir el desvío permite recorrer Ribera.
	saved.active_run.zone = route.Zones.STONES
	saved.active_run.branch = ""
	saved.active_run.checkpoint = [120, 390]
	if not _check(store.write(saved) and _open_campaign(), "Se recupera la bifurcación para probar Ribera."):
		return
	route = campaign.route
	_interact(route._forest_gate(Fork.RIVER))
	if not _check(route.zone == route.Zones.RIVER, "El recorrido conduce a la Ribera generada."):
		return
	var spring: Vector2 = route.spring_position()
	var river_walls: Array = route.route_obstacles.duplicate()
	if route._spring_guarded():
		_interact(spring)
		_check(not route.spring_open, "La fuente vigilada espera a que caiga el slime.")
		if not _defeat(route._sendero_first_enemy() + route.Zones.SENDERO_EXTRA_ZONES.find(route.Zones.RIVER)):
			return
		route._step_exploration(route.COMBAT_END_DELAY + 0.1)
	_interact(spring)
	_check(route.spring_open and route.choose_spring(Fork.HEALTH), "La fuente generada sigue ofreciendo su recompensa.")
	if not _open_campaign(true, 5823):
		return
	route = campaign.route
	_check(route.spring_position() == spring and route.route_obstacles == river_walls and route.spring_choice == Fork.HEALTH, "Ribera recupera su cauce, su fuente y la elección de savia.")
	var river_state := store.read()
	var ruins: Vector2 = route._ruins_gate()
	_check(ruins != route.Zones.TRIAL_GATE, "La entrada generada de las Ruinas tiene su propia posición.")
	_interact(ruins)
	_check(route.zone == route.Zones.TRIAL, "El cartel generado conduce a las Ruinas originales.")
	if not _check(store.write(river_state) and _open_campaign(), "Se retoma Ribera para comprobar la salida directa."):
		return
	route = campaign.route
	_interact(route.Zones.NEXT_GATE)
	_check(route.zone == route.Zones.THRESHOLD, "La expedición puede seguir hasta el Umbral.")
	_interact(route.EXTRACTION_POINT)
	await process_frame
	_check(campaign.route == null and store.read().active_run.is_empty(), "Todavía se puede extraer después del tramo generado.")

func _test_one_room_route() -> void:
	if not _open_campaign():
		return
	var saved := store.read()
	saved.active_run.erase("run_progress")
	saved.active_run.erase("sendero_events")
	saved.active_run.erase("entry_layout")
	saved.active_run.erase("branch_layout")
	saved.active_run.erase("sendero_rooms")
	# Un guardado anterior al Paso no tenía su enemigo ni los añadidos del Sendero.
	saved.active_run.enemy_health.resize(campaign.route._crossing_enemy())
	saved.active_run.erase("forest_crossing")
	if not _check(store.write(saved) and _open_campaign(), "El guardado con un solo claro todavía se puede reanudar."):
		return
	var route = campaign.route
	if not _complete_entry():
		return
	_interact(route.Zones.FOREST_GATE)
	_check(route.zone == route.Zones.FOREST and route.forest_crossing.is_empty(), "El claro original conserva su plano y sus dos salidas.")
	_interact(route._forest_gate(Fork.RIVER))
	_check(route.zone == route.Zones.RIVER, "El claro original sigue llevando directamente a la Ribera.")

func _test_previous_route() -> void:
	if not _open_campaign(false):
		return
	var route = campaign.route
	var saved: Dictionary = store.read()
	_check(route.forest_room.is_empty() and not saved.active_run.has("forest_room"), "Una salida con el formato anterior sigue siendo válida.")
	if not _open_campaign(true):
		return
	route = campaign.route
	_check(route.forest_room.is_empty(), "Reanudar el formato antiguo no inserta una sala en una salida en curso.")
	if not _complete_entry():
		return
	_interact(route.RIVER_SIGN)
	_check(route.zone == route.Zones.RIVER and route.branch == Fork.RIVER, "La salida antigua conserva el acceso directo a la Ribera.")

func _test_enemy_prototypes() -> void:
	var cleared := store.read()
	cleared.active_run = {}
	# Con parejas de escupidores la garza ya no es el último enemigo de la lista.
	if not store.write(cleared) or not _open_campaign(true, 7401, true, false, false, true, true):
		_check(false, "Se puede abrir una expedición con los prototipos.")
		return
	if not _complete_entry():
		return
	var route = campaign.route
	var shooter_index: int = route._crossing_enemy()
	var beetle_index: int = route._sendero_first_enemy() + route.Zones.SENDERO_EXTRA_ZONES.find(route.Zones.CROSSING)
	var heron_index: int = route.enemies.find_custom(func(enemy: Dictionary) -> bool: return enemy.kind == &"heron")
	var crossing_plan: Dictionary = route.forest_crossing.duplicate(true)
	_check(int(crossing_plan.v) == ForestRoom.DUO_CROSSING_VERSION and ForestRoom.validate(crossing_plan, true, true), "El pueblo genera un Paso con dos accesos para el dúo.")
	_check(route.enemies[beetle_index].home == ForestRoom.extra_spawn(crossing_plan), "El escarabajo ocupa el puesto reservado por el plano.")
	_check(route.enemies[beetle_index].spec.get("prototype") == &"beetle" and route.enemies[heron_index].spec.get("prototype") == &"heron", "Los dos prototipos se incluyen al salir del pueblo.")
	route.weapon = "spear"
	route.arma.tips[0] = {"count": 3, "time": 6.0}
	_check(route._enter_zone(route.Zones.FOREST) and route.arma.tips.is_empty(), "Al cambiar de sala se pierden las puntas clavadas.")
	route.weapon = "sword"
	if not _check(route._enter_zone(route.Zones.GROVE) and route._enter_zone(route.Zones.CROSSING), "Se llega al escarabajo por el recorrido normal."):
		return
	_check(route._enemy_available(beetle_index) and route._enemy_available(shooter_index) and route._is_spitter(shooter_index), "El escarabajo y el escupidor comparten el Paso del tronco.")
	_check(route._sap_bud_active() == ((route.layout_seed & 1) == 1), "El brote se suma al dúo solo en el claro abierto.")
	route.route_obstacles.clear()
	var beetle: Dictionary = route.enemies[beetle_index]
	var spitter: Dictionary = route.enemies[shooter_index]
	_check(beetle.hp == 42, "El escarabajo del Paso aparece con 42 de vida.")
	var saved_beetle := beetle.duplicate(true)
	var saved_spitter := spitter.duplicate(true)
	route.exploration = false
	route.player = Vector2(356, 450)
	beetle.position = Vector2(452, 450)
	beetle.phase = "beetle_guard"
	beetle.facing = Vector2.LEFT
	beetle.time = 1.1
	spitter.position = Vector2(513, 450)
	spitter.phase = "chase"
	var original_bud: Vector2 = route.sap_bud
	route.sap_bud = Vector2(388, 490)
	route._step_sap_bud(0.05)
	_check(not route.sap_escape_path.is_empty(), "El brote encuentra refugio detrás del escarabajo.")
	if not route.sap_escape_path.is_empty():
		var refuge: Vector2 = route.sap_escape_path[-1]
		_check(refuge.x > beetle.position.x, "El escarabajo queda entre el refugio y el jugador.")
		route.player = Vector2(500, 350)
		for frame in 100:
			route._step_sap_bud(1.0 / 60.0)
		_check(route.sap_bud.is_equal_approx(refuge) and route.sap_bud_rest_time > 0, "Aunque Caelan cambie de flanco, el brote llega al refugio elegido y descansa.")
	route.sap_bud = original_bud
	route.sap_bud_rest_time = 0.0
	route.player = Vector2(356, 450)
	var spacing: Vector2 = spitter.position - beetle.position
	for frame in 28:
		var withdrawal: Vector2 = Vector2.LEFT * route.PLAYER_SPEED / 60.0 if frame < 16 else Vector2.ZERO
		route.player += withdrawal
		route._step_enemies(1.0 / 60.0, withdrawal)
	_check(beetle.position.x > 461 and (spitter.position - beetle.position).is_equal_approx(spacing), "Al retroceder Caelan el escarabajo y el escupidor se repliegan juntos.")
	var position_before_stun: Vector2 = beetle.position
	beetle.phase = "stun"
	beetle.time = 0.6
	_check(not route._step_crossing_retreat(0.02, Vector2.LEFT) and beetle.position == position_before_stun and route.formation_retreat_left.is_zero_approx(), "Aturdir al escarabajo cancela el repliegue.")
	route.exploration = true
	route.enemies[beetle_index] = saved_beetle
	route.enemies[shooter_index] = saved_spitter
	beetle = saved_beetle
	spitter = saved_spitter
	route.player = Vector2(370, 450)
	beetle.position = Vector2(430, 450)
	spitter.position = Vector2(494, 450)
	beetle.phase = "chase"
	route._step_beetle(beetle_index, 0.01, false)
	_check(beetle.phase == "beetle_guard" and not route._beetle_guard_blocking(shooter_index, route.player).is_empty(), "El escarabajo planta las placas al interponerse.")
	_check(route._slime_spit_hits_jumper(spitter.position, route.player, Vector2.LEFT) and beetle.phase == "beetle_guard", "Las placas interceptan un escupitajo.")
	var spitter_hp: int = spitter.hp
	route.player = Vector2(422, 450)
	route.attack_direction = Vector2.RIGHT
	route.attack_heavy = false
	route._resolve_attack()
	_check(spitter.hp == spitter_hp and beetle.hp == 42, "Las placas bloquean el ligero frontal para ambos enemigos.")
	route.attack_heavy = true
	for phase in ["idle", "chase", "beetle_guard", "beetle_tell", "recover", "stun"]:
		beetle.phase = phase
		route._resolve_attack()
		_check(spitter.hp == spitter_hp and beetle.hp == 42 and beetle.phase == phase and beetle.position == Vector2(430, 450), "Las placas bloquean el pesado y conservan la cobertura en %s." % phase)
	beetle.phase = "chase"
	route.aim = Vector2.RIGHT
	route.run_progress.choices.append(route.Upgrade.WATER_PULSE)
	_check(route._start_pulse() and not route.wet_enemies.has(beetle_index) and not route.wet_enemies.has(shooter_index), "La guardia frontal bloquea el Pulso de marea para ambos.")
	route.run_progress.choices.erase(route.Upgrade.WATER_PULSE)
	route.pulse_time = 0.0
	route.attack_heavy = false
	route.player = Vector2(430, 392)
	route.attack_direction = Vector2.DOWN
	route._resolve_attack()
	_check(beetle.hp == 42 - route.arma.LIGHT_FIRST_DAMAGE, "El escarabajo recibe daño por el flanco mientras se mueve.")
	beetle.hp = 42
	beetle.position = Vector2(430, 450)
	route.player = Vector2(494, 392)
	route.attack_direction = Vector2.DOWN
	route._resolve_attack()
	_check(spitter.hp == spitter_hp - route.arma.LIGHT_FIRST_DAMAGE, "Desde el flanco el ligero alcanza directamente al escupidor.")
	spitter.hp = spitter_hp
	spitter.position = Vector2(494, 450)
	route.player = Vector2(370, 450)
	route.attack_direction = Vector2.RIGHT
	route._begin_beetle_headbutt(beetle)
	var headbutt_time: float = beetle.time
	var health_before_spit: int = beetle.hp
	_check(route._slime_spit_hits_jumper(spitter.position, route.player, Vector2.LEFT) and beetle.phase == "beetle_tell" and beetle.time == headbutt_time and beetle.hp == health_before_spit, "La coraza intercepta el escupitajo sin que el cabezazo se interrumpa.")
	var beetle_hp: int = route.combat.hp
	_check(route._start_parry(), "Caelan puede parar el cabezazo.")
	route._step_beetle(beetle_index, 0.57, false)
	_check(beetle.phase == "stun" and route.combat.hp == beetle_hp, "Parar el cabezazo aturde al escarabajo.")
	route.attack_heavy = true
	route._resolve_attack()
	_check(beetle.hp == 42, "El escarabajo aún bloquea de frente después del parry.")
	beetle.position = Vector2(430, 450)
	route.player = Vector2(430, 392)
	route.attack_direction = Vector2.DOWN
	route._resolve_attack()
	beetle.position = Vector2(430, 450)
	route.attack_heavy = false
	route._resolve_attack()
	_check(beetle.hp == 2, "Sin mejoras, un pesado y un ligero dejan al escarabajo a 2 de vida.")
	beetle.position = Vector2(430, 450)
	beetle.hp = 42
	route.grove_cache_found = true
	route.attack_heavy = true
	route._resolve_attack()
	beetle.position = Vector2(430, 450)
	route.attack_heavy = false
	route._resolve_attack()
	_check(beetle.hp == 0, "El Filo de raíz permite abatir al escarabajo con pesado y ligero.")
	route.grove_cache_found = false
	if not _check(route._enter_zone(route.Zones.STONES) and route._choose_branch(Fork.RIVER), "Se llega a la garza al elegir Ribera."):
		return
	_check(route._enemy_available(heron_index) and not route._path_blocked(route.enemies[heron_index].position, route.enemies[heron_index].position, route.ENEMY_RADIUS), "La garza aparece en terreno transitable de Ribera.")
	if not _open_campaign():
		return
	route = campaign.route
	_check(route.zone == route.Zones.RIVER and route._enemy_available(heron_index), "Guardar y reanudar conserva ambos prototipos.")
	_check(JSON.stringify(route.forest_crossing, "", true, true) == JSON.stringify(JSON.parse_string(JSON.stringify(crossing_plan)), "", true, true), "Reanudar conserva la geometría y los puestos del Paso.")
	route.route_obstacles.clear()
	route.player = Vector2(480, 400)
	var heron: Dictionary = route.enemies[heron_index]
	heron.position = Vector2(380, 400)
	heron.phase = "chase"
	route._step_heron(heron_index, 0.01, false)
	_check(heron.phase == "heron_tell" and heron.facing == Vector2.RIGHT, "La garza fija la dirección del picotazo.")
	route.player += Vector2(0, 70)
	route._step_heron(heron_index, 0.8, false)
	var hp: int = route.combat.hp
	route._step_heron(heron_index, 0.17, false)
	_check(heron.phase == "recover" and route.combat.hp == hp, "Salir de la línea evita el picotazo y deja a la garza expuesta.")
	route.player = Vector2(480, 400)
	heron.position = Vector2(380, 400)
	heron.phase = "heron_tell"
	heron.time = 0.01
	route._step_heron(heron_index, 0.02, false)
	_check(route._start_parry(), "El picotazo admite el parry normal.")
	route._step_heron(heron_index, 0.17, false)
	_check(heron.phase == "stun" and route.combat.hp == hp, "El parry detiene el picotazo y aturde a la garza.")
	var gap := BranchLayout.river_gap(route.branch_layout.river).get_center()
	var jumper_index: int = route._sendero_first_enemy() + route.Zones.SENDERO_EXTRA_ZONES.find(route.Zones.RIVER)
	route.enemies[jumper_index].position = gap
	heron.position = gap - Vector2(100, 0)
	heron.phase = "idle"
	route.player = heron.position + Vector2(0, -125)
	route._enemy_impact(jumper_index)
	route._step_heron(heron_index, 0.02, true)
	route._step_heron(heron_index, 0.02, false)
	_check(heron.phase == "heron_tell" and heron.facing == Vector2.RIGHT, "El aterrizaje en el cruce atrae el picotazo aunque Caelan esté a otro lado.")

func _test_paired_spitters() -> void:
	var cleared := store.read()
	cleared.active_run = {}
	var rng := RandomNumberGenerator.new()
	var seed_value := 391027
	rng.seed = seed_value
	while (rng.randi_range(0, Store.MAX_LAYOUT_SEED) & 1) == 0:
		seed_value += 1
		rng.seed = seed_value
	if not store.write(cleared) or not _open_campaign(true, seed_value, false, false, false, true, true) or not _complete_entry():
		return
	var route = campaign.route
	route.weapon = "mace"
	route.arma.mace_stored_charge = 0.5
	if not _check(route._enter_zone(route.Zones.FOREST), "Se guarda el encuentro con dos escupidores al entrar en el claro."):
		return
	_check(route.arma.mace_stored_charge == 0.0, "Mazo: la carga del Guardián se pierde al cambiar de sala.")
	route.weapon = "sword"
	var first: int = route._forest_first_enemy() + 1
	var second: int = route._second_spitter_index(route.Zones.FOREST)
	var home: Vector2 = route.enemies[second].home
	_check(route._is_spitter(first) and route._is_spitter(second) and home.distance_to(route.enemies[first].home) >= 56.0, "Los escupidores ocupan dos puestos distintos.")
	var spitters := 0
	for enemy in route.enemies:
		spitters += int(enemy.kind == route.KIND_SPITTER)
		_check(route.ENEMY_ROLES.has(enemy.kind), "Cada enemigo guarda un tipo con rol: %s." % enemy.kind)
	_check(spitters == route.paired_spitter_rooms.size() * 2, "Cada sala con pareja guarda dos enemigos de tipo escupidor.")
	route.route_obstacles.clear()
	route.exploration = false
	route.player = Vector2(550, 320)
	route.enemies[first].position = Vector2(730, 290)
	route.enemies[second].position = Vector2(730, 360)
	route.enemies[first].phase = "chase"
	route.enemies[second].phase = "chase"
	route._step_enemies(1.0 / 60.0)
	route._step_enemies(route.SPIT_TELL + 0.01)
	route._step_enemies(1.0 / 60.0)
	_check(route.enemies[second].phase == "spit_tell" and not route.projectiles.is_empty(), "El segundo escupidor anuncia su tiro durante la recuperación del primero.")
	if not _defeat(second) or not _open_campaign():
		return
	route = campaign.route
	_check(route.combat.defeated.has(second) and route._enemy_available(first) and route.enemies[second].home.is_equal_approx(home), "Reanudar conserva la baja y los puestos de ambos escupidores.")
	if not _check(route._enter_zone(route.Zones.GROVE) and route._enter_zone(route.Zones.CROSSING), "La ruta abre el Paso con dos escupidores."):
		return
	var first_shot: Vector2 = route.enemies[route._crossing_enemy()].home
	var second_shot: Vector2 = route.enemies[route._second_spitter_index(route.Zones.CROSSING)].home
	var trunk: Array = route.forest_crossing.covers[0]
	var passage := Vector2(float(trunk[0]) + 18.0, second_shot.y)
	_check(not route._path_blocked(second_shot, passage, route.SPIT_RADIUS) and route._path_blocked(first_shot, passage, route.SPIT_RADIUS), "El rodeo deja un tirador a la vista y el tronco tapa al otro.")
	route.route_obstacles.clear()
	var shooter: int = route._crossing_enemy()
	route.player = first_shot - Vector2(271, 0)
	route._step_detection(shooter, route.DETECTION_TIME)
	_check(not route.enemies[shooter].alert, "A 271 unidades el enemigo aún no detecta a Caelan.")
	route.player.x += 2
	route._step_detection(shooter, route.DETECTION_TIME)
	_check(route.enemies[shooter].alert, "A 269 unidades el enemigo ya detecta a Caelan.")
	_check_slope_pair(route)

# Las Laderas también reciben un segundo escupidor junto al Centinela en las expediciones nuevas.
func _check_slope_pair(route) -> void:
	route.zone = route.Zones.SLOPE
	route._configure_zone()
	route._place_second_spitter()
	var spitter: int = route._slope_first_enemy()
	var second: int = route._second_spitter_index(route.Zones.SLOPE)
	if not _check(second >= 0 and route._is_spitter(spitter) and route._is_stone_sentinel(spitter + 1), "Las Laderas guardan su escupidor, el Centinela y la pareja."):
		return
	var home: Vector2 = route.enemies[second].home
	_check(route._enemy_in_zone(second) and route._is_spitter(second), "El segundo escupidor pertenece a las Laderas.")
	_check(not route._path_blocked(home, home, route.ENEMY_RADIUS) and home.distance_to(route.enemies[spitter].home) >= 56.0, "El segundo escupidor de las Laderas ocupa un puesto libre y distinto.")

func _run() -> void:
	if not OS.get_cmdline_user_args().has("--test-mode"):
		push_error("Ejecutar con -- --test-mode para aislar la partida.")
		quit(1)
		return
	await _test_generated()
	if failures == 0:
		await _test_abandon_and_depart()
		await _test_counter_departure()
		await _test_ice_departure()
		await _test_weaver_departure()
		_test_previous_route()
		var cleared := store.read()
		cleared.active_run = {}
		if _check(store.write(cleared), "Se prepara un guardado de prueba independiente."):
			_test_one_room_route()
	if failures == 0:
		_test_enemy_prototypes()
	if failures == 0:
		_test_paired_spitters()
	for suffix in ["", ".tmp", ".bak"]:
		var filename: String = store.path() + suffix
		if FileAccess.file_exists(filename):
			DirAccess.remove_absolute(filename)
	print("Sala procedural del Sendero: %d comprobaciones, %d fallos." % [checks, failures])
	quit(1 if failures else 0)
