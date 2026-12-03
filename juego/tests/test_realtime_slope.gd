extends SceneTree

const Campaign = preload("res://realtime/campaign.tscn")
const Store = preload("res://realtime/expedition_store.gd")
const Zones = preload("res://realtime/route_zones.gd")
const Layout = preload("res://realtime/route_layout.gd")
const Fork = preload("res://realtime/route_fork.gd")

class TestStore extends Store:
	var fail_next_write := false
	var writes := 0

	func path() -> String:
		return "user://soulwake_realtime_slope_test_%d.json" % OS.get_process_id()

	func write(state: Dictionary) -> bool:
		writes += 1
		if fail_next_write:
			fail_next_write = false
			last_error = "Escritura de prueba interrumpida."
			return false
		return super.write(state)

var store := TestStore.new()
var campaign
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, detail: String) -> bool:
	checks += 1
	if not condition:
		failures += 1
		push_error(detail)
	return condition

func _open_campaign(allow_practice: bool = false) -> void:
	if is_instance_valid(campaign):
		root.remove_child(campaign)
		campaign.queue_free()
	campaign = Campaign.instantiate()
	campaign.generate_sendero = false
	campaign.store = store
	campaign.slope_test_visible = allow_practice
	campaign.ascent_in_expeditions = true  # estas pruebas cubren las Laderas, apartadas del juego por ahora
	root.add_child(campaign)

func _depart() -> bool:
	campaign.depart_button.pressed.emit()
	if not _check(is_instance_valid(campaign.route), "El pueblo inicia o reanuda la expedición."):
		return false
	campaign.route.set_physics_process(false)
	return true

func _interact(position_at: Vector2) -> void:
	campaign.route.player = position_at
	var event := InputEventAction.new()
	event.action = "exit_route"
	event.pressed = true
	campaign.route._unhandled_input(event)

func _defeat(index: int) -> void:
	var route = campaign.route
	route.enemies[index].hp = 1
	route.player = route.enemies[index].position - Vector2(56, 0)
	route.attack_direction = Vector2.RIGHT
	route.attack_heavy = false
	route._resolve_attack()

func _settle() -> void:
	var route = campaign.route
	route._step_exploration(route.COMBAT_END_DELAY + 0.1)

func _walk_to_guardian(via_ruins: bool = false, via_mixed_linde: bool = false) -> bool:
	if not _depart():
		return false
	var route = campaign.route
	if not _check(route.zone == Zones.ENTRY and route.ascent_enabled, "Una expedición normal empieza en el Sendero y habilita el ascenso."):
		return false
	_defeat(0)
	_defeat(1)
	route.choose_upgrade(route.upgrade_offer[0])
	_settle()
	if via_mixed_linde:
		_interact(route.EDGE_SIGN)
		if not _check(route.zone == Zones.EDGE and route.mixed_linde, "La semilla de prueba abre el claro disputado."):
			return false
		_defeat(Fork.EDGE_ENEMY)
		_defeat(route.MIXED_JUMPER)
		_settle()
	else:
		_interact(route.RIVER_SIGN)
	if via_ruins:
		_interact(Zones.TRIAL_GATE)
		if not _check(route.zone == Zones.TRIAL, "La expedición todavía puede tomar el desvío de las Ruinas."):
			return false
		var first: int = route._trial_first_enemy()
		_defeat(first)
		_defeat(first + 1)
		route.choose_upgrade(route._current_upgrade_offer()[0])
		_settle()
	_interact(Zones.NEXT_GATE)
	return _check(route.zone == Zones.THRESHOLD, "El Sendero conduce al Umbral del guardián.")

