extends SceneTree

const Campaign = preload("res://realtime/campaign.tscn")
const Store = preload("res://realtime/expedition_store.gd")
const Upgrade = preload("res://realtime/run_upgrade.gd")
const Fork = preload("res://realtime/route_fork.gd")
const Kits = preload("res://realtime/potion_kit.gd")
const Forge = preload("res://realtime/forge.gd")
const Layout = preload("res://realtime/route_layout.gd")

class TestStore extends Store:
	var fail_next_write := false

	func path() -> String:
		return "user://soulwake_realtime_campaign_test_%d.json" % OS.get_process_id()

	func write(state: Dictionary) -> bool:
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

func _check(condition: bool, detail: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(detail)

func _load_campaign() -> void:
	campaign = Campaign.instantiate()
	campaign.generate_sendero = false
	campaign.store = store
	root.add_child(campaign)

func _depart() -> void:
	campaign.depart_button.pressed.emit()
	if is_instance_valid(campaign.route):
		campaign.route.set_physics_process(false)

func _defeat(index: int) -> void:
	var route = campaign.route
	route.enemies[index].hp = 1
	var target: Vector2 = route.enemies[index].position
	route.player = target - Vector2(56, 0)
	route.attack_direction = Vector2.RIGHT
	route.attack_heavy = false
	route._resolve_attack()

func _click(button: MouseButton, position_at: Vector2) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = position_at
		event.global_position = position_at
		event.button_index = button
		event.pressed = pressed
		root.push_input(event, true)

func _interact(position_at: Vector2) -> void:
	var route = campaign.route
	var event := InputEventAction.new()
	event.action = "exit_route"
	event.pressed = true
	route.player = position_at
	route._unhandled_input(event)

func _extract_after_guardian() -> void:
	var route = campaign.route
	_defeat(route.BOSS_INDEX)
	route._step_exploration(route.COMBAT_END_DELAY + 0.1)
	_interact(route.EXTRACTION_POINT)

func _choose_first_reward() -> void:
	_defeat(0)
	_defeat(1)
	campaign.route.choose_upgrade(campaign.route.upgrade_offer[0])
	campaign.route._step_exploration(campaign.route.COMBAT_END_DELAY + 0.1)

func _seed_upgrade_offer(expected: Array, trial_reward: String = "") -> void:
	var oracle := RandomNumberGenerator.new()
	for seed_value in range(128):
		oracle.seed = seed_value
		var roll := oracle.randi_range(0, Store.MAX_LAYOUT_SEED)
		if int(campaign.state.narrow_streak) >= Store.MAX_NARROW_STREAK:
			roll &= ~Layout.LINDE_MASK
		if Upgrade.offer_for_seed(roll) == expected and (trial_reward.is_empty() or Upgrade.offer_for_seed(roll, expected[0]).has(trial_reward)):
			campaign.layout_rng.seed = seed_value
			return
	_check(false, "La prueba necesita una semilla con la oferta solicitada")

func _run() -> void:
	if not OS.get_cmdline_user_args().has("--test-mode"):
		push_error("Ejecutar con -- --test-mode para aislar la partida.")
		quit(1)
		return
	_load_campaign()
	_check(campaign.state.style == "base" and not campaign.select_style("nadie"), "Se empieza con el Guerrero base y no se elige una especialización desconocida")
	_check(not campaign.rebuild_botica() and not campaign.select_kit(Kits.FRACTIONATED), "La Botica necesita madera y el kit requiere reconstruirla")
	_check(campaign.bank_label.text.contains("0 madera") and campaign.pueblo.enabled, "Arranca en el pueblo con almacén vacío")
	_check(campaign.pueblo.objects()[0].id == "depart", "El pueblo tiene la salida al bosque")
	var pueblo = campaign.pueblo
	pueblo.walk(Vector2(1, -1), 0.2)
	_check(pueblo.at.x > pueblo.START.x and pueblo.at.y < pueblo.START.y, "En el pueblo se camina libre, también en diagonal")
	for i in 60: pueblo.walk(Vector2.UP, 0.1)
	var borde: float = pueblo.FIELD.position.y + pueblo.BODY
	_check(pueblo.at.y >= borde and pueblo.at.y < borde + 30.0, "El borde del pueblo detiene a Caelan")
	pueblo.at = Vector2(832, 544)
	for i in 60: pueblo.walk(Vector2.UP, 0.1)
	var casa: Rect2 = pueblo.HOUSES.botica.grow(pueblo.BODY)
	_check(pueblo.at.y >= casa.end.y and pueblo.at.y < casa.end.y + 30.0, "Las casas detienen a Caelan")
	pueblo.at = pueblo.START
	pueblo.refresh()
	store.fail_next_write = true
	_depart()
	_check(campaign.route == null and store.read().is_empty() and campaign.village.visible, "Si falla el guardado de inicio, se puede reintentar desde el pueblo")
	_seed_upgrade_offer(Upgrade.LEGACY_OFFER)
	_depart()
	_check(is_instance_valid(campaign.route) and not campaign.village.visible and store.read().active_run.combat.mana == 100.0, "Franquear la salida inicia y guarda la expedición en tiempo real")
	var route = campaign.route
	var first_enemy: Dictionary = route.enemies[0].duplicate(true)
	var original_player: Vector2 = route.player
	route.player = first_enemy.position - Vector2(60, 0)
	route._start_enemy_attack(route.enemies[0], 0, false)
	_check(route._shows_heavy_interrupt(0) and route.heavy_hint_time == 0.0, "El salto corto muestra la grieta sin gastar el tutorial.")
	route.player = first_enemy.position - Vector2(120, 0)
	route._start_enemy_attack(route.enemies[0], 0, false)
	_check(route.heavy_hint_time > 0.0 and store.read().get("heavy_hint_seen", false), "El primer salto largo muestra y guarda el tutorial.")
	var full_strength: float = route._heavy_interrupt_strength(0)
	route.enemies[0].time = 0.1
	_check(route._heavy_interrupt_strength(0) < full_strength, "La grieta pierde intensidad al cerrarse la ventana.")
	route.player = first_enemy.position - Vector2(64, 0)
	route.attack_direction = Vector2.RIGHT
	route.attack_heavy = true
	route._resolve_attack()
	_check(route.enemies[0].phase == "stun" and route.impact_sparks[-1].get("heavy_interrupt", false), "El pesado interrumpe y registra la grieta partida.")
	route.enemies[0] = first_enemy
	route.player = original_player
	route.attack_heavy = false
	route.heavy_hint_time = 0.0
	route.hitstop_remaining = 0.0
	route._start_enemy_attack(route.enemies[0], 0, false)
	_check(route.heavy_hint_time == 0.0, "El tutorial no se repite en la misma expedición.")
	route.enemies[0] = first_enemy
	_click(MOUSE_BUTTON_LEFT, Vector2(300, 410))
	_check(route.pending_attack == "light", "Un clic izquierdo en el mapa llega al búfer de ataque ligero")
	_click(MOUSE_BUTTON_RIGHT, Vector2(300, 410))
	_check(route.pending_attack == "heavy", "Un clic derecho en el mapa llega al búfer de ataque pesado")
	route.pending_attack = ""
	route.pending_time = 0.0
	_click(MOUSE_BUTTON_LEFT, route.compact_hud.get_node("Hero").get_global_rect().get_center())
	_check(route.pending_attack.is_empty(), "Los clics en el HUD no inician ataques")
	route._toggle_pause()
	_click(MOUSE_BUTTON_RIGHT, Vector2(300, 410))
	_check(route.pending_attack.is_empty() and route.paused, "Los clics no atraviesan la pausa")
	route._toggle_pause()
	var pulse := InputEventAction.new()
	pulse.action = "pulse"
	pulse.pressed = true
	route.enemies[0].phase = "tell"
	route.aim = Vector2.RIGHT
	route.player = route.enemies[0].position - Vector2(121, 0)
	route._unhandled_input(pulse)
	route._buffered_attack_step(1.0 / 60.0)
	_check(route.enemies[0].phase == "tell" and route.combat.mana == 75.0, "El pulso gasta maná sin alcanzar a un enemigo a 121 px")
	route.pulse_time = 0.0
	route.player = route.enemies[0].position - Vector2(115, 0)
	route._unhandled_input(pulse)
	route._buffered_attack_step(1.0 / 60.0)
	_check(route.enemies[0].phase == "stun" and route.combat.mana == 50.0, "El pulso ahora interrumpe un salto a 115 px")
	route.player = route.EXTRACTION_POINT
	_check(not route._try_exit(), "La extracción se habilita al conseguir madera")
	_defeat(0)
	_defeat(1)
	_check(route.cargo_count() == 1 and campaign.state.bank == 0, "El primer encuentro solo deposita madera en la mochila en riesgo")
	_check(route.upgrade_pending() and route.hud.find_child(Upgrade.RESONANT_GUARD, true, false).is_visible_in_tree(), "El primer grupo ofrece una mejora en la interfaz")
	var frozen_position: Vector2 = route.player
	Input.action_press("move_right")
	route._physics_process(0.1)
	Input.action_release("move_right")
	_check(route.player == frozen_position and not route.choose_upgrade("unknown"), "La oferta pausa el sendero y rechaza opciones desconocidas")
	route.player = Vector2(600, 417)
	route.combat.mana = 62.0
	route.combat.hp = 26
	route.enemies[2].hp = 24
	route.trunk_broken = true
	route._step_exploration(2.0)
	route._save()
	var older_save: Dictionary = store.read()
	older_save.active_run.erase("upgrade")
	older_save.active_run.erase("upgrade_offer")
	older_save.active_run.erase("upgrade_charged")
	_check(store.write(older_save), "Los guardados anteriores siguen admitiéndose")
	var checkpoint: Vector2 = route.player
	root.remove_child(campaign)
	campaign.queue_free()
	_load_campaign()
	_check(campaign.depart_button.text == "Continuar expedición", "Al volver, el pueblo ofrece continuar la salida")
	_depart()
	route = campaign.route
	_check(route.player == checkpoint and route.trunk_broken and route.cargo_count() == 1 and route.enemies[2].hp == 24 and route.combat.hp == 26 and route.combat.mana == 62.0, "Reanudar conserva punto seguro, botín, vida, maná, tronco y salud enemiga")
	_check(route.upgrade_pending(), "Volver sin elegir restaura la misma oferta")
	store.fail_next_write = true
	_check(not route.choose_upgrade(Upgrade.RESONANT_GUARD) and route.upgrade_pending(), "Un fallo al guardar mantiene la elección disponible")
	route.hud.find_child(Upgrade.RESONANT_GUARD, true, false).pressed.emit()
	_check(not route.upgrade_pending() and store.read().active_run.upgrade == Upgrade.RESONANT_GUARD and not route.choose_upgrade(Upgrade.BREAKING_CUT), "La selección se guarda una sola vez y se cierra la oferta")
	root.remove_child(campaign)
	campaign.queue_free()
	_load_campaign()
	_depart()
	route = campaign.route
	_check(route.run_upgrade == Upgrade.RESONANT_GUARD and not route.upgrade_pending(), "La mejora seleccionada sigue activa al reanudar")

	route.player = route.enemies[2].position
	route.enemies[2].from = route.player + Vector2(30, 0)
	route.aim = Vector2.RIGHT
	route.guarding = true
	route.combat.stamina = 100.0
	route._enemy_impact(2)
	_check(route.combat.mana == 62.0 + Upgrade.GUARD_MANA, "Un bloqueo válido recupera maná")
	route.player = route.enemies[2].position
	route.combat.stamina = 1.0
	route._enemy_impact(2)
	_check(route.combat.mana == 62.0 + Upgrade.GUARD_MANA and route.combat.guard_break > 0.0, "La ruptura de guardia no recupera maná")
	route.player = route.EXTRACTION_POINT
	route.quiet_time = 0.0
	_check(not route._try_exit(), "No se puede extraer durante combate")
	route._step_exploration(route.COMBAT_END_DELAY)
	route.essences = {"fire": 2, "water": 0, "wind": 1}
	store.fail_next_write = true
	_check(route._try_exit() and campaign.state.bank == 0 and not campaign.state.active_run.is_empty() and not route.save_error.is_empty(), "Una extracción no acredita botín si falla la escritura")
	route.restart()
	route._save()
	await process_frame
	_check(campaign.route == null and campaign.state.bank == 1 and campaign.state.last_result == {"outcome": "retired", "wood": 1}, "Reintentar acredita la extracción una sola vez y restaura el pueblo")
	_check(store.read().bank == 1 and store.read().active_run.is_empty(), "Extracción persistida en la ranura nueva")
	_check(store.read().get("bank_essences", {}) == {"fire": 2, "wind": 1}, "Extraer lleva las esencias al almacén")
	_check(campaign.bank_label.text.contains("2 esencia de fuego") and campaign.bank_label.text.contains("1 esencia de viento"), "El almacén del pueblo muestra las esencias")

	_seed_upgrade_offer(Upgrade.LEGACY_OFFER)
	_depart()
	_check(campaign.route.run_upgrade.is_empty(), "Extraer descarta la mejora antes de la próxima expedición")
	_defeat(0)
	_defeat(1)
	route = campaign.route
	_check(route.choose_upgrade(Upgrade.BREAKING_CUT), "Otra expedición puede elegir Corte de ruptura")
	route._step_exploration(route.COMBAT_END_DELAY + 0.1)
	_interact(route.RIVER_SIGN)
	_interact(route.Zones.NEXT_GATE)
	_check(route.zone == route.Zones.THRESHOLD and route._enemy_available(route.BOSS_INDEX), "Los dos mapas enlazan con el combate del guardián")
	var boss: Dictionary = route.enemies[route.BOSS_INDEX]
	route.attack_direction = Vector2.RIGHT
	route.arma.light_combo_step = 2
	boss.phase = "air"
	route.player = boss.position - Vector2(50, 0)
	route._resolve_attack()
	_check(boss.phase == "air", "Corte de ruptura no cancela un salto en el aire")
	boss.phase = "tell"
	route.player = boss.position - Vector2(50, 0)
	route._resolve_attack()
	_check(boss.phase == "stun" and boss.time == Upgrade.CUT_STUN, "El segundo ligero interrumpe el aviso del guardián")
	_extract_after_guardian()
	await process_frame
	_check(campaign.route == null and store.read().bank == 3 and campaign.state.last_result == {"outcome": "won", "wood": 2}, "Vencer al guardián asegura la recompensa y lo que ya llevabas")

	_depart()
	_defeat(0)
	_defeat(1)
	route = campaign.route
	route.choose_upgrade(Upgrade.RESONANT_GUARD)
	route.combat.hp = 1
	route.essences.fire = 3
	route.player = route.enemies[2].position
	route._enemy_impact(2)
	_check(route.is_falling() and store.read().active_run.is_empty() and store.read().last_result.outcome == "lost", "El resultado se guarda al caer aunque la animación siga en pantalla")
	_check(store.read().bank_essences.fire == 2, "Caer pierde las esencias de la mochila")
	await create_timer(route.FALL_VISUAL_DURATION + 0.1).timeout
	_check(campaign.route == null and store.read().bank == 3 and campaign.state.last_result == {"outcome": "lost", "wood": 1}, "Morir pierde el botín en riesgo y conserva el almacén")
	_check(campaign.result_label.text == "Caída · 1 madera perdida", "El pueblo comunica el resultado")

	await _test_fork()
	await _test_botica()
	await _test_mixed_linde()
	await _test_altar()
	await _test_new_upgrade_offers()
	await _test_trial()
	await _test_forge()
	await _test_mace()
	_test_forge_store()
	_test_forge_weapons()
	_test_spear_forge()
	await _test_town_hall()
	for suffix in ["", ".tmp", ".bak"]:
		var filename: String = store.path() + suffix
		if FileAccess.file_exists(filename):
			DirAccess.remove_absolute(filename)
	print("Campaña en tiempo real: %d comprobaciones, %d fallos." % [checks, failures])
	quit(1 if failures else 0)

func _test_fork() -> void:
	_seed_linde(false)
	_depart()
	_choose_first_reward()
	var route = campaign.route
	_check(not route._enemy_available(Fork.EDGE_ENEMY), "El combate extra espera a que se elija la linde")
	store.fail_next_write = true
	_interact(route.EDGE_SIGN)
	_check(route.zone == route.Zones.ENTRY and route.branch.is_empty(), "Un fallo al guardar deja intacta la zona anterior")
	_interact(route.EDGE_SIGN)
	_check(route.branch == Fork.EDGE and route._enemy_available(Fork.EDGE_ENEMY) and route.cargo_count() == 1, "Elegir la linde activa el encuentro y todavía no otorga su recompensa")
	_interact(route.RIVER_SIGN)
	_check(route.branch == Fork.EDGE, "Elegir una ruta impide recoger las recompensas de la otra")
	_defeat(Fork.EDGE_ENEMY)
	_check(route.cargo_count() == 2 and route._edge_reward(), "Ganar en la linde añade madera y Pulso de savia")
	root.remove_child(campaign)
	campaign.queue_free()
	_load_campaign()
	_depart()
	route = campaign.route
	route.combat.mana = 20.0
	_check(route.heavy_hint_seen and route.heavy_hint_time == 0.0, "Cerrar y reanudar no vuelve a mostrar el tutorial.")
	_check(route.zone == route.Zones.EDGE and route.branch == Fork.EDGE and route.cargo_count() == 2 and route._start_pulse() and route.combat.mana == 0.0, "Al reanudar se mantienen la zona, la madera y el coste de 20 de maná")
	_interact(route.Zones.NEXT_GATE)
	_extract_after_guardian()
	await process_frame
	_check(store.read().bank == 6 and campaign.state.last_result.wood == 3, "La victoria puede asegurar tres maderas con la linde")

	_depart()
	_choose_first_reward()
	route = campaign.route
	_interact(route.RIVER_SIGN)
	_check(route.branch == Fork.RIVER and not route._enemy_available(Fork.EDGE_ENEMY) and not route._edge_reward(), "La ribera conserva el acceso al jefe sin activar el encuentro adicional")
	route.combat.hp = 20
	route.combat.mana = 31.0
	_interact(route.spring_position())
	_check(route.spring_open and route.hud.find_child(Fork.MANA, true, false).is_visible_in_tree(), "La fuente ofrece elegir entre vida y maná")
	route._toggle_pause()
	_check(not route.spring_open and route.spring_choice.is_empty(), "Cerrar la fuente deja la recuperación disponible")
	_interact(route.spring_position())
	store.fail_next_write = true
	_check(not route.choose_spring(Fork.HEALTH) and route.combat.hp == 20 and route.spring_open, "Un fallo de guardado revierte la recuperación y permite reintentar")
	route.hud.find_child(Fork.HEALTH, true, false).pressed.emit()
	_check(route.combat.hp == 32 and route.combat.mana == 31.0 and store.read().active_run.spring == Fork.HEALTH, "Elegir vida restaura 12 PV una sola vez")
	root.remove_child(campaign)
	campaign.queue_free()
	_load_campaign()
	_depart()
	route = campaign.route
	_interact(route.spring_position())
	_check(route.branch == Fork.RIVER and route.combat.hp == 32 and not route.spring_open, "La fuente agotada sigue agotada al reanudar")
	_interact(route.Zones.NEXT_GATE)
	_check(route.zone == route.Zones.THRESHOLD and store.read().active_run.zone == route.Zones.THRESHOLD, "El umbral se guarda antes de combatir o extraer")
	_interact(route.EXTRACTION_POINT)
	await process_frame
	_depart()
	_choose_first_reward()
	route = campaign.route
	_interact(route.RIVER_SIGN)
	route.combat.hp = 22
	route.combat.mana = 50.0
	_interact(route.spring_position())
	route.hud.find_child(Fork.MANA, true, false).pressed.emit()
	_check(route.combat.mana == 80.0 and route.combat.hp == 22 and route.spring_choice == Fork.MANA, "Elegir maná restaura 30 sin curar vida")

func _test_botica() -> void:
	var route = campaign.route
	_interact(route.Zones.NEXT_GATE)
	_interact(route.EXTRACTION_POINT)
	await process_frame
	var wood: int = campaign.state.bank
	campaign.botica_button.pressed.emit()
	_check(campaign.botica_menu.visible and not campaign.build_button.disabled, "El panel de la Botica habilita la compra al tener madera")
	store.fail_next_write = true
	_check(not campaign.rebuild_botica() and campaign.state.bank == wood and not campaign.state.botica, "Si falla el guardado no se cobra la reconstrucción")
	campaign.build_button.pressed.emit()
	_check(campaign.pueblo.botica and store.read().bank == wood - Kits.BOTICA_COST, "La reconstrucción se ve en el pueblo y cobra 3 maderas una vez")
	_check(not campaign.rebuild_botica() and campaign.state.bank == wood - Kits.BOTICA_COST, "La Botica solo se paga una vez")
	campaign.kit_buttons[Kits.FRACTIONATED].pressed.emit()
	_check(store.read().potion_kit == Kits.FRACTIONATED, "El kit elegido queda guardado en el pueblo")
	campaign._close_botica()
	_depart()
	route = campaign.route
	_check(route.combat.potions == 3 and route.combat.potion_capacity() == 3, "La siguiente expedición comienza con tres cargas fraccionadas")
	route.combat.hp = 10
	route._try_drink()
	route.combat.tick(route.Combat.POTION_DRINK_TIME)
	_check(route.combat.hp == 18 and route.combat.potions == 2, "La poción fraccionada cura el 20 % de la vida máxima")
	for _hit in route.Combat.HITS_PER_CHARGE:
		route.combat.register_effective_attack()
	_check(route.combat.potions == 3, "La regeneración de pociones admite las tres cargas")
	route._save()
	root.remove_child(campaign)
	campaign.queue_free()
	_load_campaign()
	_check(not campaign.select_kit(Kits.CONCENTRATED), "Un kit de una expedición activa está bloqueado en el pueblo")
	_depart()
	_check(campaign.route.combat.potion_kit == Kits.FRACTIONATED and campaign.route.combat.potions == 3 and campaign.route.combat.hp == 18, "Al reanudar se conserva el kit y sus recursos")

func _test_mace() -> void:
	root.remove_child(campaign)
	campaign.queue_free()
	var seeded := Store.fresh()
	seeded.forge = true
	seeded.addons = ["water"]
	seeded.weapon_addons = ["water"]
	seeded.mace = true
	seeded.weapon = "mace"
	_check(store.write(seeded), "Mazo: estado de prueba guardado")
	_load_campaign()
	_depart()
	_check(campaign.route.weapon == "mace" and store.read().active_run.get("weapon", "") == "mace", "Mazo: la expedición sale con el mazo y lo guarda")
	_check(campaign.route.weapon_addons == [], "Mazo: las runas de la espada no van en el mazo")
	campaign.route._save()
	root.remove_child(campaign)
	campaign.queue_free()
	_load_campaign()
	_depart()
	_check(campaign.route.weapon == "mace", "Mazo: al reanudar la expedición lo conserva")
	var invalid_run: Dictionary = store.read()
	invalid_run.active_run.weapon = "hacha"
	_check(not store._valid_state(invalid_run), "Mazo: la expedición rechaza un arma desconocida")
	invalid_run.active_run.erase("weapon")
	_check(store._valid_state(invalid_run), "Mazo: una expedición sin arma sigue valiendo")
	campaign.route.weapon = "sword"
	_check(not campaign.route.snapshot_run().has("weapon"), "Espada: el guardado no añade el campo del arma")

func _test_forge_weapons() -> void:
	root.remove_child(campaign)
	campaign.queue_free()
	var seeded := Store.fresh()
	seeded.forge = true
	seeded.bank_ore = Forge.UNLOCK_COST
	seeded.bank_essences = {"fire": Forge.ADDON_COST, "water": 0, "wind": 0}
	_check(store.write(seeded), "Mazo en la herrería: estado de prueba guardado")
	_load_campaign()
	var tab_mace: Button = campaign.find_child("ForgeTabMace", true, false)
	var unlock: Button = campaign.find_child("ForgeUnlock", true, false)
	var carry: Button = campaign.find_child("ForgeCarry", true, false)
	_check(tab_mace != null and unlock != null and carry != null, "Herrería: pestañas y botones del arma")
	if tab_mace == null or unlock == null or carry == null:
		return
	tab_mace.pressed.emit()
	_check(campaign.forge_tab == "mace" and campaign.forge_sword.weapon == "mace" and campaign.forge_sword.locked, "Herrería: la pestaña Mazo dibuja el mazo bloqueado")
	_check(unlock.visible and unlock.text.contains("3 mineral") and not carry.visible, "Herrería: el mazo bloqueado ofrece forjarlo")
	_check(not campaign.craft_addon("fire") and campaign.state.bank_essences.fire == Forge.ADDON_COST, "Mazo: bloqueado no fabrica ni cobra")
	_check(not campaign.temper_forge() and not campaign.choose_weapon("mace"), "Mazo: bloqueado no se templa ni se elige")
	_check(campaign.unlock_mace() and campaign.state.mace and campaign.state.bank_ore == 0, "Mazo: se forja por 3 de mineral")
	_check(not campaign.unlock_mace(), "Mazo: se forja una sola vez")
	_check(not unlock.visible and not campaign.forge_sword.locked and carry.visible and carry.text == "Llevar en la expedición" and not carry.disabled, "Herrería: forjado, se puede llevar")
	_check(campaign.craft_addon("fire") and campaign.state.mace_addons == ["fire"] and campaign.state.addons == [], "Runas: el Fuego del mazo no es de la espada")
	_check(campaign.equip_addon("fire") and campaign.state.mace_weapon_addons == ["fire"] and campaign.state.weapon_addons == [], "Runas: se ponen en el mazo")
	campaign.set_forge_tab("sword")
	_check(not campaign.equip_addon("fire"), "Runas: la espada no puede ponerse el Fuego del mazo")
	campaign.set_forge_tab("mace")
	carry.pressed.emit()
	_check(store.read().weapon == "mace" and carry.disabled and carry.text == "La llevas", "Mazo: se elige para la expedición")
	campaign.forge_sword.hammer_slot = 1
	campaign.forge_sword.reveal = 0.3
	campaign.forge_sword.hammer_at = Vector2(10, 10)
	campaign.set_forge_tab("sword")
	_check(campaign.forge_sword.reveal == 1.0 and campaign.forge_sword.hammer_at == Vector2.INF, "Herrería: cortar la forja deja el mazo pintado y sin martillo")
	_check(campaign.forge_sword.hammer_slot == -1 and campaign.forge_sword.weapon == "sword" and campaign.forge_sword.slots == int(campaign.state.slots) and campaign.forge_sword.worn == [], "Herrería: cambiar de pestaña corta el martillo y dibuja la espada")
	_check(not carry.disabled and carry.text == "Llevar en la expedición", "Herrería: la espada no es la elegida")
	_check(campaign.forge_button.text.begins_with("Herrería · Mazo · Fuego"), "Herrería: el botón del pueblo muestra el arma elegida y sus runas")
	_depart()
	_check(campaign.route.weapon == "mace" and campaign.route.weapon_addons == ["fire"], "Mazo: la expedición sale con el mazo y sus runas")
	_check(not campaign.choose_weapon("sword") and not campaign.unlock_mace(), "Herrería: con expedición activa no se cambia de arma")
	_check(store.read().weapon == "mace", "Herrería: el arma elegida sigue guardada")

func _test_spear_forge() -> void:
	root.remove_child(campaign)
	campaign.queue_free()
	var viejo := Store.fresh()
	for k in ["spear", "spear_addons", "spear_weapon_addons", "spear_slots"]:
		viejo.erase(k)
	_check(store._valid_state(viejo) and not Forge.owned(viejo, "spear"), "Lanza: un guardado antiguo vale y no la tiene")
	_check(Forge.key("spear", "slots") == "spear_slots" and Forge.key("mace", "slots") == "mace_slots", "Lanza: sus campos propios")
	_check(Forge.description("spear", "wind") == "La estocada llega un 25 % más lejos." and Forge.description("spear", "fire") == "El remate deja una carga de quemadura.", "Lanza: su Fuego y su Viento")
	var malo := Store.fresh()
	malo.forge = true
	malo.weapon = "spear"
	_check(not store._valid_state(malo), "Lanza: el guardado rechaza llevarla sin forjar")
	var seeded := Store.fresh()
	seeded.forge = true
	seeded.bank_ore = Forge.UNLOCK_COST - 1
	seeded.bank_essences = {"fire": 0, "water": 0, "wind": Forge.ADDON_COST}
	_check(store.write(seeded), "Lanza: estado de prueba guardado")
	_load_campaign()
	var tab: Button = campaign.find_child("ForgeTabSpear", true, false)
	var unlock: Button = campaign.find_child("ForgeUnlock", true, false)
	_check(tab != null and unlock != null, "Lanza: tiene su pestaña")
	if tab == null or unlock == null:
		return
	tab.pressed.emit()
	_check(campaign.forge_sword.weapon == "spear" and campaign.forge_sword.locked and unlock.text == "Forjar la lanza · 3 mineral", "Lanza: bloqueada ofrece forjarla")
	_check(not campaign.unlock_weapon("spear") and not campaign.choose_weapon("spear"), "Lanza: sin mineral no se forja ni se elige")
	campaign.state.bank_ore = Forge.UNLOCK_COST
	_check(campaign.unlock_weapon("spear") and store.read().spear and store.read().bank_ore == 0 and not store.read().mace, "Lanza: se forja con 3 de mineral")
	_check(campaign.craft_addon("wind") and campaign.equip_addon("wind") and campaign.state.spear_weapon_addons == ["wind"] and campaign.state.weapon_addons == [] and campaign.state.mace_weapon_addons == [], "Lanza: sus runas son suyas")
	_check(campaign.choose_weapon("spear"), "Lanza: se elige para la expedición")
	_depart()
	_check(campaign.route.weapon == "spear" and campaign.route.weapon_addons == ["wind"] and store.read().active_run.get("weapon", "") == "spear", "Lanza: sale con sus runas")

func _test_forge_store() -> void:
	var s := Store.fresh()
	_check(s.mace == false and s.mace_addons == [] and s.mace_weapon_addons == [] and s.mace_slots == 1 and s.weapon == "sword", "Mazo: estado nuevo con el mazo bloqueado y la espada elegida")
	_check(Forge.key("sword", "slots") == "slots" and Forge.key("mace", "slots") == "mace_slots", "Herrería: cada arma tiene sus campos")
	var viejo := Store.fresh()
	for k in ["mace", "mace_addons", "mace_weapon_addons", "mace_slots", "weapon"]:
		viejo.erase(k)
	_check(store._valid_state(viejo), "Mazo: un guardado sin los campos del mazo sigue valiendo")
	var malo := Store.fresh()
	malo.weapon = "mace"
	_check(not store._valid_state(malo), "Mazo: no se puede elegir sin desbloquearlo")
	malo = Store.fresh()
	malo.mace_addons = ["fire"]
	_check(not store._valid_state(malo), "Mazo: sin desbloquear no tiene runas")
	malo = Store.fresh()
	malo.mace_slots = 2
	_check(not store._valid_state(malo), "Mazo: sin desbloquear no tiene temple")
	malo = Store.fresh()
	malo.forge = true
	malo.mace = true
	malo.mace_addons = ["fire"]
	malo.mace_weapon_addons = ["water"]
	_check(not store._valid_state(malo), "Mazo: solo lleva puestas runas fabricadas para él")
	malo.mace_weapon_addons = ["fire"]
	malo.weapon = "mace"
	_check(store._valid_state(malo), "Mazo: un estado con el mazo forjado y elegido vale")
	malo.weapon = "hacha"
	_check(not store._valid_state(malo), "Herrería: un arma desconocida no vale")
	malo.weapon = "mace"
	malo.forge = false
	_check(not store._valid_state(malo), "Mazo: sin herrería no hay mazo")
	_check(Forge.description("mace", "fire") != Forge.description("sword", "fire") and Forge.description("mace", "wind") != Forge.description("sword", "wind") and Forge.description("mace", "edge") == Forge.description("sword", "edge"), "Herrería: Fuego y Viento cambian en el mazo y Filo no")

func _test_forge() -> void:
	root.remove_child(campaign)
	campaign.queue_free()
	var seeded := Store.fresh()
	seeded.bank = Forge.FORGE_COST - 1
	seeded.bank_essences = {"fire": Forge.ADDON_COST - 1, "water": Forge.ADDON_COST, "wind": Forge.ADDON_COST}
	_check(store.write(seeded), "Herrería: estado de prueba guardado")
	var old := Store.fresh()
	_load_campaign()
	_check(campaign.state.weapon_addons == [] and campaign.state.addons == [] and campaign.state.slots == 1, "Herrería: sin añadidos y con un hueco al principio")
	_check(not campaign.rebuild_forge() and campaign.state.bank == Forge.FORGE_COST - 1, "Herrería: sin madera suficiente no se construye ni cobra")
	_check(not campaign.craft_addon("water") and not campaign.temper_forge(), "Herrería: sin construirla no se fabrica ni se templa")
	var funds: Dictionary = campaign.state.duplicate(true)
	funds.bank = Forge.FORGE_COST + 2
	campaign._commit(funds)
	campaign.forge_button.pressed.emit()
	_check(campaign.forge_menu.visible and not campaign.forge_build_button.disabled, "Herrería: el menú habilita la obra con madera")
	campaign.forge_build_button.pressed.emit()
	_check(store.read().bank == 2 and store.read().forge and campaign.pueblo.forge, "Herrería: cuesta 5 de madera y se ve en el pueblo")
	_check(not campaign.rebuild_forge() and campaign.state.bank == 2, "Herrería: solo se paga una vez")
	_check(not campaign.craft_addon("fire") and campaign.state.bank_essences.fire == Forge.ADDON_COST - 1, "Añadido: sin esencias suficientes no se fabrica ni cobra")
	_check(not campaign.equip_addon("water"), "Añadido: no se puede poner sin fabricarlo")
	campaign.addon_buttons["water"].pressed.emit()
	_check(store.read().addons == ["water"] and store.read().bank_essences.water == 0, "Añadido: fabricarlo cuesta sus esencias")
	_check(not campaign.craft_addon("water"), "Añadido: se fabrica una sola vez")
	campaign.addon_buttons["water"].pressed.emit()
	_check(store.read().weapon_addons == ["water"], "Añadido: el segundo toque lo pone en la espada")
	_check(campaign.equip_addon("water") and campaign.state.weapon_addons == [], "Añadido: tocar el puesto lo quita")
	campaign.equip_addon("water")
	campaign.craft_addon("wind")
	_check(not campaign.equip_addon("wind") and campaign.state.weapon_addons == ["water"], "Huecos: con el único hueco lleno no se pone otro")
	# Temple: 2 y 4 de mineral abren el 2.º y el 3.º hueco.
	var ore: Dictionary = campaign.state.duplicate(true)
	ore.bank_ore = Forge.TEMPER_COSTS[0] + Forge.TEMPER_COSTS[1] - 1
	ore.bank = Forge.STAT_WOOD_COST * 2
	campaign._commit(ore)
	campaign.temper_button.pressed.emit()
	_check(store.read().slots == 2 and store.read().bank_ore == Forge.TEMPER_COSTS[1] - 1, "Temple: abre el 2.º hueco por 2 de mineral")
	_check(not campaign.temper_forge() and campaign.state.slots == 2, "Temple: sin mineral suficiente no abre el 3.º")
	_check(campaign.equip_addon("wind") and campaign.state.weapon_addons == ["water", "wind"], "Huecos: con dos huecos se combinan dos elementos")
	ore = campaign.state.duplicate(true)
	ore.bank_ore = Forge.TEMPER_COSTS[1] + Forge.STAT_ORE_COST
	campaign._commit(ore)
	_check(campaign.temper_forge() and campaign.state.slots == Forge.MAX_SLOTS and not campaign.temper_forge(), "Temple: el 3.º hueco es el último")
	_check(campaign.craft_addon("edge") and campaign.state.bank == Forge.STAT_WOOD_COST and campaign.state.bank_ore == 0, "Filo: cuesta madera y mineral")
	_check(not campaign.craft_addon("stamina"), "Aguante: sin mineral no se fabrica")
	_check(campaign.equip_addon("edge") and campaign.state.weapon_addons == ["water", "wind", "edge"], "Huecos: tres añadidos a la vez")
	var tampered: Dictionary = store.read()
	tampered.weapon_addons = ["water", "fire"]
	_check(not store._valid_state(tampered), "Añadido: no se acepta uno puesto sin fabricar")
	tampered.weapon_addons = ["water", "water"]
	_check(not store._valid_state(tampered), "Huecos: no se acepta el mismo añadido dos veces")
	tampered.weapon_addons = ["water", "wind", "edge"]
	tampered.slots = 2
	_check(not store._valid_state(tampered), "Huecos: no se aceptan más añadidos que huecos")
	tampered.slots = 4
	_check(not store._valid_state(tampered), "Temple: no se aceptan más de tres huecos")
	tampered.slots = 3
	tampered.addons = ["water", "water"]
	_check(not store._valid_state(tampered), "Añadido: no se aceptan repetidos")
	tampered.addons = ["tierra"]
	_check(not store._valid_state(tampered), "Añadido: no se aceptan ids desconocidos")
	campaign._close_forge()
	_depart()
	_check(campaign.route.weapon_addons == ["water", "wind", "edge"] and store.read().active_run.get("weapon_addons", []) == ["water", "wind", "edge"], "Añadido: la expedición sale con ellos y los guarda")
	_check(not campaign.equip_addon("water") and not campaign.craft_addon("fire") and not campaign.temper_forge(), "Añadido: con expedición activa no se cambia nada")
	campaign.route._save()
	root.remove_child(campaign)
	campaign.queue_free()
	_load_campaign()
	_depart()
	_check(campaign.route.weapon_addons == ["water", "wind", "edge"], "Añadido: al reanudar la expedición los conserva")
	var invalid_run: Dictionary = store.read()
	invalid_run.active_run.weapon_addons = ["tierra"]
	_check(not store._valid_state(invalid_run), "Añadido: la expedición rechaza un id desconocido")
	# Guardados de la herrería de un hueco: el texto se convierte en lista.
	var legacy := Store.fresh()
	legacy.erase("weapon_addons")
	legacy.erase("slots")
	legacy.forge = true
	legacy.addons = ["fire"]
	legacy.weapon_addon = "fire"
	_check(store._decode_state(JSON.stringify(legacy)).get("weapon_addons", []) == ["fire"], "Guardado antiguo: el añadido puesto pasa a la lista")
	_check(store._decode_state(JSON.stringify(legacy)).get("slots", 0) == 1 and not store._decode_state(JSON.stringify(legacy)).has("weapon_addon"), "Guardado antiguo: un hueco y sin el campo viejo")
	_check(old.forge == false and old.slots == 1, "Herrería: el estado nuevo empieza sin herrería y con un hueco")

## El ayuntamiento: se elige, se guarda y la expedición sale con esa especialización.
func _test_town_hall() -> void:
	root.remove_child(campaign)
	campaign.queue_free()
	var old := Store.fresh()
	old.erase("style")  # una partida anterior al ayuntamiento
	_check(store.write(old) and store.read().style == "base", "Una partida antigua empieza con el Guerrero base")
	old.style = "nadie"
	_check(not store.write(old), "Una especialización desconocida no se guarda")
	campaign = Campaign.instantiate()
	campaign.store = store
	root.add_child(campaign)
	var pueblo = campaign.pueblo
	pueblo.at = Vector2(288, 620)
	for i in 20: pueblo.walk(Vector2.UP, 0.1)
	_check(pueblo.at.y >= pueblo.HOUSES.ayuntamiento.end.y + pueblo.BODY and pueblo.nearest == "hall", "El ayuntamiento detiene a Caelan y su cartel queda al alcance")
	pueblo.activate()
	_check(campaign.hall_menu.visible and not pueblo.enabled and campaign.depart_button.disabled, "El cartel abre el menú y no se sale de expedición con él abierto")
	store.fail_next_write = true
	_check(not campaign.select_style("guardian") and campaign.state.style == "base", "Si falla el guardado, la especialización no cambia")
	campaign.style_buttons.guardian.pressed.emit()
	_check(store.read().style == "guardian" and campaign.hall_button.text.contains("Guardián"), "La elección se guarda y se ve en el pueblo")
	campaign.hall_back.pressed.emit()
	_check(not campaign.hall_menu.visible and pueblo.enabled, "Volver cierra el menú")
	_depart()
	_check(campaign.route.guardian_style and not campaign.route.counter_style and store.read().active_run.guardian_style, "La expedición sale con Guardián")
	_check(not campaign.select_style("counter") and campaign.state.style == "guardian", "Con una expedición activa no se cambia")
	campaign.route.restart()
	await process_frame
	_check(campaign.select_style("berserker"), "Se puede elegir el Berserker")
	_depart()
	_check(campaign.route.berserker_style and not campaign.route.guardian_style and store.read().active_run.berserker_style, "La expedición sale con el Berserker")
	var carried = campaign.route
	carried.quiet_time = carried.COMBAT_END_DELAY
	carried.rage = 70.0
	carried.rage_quiet = 0.0
	carried._advance_rage(5.0)
	_check(is_equal_approx(carried.rage, 45.0), "En calma, la ira también baja")
	campaign.route.rage = 50.0
	campaign.route._save()
	root.remove_child(campaign)
	campaign.queue_free()
	campaign = Campaign.instantiate()
	campaign.store = store
	root.add_child(campaign)
	campaign.depart()
	_check(campaign.route.berserker_style and campaign.route.rage == 0.0, "Al reanudar sigue siendo Berserker, con la ira a cero")

func _seed_linde(mixed: bool) -> void:
	var oracle := RandomNumberGenerator.new()
	for seed_value in range(128):
		oracle.seed = seed_value
		var roll := oracle.randi_range(0, Store.MAX_LAYOUT_SEED)
		if ((roll & Layout.MIXED_MASK) == Layout.MIXED_MASK) == mixed:
			campaign.layout_rng.seed = seed_value
			return

func _test_mixed_linde() -> void:
	campaign.route.restart()
	await process_frame
	var wood: int = campaign.state.bank
	campaign.state.narrow_streak = 0
	_seed_linde(true)
	_depart()
	_choose_first_reward()
	var route = campaign.route
	_check(route.mixed_linde and store.read().active_run.get("mixed_linde", false), "El claro disputado se guarda desde la salida")
	_interact(route.EDGE_SIGN)
	var jumper: int = route.MIXED_JUMPER
	_check(route.zone == route.Zones.EDGE and route._is_spitter(Fork.EDGE_ENEMY) and route._enemy_available(jumper) and not route._is_spitter(jumper), "El claro disputado activa a un saltador y un escupidor")
	_check(route.route_obstacles.has(Layout.SPITTER_COVER), "La roca da cobertura en el encuentro mixto")
	var spitter: Dictionary = route.enemies[Fork.EDGE_ENEMY]
	spitter.phase = "spit_tell"
	spitter.time = 0.4
	_check(route._attack_slot_taken(), "El salto espera mientras destaca el aviso del disparo")
	spitter.time = 0.1
	_check(not route._attack_slot_taken(), "Al final del aviso puede empezar la preparación del otro slime")
	spitter.phase = "idle"
	_defeat(Fork.EDGE_ENEMY)
	_check(route.cargo_count() == 1 and not route._edge_reward(), "La primera baja aún no cobra la recompensa de la Linde")
	root.remove_child(campaign)
	campaign.queue_free()
	_load_campaign()
	_depart()
	route = campaign.route
	_check(route.zone == route.Zones.EDGE and route.mixed_linde and not route._enemy_available(Fork.EDGE_ENEMY) and route._enemy_available(jumper), "Al reanudar se conserva el claro y la baja del escupidor")
	_defeat(jumper)
	_check(route.cargo_count() == 3 and route._edge_reward(), "La segunda baja añade dos maderas y Pulso de savia")
	route._step_exploration(route.COMBAT_END_DELAY + 0.1)
	_interact(route.Zones.NEXT_GATE)
	_check(route.zone == route.Zones.THRESHOLD, "Tras limpiar el claro se puede avanzar al umbral")
	_extract_after_guardian()
	await process_frame
	_check(campaign.route == null and store.read().bank == wood + 4 and store.read().last_result.wood == 4, "Derrotar al guardián asegura las cuatro maderas")

func _test_altar() -> void:
	_depart()
	_choose_first_reward()
	var route = campaign.route
	_interact(route.RIVER_SIGN)
	_interact(route.Zones.NEXT_GATE)
	_interact(route.ALTAR_POINT)
	var accept: Button = route.hud.find_child("AcceptPact", true, false)
	var decline: Button = route.hud.find_child("DeclinePact", true, false)
	_check(route.altar_open and accept.is_visible_in_tree() and decline.has_focus(), "El altar presenta el pacto y enfoca la opción de seguir")
	decline.pressed.emit()
	_check(not route.altar_open and route.combat.max_hp() == 38, "Ignorar el pacto conserva los 38 PV máximos")
	_interact(route.ALTAR_POINT)
	store.fail_next_write = true
	accept.pressed.emit()
	_check(route.altar_open and route.combat.hp == 38 and route.combat.max_hp() == 38, "Si el guardado falla, el sacrificio se revierte")
	route.combat.hp = 21
	accept.pressed.emit()
	_check(not route.altar_open and route.combat.hp == 21 and route.combat.max_hp() == 30 and route.hud.find_child("HealthValue", true, false).text == "21/30", "Aceptar cambia el máximo y mantiene los PV debajo del límite")
	_interact(route.ALTAR_POINT)
	_check(not route.altar_open, "El altar queda sellado después de aceptar")
	var forged: Dictionary = store.read()
	forged.active_run.combat.hp = 31
	_check(not store.write(forged), "El guardado rechaza vida por encima del límite del pacto")
	route._try_drink()
	route.combat.tick(route.Combat.POTION_DRINK_TIME)
	_check(route.combat.hp == 27, "La poción del 20 % cura 6 PV con el pacto")
	route.guarding = true
	route.aim = Vector2.RIGHT
	route.combat.stamina = 10
	route._apply_enemy_hit(route.player + Vector2.RIGHT, Vector2.RIGHT, 1, 28)
	_check(not route.combat.pact_charged, "Una guardia rota no carga Represalia")
	route.combat.tick(route.Combat.GUARD_BREAK_TIME + 0.05)
	route.combat.stamina = 100
	route.guarding = true
	route._apply_enemy_hit(route.player + Vector2.RIGHT, Vector2.RIGHT, 1, 28)
	_check(route.combat.pact_charged and store.read().active_run.combat.pact_charged, "El bloqueo frontal carga y guarda Represalia")
	root.remove_child(campaign)
	campaign.queue_free()
	_load_campaign()
	_depart()
	route = campaign.route
	_check(route.combat.max_hp() == 30 and route.combat.pact_charged, "El pacto y la respuesta pendiente sobreviven al cierre")
	var boss: Dictionary = route.enemies[route.BOSS_INDEX]
	route.player = boss.position - Vector2(56, 0)
	route.attack_direction = Vector2.RIGHT
	route._resolve_attack()
	_check(route.combat.pact_charged, "El ataque ligero deja intacta la respuesta")
	var old_hp: int = boss.hp
	route.player = boss.position - Vector2(56, 0)
	route.attack_heavy = true
	route._resolve_attack()
	_check(boss.hp == old_hp - roundi(route.arma.HEAVY_DAMAGE * 1.30) and not route.combat.pact_charged, "El siguiente pesado gana un 30 % de daño y consume Represalia")
	route.guarding = true
	route.aim = Vector2.RIGHT
	route.combat.stamina = 100
	route._apply_enemy_hit(route.player + Vector2.RIGHT, Vector2.RIGHT, 1, 28)
	old_hp = boss.hp
	route.attack_direction = Vector2.LEFT
	route._resolve_attack()
	_check(boss.hp == old_hp and not store.read().active_run.combat.pact_charged, "Un pesado fallido consume y guarda la carga")
	_extract_after_guardian()
	await process_frame
	_depart()
	_check(campaign.route.combat.max_hp() == 38 and campaign.route.combat.pact.is_empty(), "La próxima expedición empieza sin el pacto")

func _test_new_upgrade_offers() -> void:
	campaign.route.restart()
	await process_frame
	var expected := [Upgrade.IMPULSE, Upgrade.SAP_ECHO]
	_seed_upgrade_offer(expected)
	_depart()
	_defeat(0)
	_defeat(1)
	var route = campaign.route
	_check(route.upgrade_offer == expected and store.read().active_run.upgrade_offer == expected and Upgrade.offer_for_seed(route.layout_seed) == expected, "La semilla genera dos mejoras y guarda el orden de la oferta")
	var forged: Dictionary = store.read()
	forged.active_run.upgrade_offer = [Upgrade.IMPULSE, Upgrade.IMPULSE]
	_check(not store.write(forged) and not route.choose_upgrade(Upgrade.RESONANT_GUARD), "Se rechaza una oferta repetida y no se puede elegir una opción ausente")
	_reload_campaign_route()
	route = campaign.route
	var impulse: Button = route.hud.find_child(Upgrade.IMPULSE, true, false)
	var echo: Button = route.hud.find_child(Upgrade.SAP_ECHO, true, false)
	_check(route.upgrade_offer == expected and impulse.is_visible_in_tree() and echo.is_visible_in_tree() and not route.hud.find_child(Upgrade.BREAKING_CUT, true, false).is_visible_in_tree(), "Al reanudar solo aparecen las dos mejoras sorteadas")
	impulse.pressed.emit()
	_reach_guardian()
	var boss: Dictionary = route.enemies[route.BOSS_INDEX]
	route.player = boss.position - Vector2(56, 0)
	route.aim = Vector2.RIGHT
	route._start_attack(false)
	route._advance_attack(0.3)
	_check(not route.upgrade_charged, "El primer golpe ligero no activa Impulso")
	route.player = boss.position - Vector2(56, 0)
	route._start_attack(false, true)
	route._advance_attack(1.0)
	_check(route.upgrade_charged and store.read().active_run.upgrade_charged, "Acertar el segundo ligero carga y guarda Impulso")
	_reload_campaign_route()
	route = campaign.route
	route.combat.stamina = 34
	_check(not route._start_attack(true) and route.upgrade_charged, "Un pesado que no se puede ejecutar conserva el descuento")
	route.combat.stamina = 85
	_check(route._start_attack(true) and route.combat.stamina == 50 and not route.upgrade_charged, "El pesado descontado cuesta 35 de estamina")
	_check(route._start_attack(true) and route.combat.stamina == 0, "El siguiente pesado vuelve a costar 50")
	route.restart()
	await process_frame
	_seed_upgrade_offer(expected)
	_depart()
	_defeat(0)
	_defeat(1)
	route = campaign.route
	route.hud.find_child(Upgrade.SAP_ECHO, true, false).pressed.emit()
	_reach_guardian()
	boss = route.enemies[route.BOSS_INDEX]
	route.player = boss.position - Vector2(121, 0)
	route.aim = Vector2.RIGHT
	_check(route._start_pulse() and not route.upgrade_charged, "Un pulso fuera de alcance no carga Eco de savia")
	route.player = boss.position - Vector2(56, 0)
	_check(route._start_pulse() and route.upgrade_charged and boss.hp == route.BOSS_HP, "El pulso carga Eco al alcanzar al guardián sin añadir daño al pulso")
	_reload_campaign_route()
	route = campaign.route
	boss = route.enemies[route.BOSS_INDEX]
	route.player = boss.position - Vector2(56, 0)
	route.aim = Vector2.RIGHT
	route._start_attack(false)
	route._advance_attack(0.3)
	_check(boss.hp == route.BOSS_HP - roundi(route.arma.LIGHT_FIRST_DAMAGE * 1.5) and not route.upgrade_charged, "El siguiente ligero tras reanudar inflige un 50 % más de daño")
	route.player = boss.position - Vector2(56, 0)
	route._start_pulse()
	route.aim = Vector2.LEFT
	var old_hp: int = boss.hp
	route._start_attack(false)
	route._advance_attack(0.3)
	_check(boss.hp == old_hp and not store.read().active_run.upgrade_charged, "Un ligero fallido también gasta y guarda el Eco")

func _reload_campaign_route() -> void:
	root.remove_child(campaign)
	campaign.queue_free()
	_load_campaign()
	_depart()

func _reach_guardian() -> void:
	var route = campaign.route
	route._step_exploration(route.COMBAT_END_DELAY + 0.1)
	_interact(route.RIVER_SIGN)
	_interact(route.Zones.NEXT_GATE)

func _test_trial() -> void:
	campaign.route.restart()
	await process_frame
	_seed_upgrade_offer([Upgrade.IMPULSE, Upgrade.SAP_ECHO], Upgrade.SAP_ECHO)
	_depart()
	_choose_first_reward()
	var route = campaign.route
	_interact(route.RIVER_SIGN)
	store.fail_next_write = true
	_interact(route.Zones.TRIAL_GATE)
	_check(route.zone == route.Zones.RIVER, "Una escritura fallida conserva el desvío anterior")
	_interact(route.Zones.TRIAL_GATE)
	var spitter: int = route._trial_first_enemy()
	var jumper := spitter + 1
	_check(route.zone == route.Zones.TRIAL and route._is_spitter(spitter) and route._enemy_available(jumper) and not route._enemy_available(route.BOSS_INDEX), "Las Ruinas cargan su encuentro propio")
	_interact(route.Zones.NEXT_GATE)
	_check(route.zone == route.Zones.TRIAL and not route.upgrade_pending(), "El Umbral queda cerrado mientras los slimes sigan vivos")
	_defeat(spitter)
	_reload_campaign_route()
	route = campaign.route
	_check(route.zone == route.Zones.TRIAL and not route._enemy_available(spitter) and route._enemy_available(jumper), "Reanudar conserva el avance de las Ruinas")
	_defeat(jumper)
	var offer: Array = route._current_upgrade_offer()
	_check(route.upgrade_pending() and offer.size() == 2 and not offer.has(Upgrade.IMPULSE) and route.cargo_count() == 1, "La recompensa de las Ruinas solo ofrece mejoras que faltan")
	_reload_campaign_route()
	route = campaign.route
	_check(route.upgrade_pending() and route._current_upgrade_offer() == offer, "Reanudar conserva la oferta de la segunda mejora")
	store.fail_next_write = true
	_check(not route.choose_upgrade(Upgrade.SAP_ECHO) and route.upgrade_pending(), "La recompensa sigue disponible tras un fallo al guardar")
	route.hud.find_child(Upgrade.SAP_ECHO, true, false).pressed.emit()
	route._step_exploration(route.COMBAT_END_DELAY + 0.1)
	_interact(route.Zones.NEXT_GATE)
	_check(route.zone == route.Zones.THRESHOLD and route.run_upgrade == Upgrade.IMPULSE and route.second_upgrade == Upgrade.SAP_ECHO, "El Umbral recibe las dos mejoras activas")
	var boss: Dictionary = route.enemies[route.BOSS_INDEX]
	route.player = boss.position - Vector2(56, 0)
	route.aim = Vector2.RIGHT
	route._start_pulse()
	_reload_campaign_route()
	route = campaign.route
	_check(route.second_upgrade == Upgrade.SAP_ECHO and route.second_upgrade_charged and not route.upgrade_charged, "La carga de la segunda mejora se conserva por separado")
	boss = route.enemies[route.BOSS_INDEX]
	route.player = boss.position - Vector2(56, 0)
	route.aim = Vector2.RIGHT
	route._start_attack(false, true)
	route._advance_attack(1.0)
	_check(boss.hp == route.BOSS_HP - roundi(route.arma.COMBO_SECOND_DAMAGE * 1.5) and route.upgrade_charged and not route.second_upgrade_charged, "El segundo ligero consume Eco y carga Impulso en el mismo golpe")
