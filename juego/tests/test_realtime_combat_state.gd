extends SceneTree

const CombatState = preload("res://realtime/combat_state.gd")

var _checks := 0
var _failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, detail: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		push_error(detail)

func _run() -> void:
	_attacks_and_recovery()
	_guard_and_damage()
	_full_guard()
	_potion_recharge()
	_mana()
	_save_and_end_states()
	print("Combate en tiempo real: %d comprobaciones, %d fallos." % [_checks, _failures])
	quit(1 if _failures else 0)

func _attacks_and_recovery() -> void:
	var state := CombatState.new()
	_check(state.spend_attack(false) and state.stamina == CombatState.STAMINA_MAX - CombatState.LIGHT_COST,
		"El ataque normal consume estamina.")
	var after_light := state.stamina
	_check(state.spend_attack(true) and state.stamina == after_light - CombatState.HEAVY_COST and CombatState.HEAVY_COST > CombatState.LIGHT_COST,
		"El ataque pesado consume más estamina.")
	state.stamina = 1.0
	_check(not state.spend_attack(false) and not state.spend_attack(true) and state.stamina == 1.0,
		"Un ataque sin estamina suficiente no descuenta nada.")
	state.tick(CombatState.STAMINA_DELAY / 2)
	_check(state.stamina == 1.0, "La regeneración espera tras gastar estamina.")
	state.tick(CombatState.STAMINA_DELAY + 1.0, true)
	_check(state.stamina == 1.0, "La regeneración se detiene al mantener el bloqueo.")
	state.tick(0.1)
	_check(is_equal_approx(state.stamina, 1.0 + CombatState.STAMINA_RECOVERY * 0.1),
		"La estamina vuelve al soltar el bloqueo.")
	var during_combat := state.stamina
	state.tick(0.1, false, false, true)
	_check(is_equal_approx(state.stamina - during_combat, 2.0 * CombatState.STAMINA_RECOVERY * 0.1),
		"Fuera del combate la estamina se recupera al doble de velocidad.")
	var at_rest := state.stamina
	state.tick(0.1, false, true, true)
	_check(state.stamina == at_rest, "Atacar sigue deteniendo la regeneración fuera del combate.")
	state.tick(10.0)
	_check(state.stamina == CombatState.STAMINA_MAX, "La regeneración respeta el máximo.")

func _guard_and_damage() -> void:
	var state := CombatState.new()
	var hit: Dictionary = state.receive_hit(12, 18.0, true)
	_check(hit.blocked and not hit.broken and hit.damage == 5 and is_equal_approx(state.stamina, CombatState.STAMINA_MAX - 18.0 * CombatState.BLOCK_STAMINA_RATIO),
		"Un bloqueo pagado reduce daño y descuenta el coste del impacto.")
	hit = state.receive_hit(12, 35.0, true)
	_check(hit.blocked and is_equal_approx(state.stamina, CombatState.STAMINA_MAX - (18.0 + 35.0) * CombatState.BLOCK_STAMINA_RATIO),
		"Bloquear no concede invulnerabilidad contra el siguiente golpe.")
	state.stamina = 12.0
	hit = state.receive_hit(12, 20.0, true)
	_check(hit.broken and hit.blocked and hit.damage == 5 and state.stamina == 0.0 and state.guard_break > 0.0,
		"El impacto que agota exactamente la estamina conserva el bloqueo y rompe la guardia.")
	_check(not state.can_block() and not state.spend_attack(false), "La ruptura impide bloquear y atacar.")
	_check(state.drink() and state.is_drinking() and state.hp == 23 and state.stamina == 0.0 and state.potions == 1,
		"La poción empieza sin estamina, gasta una carga y espera para curar.")
	_check(not state.can_block() and not state.spend_attack(false) and not state.drink(),
		"Mientras bebe no puede atacar, bloquear ni iniciar otra poción.")
	state.tick(CombatState.POTION_DRINK_TIME - 0.01)
	_check(state.hp == 23 and state.potions == 1, "Antes de 0,45 s no cura ni gasta otra carga.")
	state.tick(0.02)
	_check(state.hp == 36 and state.potions == 1 and not state.is_drinking(),
		"La curación concentrada aplica el 35 % de la vida máxima al finalizar, redondeado a PV enteros.")
	state.tick(CombatState.GUARD_BREAK_TIME + 0.05)
	_check(state.guard_break == 0.0 and state.can_block(), "Tras la rotura se recupera el bloqueo.")

func _full_guard() -> void:
	var state := CombatState.new()
	var hit: Dictionary = state.receive_hit(12, 18.0, true, true)
	_check(hit.blocked and hit.damage == 0 and state.hp == state.max_hp() and is_equal_approx(state.stamina, CombatState.STAMINA_MAX - 18.0 * CombatState.BLOCK_STAMINA_RATIO),
		"Guardián: el bloqueo para todo el daño y cuesta estamina.")
	state.stamina = 12.0
	hit = state.receive_hit(12, 20.0, true, true)
	_check(hit.broken and hit.damage == 0 and state.hp == state.max_hp() and state.guard_break > 0.0,
		"Guardián: el golpe que rompe la guardia también queda parado.")