func _test_threshold() -> void:
	if not _walk_to_guardian():
		return
	var route = campaign.route
	_interact(Zones.ASCENT_GATE)
	_check(route.zone == Zones.THRESHOLD, "La subida permanece cerrada mientras vive el guardián.")
	var forged: Dictionary = store.read()
	forged.active_run.zone = Zones.SLOPE
	_check(not store.write(forged), "El guardado rechaza una Ladera sin derrota del guardián.")
	_defeat(route.BOSS_INDEX)
	if not _check(is_instance_valid(campaign.route) and route.combat.status == "active", "Vencer al guardián deja la expedición en curso."):
		return
	var saved: Dictionary = store.read()
	_check(route.cargo_count() == 2 and saved.bank == 0 and saved.active_run.get("enemy_health", [1, 1, 1, 1])[route.BOSS_INDEX] == 0, "La madera del guardián queda en riesgo y su derrota se guarda.")
	_open_campaign()
	if not _depart():
		return
	route = campaign.route
	_check(route.zone == Zones.THRESHOLD and not route._enemy_available(route.BOSS_INDEX), "Reanudar en el Umbral conserva la derrota del guardián.")
	_settle()
	_interact(route.EXTRACTION_POINT)
	await process_frame
	saved = store.read()
	_check(campaign.route == null and saved.bank == 2 and saved.last_result == {"outcome": "won", "wood": 2}, "Extraer desde el Umbral conserva la victoria y deposita dos maderas.")

func _test_full_ascent() -> void:
	if not _walk_to_guardian(true):
		return
	var route = campaign.route
	var first_upgrade: String = route.run_upgrade
	var second_upgrade: String = route.second_upgrade
	_check(not first_upgrade.is_empty() and not second_upgrade.is_empty(), "La prueba llega al Umbral con dos mejoras.")
	_interact(route.ALTAR_POINT)
	_check(route.accept_altar_pact(), "La ruta admite el pacto del Umbral antes de subir.")
	route.combat.hp = 22
	route.combat.mana = 51
	route.combat.stamina = 57
	route.combat.potions = 1
	_defeat(route.BOSS_INDEX)
	_settle()
	var before_ascent: Dictionary = route.combat.snapshot()
	store.fail_next_write = true
	_interact(Zones.ASCENT_GATE)
	_check(route.zone == Zones.THRESHOLD and store.read().active_run.zone == Zones.THRESHOLD, "Un fallo al guardar deja la expedición en el Umbral.")
	_interact(Zones.ASCENT_GATE)
	if not _check(route.zone == Zones.SLOPE, "La salida del Umbral permite subir tras vencer al guardián."):
		return
	_check(route.combat.snapshot() == before_ascent and route.cargo_count() == 2, "Subir conserva vida, maná, estamina, pociones, pacto y madera en riesgo.")
	var first: int = route._slope_first_enemy()
	_check(route._enemy_available(first) and route._enemy_available(first + 1), "La Ladera activa su propio encuentro.")
	_defeat(first)
	_check(route.cargo_count() == 2, "Vencer a un solo enemigo de las Laderas conserva las dos maderas anteriores.")
	_open_campaign()
	if not _depart():
		return
	route = campaign.route
	if not _check(route.zone == Zones.SLOPE, "Reanudar vuelve a las Laderas."):
		return
	_check(not route._enemy_available(first) and route._enemy_available(first + 1), "Reanudar conserva la baja y al enemigo restante.")
	_check(route.run_upgrade == first_upgrade and route.second_upgrade == second_upgrade and route.combat.pact == before_ascent.pact, "Las dos mejoras y el pacto llegan al guardado de las Laderas.")
	_defeat(first + 1)
	_settle()
	_check(route.cargo_count() == 3 and store.read().bank == 2, "Completar el encuentro añade una madera que sigue en riesgo.")
	_interact(Zones.SLOPE_EXTRACTION)
	await process_frame
	var saved: Dictionary = store.read()
	_check(campaign.route == null and saved.bank == 5 and saved.last_result == {"outcome": "won", "wood": 3}, "Extraer tras despejar las Laderas liquida la mochila completa una sola vez.")

func _test_early_slope_extraction() -> void:
	if not _walk_to_guardian():
		return
	var route = campaign.route
	_defeat(route.BOSS_INDEX)
	_settle()
	_interact(Zones.ASCENT_GATE)
	if not _check(route.zone == Zones.SLOPE, "La subida está disponible también sin pasar por las Ruinas."):
		return
	var first: int = route._slope_first_enemy()
	route.enemies[first].alert = true
	route._step_exploration(0.1)
	_interact(Zones.SLOPE_EXTRACTION)
	_check(route.combat.status == "active" and store.read().bank == 5, "La extracción de las Laderas requiere salir del combate.")
	route.enemies[first].alert = false
	_settle()
	_interact(Zones.SLOPE_EXTRACTION)
	await process_frame
	var saved: Dictionary = store.read()
	_check(campaign.route == null and saved.bank == 7 and saved.last_result == {"outcome": "won", "wood": 2}, "Puedes retirarte sin aportar la recompensa del encuentro de las Laderas.")

func _test_max_reward() -> void:
	var oracle := RandomNumberGenerator.new()
	for seed_value in range(128):
		oracle.seed = seed_value
		var roll := oracle.randi_range(0, Store.MAX_LAYOUT_SEED)
		if (roll & Layout.MIXED_MASK) == Layout.MIXED_MASK:
			campaign.layout_rng.seed = seed_value
			break
	campaign.state.narrow_streak = 0
	if not _walk_to_guardian(true, true):
		return
	var route = campaign.route
	var original_bank: int = store.read().bank
	_defeat(route.BOSS_INDEX)
	_settle()
	_interact(Zones.ASCENT_GATE)
	if not _check(route.zone == Zones.SLOPE, "La subida también admite el máximo botín de la Linde."):
		return
	var first: int = route._slope_first_enemy()
	_defeat(first)
	_defeat(first + 1)
	_settle()
	_check(Zones.lookout_cache(0) == Zones.LOOKOUT_CACHE_POSITIONS[0] and Zones.lookout_cache(32) == Zones.LOOKOUT_CACHE_POSITIONS[1], "La semilla puede asignar las dos ubicaciones del alijo.")
	_interact(Zones.LOOKOUT_GATE)
	if not _check(route.zone == Zones.LOOKOUT and route.cargo_count() == 5, "El mirador se puede visitar con todo el botín en riesgo."):
		return
	var watch: int = route._lookout_watch_index()
	var lookout_enemy: Dictionary = route.enemies[watch]
	route.player = Zones.LOOKOUT_WATCH_SPAWN - Vector2(86, 0)
	lookout_enemy.phase = "chase"
	lookout_enemy.alert = true
	route._step_enemies(0.1)
	_check(Vector2(lookout_enemy.position).distance_to(Zones.LOOKOUT_WATCH_RETREAT) < Zones.LOOKOUT_WATCH_SPAWN.distance_to(Zones.LOOKOUT_WATCH_RETREAT), "El vigía retrocede hacia la terraza abierta cuando te acercas.")
	var retreat_position: Vector2 = lookout_enemy.position
	route.player -= Vector2(60, 0)
	route._step_enemies(0.1)
	_check(lookout_enemy.phase == "chase" and Vector2(lookout_enemy.position).distance_to(retreat_position) > route.PLAYER_SPEED * 0.1 and lookout_enemy.hp == 36, "El vigía huye más rápido que Caelan y conserva 36 PV.")
	var aim_position: Vector2 = lookout_enemy.position
	route.player = aim_position - Vector2(100, 0)
	route._step_enemies(route.WATCH_ESCAPE_TIME)
	_check(lookout_enemy.phase == "spit_tell" and lookout_enemy.position == aim_position and route.projectiles.is_empty(), "El vigía termina la carrera y se detiene para apuntar.")
	route._step_enemies(route.WATCH_SHOT_TELL)
	_check(route.projectiles.size() == 1 and lookout_enemy.phase == "recover" and lookout_enemy.position == aim_position, "Dispara desde el mismo sitio y sigue quieto al recuperarse.")
	route.projectiles.clear()
	route._step_enemies(route.WATCH_SHOT_RECOVER * 0.5)
	_check(lookout_enemy.position == aim_position and lookout_enemy.phase == "recover", "Mantiene abierta la ventana después del disparo.")
	route._step_enemies(route.WATCH_SHOT_RECOVER)
	route._step_enemies(0.1)
	_check(lookout_enemy.phase == "chase" and lookout_enemy.position != aim_position, "El vigía vuelve a huir tras la recuperación.")
	_defeat(watch)
	_settle()
	var cleared_run: Dictionary = store.read().active_run
	_check(cleared_run.combat.defeated.size() == route.enemies.size() - 1 and cleared_run.combat.status == "active", "El Carnero queda pendiente y la campaña sigue activa tras despejar el Mirador.")
	_interact(Zones.LOOKOUT_VIEW)
	var cache_point := Zones.lookout_cache(route.layout_seed)
	_check(route.lookout_seen and store.read().active_run.lookout_seen and route._clear_terrain_position(cache_point, route.PLAYER_RADIUS) == cache_point, "El mirador revela el alijo y guarda la pista.")
	_open_campaign()
	if not _depart():
		return
	route = campaign.route
	_check(route.zone == Zones.LOOKOUT and route.lookout_seen and Zones.lookout_cache(route.layout_seed) == cache_point, "Reanudar conserva el mapa, la pista y la ubicación.")
	_check(not route._enemy_available(watch), "El vigía sigue derrotado al reanudar.")
	_interact(Zones.LOOKOUT_VEIN)
	_check(not route.lookout_mined and route.route_obstacles.has(Zones.LOOKOUT_SEAL), "El nicho cerrado impide recoger la veta.")
	route.player = Zones.LOOKOUT_RUNE - Vector2(62, 0)
	route.aim = Vector2.RIGHT
	store.fail_next_write = true
	route._start_pulse()
	_check(not route.lookout_niche_open and route.route_obstacles.has(Zones.LOOKOUT_SEAL), "Si falla el guardado, el nicho sigue cerrado.")
	route._start_pulse()
	_check(route.lookout_niche_open and not route.route_obstacles.has(Zones.LOOKOUT_SEAL), "El pulso abre el acceso físico al nicho.")
	_interact(Zones.LOOKOUT_VEIN)
	_interact(Zones.LOOKOUT_VEIN)
	_check(route.lookout_mined and store.read().get("bank_ore", 0) == 0, "Recoger la veta una vez añade mineral en riesgo, pendiente de extraer.")
	store.fail_next_write = true
	_interact(cache_point)
	_check(not route.lookout_collected and route.cargo_count() == 5, "Una escritura fallida deja el alijo disponible.")
	_interact(cache_point)
	_interact(cache_point)
	_check(route.lookout_collected and route.cargo_count() == 6, "El alijo añade una sola madera en riesgo.")
	store.fail_next_write = true
	_interact(Zones.LOOKOUT_SHORTCUT)
	_check(route.zone == Zones.LOOKOUT and not route.lookout_shortcut_open, "Un fallo de guardado deja el atajo cerrado y conserva la zona.")
	_interact(Zones.LOOKOUT_SHORTCUT)
	_check(route.zone == Zones.SLOPE and route.player == Zones.LOOKOUT_VANTAGE_RETURN and store.read().active_run.lookout_shortcut_open, "El atajo se abre y devuelve al jugador junto a la salida.")
	_open_campaign()
	if not _depart():
		return
	route = campaign.route
	_check(route.lookout_collected and route.lookout_shortcut_open and route.cargo_count() == 6 and route.lookout_mined and route.lookout_niche_open, "Reanudar conserva el atajo, el nicho y los materiales recogidos.")
	_interact(Zones.SLOPE_EXTRACTION)
	await process_frame
	var saved: Dictionary = store.read()
	_check(campaign.route == null and saved.bank == original_bank + 6 and saved.last_result.wood == 6, "La extracción acepta el nuevo máximo de seis maderas.")
	_check(saved.bank_ore == 1 and saved.last_result.ore == 1, "Extraer deposita un mineral una sola vez.")