func _potion_recharge() -> void:
	var state := CombatState.new()
	_check(not state.drink() and state.potions == CombatState.POTION_MAX, "Con vida completa no se desperdicia la carga.")
	state.receive_hit(8, 0.0, false)
	state.potions = 1
	_check(state.drink() and state.potions == 0, "Iniciar la bebida consume la carga.")
	state.tick(CombatState.POTION_DRINK_TIME)
	_check(state.potions == 0 and state.hp == CombatState.HEALTH_MAX,
		"Completar la bebida recupera PV.")
	state.tick(10.0)
	state.mark_defeated(0, 2)
	_check(state.charge == 0 and state.potions == 0, "Ni esperar ni vencer un enemigo recargan automáticamente.")
	for _i in range(CombatState.HITS_PER_CHARGE - 1):
		state.register_effective_attack()
	_check(state.charge == CombatState.HITS_PER_CHARGE - 1 and not state.drink(),
		"Los ataques efectivos acumulan progreso antes de completar la carga.")
	state.register_effective_attack()
	_check(state.potions == 1 and state.charge == 0, "Se recupera una carga al acertar suficientes ataques al enemigo vivo.")
	state.register_effective_attack()
	_check(state.potions == 1 and state.charge == 1, "La segunda carga se puede recuperar.")
	for _i in CombatState.HITS_PER_CHARGE:
		state.register_effective_attack()
	_check(state.potions == CombatState.POTION_MAX and state.charge == 0, "La recarga no acumula por encima del máximo.")

func _mana() -> void:
	var state := CombatState.new()
	_check(state.spend_pulse() and state.mana == 75.0, "El pulso gasta maná al empezar.")
	state.tick(5.0)
	state.recover_mana(5.0)
	_check(state.mana == 75.0, "Descansar conserva el maná por encima del mínimo.")
	state.mana = 5.0
	_check(not state.spend_pulse() and state.mana == 5.0, "El pulso requiere su coste completo.")
	state.recover_mana(5.0)
	_check(state.mana == CombatState.MANA_FLOOR, "El descanso recupera solo hasta el mínimo.")
	state.gain_mana(200.0)
	_check(state.mana == CombatState.MANA_MAX, "Acertar no supera el máximo de maná.")

func _save_and_end_states() -> void:
	var state := CombatState.new()
	state.receive_hit(11, 0.0, false)
	state.drink()
	state.tick(CombatState.POTION_DRINK_TIME)
	state.tick(CombatState.HURT_PROTECTION)
	state.receive_hit(10, 0.0, false)
	state.spend_attack(true)
	state.spend_pulse()
	state.register_effective_attack()
	state.mark_defeated(0, 2)
	var snapshot := state.snapshot()
	var resumed := CombatState.new()
	var parsed: Variant = JSON.parse_string(JSON.stringify(snapshot))
	_check(resumed.restore(parsed, 2) and resumed.snapshot() == snapshot and resumed.invulnerable == 0.0,
		"Se conservan vida, estamina, maná, cargas, progreso y enemigos vencidos al leer el JSON.")
	var legacy := snapshot.duplicate()
	legacy.erase("mana")
	var legacy_state := CombatState.new()
	_check(legacy_state.restore(legacy, 2) and legacy_state.mana == CombatState.MANA_MAX, "Los guardados anteriores se cargan con maná completo.")
	var drinking_state := CombatState.new()
	drinking_state.hp = 10
	_check(drinking_state.drink() and drinking_state.potions == 1 and drinking_state.hp == 10,
		"Beber gasta una carga y la vida no cambia al comienzo.")
	var drinking_restored := CombatState.new()
	_check(drinking_restored.restore(drinking_state.snapshot(), 2) and not drinking_restored.is_drinking() and drinking_restored.potions == 1 and drinking_restored.hp == 10,
		"Cargar durante la bebida conserva el gasto y cancela la curación pendiente.")
	var vulnerable := CombatState.new()
	vulnerable.hp = 20
	_check(vulnerable.drink() and vulnerable.invulnerable == 0.0,
		"Iniciar la bebida no concede invulnerabilidad.")
	var drank_hit: Dictionary = vulnerable.receive_hit(8, 0.0, false)
	_check(not drank_hit.ignored and vulnerable.hp == 12 and not vulnerable.is_drinking(),
		"Recibir daño interrumpe la bebida.")
	vulnerable.tick(CombatState.POTION_DRINK_TIME)
	_check(vulnerable.hp == 12 and vulnerable.potions == 1, "Una bebida interrumpida pierde la carga sin curar.")
	var invalid := snapshot.duplicate(true)
	invalid.defeated = [0, 0]
	_check(not resumed.restore(invalid, 2) and resumed.snapshot() == snapshot,
		"Un guardado inválido no altera el estado que ya estaba cargado.")
	resumed.mark_defeated(0, 2)
	_check(resumed.status == "active" and resumed.defeated == [0], "La baja repetida no cuenta otra vez.")
	var ui := resumed.hud_data(2, "guard")
	_check(ui.enemies_alive == 1 and ui.player_mode == "guard" and ui.hp == resumed.hp,
		"La HUD recibe los valores del combate actual.")
	resumed.mark_defeated(1, 2)
	_check(resumed.status == "won" and not resumed.spend_attack(false), "El último enemigo termina la prueba por victoria.")
	state.tick(CombatState.HURT_PROTECTION)
	state.receive_hit(CombatState.HEALTH_MAX, 0.0, false)
	var defeated_player := CombatState.new()
	_check(state.status == "lost" and state.hp == 0 and defeated_player.restore(state.snapshot(), 2) and not defeated_player.drink(),
		"La derrota se registra en el impacto letal y permanece al cargar.")