func _test_practice() -> void:
	if not _depart():
		return
	var saved: Dictionary = store.read()
	var writes_before := store.writes
	_open_campaign(true)
	var signs: Array = campaign.pueblo.objects().filter(func(item: Dictionary) -> bool: return item.id == "slope_test")
	if not _check(signs.size() == 1, "El pueblo de pruebas muestra un único cartel de las Laderas."):
		return
	campaign.pueblo.at = signs[0].at
	campaign.pueblo.refresh()
	var event := InputEventKey.new()
	event.physical_keycode = KEY_E
	event.pressed = true
	campaign.pueblo._unhandled_key_input(event)
	if not _check(is_instance_valid(campaign.route), "El cartel habilitado inicia la prueba directa."):
		return
	var route = campaign.route
	route.set_physics_process(false)
	_check(route.ascent_practice and route.zone == Zones.SLOPE, "La prueba directa carga solo las Laderas.")
	var first: int = route._slope_first_enemy()
	_defeat(first)
	_defeat(first + 1)
	_settle()
	route.layout_seed = 32
	_interact(Zones.LOOKOUT_GATE)
	_check(route.zone == Zones.LOOKOUT, "El cartel de pruebas también permite visitar el mirador.")
	var hp_before_fall: int = route.combat.hp
	route.player = Zones.LOOKOUT_FALL.get_center()
	route._step_lookout_fall(0.01)
	_check(route.lookout_fall_phase == "dust" and route.combat.hp == hp_before_fall, "El derrumbe avisa con polvo antes de causar daño.")
	route._step_lookout_fall(route.LOOKOUT_DUST_TIME)
	_check(route.combat.hp == hp_before_fall - route.LOOKOUT_FALL_DAMAGE, "Quedarse en la zona marcada causa daño una sola vez.")
	route._step_lookout_fall(route.LOOKOUT_ROCK_TIME)
	_check(route.lookout_fall_phase == "cooldown", "Hay tiempo para cruzar después de que caigan las piedras.")
	_interact(Zones.LOOKOUT_BACK)
	_check(route.zone == Zones.SLOPE and route.player.distance_to(Zones.LOOKOUT_GATE) > route.SIGN_RADIUS, "Se puede regresar por el camino de entrada sin abrir el atajo.")
	_interact(Zones.LOOKOUT_GATE)
	var lower_cache: Vector2 = Zones.LOOKOUT_CACHE_POSITIONS[1]
	_interact(lower_cache)
	_check(route.lookout_collected, "Se puede descubrir y recoger el alijo de la terraza inferior sin pedir la pista.")
	_interact(Zones.LOOKOUT_SHORTCUT)
	_interact(Zones.SLOPE_EXTRACTION)
	await process_frame
	if not _check(campaign.route == null and campaign.village.visible, "Extraer en la prueba vuelve al pueblo."):
		return
	_check(store.read() == saved and campaign.state == saved and store.writes == writes_before, "La prueba no toca el resultado, el almacén ni la expedición suspendida.")
	if _depart():
		_check(campaign.route.zone == Zones.ENTRY and not campaign.route.ascent_practice, "La salida normal reanuda la partida suspendida después de la prueba.")

func _run() -> void:
	if not OS.get_cmdline_user_args().has("--test-mode"):
		push_error("Ejecutar con -- --test-mode para aislar la partida.")
		quit(1)
		return
	_open_campaign()
	await _test_threshold()
	if failures == 0:
		await _test_full_ascent()
	if failures == 0:
		await _test_early_slope_extraction()
	if failures == 0:
		await _test_max_reward()
	if failures == 0:
		await _test_ore_loss()
	if failures == 0:
		await _test_ram()
	if failures == 0:
		await _test_practice()
	if failures == 0:
		_test_sentinel()
	for suffix in ["", ".tmp", ".bak"]:
		var filename: String = store.path() + suffix
		if FileAccess.file_exists(filename):
			DirAccess.remove_absolute(filename)
	print("Laderas en tiempo real: %d comprobaciones, %d fallos." % [checks, failures])
	quit(1 if failures else 0)

func _test_ore_loss() -> void:
	if not _walk_to_guardian():
		return
	var route = campaign.route
	var ore_bank: int = store.read().bank_ore
	_defeat(route.BOSS_INDEX)
	_settle()
	_interact(Zones.ASCENT_GATE)
	_interact(Zones.LOOKOUT_GATE)
	route.player = Zones.LOOKOUT_RUNE - Vector2(62, 0)
	route.aim = Vector2.RIGHT
	route._start_pulse()
	_interact(Zones.LOOKOUT_VEIN)
	_check(route.lookout_mined, "El mineral se puede recoger tomando el desvío tras el guardián.")
	route.restart()
	await process_frame
	var saved: Dictionary = store.read()
	_check(saved.bank_ore == ore_bank and saved.last_result.outcome == "lost" and saved.last_result.ore == 1, "Abandonar pierde el mineral en riesgo y conserva el que ya estaba en el almacén.")

func _test_sentinel() -> void:
	_open_campaign(true)
	campaign.start_slope_test()
	var route = campaign.route
	route.set_physics_process(false)
	var spitter: int = route._slope_first_enemy()
	var index := spitter + 1
	var enemy: Dictionary = route.enemies[index]
	var origin: Vector2 = enemy.position
	var base_hp: int = enemy.hp
	_check(route._is_stone_sentinel(index) and route._is_spitter(spitter), "Las Laderas combinan al Centinela y el escupidor.")
	route.player = origin - Vector2(56, 0)
	route.attack_direction = Vector2.RIGHT
	route._resolve_attack()
	_check(enemy.hp == base_hp - roundi(route.arma.LIGHT_FIRST_DAMAGE * 0.5), "La guardia reduce el daño frontal.")
	enemy.hp = base_hp
	route.player = origin + Vector2(0, 56)
	route.attack_direction = Vector2.UP
	route._resolve_attack()
	_check(enemy.hp == base_hp - route.arma.LIGHT_FIRST_DAMAGE, "Fuera de la cara frontal se aplica el daño normal.")
	enemy.hp = base_hp
	route.player = origin - Vector2(64, 0)
	enemy.phase = "chase"
	enemy.alert = true
	var ranged: Dictionary = route.enemies[spitter]
	ranged.phase = "spit_tell"
	ranged.time = 0.35
	route._step_enemies(0.016)
	_check(enemy.phase == "chase", "El Centinela espera mientras el escupidor prepara el disparo.")
	ranged.phase = "idle"
	ranged.alert = false
	route.projectiles.append({"position": origin, "direction": Vector2.LEFT, "time": 1.0})
	_check(route._attack_slot_taken(), "Un proyectil en vuelo reserva el turno antes de cualquier otro aviso.")
	route.projectiles.clear()
	route.next_attacker = index
	route._step_enemies(0.016)
	_check(enemy.phase == "stone_tell" and enemy.facing == Vector2.LEFT and route._attack_slot_taken(), "El Centinela anuncia el golpe y reserva el aviso.")
	route.player = origin + Vector2(0, 56)
	var health: int = route.combat.hp
	route._step_stone_strike(enemy, route.STONE_TELL)
	_check(enemy.phase == "stone_hit" and route.combat.hp == health and enemy.facing == Vector2.LEFT, "Apartarse esquiva el golpe sin que la dirección cambie.")
	route._step_stone_strike(enemy, route.STONE_IMPACT_TIME)
	_check(enemy.phase == "stone_recover" and is_equal_approx(enemy.time, 0.95), "Tras el impacto, abre el flanco durante 0,95 s.")
	route.player = origin - Vector2(56, 0)
	route.attack_direction = Vector2.RIGHT
	route._resolve_attack()
	_check(enemy.hp == base_hp - route.arma.LIGHT_FIRST_DAMAGE, "La apertura deja responder de frente con daño completo.")
	route.player = origin - Vector2(64, 0)
	route.aim = Vector2.RIGHT
	route.guarding = true
	var stamina: float = route.combat.stamina
	route._start_enemy_attack(enemy, index, false)
	route._step_stone_strike(enemy, route.STONE_TELL)
	_check(is_equal_approx(route.combat.stamina, stamina - route.STONE_GUARD_COST * route.Combat.BLOCK_STAMINA_RATIO) and route.combat.hp < health, "La guardia frontal puede bloquear el golpe con el coste previsto.")
	route._step_stone_strike(enemy, route.STONE_IMPACT_TIME)
	route._step_stone_strike(enemy, route.STONE_RECOVERY)
	_check(enemy.phase == "chase", "Al terminar la apertura recupera su guardia.")
	route.guarding = false
	route.player = origin - Vector2(64, 0)
	route.aim = Vector2.RIGHT
	route._start_enemy_attack(enemy, index, false)
	enemy.time = 0.01
	var pulse := InputEventAction.new()
	pulse.action = "pulse"
	pulse.pressed = true
	var hp_before_pulse: int = route.combat.hp
	route._unhandled_input(pulse)
	route._buffered_attack_step(0.0)
	_check(enemy.phase == "stone_recover" and is_equal_approx(enemy.time, route.STONE_RECOVERY) and not route._attack_slot_taken(), "R interrumpe el aviso y abre el flanco durante la recuperación completa.")
	route._step_enemies(0.02)
	_check(route.combat.hp == hp_before_pulse and enemy.phase == "stone_recover", "No se aplica el golpe que debía salir después del pulso.")
	var hp_after_pulse: int = enemy.hp
	route.attack_direction = Vector2.RIGHT
	route._resolve_attack()
	_check(enemy.hp == hp_after_pulse - route.arma.LIGHT_FIRST_DAMAGE, "El flanco abierto por R recibe daño completo desde el frente.")

func _test_ram() -> void:
	if not _walk_to_guardian():
		return
	var route = campaign.route
	var wood_bank: int = store.read().bank
	var mineral_bank: int = store.read().bank_ore
	_defeat(route.BOSS_INDEX)
	_settle()
	_interact(Zones.ASCENT_GATE)
	_interact(Zones.LOOKOUT_GATE)
	route.player = Zones.LOOKOUT_RUNE - Vector2(62, 0)
	route.aim = Vector2.RIGHT
	route._start_pulse()
	_interact(Zones.LOOKOUT_VEIN)
	_interact(Zones.RIDGE_GATE)
	if not _check(route.zone == Zones.RIDGE and route.lookout_mined and store.read().bank_ore == mineral_bank, "El acceso a la explanada conserva el mineral todavía en riesgo."):
		return
	_interact(Zones.RIDGE_BACK)
	_check(route.zone == Zones.LOOKOUT and route.lookout_mined, "Antes de combatir puedes volver al mirador y usar la extracción.")
	_interact(Zones.RIDGE_GATE)
	var index: int = route._ram_index()
	var ram: Dictionary = route.enemies[index]
	_check(route._enemy_available(index) and ram.hp == Zones.RAM_HP, "La explanada activa solo al Carnero.")
	var origin: Vector2 = ram.position
	route.player = origin - Vector2(245, 0)
	ram.phase = "chase"
	ram.alert = true
	route._step_ram(ram, 0.01)
	var lane_end: Vector2 = ram.target
	var health: int = route.combat.hp
	_check(ram.phase == "ram_tell" and ram.ram_hits_wall and lane_end.x > Zones.RIDGE_WALLS[0].end.x, "La embestida anuncia un carril fijo que acaba ante una pared.")
	route.player = origin - Vector2(140, -115)
	route._step_ram(ram, route.RAM_TELL)
	route._step_ram(ram, 1.0)
	_check(ram.position == lane_end and ram.phase == "ram_stagger" and route.combat.hp == health, "Esquivar el carril evita daño y el choque deja al Carnero aturdido.")
	route._step_ram(ram, route.RAM_STAGGER)
	route.player = Vector2(ram.position) + Vector2(103, 0)
	route._step_ram(ram, 0.01)
	_check(ram.phase == "ram_dust" and ram.ram_fall_centers.size() == 3 and route.combat.hp == health, "El pisotón marca las tres caídas de piedra antes del daño.")
	route.player = ram.ram_fall_centers[0]
	route._step_ram(ram, route.RAM_DUST_TIME)
	_check(ram.phase == "ram_rocks" and route.combat.hp == health - 11, "El polvo anticipa el impacto del pisotón.")
	ram.hp -= 14
	route._save()
	_open_campaign()
	if not _depart():
		return
	route = campaign.route
	_check(route.zone == Zones.RIDGE and route.enemies[index].hp == Zones.RAM_HP - 14 and route.lookout_mined, "Reanudar conserva el mineral, la arena y el daño al Carnero.")
	_defeat(index)
	await process_frame
	var saved: Dictionary = store.read()
	_check(campaign.route == null and saved.last_result == {"outcome": "won", "wood": 2, "ore": 2} and saved.bank_ore == mineral_bank + 2 and saved.bank == wood_bank + 2, "Vencer al Carnero asegura la mochila y un mineral extra.")
