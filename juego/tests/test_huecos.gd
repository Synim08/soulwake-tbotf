extends SceneTree
## Huecos, rangos y bosque de prueba (run_slots.gd).

const Campaign = preload("res://realtime/campaign.tscn")
const Slots = preload("res://realtime/run_slots.gd")
const RunProgress = preload("res://realtime/run_progress.gd")
const Upgrade = preload("res://realtime/run_upgrade.gd")
const Store = preload("res://realtime/expedition_store.gd")
const Estilos = preload("res://realtime/estilos.gd")

class TestStore extends Store:
	var fail := false

	func path() -> String:
		return "user://soulwake_huecos_test_%d.json" % OS.get_process_id()

	func write(state: Dictionary) -> bool:
		if fail:
			last_error = "Escritura de prueba interrumpida."
			return false
		return super.write(state)

var checks := 0
var failures := 0
var campaign
var arena

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, detail: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(detail)

func _run() -> void:
	_test_rules()
	campaign = Campaign.instantiate()
	campaign.forest_test_visible = true
	root.add_child(campaign)
	await process_frame
	var village: Dictionary = campaign.state.duplicate(true)
	_test_offers()
	_test_defense()
	_test_guard_ranks()
	_test_attack_ranks()
	_test_pulse_ranks()
	_test_counter_ranks()
	_test_counter_batch()
	_test_counter_batch_2()
	_test_berserker_ranks()
	_test_berserker_batch()
	_test_mace_rage()
	_test_berserker_batch_two()
	_test_berserker_batch_three()
	_test_berserker_batch_four()
	_test_synergy_popups()
	_test_mace_and_spear()
	_test_weapon_offers()
	_test_sword_cards()
	_test_spear_cards()
	_test_mace_cards()
	_test_oblivion()
	await _test_floors()
	_check(campaign.state == village, "La prueba no toca la partida")
	await _test_campaign()
	print("Huecos y rangos: %d comprobaciones, %d fallos." % [checks, failures])
	quit(1 if failures else 0)

func _test_rules() -> void:
	_check(Slots.levels_before(11) == 23, "Diez pisos dan 23 niveles")
	_check([1, 2, 3, 5, 7, 9, 10].map(Slots.slots) == [4, 4, 5, 6, 7, 8, 8], "Los huecos se abren tras los pisos 2, 4, 6 y 8")
	var levelled: Array = Upgrade.LEVEL_NAMES.keys() + Upgrade.GUARDIAN_NAMES.keys() + Upgrade.COUNTER_NAMES.keys() + Upgrade.BERSERKER_NAMES.keys() + Upgrade.DEFENSE_NAMES.keys()
	_check(levelled.all(func(id: String) -> bool: return Upgrade.RANKS.get(id, []).size() == 2 and not Upgrade.description(id).is_empty()), "Toda mejora de las tres especializaciones tiene tres rangos")
	for weapon: String in ["sword", "mace", "spear"]:
		for roll in 200:
			var progress := Slots.fresh(RunProgress.VERSION, 10)
			progress.rerolls = 99
			while int(progress.level) < 23:
				var pools := RunProgress.pools(progress.choices, false, true, RunProgress.VERSION, [], weapon)
				pools[1] += Upgrade.DEFENSE_NAMES.keys().filter(func(id: String) -> bool: return not progress.choices.has(id))
				var cards := Slots.offer(roll, progress, pools)
				var full: bool = progress.choices.size() == 8
				var unique := {}
				for id in cards:
					unique[id] = true
				if unique.size() != cards.size() or (not full and cards.size() != 3) or cards.is_empty() or cards.any(func(id: String) -> bool: return progress.choices.has(id) != full):
					_check(false, "Oferta mala: %s %d %s" % [weapon, roll, cards])
					break
				if cards != Slots.offer(roll, progress, pools):
					_check(false, "La oferta no es estable")
				Slots.choose(progress, cards[roll % cards.size()])
			if progress.ranks.values().max() > 3:
				_check(false, "Un rango pasa de 3")
	var two := Slots.fresh(RunProgress.VERSION, 1)
	var pools := RunProgress.pools([], false, true, RunProgress.VERSION, [], "sword")
	var first := Slots.offer(7, two, pools)
	_check(Slots.reroll(two, first), "Queda un cambio")
	var second := Slots.offer(7, two, pools)
	_check(second.all(func(id: String) -> bool: return not first.has(id)), "Cambiar las cartas no repite ninguna")
	Slots.reroll(two, second)
	_check(not Slots.reroll(two, second) and two.rerolls == 0, "Con cero cambios no hace nada")
	var beat := Slots.fresh(RunProgress.VERSION, 4)
	beat.ranks[Upgrade.SECOND_BEAT] = 1
	_check(Slots.second_beat(beat, 40) == 1, "Segundo latido deja con 1")
	beat.ranks[Upgrade.SECOND_BEAT] = 3
	_check(Slots.second_beat(beat, 40) == 10, "A rango 2 deja con un cuarto")
	beat.beat_floor = 4
	beat.floor = 6
	_check(Slots.second_beat(beat, 40) == 0, "Aún no han pasado tres pisos")
	beat.floor = 7
	_check(Slots.second_beat(beat, 40) == 10, "Se recarga cada tres pisos")

func _open(floor_number: int, ranks: Dictionary = {}, weapon: String = "sword") -> void:
	if is_instance_valid(campaign.route):
		campaign.remove_child(campaign.route)
		campaign.route.free()
		campaign.route = null
	campaign.returning = false
	campaign.layout_rng.seed = 5
	campaign.start_forest_test(floor_number)
	arena = campaign.route
	arena.set_physics_process(false)
	arena.weapon = weapon
	arena.run_progress.level = arena.run_progress.earned
	arena.run_progress.choices = ranks.keys()
	arena.run_progress.ranks = ranks
	arena.route_obstacles.clear()
	arena._refresh_vitals()
	arena.player = Vector2(500, 400)
	for index in arena.enemies.size():
		arena.enemies[index].position = Vector2(900, 650)
		arena.enemies[index].phase = "chase"

func _foe(index: int, at: Vector2, hp: int = 200) -> Dictionary:
	arena.enemies[index].position = at
	arena.enemies[index].hp = hp
	return arena.enemies[index]

func _hit(foe: Dictionary, damage: int = 10, cost: float = 20.0, guarding := false) -> void:
	arena.combat.invulnerable = 0.0
	arena.guarding = guarding
	arena._apply_enemy_hit(foe.position, arena.player.direction_to(foe.position), damage, cost, false, foe)

func _strike(heavy := false, step := 1) -> void:
	arena.attack_direction = Vector2.RIGHT
	arena.attack_heavy = heavy
	arena.arma.light_combo_step = 0 if heavy else step
	arena._resolve_attack()
	arena.hitstop_remaining = 0.0

# --- Rangos de Contraataque y Berserker ---
func _style(counter: bool, ranks: Dictionary, weapon: String = "sword") -> void:
	_open(1, ranks, weapon)
	arena.guardian_style = false
	arena.counter_style = counter
	arena.berserker_style = not counter
	arena.aim = Vector2.RIGHT
	arena.combat.stamina = 100.0
	arena.combat.mana = 100.0

func _parried(foe: Dictionary) -> void:
	arena.parry_time = 0.2
	_hit(foe)
	arena.combat.invulnerable = 0.0

func _swing(heavy := false) -> void:
	arena._start_attack(heavy)
	arena._advance_attack(arena.attack_impact + 0.001)
	arena.hitstop_remaining = 0.0

func _test_counter_ranks() -> void:
	_style(true, {Upgrade.EMBER_HEAVY: 3})
	var foe := _foe(0, Vector2(530, 400), 900)
	_foe(1, Vector2(500, 450), 900)
	_parried(foe)
	_swing(true)
	_check(arena.burns.has(0) and arena.burns[0].stacks == 2, "Brasas 2: dos cargas")
	_check(arena.burns.has(1), "Brasas 3: quema a los pegados al atacante")
	for rank in [1, 2, 3]:
		_style(true, {Upgrade.CUT_AND_PARRY: rank})
		_foe(0, Vector2(540, 400), 900)
		_swing()
		var before: float = arena.combat.stamina
		_check(arena._start_parry() == (rank >= 2), "Corte y parada %d: tras el primer ligero solo desde el 2" % rank)
		if rank == 3:
			_check(arena.combat.stamina == before, "Corte y parada 3: ese parry no gasta")
	for rank in [1, 2, 3]:
		_style(true, {Upgrade.SIDESTEP_PARRY: rank})
		foe = _foe(0, Vector2(540, 400), 900)
		_parried(foe)
		var from: Vector2 = arena.player
		Input.action_press("move_down")
		arena._start_attack(false)
		Input.action_release("move_down")
		_check((arena.player.y - from.y > 45.0) == (rank >= 2) and (arena.combat.invulnerable > 0.0) == (rank >= 2), "Paso de costado %d: paso largo e invulnerable desde el 2" % rank)
		foe.position = arena.player + Vector2(50, 0)
		arena._advance_attack(arena.attack_impact + 0.001)
		_check(foe.hp == 900 - (30 if rank == 3 else 20), "Paso de costado %d: daño del corte" % rank)
	for rank in [2, 3]:
		_style(true, {Upgrade.REMOTE_PULSE: rank})
		foe = _foe(0, Vector2(540, 400), 900)
		var other := _foe(1, Vector2(590, 400), 900)
		_parried(foe)
		arena.combat.mana = 100.0
		arena._start_pulse()
		_check(is_equal_approx(arena.combat.mana, 100.0 - arena.Combat.PULSE_COST / 2.0), "Pulso desde el rival %d: medio maná" % rank)
		_check((other.position.x > 620.0) == (rank == 3), "Pulso desde el rival %d: empuja solo en el 3" % rank)
	_style(true, {Upgrade.TIDE_PARRY: 3})
	foe = _foe(0, Vector2(540, 400), 900)
	_foe(1, Vector2(590, 400), 900)
	for _n in 2:
		_parried(foe)
	_check(arena.wet_enemies.has(1), "Parry de marea 2: moja a los que rodean")
	arena.guard_wave = {}
	_parried(foe)
	_check(not arena.guard_wave.is_empty() and foe.position.x > 560.0, "Parry de marea 3: cada tres, una ola que empuja")
	_style(true, {Upgrade.FROST_PARRY: 3})
	foe = _foe(0, Vector2(540, 400), 900)
	_parried(foe)
	_check(arena.chilled_enemies.has(0) and arena.chilled_enemies[0].rate == arena.ICE_SLOW_MULTIPLIER, "Parry gélido 3: ralentiza al que no está mojado")
	arena.chilled_enemies.clear()
	arena.wet_enemies[0] = 4.0
	_parried(foe)
	_check(arena.chilled_enemies[0].rate == 0.0 and is_equal_approx(arena.chilled_enemies[0].time, arena.ICE_FREEZE_DURATION * 2.0), "Parry gélido 2: congela el doble")
	for rank in [1, 3]:
		_style(true, {Upgrade.RETURN_SHOT: rank})
		foe = _foe(0, Vector2(560, 400), 900)
		var second := _foe(1, Vector2(640, 400), 900)
		arena.parry_time = 0.2
		arena._apply_enemy_hit(Vector2(515, 400), Vector2.RIGHT, 5, 10.0, false, {}, true)
		for _frame in 60:
			arena._step_projectiles(0.02)
		_check(foe.hp == 900 - roundi(arena.SPIT_DAMAGE * (1.5 if rank == 3 else 1.0)), "Devolución %d: daño devuelto" % rank)
		_check((second.hp < 900) == (rank == 3), "Devolución %d: segundo enemigo solo en el 3" % rank)
	_style(true, {Upgrade.DUEL_MARK: 3})
	foe = _foe(0, Vector2(540, 400), 900)
	_foe(1, Vector2(600, 400), 900)
	_parried(foe)
	_check(arena.duel_marks[0] == 5.0, "Marca de duelo 3: dura 5 s")
	foe.position = Vector2(540, 400)
	_swing()
	var plain: int = arena.arma.LIGHT_FIRST_DAMAGE
	_check(foe.hp == 900 - roundi(arena.RIPOSTE_DAMAGE * 1.3), "Marca de duelo 2: un 30 %% más (%d, ligero %d)" % [900 - foe.hp, plain])
	foe.hp = 0
	arena._advance_duel_marks(0.1)
	_check(arena.duel_marks.has(1) and not arena.duel_marks.has(0), "Marca de duelo 3: pasa a otro al morir el marcado")
	_style(true, {Upgrade.MACE_PARRY: 3}, "mace")
	foe = _foe(0, Vector2(540, 400), 900)
	var behind := _foe(1, Vector2(590, 400), 900)
	_parried(foe)
	_check(is_equal_approx(foe.time, arena.PARRY_STUN + 0.4), "Mazo y parada 2: aturde 0,4 s más")
	_check(behind.hp < 900, "Mazo y parada 3: el empujado choca y daña")
	_style(true, {Upgrade.SPEAR_PARRY: 3}, "spear")
	foe = _foe(0, Vector2(540, 400), 900)
	_parried(foe)
	_check(arena.arma.tips.has(0), "Lanza y parada 2: deja una punta")
	_check(is_equal_approx(foe.time, arena.PARRY_STUN + 0.4), "Lanza y parada 3: aturde 0,4 s más")

func _test_counter_batch() -> void:
	var foe: Dictionary
	var other: Dictionary
	var hp: int
	# Base: la ventana detiene todos los golpes que le caigan dentro.
	_style(true, {})
	foe = _foe(0, Vector2(540, 400), 900)
	other = _foe(1, Vector2(500, 450), 900)
	hp = arena.combat.hp
	arena.combat.stamina = 50.0
	arena.parry_time = 0.2
	_hit(foe)
	_hit(other)
	_check(arena.combat.hp == hp and other.phase == "stun", "El parry detiene todos los golpes de la ventana")
	_check(arena.combat.stamina == 50.0 + arena.Combat.LIGHT_COST, "La estamina vuelve una sola vez (%s)" % arena.combat.stamina)
	arena._advance_parry(0.3)
	_check(arena.parry_recovery == 0.0, "Un parry acertado no deja recuperación")
	_hit(foe)
	_check(arena.combat.hp < hp, "Fuera de la ventana el golpe entra")
	# Tambaleo.
	for rank in [1, 2, 3]:
		_style(true, {Upgrade.STAGGER: rank})
		foe = _foe(0, Vector2(540, 400), 900)
		other = _foe(1, Vector2(625, 400), 900)
		_parried(foe)
		_check((other.phase == "stun") == (rank >= 2), "Tambaleo %d: alcance" % rank)
		_check((other.position.x > 625.0) == (rank == 3), "Tambaleo %d: empuja solo en el 3" % rank)
		other.position = Vector2(590, 400)
		other.phase = "chase"
		_parried(foe)
		_check(other.phase == "stun" and is_equal_approx(other.time, 0.5 if rank == 1 else 0.8), "Tambaleo %d: aturde al pegado" % rank)
	# Ojo atento.
	for rank in [1, 2, 3]:
		_style(true, {Upgrade.KEEN_EYE: rank})
		arena._start_parry()
		_check(is_equal_approx(arena.parry_time, arena.PARRY_WINDOW * (1.3 if rank == 1 else 1.5)), "Ojo atento %d: ventana" % rank)
		_check(arena.combat.stamina == 84.0, "Ojo atento %d: cuesta 16 (%s)" % [rank, arena.combat.stamina])
	# Ojo atento 3: el tiempo se frena alrededor.
	_style(true, {Upgrade.KEEN_EYE: 3})
	foe = _foe(0, Vector2(540, 400), 900)
	_foe(1, Vector2(800, 400), 900)
	_parried(foe)
	_check(arena._enemy_time_rate(0) == 0.5 and arena._enemy_time_rate(1) == 1.0, "Ojo atento 3: frena solo a los cercanos")
	_check(arena.slowed.has(0) and load("res://realtime/estados_elementales.gd").de_enemigo(arena, 0).get("lento", false), "Ojo atento 3: se ve en el enemigo")
	arena._advance_parry(1.1)
	_check(arena._enemy_time_rate(0) == 1.0, "Ojo atento 3: dura 1 s")
	# Reflejo.
	for rank in [1, 2, 3]:
		_style(true, {Upgrade.REFLEX: rank})
		foe = _foe(0, Vector2(540, 400), 900)
		hp = arena.combat.hp
		_hit(foe)
		_check(arena.combat.hp == hp and foe.phase == "stun", "Reflejo %d: para solo" % rank)
		_check((arena.attack_time > 0.0 and arena.attack_riposte) == (rank == 3), "Reflejo %d: la réplica sola es del 3" % rank)
		arena.attack_time = 0.0
		arena._advance_parry(1.0)
		_hit(foe)
		_check(arena.combat.hp < hp, "Reflejo %d: no dos veces seguidas" % rank)
		hp = arena.combat.hp
		arena._advance_parry(25.0)
		_hit(foe)
		_check((arena.combat.hp == hp) == (rank >= 2), "Reflejo %d: recarga a los 20 s desde el 2" % rank)
		arena._clear_parry()
		hp = arena.combat.hp
		_hit(foe)
		_check(arena.combat.hp == hp, "Reflejo %d: vuelve en la sala siguiente" % rank)
	# Segunda intención.
	for rank in [1, 2, 3]:
		_style(true, {Upgrade.SECOND_INTENT: rank})
		foe = _foe(0, Vector2(540, 400), 900)
		_check(arena._start_parry(), "Segunda intención %d: primer parry" % rank)
		arena._advance_parry(0.3)
		_check(arena.parry_recovery == 0.0, "Segunda intención %d: sin espera" % rank)
		var before: float = arena.combat.stamina
		_check(arena._start_parry(), "Segunda intención %d: reintento" % rank)
		_check(arena.combat.stamina == (before - arena.PARRY_COST if rank == 1 else before), "Segunda intención %d: estamina" % rank)
		_hit(foe)
		_check(is_equal_approx(foe.time, arena.PARRY_STUN * (2.0 if rank == 3 else 1.0)), "Segunda intención %d: aturde (%s)" % [rank, foe.time])
		arena._clear_parry()
		for _n in 2:
			arena._start_parry()
			arena._advance_parry(0.3)
		_check(arena.parry_recovery > 0.0 and not arena._start_parry(), "Segunda intención %d: un solo reintento" % rank)
	# Réplica de rayo.
	for rank in [1, 2, 3]:
		_style(true, {Upgrade.STORM_RIPOSTE: rank})
		foe = _foe(0, Vector2(540, 400), 900)
		other = _foe(1, Vector2(540, 480), 900)
		arena.wet_enemies[0] = 4.0
		arena.wet_enemies[1] = 4.0
		_parried(foe)
		_swing()
		var resist: float = 1.0 - arena._elemental_resistance(1, arena.ELEMENT_LIGHTNING) / 100.0
		_check(900 - int(other.hp) == roundi((6 if rank == 1 else 9) * resist), "Réplica de rayo %d: salta (%d)" % [rank, 900 - int(other.hp)])
		_check(900 - int(foe.hp) > arena.RIPOSTE_DAMAGE, "Réplica de rayo %d: cae sobre el atacante" % rank)
		_check((other.phase == "stun") == (rank == 3), "Réplica de rayo %d: aturde solo en el 3" % rank)
	for ranks: Dictionary in [{Upgrade.STORM_RIPOSTE: 1}, {Upgrade.STORM_RIPOSTE: 1, Upgrade.FROST_PARRY: 1}]:
		var frost: bool = ranks.has(Upgrade.FROST_PARRY)
		_style(true, ranks)
		foe = _foe(0, Vector2(540, 400), 900)
		other = _foe(1, Vector2(540, 480), 900)
		arena.wet_enemies[1] = 4.0
		if frost:
			arena.wet_enemies[0] = 4.0
		_parried(foe)
		_swing()
		_check((other.hp < 900) == frost, "Réplica de rayo: seco no descarga; congelado al parar, sí (%s)" % frost)
	_check(Upgrade.synergy_popup([Upgrade.WATER_PULSE], Upgrade.STORM_RIPOSTE).contains("Rayo"), "Réplica de rayo avisa de su elemento")
	_check(not RunProgress.pools([], true, false, RunProgress.VERSION)[0].has(Upgrade.STORM_RIPOSTE), "Sin agua no se ofrece")
	# Racha de duelista.
	for rank in [1, 2, 3]:
		_style(true, {Upgrade.DUELIST: rank})
		foe = _foe(0, Vector2(540, 400), 900)
		_parried(foe)
		foe.position = Vector2(540, 400)
		_swing()
		_check(900 - int(foe.hp) == roundi(arena.RIPOSTE_DAMAGE * 1.25), "Racha %d: +25 %% (%d)" % [rank, 900 - int(foe.hp)])
		for _n in 6:
			_parried(foe)
		_check(arena.duel_streak == (3 if rank == 1 else 5), "Racha %d: tope (%d)" % [rank, arena.duel_streak])
		arena._advance_parry(0.3)  # se cierra la ventana: este golpe sí entra
		_hit(foe)
		_check(arena.duel_streak == (4 if rank == 3 else 0), "Racha %d: al recibir daño (%d)" % [rank, arena.duel_streak])
	# Savia robada.
	for rank in [1, 2, 3]:
		_style(true, {Upgrade.SAP_STEAL: rank})
		foe = _foe(0, Vector2(540, 400), 900)
		arena.combat.mana = 50.0
		arena.combat.hp = 20
		_parried(foe)
		_check(arena.combat.mana == (56.0 if rank == 1 else 60.0), "Savia robada %d: maná (%s)" % [rank, arena.combat.mana])
		_check(arena.combat.hp == (21 if rank == 3 else 20), "Savia robada %d: cura solo en el 3" % rank)
		for _n in 12:
			_parried(foe)
		_check(arena.combat.hp == (28 if rank == 3 else 20), "Savia robada %d: tope por sala (%d)" % [rank, arena.combat.hp])
		arena._clear_parry()
		_parried(foe)
		_check(arena.combat.hp == (29 if rank == 3 else 20), "Savia robada %d: sala nueva" % rank)
	# Réplica en abanico.
	for rank in [0, 1, 2]:
		_style(true, {Upgrade.FAN_RIPOSTE: rank} if rank > 0 else {})
		foe = _foe(0, Vector2(540, 400), 900)
		other = _foe(1, Vector2(505, 450), 900)
		_parried(foe)
		_swing()
		_check((other.hp < 900) == (rank >= 1), "Abanico %d: alcanza al lado" % rank)
		arena.attack_time = 0.0
		arena.player = Vector2(500, 400)
		foe = _foe(0, Vector2(540, 400), 900)
		other = _foe(1, Vector2(455, 400), 900)
		_parried(foe)
		_swing()
		_check((other.hp < 900) == (rank >= 2), "Abanico %d: detrás solo en círculo" % rank)
	_style(true, {Upgrade.FAN_RIPOSTE: 3})
	foe = _foe(0, Vector2(540, 400), 900)
	other = _foe(1, Vector2(530, 420), 1)
	_parried(foe)
	_swing()
	_check(other.hp == 0 and arena.parry_followup > 0.0, "Abanico 3: si derrota, otra réplica")
	arena._queue_attack("light")
	arena._buffered_attack_step(0.01)
	_check(arena.attack_riposte and not arena.attack_resolved and arena.attack_time > 0.0, "Abanico 3: sale enseguida")
	# Las expediciones empezadas conservan su reparto.
	var old: Array = RunProgress.pools([Upgrade.WATER_PULSE], true, false, RunProgress.COUNTER_BATCH_VERSION - 1)[0]
	var now: Array = RunProgress.pools([Upgrade.WATER_PULSE], true, false, RunProgress.COUNTER_BATCH2_VERSION - 1)[0]
	_check(old.size() == 8 and now.size() == 16, "Contraataque: antes ocho, ahora dieciséis (%d %d)" % [old.size(), now.size()])

## Cuánto quita a Caelan un golpe de `damage` de ese enemigo.
func _taken(foe: Dictionary, damage: int = 20) -> int:
	arena.combat.hp = arena.combat.max_hp()
	_hit(foe, damage)
	return arena.combat.max_hp() - arena.combat.hp

## Lo que quita a `foe` un golpe suelto, con él delante y los demás lejos.
func _dealt(index: int, heavy := false) -> int:
	for other in arena.enemies.size():
		arena.enemies[other].position = Vector2(900, 650)
	arena.player = Vector2(500, 400)
	var foe := _foe(index, Vector2(540, 400), 900)
	foe.phase = "chase"
	arena.combat.stamina = 100.0
	_swing(heavy)
	arena.attack_time = 0.0
	return 900 - int(foe.hp)

func _walk() -> float:
	var from: float = arena.player.x
	Input.action_press("move_right")
	arena._physics_process(0.05)
	Input.action_release("move_right")
	return arena.player.x - from

func _telegraph(foe: Dictionary) -> void:
	foe.phase = "tell"
	foe.time = 0.8
	foe.duration = 0.8

func _test_counter_batch_2() -> void:
	var foe: Dictionary
	var other: Dictionary
	var third: Dictionary
	# Salida limpia.
	_style(true, {})
	var plain := _walk()
	for rank in [1, 2, 3]:
		_style(true, {Upgrade.CLEAN_EXIT: rank})
		foe = _foe(0, Vector2(540, 400), 900)
		_parried(foe)
		_check(arena.clean_time == (1.0 if rank == 1 else 2.0), "Salida limpia %d: dura (%s)" % [rank, arena.clean_time])
		foe.position = Vector2(505, 400)
		foe.phase = "chase"
		arena._separate_player()
		_check(arena.player == Vector2(500, 400), "Salida limpia %d: atraviesas" % rank)
		foe.position = Vector2(900, 650)
		var fast := _walk()
		_check(plain > 0.0 and is_equal_approx(fast / plain, 1.3), "Salida limpia %d: más rápido (%s / %s)" % [rank, fast, plain])
		foe.position = arena.player + Vector2(5, 0)
		_telegraph(foe)
		arena._advance_parry(0.01)
		_check((foe.phase == "stun") == (rank == 3), "Salida limpia %d: corta avisos solo en el 3" % rank)
		foe.phase = "chase"
		arena._advance_parry(2.1)
		arena._separate_player()
		_check(arena.player.distance_to(foe.position) > 5.0, "Salida limpia %d: al acabar vuelves a chocar" % rank)
	# Desafío.
	for rank in [1, 2, 3]:
		_style(true, {Upgrade.CHALLENGE: rank})
		foe = _foe(0, Vector2(540, 400), 900)
		other = _foe(1, Vector2(460, 400), 900)
		_parried(foe)
		arena._advance_parry(0.3)
		var full := _taken(foe)
		var less := _taken(other)
		_check(full > 0 and less == roundi(full * (0.7 if rank == 1 else 0.5)), "Desafío %d: los demás pegan menos (%d de %d)" % [rank, less, full])
		arena._advance_parry(3.0)
		_check(_taken(other) == full, "Desafío %d: dura 3 s" % rank)
		foe = _foe(0, Vector2(540, 400), 10)
		arena.player = Vector2(500, 400)
		_parried(foe)
		arena.combat.stamina = 30.0
		_swing()
		_check(foe.hp == 0, "Desafío %d: la réplica derrota" % rank)
		_check((arena.combat.stamina == arena.Combat.STAMINA_MAX) == (rank == 3), "Desafío %d: estamina solo en el 3 (%s)" % [rank, arena.combat.stamina])
	# Anticipación.
	for rank in [1, 2, 3]:
		_style(true, {Upgrade.ANTICIPATION: rank})
		foe = _foe(0, Vector2(540, 400), 900)
		other = _foe(1, Vector2(460, 400), 900)
		foe.kind = arena.KIND_JUMPER
		other.kind = arena.KIND_WATCH
		var base := _taken(foe)
		_parried(foe)
		arena._advance_parry(0.3)
		_check(_taken(foe) == roundi(base * (0.9 if rank == 1 else 0.85)), "Anticipación %d: un parry (%d)" % [rank, _taken(foe)])
		for _n in 4:
			_parried(foe)
		arena._advance_parry(1.0)
		_check(_taken(foe) == roundi(base * (0.7 if rank == 1 else 0.55)), "Anticipación %d: tope (%d)" % [rank, _taken(foe)])
		_check(_taken(other) == base, "Anticipación %d: solo ese tipo" % rank)
		var unknown := _dealt(1)
		var known := _dealt(0)
		_check(known == (roundi(unknown * 1.3) if rank == 3 else unknown), "Anticipación %d: daño (%d / %d)" % [rank, known, unknown])
		arena._clear_parry()
		_check(_taken(foe) == base, "Anticipación %d: cada sala de cero" % rank)
		arena.projectiles.clear()
		arena.projectiles.append({"position": arena.player + Vector2(20, 0), "direction": Vector2.LEFT, "time": 1.0, "kind": arena.KIND_SPITTER})
		arena.combat.invulnerable = 0.0
		arena.parry_time = 0.2
		arena._step_projectiles(0.1)
		_check(arena.studied.get(arena.KIND_SPITTER, 0) == 1, "Anticipación %d: también de sus proyectiles" % rank)
	# Desvío.
	for rank in [1, 2, 3]:
		_style(true, {Upgrade.DEFLECTION: rank})
		var here: Array = range(arena.enemies.size()).filter(func(i: int) -> bool: return arena._enemy_available(i))
		foe = _foe(here[0], Vector2(540, 400), 900)
		other = _foe(here[1], Vector2(575, 400), 900)
		third = _foe(here[2], Vector2(540, 455), 900)
		_parried(foe)
		_check(900 - int(other.hp) == (10 if rank == 1 else 18), "Desvío %d: el pegado lo recibe (%d)" % [rank, 900 - int(other.hp)])
		_check((third.hp < 900) == (rank == 3), "Desvío %d: todos solo en el 3" % rank)
		_check(foe.hp == 900, "Desvío %d: al parado no" % rank)
	# Estela.
	for rank in [1, 2, 3]:
		_style(true, {Upgrade.RIPOSTE_WAKE: rank})
		foe = _foe(0, Vector2(560, 400), 900)
		_parried(foe)
		foe.position = Vector2(560, 400)
		_swing()
		_check(arena.wakes.size() == 1 and arena.wakes[0].time == (2.0 if rank == 1 else 4.0), "Estela %d: queda en el suelo" % rank)
		if arena.wakes.is_empty():
			continue
		other = _foe(1, arena.wakes[0].from.lerp(arena.wakes[0].to, 0.5), 900)
		arena._advance_wakes(0.1)
		arena._advance_wakes(0.1)
		_check(900 - int(other.hp) == 6, "Estela %d: hiere una vez (%d)" % [rank, 900 - int(other.hp)])
		_check(not arena.wet_enemies.has(1) and not arena.burns.has(1), "Estela %d: sin elementos no lleva nada" % rank)
		arena._advance_wakes(5.0)
		_check(arena.wakes.is_empty(), "Estela %d: se seca" % rank)
	for rank in [2, 3]:
		_style(true, {Upgrade.RIPOSTE_WAKE: rank, Upgrade.WATER_PULSE: 1, Upgrade.EMBER_HEAVY: 1})
		foe = _foe(0, Vector2(560, 400), 900)
		_parried(foe)
		foe.position = Vector2(560, 400)
		_swing()
		if arena.wakes.is_empty():
			_check(false, "Estela %d con elementos: no hay estela" % rank)
			continue
		other = _foe(1, arena.wakes[0].from.lerp(arena.wakes[0].to, 0.5), 900)
		arena._advance_wakes(0.1)
		_check(arena.wet_enemies.has(1) == (rank == 3) and arena.burns.has(1) == (rank == 3), "Estela %d: elementos solo en el 3" % rank)
	# Pulso cargado.
	for rank in [1, 2, 3]:
		_style(true, {Upgrade.CHARGED_PULSE: rank})
		foe = _foe(0, Vector2(540, 400), 900)
		for _n in 5:
			_parried(foe)
		var charges := 2 if rank == 1 else 3
		_check(arena.pulse_charges == charges, "Pulso cargado %d: tope (%d)" % [rank, arena.pulse_charges])
		foe.position = Vector2(500.0 + arena.PULSE_REACH * 1.25, 400)
		foe.phase = "chase"
		arena.combat.mana = 100.0
		_check(arena._start_pulse(), "Pulso cargado %d: sale" % rank)
		_check(900 - int(foe.hp) == 8 * charges, "Pulso cargado %d: daño y alcance (%d)" % [rank, 900 - int(foe.hp)])
		_check(arena.combat.mana == (100.0 if rank == 3 else 100.0 - arena.Combat.PULSE_COST), "Pulso cargado %d: maná (%s)" % [rank, arena.combat.mana])
		_check(arena.pulse_charges == 0, "Pulso cargado %d: se gastan" % rank)
		arena.pulse_time = 0.0
	# Golpe a tiempo.
	for rank in [1, 2, 3]:
		_style(true, {Upgrade.TIMED_STRIKE: rank, Upgrade.SAP_STEAL: 1})
		foe = _foe(0, Vector2(540, 400), 900)
		_telegraph(foe)
		arena.combat.mana = 50.0
		_swing(true)
		_check(arena.parry_followup > 0.0 and foe.phase == "stun", "Golpe a tiempo %d: cuenta como parry" % rank)
		_check(arena.combat.mana == 66.0, "Golpe a tiempo %d: activa las de parry (%s)" % [rank, arena.combat.mana])  # 10 del pesado y 6 de Savia
		var spent: float = arena.Combat.STAMINA_MAX - arena.combat.stamina
		_check(spent == (0.0 if rank >= 2 else arena.Combat.HEAVY_COST - arena.Combat.LIGHT_COST), "Golpe a tiempo %d: estamina (%s)" % [rank, spent])
		arena._queue_attack("light")
		arena._buffered_attack_step(0.01)
		_check(arena.attack_riposte and not arena.attack_resolved and arena.attack_time > 0.0, "Golpe a tiempo %d: la réplica corta la recuperación" % rank)
		foe.position = Vector2(540, 400)
		var before := int(foe.hp)
		arena._advance_attack(arena.attack_impact + 0.001)
		_check(before - int(foe.hp) == arena.RIPOSTE_DAMAGE * (2 if rank == 3 else 1), "Golpe a tiempo %d: réplica (%d)" % [rank, before - int(foe.hp)])
		arena.attack_time = 0.0
		arena._advance_parry(1.0)
		foe = _foe(0, Vector2(540, 400), 900)
		foe.phase = "chase"
		arena.player = Vector2(500, 400)
		arena.combat.stamina = 100.0
		_swing(true)
		_check(arena.parry_followup == 0.0, "Golpe a tiempo %d: sin aviso no cuenta" % rank)
	for ranks: Dictionary in [{}, {Upgrade.TIMED_STRIKE: 1}]:
		_style(true, ranks, "spear")
		foe = _foe(0, Vector2(540, 400), 900)
		_telegraph(foe)
		_swing(true)
		_check((arena.parry_followup > 0.0) == ranks.has(Upgrade.TIMED_STRIKE), "Golpe a tiempo con lanza (%s)" % ranks.has(Upgrade.TIMED_STRIKE))
	# Las expediciones empezadas conservan su reparto.
	var fresh: Array = RunProgress.pools([Upgrade.WATER_PULSE], true, false, RunProgress.VERSION)[0]
	_check(fresh.size() == 23, "Contraataque: ahora veintitrés (%d)" % fresh.size())
	_check(Upgrade.synergy_popup([Upgrade.WATER_PULSE], Upgrade.RIPOSTE_WAKE) != "", "Estela avisa de su elemento")

func _test_berserker_ranks() -> void:
	for rank in [2, 3]:
		_style(false, {Upgrade.RELENTLESS: rank})
		_foe(0, Vector2(540, 400), 900)
		arena.rage = 36.0
		arena.attack_heavy = false
		arena.combat.stamina = 10.0
		_strike()
		_check(arena.combat.stamina == 10.0 + (8.0 if rank == 3 else 5.0), "Sin respiro %d" % rank)
	_style(false, {Upgrade.SMOLDER: 2})
	arena.rage = 80.0
	arena._advance_rage(60.0)
	_check(arena.rage == 55.0, "Rescoldo 2: no baja de 55")
	_style(false, {Upgrade.SMOLDER: 3})
	_foe(0, Vector2(540, 400), 900)
	_strike()
	var held: float = arena.rage
	arena._advance_rage(2.9)
	_check(held > 0.0 and arena.rage == held, "Rescoldo 3: 3 s sin bajar tras golpear")
	_style(false, {Upgrade.BLOODTHIRST: 3})
	_foe(0, Vector2(540, 400), 1)
	arena.combat.hp = 20
	arena.rage = arena.RAGE_MAX
	arena._start_fury()
	arena._advance_attack(arena.attack_impact + 0.001)
	_check(arena.rage == 35.0, "Sed de sangre 2: 35 de ira")
	_check(arena.combat.hp == 23, "Sed de sangre 3: cura 3")
	_style(false, {Upgrade.BURNING_FURY: 3})
	_foe(0, Vector2(540, 400), 900)
	arena.rage = arena.RAGE_MAX
	arena._start_fury()
	arena._advance_attack(arena.attack_impact + 0.001)
	_check(arena.burns.has(0) and arena.burns[0].stacks == 2, "Furia ardiente 2: dos cargas")
	_check(not arena.burning_ground.is_empty(), "Furia ardiente 3: deja el suelo ardiendo")
	arena.burns.clear()
	arena.burning_ground[0].tick = 0.0
	arena._step_fire(0.05)
	_check(arena.burns.has(0), "Furia ardiente 3: quema a quien lo pisa")

func _fury_hit() -> void:
	arena.rage = arena.RAGE_MAX
	arena._start_fury()
	arena._advance_attack(arena.attack_impact + 0.001)
	arena.hitstop_remaining = 0.0

func _test_berserker_batch() -> void:
	_style(false, {Upgrade.BITE: 1})
	_foe(0, Vector2(540, 400), 900)
	arena.combat.hp = 10
	for hit in 3:
		arena.rage = 60.0
		_strike()
	_check(arena.combat.hp == 11, "Mordisco: el tercer golpe cura 1")
	_style(false, {Upgrade.BITE: 3})
	_foe(0, Vector2(540, 400), 900)
	arena.combat.hp = 10
	for hit in 8:
		arena.rage = 60.0
		arena.enemies[0].position = Vector2(540, 400)
		_strike(true)
	_check(arena.combat.hp == 18, "Mordisco 3: el pesado cura 2 y el tope es 8 por sala")
	_style(false, {Upgrade.OPEN_WOUND: 3})
	var foe := _foe(0, Vector2(540, 400), 900)
	_hit(foe, 8)
	var hurt: int = arena.combat.hp
	arena.rage = 0.0
	for hit in 6:
		foe.position = Vector2(540, 400)
		_strike()
	_check(arena.combat.hp == hurt + 4, "Herida abierta: recupera hasta la mitad")
	_check(arena.rage == 6 * arena.RAGE_LIGHT + 15.0, "Herida abierta 3: 15 de ira al recuperarlo todo")
	_hit(foe, 8)
	hurt = arena.combat.hp
	arena._advance_rage(4.1)
	_strike()
	_check(arena.combat.hp == hurt, "Herida abierta: pasado el tiempo no recupera")
	_style(false, {Upgrade.CORNERED: 1})
	arena.combat.hp = 5
	arena.rage = 0.0
	arena._gain_rage(10.0)
	_check(arena.rage == 15.0, "Acorralado: la ira se llena un 50 % más")
	_style(false, {Upgrade.CORNERED: 3})
	for index in 2:
		_foe(index, Vector2(540, 370 + index * 20), 900)
	arena.combat.hp = 5
	_fury_hit()
	_check(arena.combat.hp == 9, "Acorralado 3: Espacio cura 2 por enemigo alcanzado")
	_style(false, {Upgrade.BLOOD_BLOW: 1})
	foe = _foe(0, Vector2(540, 400), 900)
	_strike(true)
	var plain: int = 900 - int(foe.hp)
	foe.hp = 900
	foe.position = Vector2(540, 400)
	arena.rage = 60.0
	_strike(true)
	_check(900 - int(foe.hp) > plain and arena.rage == 40.0, "Golpe de sangre: gasta 20 y pega más")
	_style(false, {Upgrade.BLOOD_BLOW: 3})
	_foe(0, Vector2(540, 400), 1)
	arena.rage = 60.0
	_strike(true)
	_check(arena.rage == 60.0, "Golpe de sangre 3: si derrota, devuelve la ira")
	var dealt := []
	for ranks: Dictionary in [{}, {Upgrade.AT_EDGE: 1}, {Upgrade.AT_EDGE: 2}]:
		_style(false, ranks)
		foe = _foe(0, Vector2(540, 400), 900)
		arena.rage = arena.RAGE_MAX
		_strike()
		dealt.append(900 - int(foe.hp))
	_check(dealt[1] > dealt[0] and dealt[2] > dealt[1], "Al límite: más daño con la barra llena %s" % [dealt])
	_style(false, {Upgrade.AT_EDGE: 3})
	foe = _foe(0, Vector2(540, 400), 900)
	arena.rage = arena.RAGE_MAX
	_strike()
	_check(foe.position.x > 560.0, "Al límite 3: empuja")
	_style(false, {Upgrade.AFTERMATH: 3})
	_foe(0, Vector2(540, 400), 900)
	arena.combat.stamina = 5.0
	_fury_hit()
	for step in 40:
		arena._advance_attack(0.1)
	_check(arena.fury.is_empty() and arena.combat.stamina == 100.0, "Resaca: recuperas la estamina")
	arena.hitstop_remaining = 0.0
	arena._start_attack(false)
	_check(is_equal_approx(arena.combat.stamina, 100.0 - arena.Combat.LIGHT_COST * arena.arma.stamina_ratio() * 0.5), "Resaca 2: a mitad de coste")
	arena.rage = 0.0
	arena._gain_rage(10.0)
	_check(arena.rage == 20.0, "Resaca 3: la ira se llena el doble")
	_style(false, {Upgrade.OPEN_WOUND: 1, Upgrade.BLOODTHIRST: 1})
	foe = _foe(0, Vector2(900, 650), 900)
	_hit(foe, 9)
	hurt = arena.combat.hp
	_foe(0, Vector2(540, 400), 1)
	_foe(1, Vector2(900, 650), 900)
	_strike()
	_check(arena.combat.hp == hurt + 3, "Festín: una derrota recupera todo")
	_style(false, {Upgrade.BLOOD_BLOW: 1, Upgrade.BURNING_FURY: 1})
	_foe(0, Vector2(540, 400), 900)
	arena.rage = 60.0
	_strike(true)
	_check(arena.burns.has(0), "Sangre hirviendo: quema")
	_style(false, {Upgrade.CORNERED: 1, Upgrade.AT_EDGE: 3})
	foe = _foe(0, Vector2(540, 400), 900)
	arena.combat.hp = 5
	arena.rage = 60.0
	_strike()
	_check(foe.position.x > 560.0, "Sin salida: desde 60 de ira")
	var old := RunProgress.pools([], false, false, RunProgress.BERSERKER_BATCH_VERSION - 1, [], "sword", true)
	_check(old[0].size() == 4, "Las expediciones empezadas conservan sus cuatro")

func _test_mace_rage() -> void:
	for charge: float in [0.0, 1.0]:
		_style(false, {}, "mace")
		_foe(0, Vector2(540, 400), 900)
		arena.rage = 0.0
		arena.attack_charge = charge
		_strike(true)
		_check(arena.rage == 20.0 + 15.0 * charge, "Pesado del mazo: ira según la carga (%s)" % arena.rage)

func _spend_fury() -> void:
	_fury_hit()
	for step in 40:
		arena._advance_attack(0.1)

func _test_berserker_batch_two() -> void:
	for rank in [1, 2]:
		_style(false, {Upgrade.RED_ARMOR: rank})
		_spend_fury()
		_check(arena.combat.shield == (4 if rank == 1 else 8), "Coraza roja %d" % rank)
	var foe := _foe(0, Vector2(540, 400), 900)
	var hp: int = arena.combat.hp
	_hit(foe, 6)
	_check(arena.combat.hp == hp and arena.combat.shield == 2, "Coraza roja: absorbe el daño")
	_style(false, {Upgrade.RED_ARMOR: 3})
	_spend_fury()
	arena.combat.hp = 20
	arena._advance_rage(5.1)
	_check(arena.combat.hp == 23 and arena.combat.shield == 0, "Coraza roja 3: si aguanta, cura 3")
	_style(false, {Upgrade.RED_ARMOR: 1, Upgrade.CORNERED: 1})
	arena.combat.hp = 5
	_spend_fury()
	_check(arena.combat.shield == 8, "Segunda piel: absorbe el doble")
	for rank in [1, 3]:
		_style(false, {Upgrade.WAR_DRINK: rank})
		arena.rage = 0.0
		arena._drink_done()
		_check(arena.rage == (30.0 if rank == 1 else 50.0), "Trago de guerra %d: ira" % rank)
	_foe(0, Vector2(540, 400), 900)
	arena.combat.hp = 10
	_strike()
	_check(arena.combat.hp == 11, "Trago de guerra 3: cada golpe cura 1")
	_style(false, {Upgrade.CHAIN: 1})
	foe = _foe(0, Vector2(540, 400), 900)
	arena.rage = 0.0
	for hit in 4:
		foe.position = Vector2(540, 400)
		_strike()
	_check(arena.rage == 4 * arena.RAGE_LIGHT + 10.0, "Cadena: el cuarto golpe da 10 más")
	for rank in [2, 3]:
		_style(false, {Upgrade.CHAIN: rank})
		foe = _foe(0, Vector2(540, 400), 900)
		for hit in 2:
			foe.position = Vector2(540, 400)
			_strike()
		_hit(foe, 2)
		arena.rage = 0.0
		foe.position = Vector2(540, 400)
		_strike()
		_check(arena.rage == arena.RAGE_LIGHT + (10.0 if rank == 3 else 0.0), "Cadena %d: recibir un golpe" % rank)
	for ranks: Dictionary in [{Upgrade.BOOM: 1}, {Upgrade.BOOM: 3, Upgrade.BURNING_FURY: 1}]:
		_style(false, ranks)
		foe = _foe(0, Vector2(575, 400), 900)
		arena.rage = arena.RAGE_MAX
		arena._start_fury()
		_check(foe.phase == "stun", "Estruendo aturde")
		if ranks[Upgrade.BOOM] == 3:
			_check(foe.position.x < 575.0 and arena.burns.has(0), "Estruendo 3 atrae; con Furia ardiente, quema")
	for rank in [1, 3]:
		_style(false, {Upgrade.ROAR: rank})
		foe = _foe(0, Vector2(540, 400), 900)
		arena.rage = 40.0
		arena.combat.stamina = 10.0
		arena._start_pulse()
		_check(int(foe.hp) == 900 - (10 if rank == 1 else 18) and arena.rage == 20.0, "Rugido %d: gasta ira y daña" % rank)
		_check(arena.combat.stamina == (10.0 if rank == 1 else 20.0), "Rugido %d: estamina" % rank)
	_style(false, {Upgrade.PRESENCE: 1})
	foe = _foe(0, Vector2(640, 400), 900)
	arena.rage = 60.0
	_check(is_equal_approx(arena._presence_rate(0), 0.8), "Presencia: los avisos duran un 25 % más")
	arena.rage = 40.0
	_check(arena._presence_rate(0) == 1.0, "Presencia pide 50 de ira")
	arena.rage = 60.0
	foe.position = Vector2(700, 400)
	_check(arena._presence_rate(0) == 1.0, "Presencia tiene alcance")
	_style(false, {Upgrade.PRESENCE: 1, Upgrade.AT_EDGE: 1})
	_foe(0, Vector2(700, 400), 900)
	arena.rage = arena.RAGE_MAX
	_check(arena._presence_rate(0) < 1.0, "Dominio: el doble de distancia")
	var lost := []
	for rank in [2, 3]:
		_style(false, {Upgrade.PRESENCE: rank})
		foe = _foe(0, Vector2(540, 400), 900)
		arena.rage = 60.0
		hp = arena.combat.hp
		_hit(foe, 12)
		lost.append(hp - arena.combat.hp)
	_check(lost[1] < lost[0], "Presencia 3: menos daño %s" % [lost])
	_check(RunProgress.pools([], false, false, RunProgress.BERSERKER_BATCH_TWO_VERSION - 1, [], "sword", true)[0].size() == 10, "Las empezadas conservan diez")

func _test_berserker_batch_three() -> void:
	var foe: Dictionary
	var hp: int
	# Represalia: empuja al siguiente cuadro y tiene espera.
	for rank in [1, 2, 3]:
		_style(false, {Upgrade.REPRISAL: rank})
		foe = _foe(0, Vector2(540, 400), 900)
		arena.rage = 60.0
		_hit(foe, 2)
		arena._advance_rage(0.01)
		_check(foe.position.x > 540.0 and (foe.phase == "stun") == (rank >= 2), "Represalia %d" % rank)
		_check(arena.reprisal_rest == (3.0 if rank == 3 else 6.0), "Represalia %d: espera" % rank)
	# Rodeado.
	for rank in [1, 2]:
		_style(false, {Upgrade.SURROUNDED: rank})
		foe = _foe(0, Vector2(540, 400), 900)
		_foe(1, Vector2(460, 400), 900)
		arena.rage = 0.0
		hp = arena.combat.hp
		_hit(foe, 25)
		_check(hp - arena.combat.hp == (21 if rank == 1 else 19), "Rodeado %d: menos daño (%d)" % [rank, hp - arena.combat.hp])
	_style(false, {Upgrade.SURROUNDED: 3})
	foe = _foe(0, Vector2(540, 400), 900)
	_foe(1, Vector2(460, 400), 900)
	arena.rage = 60.0
	arena.rage_quiet = 0.0
	arena._advance_rage(1.0)
	_check(arena.rage < 60.0, "Rodeado 3 pide tres enemigos")
	# Terror: al derrotar, los de alrededor retroceden aturdidos.
	for rank in [1, 2]:
		_style(false, {Upgrade.TERROR: rank})
		_foe(0, Vector2(540, 400), 1)
		foe = _foe(1, Vector2(600, 400), 900)
		_strike()
		_check(foe.phase == "stun" and foe.position.x > 600.0 and is_equal_approx(foe.time, 1.0 if rank == 1 else 1.5), "Terror %d" % rank)
	# Golpe final.
	for rank in [1, 2]:
		_style(false, {Upgrade.FINAL_BLOW: rank}, "mace")
		foe = _foe(0, Vector2(540, 400), 900)
		arena.rage = arena.RAGE_MAX
		arena._start_fury()
		_spend_swings()
		_check(int(foe.hp) == 900 - (105 if rank == 1 else 140), "Golpe final %d (%d)" % [rank, 900 - int(foe.hp)])
	# Frenesí.
	for rank in [1, 3]:
		_style(false, {Upgrade.FRENZY: rank, Upgrade.BLOODTHIRST: 1}, "mace")
		_foe(0, Vector2(540, 400), 1)
		arena.rage = arena.RAGE_MAX
		arena.combat.stamina = 10.0
		arena._start_fury()
		arena._resolve_attack()
		_check(arena.fury.left == 2 and arena.combat.stamina == 20.0, "Frenesí %d: golpe extra y Furia sin fin" % rank)
		arena.rage = 0.0
		arena.attack_resolved = true
		_spend_swings()
		_check(arena.fury.is_empty() and arena.rage == (25.0 if rank == 3 else 0.0), "Frenesí %d: al acabar (%d)" % [rank, arena.rage])
	# Arrebato.
	for rank in [1, 2, 3]:
		_style(false, {Upgrade.OUTBURST: rank}, "mace")
		foe = _foe(0, Vector2(540, 400), 900 if rank < 3 else 1)
		var least := 70.0 if rank == 1 else 50.0
		arena.rage = least - 1.0
		_check(not arena._start_fury(), "Arrebato %d: pide %d" % [rank, least])
		arena.rage = least
		_check(arena._start_fury() and arena.rage == 0.0, "Arrebato %d: sale antes" % rank)
		_spend_swings()
		if rank < 3:
			_check(int(foe.hp) == 900 - roundi(70.0 * least / 100.0), "Arrebato %d: daño (%d)" % [rank, 900 - int(foe.hp)])
		else:
			_check(arena.rage == 25.0, "Arrebato 3: recupera la mitad")
	_style(false, {Upgrade.OUTBURST: 1, Upgrade.FINAL_BLOW: 1}, "mace")
	foe = _foe(0, Vector2(540, 400), 900)
	arena.rage = 70.0
	arena._start_fury()
	_spend_swings()
	_check(int(foe.hp) == 900 - 105, "Todo o nada: daño completo (%d)" % (900 - int(foe.hp)))
	# Uno contra todos.
	_style(false, {Upgrade.ROAR: 1, Upgrade.SURROUNDED: 1})
	foe = _foe(0, Vector2(540, 400), 900)
	arena.rage = 40.0
	arena._start_pulse()
	_check(int(foe.hp) == 900 - 14, "Uno contra todos (%d)" % (900 - int(foe.hp)))
	_check(RunProgress.pools([], false, false, RunProgress.BERSERKER_BATCH_THREE_VERSION - 1, [], "sword", true)[0].size() == 16, "Las empezadas conservan dieciséis")

## Texto del popup al ofrecer `id` llevando `held`, ya posado en la carta.
func _popup_of(id: String, held: Array) -> String:
	arena.hud._label_card(id, 1, held)
	var card: Control = arena.hud._upgrade_cards[id]
	card.get_child(0).mouse_entered.emit()
	return card.get_child(2).get_child(0).text if card.get_child(2).visible else ""

## Todas las sinergias, en las dos direcciones, y las que pone el arma.
func _test_synergy_popups() -> void:
	_style(false, {})
	for nombre: String in Upgrade.SYNERGIES:
		var par: Array = Upgrade.SYNERGIES[nombre]
		for lado in 2:
			_check(_popup_of(par[lado], [par[1 - lado]]).contains(nombre), "Popup %s al ofrecer %s" % [nombre, par[lado]])
	for reaccion: Array in Upgrade.REACTIONS:
		for lado in 2:
			for id: String in reaccion[1 + lado]:
				for other: String in reaccion[2 - lado]:
					if not id.begins_with(Upgrade.ARMA):
						var text := _popup_of(id, [other])
						_check(text.contains("◆ %s (con %s)" % [reaccion[0], Upgrade.display_name(other)]) and text.contains(reaccion[3]), "Popup %s: %s con %s" % [reaccion[0], id, other])
	# Ningún texto de carta se corta.
	var cut := []
	for id: String in arena.hud._upgrade_cards:
		var text: Label = arena.hud._upgrade_cards[id].get_child(1)
		var look := func(where: String) -> void:
			if text.get_visible_line_count() < text.get_line_count():
				cut.append("%s %s" % [id, where])
		arena.hud._show_cards([id])
		look.call("oferta")
		for rank in range(1, 2 + Upgrade.RANKS.get(id, []).size()):
			arena.hud._label_card(id, rank, [])
			look.call("rango %d" % rank)
			if rank > 1:  # en el altar lleva además la descripción
				arena.hud._label_swap({"forget": "", "offer": [id], "rank": rank}, {"choices": []})
				look.call("altar %d" % rank)
	_check(cut.is_empty(), "Textos de carta cortados %s" % [cut])
	# El Viento de la espada cuenta como Corte de vendaval.
	var wind := Upgrade.ARMA + "wind"
	_check(_popup_of(Upgrade.GUARD_WAVE, [wind]).contains("Onda de vendaval (con el Viento del arma)"), "Popup con el Viento del arma")
	_check(Upgrade.synergy_completed([Upgrade.GUARD_WAVE, wind], Upgrade.GUARD_WAVE) == "Onda de vendaval", "Aviso al conseguirla con el Viento")
	_check(Upgrade.synergies_with([Upgrade.GUARD_WAVE, wind], Upgrade.GUARD_WAVE) == ["Onda de vendaval"], "El altar avisa de la del Viento")
	arena.weapon_addons = ["fire", "wind"]
	_check(arena._combo_held().has(Upgrade.ARMA + "fire") and arena._combo_held().has(wind), "El arma cuenta para combinar")
	arena._sync()
	_check(arena.hud._state.run_progress.combo.has(wind), "El HUD recibe lo que pone el arma")
	arena.weapon_addons = []
	# Ensañamiento: el aturdimiento de Estruendo dura el doble.
	var times := []
	for ranks: Dictionary in [{Upgrade.BOOM: 1}, {Upgrade.BOOM: 1, Upgrade.NO_MERCY: 1}]:
		_style(false, ranks)
		var foe := _foe(0, Vector2(575, 400), 900)
		arena.rage = arena.RAGE_MAX
		arena._start_fury()
		times.append(float(foe.time))
	_check(times[1] == times[0] * 2.0, "Ensañamiento %s" % [times])

func _test_berserker_batch_four() -> void:
	var foe: Dictionary
	var hp: int
	# Quiebro: sin ira para Espacio, salta.
	for rank in [1, 2]:
		_style(false, {Upgrade.DODGE: rank})
		arena.rage = 0.0
		_check(arena._queue_attack("fury") and arena.dodge_time > 0.0 and arena.combat.invulnerable > 0.0, "Quiebro %d: salta" % rank)
		_check(arena.combat.stamina == (70.0 if rank == 1 else 80.0), "Quiebro %d: estamina" % rank)
	_style(false, {Upgrade.DODGE: 3})
	foe = _foe(0, Vector2(520, 400), 900)
	arena.rage = 0.0
	arena._queue_attack("fury")
	arena._advance_rage(0.05)
	_check(foe.position.x > 520.0, "Quiebro 3 aparta")
	# Quebrantar.
	for rank in [1, 2]:
		_style(false, {Upgrade.SUNDER: rank})
		foe = _foe(0, Vector2(540, 400), 900)
		_strike(true)
		arena.rage = 0.0
		hp = arena.combat.hp
		_hit(foe, 20)
		_check(hp - arena.combat.hp == (15 if rank == 1 else 12), "Quebrantar %d (%d)" % [rank, hp - arena.combat.hp])
	# Desbordamiento, con y sin elementos.
	for ranks: Dictionary in [{Upgrade.OVERFLOW: 1}, {Upgrade.OVERFLOW: 2, Upgrade.BURNING_FURY: 1, Upgrade.WATER_PULSE: 1}]:
		_style(false, ranks)
		foe = _foe(0, Vector2(540, 400), 900)
		arena.rage = 99.0
		arena._gain_rage(5.0)
		arena._advance_rage(1.0)
		var elements: bool = ranks.has(Upgrade.BURNING_FURY)
		_check(int(foe.hp) == 900 - (18 if elements else 10), "Desbordamiento: daño (%d)" % (900 - int(foe.hp)))
		_check(arena.burns.has(0) == elements and arena.wet_enemies.has(0) == elements, "Desbordamiento: elementos")
		arena.rage = 99.0
		hp = foe.hp
		arena._gain_rage(5.0)
		arena._advance_rage(1.0)
		_check(int(foe.hp) == hp, "Desbordamiento: espera")
	_style(false, {Upgrade.OVERFLOW: 1, Upgrade.WAR_DRINK: 1})
	foe = _foe(0, Vector2(540, 400), 900)
	arena.rage = 0.0
	arena._drink_done()
	arena._advance_rage(1.0)
	_check(int(foe.hp) == 890, "Trago explosivo")
	# Temeridad y sus golpes.
	for rank in [1, 3]:
		_style(false, {Upgrade.RECKLESS: rank})
		foe = _foe(0, Vector2(540, 400), 900)
		arena.rage = 0.0
		_strike()
		var dealt := 900 - int(foe.hp)
		_style(false, {})
		foe = _foe(0, Vector2(540, 400), 900)
		arena.rage = 0.0
		_strike()
		_check(dealt > 900 - int(foe.hp), "Temeridad %d: más daño" % rank)
		_style(false, {Upgrade.RECKLESS: rank})
		foe = _foe(0, Vector2(540, 400), 900)
		arena.rage = 0.0
		hp = arena.combat.hp
		_hit(foe, 20)
		_check(hp - arena.combat.hp == 23, "Temeridad %d: recibe más (%d)" % [rank, hp - arena.combat.hp])
	_foe(0, Vector2(540, 400), 1)
	_strike()
	_check(arena.reckless_calm == 4.0, "Temeridad 3: calma al derrotar")
	# Sin piedad y Cara a cara.
	for id: String in [Upgrade.NO_MERCY, Upgrade.FACE_OFF]:
		var dealt_by := []
		for ranks: Dictionary in [{}, {id: 1}]:
			_style(false, ranks)
			foe = _foe(0, Vector2(540, 400), 900)
			foe.phase = "stun"
			arena.rage = 0.0
			_strike(true)
			dealt_by.append(900 - int(foe.hp))
		_check(dealt_by[1] > dealt_by[0], "%s %s" % [id, dealt_by])
	# Botín de guerra.
	_style(false, {Upgrade.WAR_SPOILS: 1, Upgrade.BITE: 1})
	_foe(0, Vector2(540, 400), 1)
	_strike()
	_check(arena.war_embers.size() == 1, "Botín: deja un ascua")
	arena.rage = 0.0
	arena.combat.hp = 10
	arena.player = arena.war_embers[0].position
	arena._advance_rage(0.01)
	_check(arena.rage == 15.0 and arena.war_embers.is_empty() and arena.combat.hp == 11, "Botín sangriento: ira y cura")
	# Sin freno.
	_style(false, {Upgrade.UNBRAKED: 1})
	arena.rage = 60.0
	_check(is_equal_approx(arena._unbraked(0.45), 0.725), "Sin freno 1")
	arena.rage = 40.0
	_check(arena._unbraked(0.45) == 0.45, "Sin freno pide ira")
	# Popup de sinergia.
	_check(Upgrade.SYNERGIES.keys().all(func(n: String) -> bool: return Upgrade.SYNERGY_TEXT.has(n)), "Toda sinergia tiene explicación")
	_style(false, {Upgrade.BITE: 1})
	arena.hud._label_card(Upgrade.WAR_SPOILS, 1, [Upgrade.BITE])
	var card: Control = arena.hud._upgrade_cards[Upgrade.WAR_SPOILS]
	var choice: Button = card.get_child(0)
	var popup: Control = card.get_child(2)
	_check(not popup.visible, "El popup espera a que te poses")
	choice.mouse_entered.emit()
	_check(popup.visible and popup.get_child(0).text.contains("Botín sangriento (con Mordisco)"), "Popup al posarse")
	choice.mouse_exited.emit()
	_check(not popup.visible, "El popup se va al salir")
	arena.hud._label_card(Upgrade.WAR_SPOILS, 1, [])
	choice.mouse_entered.emit()
	_check(not popup.visible, "Sin pareja no hay popup")
	arena.hud._label_card(Upgrade.WAR_SPOILS, 1, [Upgrade.BITE])
	arena.hud._label_card(Upgrade.OVERFLOW, 1, [Upgrade.WAR_DRINK])
	choice.mouse_entered.emit()
	arena.hud._upgrade_cards[Upgrade.OVERFLOW].get_child(0).focus_entered.emit()
	_check(not popup.visible and arena.hud._upgrade_cards[Upgrade.OVERFLOW].get_child(2).visible, "Nunca dos popups a la vez")
	_check(RunProgress.pools([], false, false, RunProgress.BERSERKER_BATCH_FOUR_VERSION - 1, [], "sword", true)[0].size() == 22, "Las empezadas conservan veintidós")
	_check(Upgrade.BERSERKER_NAMES.size() == 30 and Upgrade.SYNERGIES.values().filter(func(par: Array) -> bool: return Upgrade.BERSERKER_NAMES.has(par[0])).size() == 12, "Berserker completo")

func _spend_swings() -> void:
	for step in 60:
		arena._advance_attack(0.1)

func _test_offers() -> void:
	campaign.layout_rng.seed = 5
	campaign.start_forest_test(1)
	arena = campaign.route
	arena.set_physics_process(false)
	_check(arena.guardian_style and arena.zone == arena.Zones.ENTRY and not arena.upgrade_pending(), "El piso 1 empieza en la entrada y sin niveles")
	arena.run_progress.xp = 4
	arena.run_progress.drops = [[0, arena.player.x, arena.player.y, arena.zone]]
	arena._collect_experience()
	_check(arena.upgrade_pending() and arena._current_upgrade_offer().size() == 3, "El quinto cristal abre una oferta de tres")
	var cards: Array = arena._current_upgrade_offer()
	arena.hud.reroll_requested.emit()
	_check(arena._current_upgrade_offer() != cards and arena.run_progress.rerolls == 1, "El botón cambia las cartas y gasta un uso")
	arena._sync()
	arena.choose_upgrade(arena._current_upgrade_offer()[0])
	_check(not arena.upgrade_pending() and arena.run_progress.ranks.values() == [1], "Elegir llena un hueco a rango 1")
	_open(4)
	arena.run_progress.level = 0
	_check(arena.run_progress.earned == 9 and arena.combat.max_hp() == 47 and arena.combat.hp == 47, "El piso 4 empieza con 9 niveles y 47 de vida")
	_check(arena.enemies[0].spec.hp == roundi(arena.ENEMIES[0].hp * 1.6), "Los enemigos del piso 4 tienen un 60 % más de vida")
	while arena.upgrade_pending():
		var offered: Array = arena._current_upgrade_offer()
		arena._sync()
		arena.choose_upgrade(offered[0])
	var total: int = arena.run_progress.ranks.values().reduce(func(a: int, b: int) -> int: return a + b)
	_check(arena.run_progress.choices.size() == 5 and total == 9, "Nueve niveles: cinco huecos llenos y cuatro subidas")

func _test_defense() -> void:
	_open(1, {Upgrade.BARK: 2})
	_check(arena.combat.max_hp() == 50 and arena.combat.hp == 50, "Corteza 2 sube la vida máxima y la cura")
	arena.combat.accept_retaliation_pact()
	_check(arena.combat.max_hp() == 40, "El pacto quita un 20 % de la máxima que tengas")
	_open(1, {Upgrade.BARK: 3})
	var foe := _foe(0, Vector2(540, 400))
	arena.combat.hp = 20
	_hit(foe)
	_check(arena.combat.hp == 10 and arena.bark_time > 0.0, "Corteza 3 salta al bajar del 30 %")
	_hit(foe)
	_check(arena.combat.hp == 5, "Y deja el daño a la mitad")
	_open(1, {Upgrade.TOUGH_SKIN: 3})
	foe = _foe(0, Vector2(540, 400))
	_hit(foe)
	_hit(foe)
	_check(arena.combat.hp == 38 - 4 - 8, "Piel curtida 3: la mitad el primero y dos menos cada uno")
	_open(1, {Upgrade.FIRM_SIP: 3})
	foe = _foe(0, Vector2(540, 400))
	arena.combat.hp = 20
	arena.combat.drink()
	_hit(foe)
	_check(arena.combat.hp == 15 and arena.combat.is_drinking() and arena.combat.drink_time < 0.35, "Trago firme 3: bebe antes, no se corta y recibe la mitad")
	_open(1, {Upgrade.SECOND_BEAT: 2})
	foe = _foe(0, Vector2(540, 400))
	_hit(foe, 99)
	_check(arena.combat.status == "active" and arena.combat.hp == 10 and arena.run_progress.beat_floor == 1, "Segundo latido salva del golpe mortal")
	arena._refresh_vitals()
	_hit(foe, 99)
	_check(arena.combat.status == "lost", "Solo una vez")
	_open(4)
	foe = _foe(0, Vector2(540, 400))
	_hit(foe)
	_check(arena.combat.hp == 47 - 12, "En el piso 4 los golpes hacen un 24 % más")

func _test_guard_ranks() -> void:
	_open(1, {Upgrade.GUARD_EMBERS: 3, Upgrade.TIDE_WALL: 3})
	var foe := _foe(0, Vector2(540, 400))
	_foe(1, Vector2(580, 400))
	_hit(foe, 10, 5.0, true)
	_check(arena.burns[0].stacks == 2 and arena.burns[1].stacks == 1, "Escudo de ascuas 3: dos cargas y quema al de al lado")
	_check(arena.wet_enemies.has(0) and arena.wet_enemies.has(1), "Muralla de marea 2 moja a los que rodean")
	arena.burns.clear()
	_hit(foe, 10, 5.0, true)
	arena.burns.clear()
	var before: float = arena.enemies[1].position.x
	arena.player = Vector2(500, 400)  # cada golpe parado lo empuja un poco
	_hit(foe, 10, 5.0, true)
	_check(arena.enemies[1].position.x > before, "Muralla de marea 3: el tercer golpe parado suelta la ola")
	_open(1, {Upgrade.FROST_SHIELD: 3})
	foe = _foe(0, Vector2(540, 400))
	arena.wet_enemies[0] = 4.0
	_hit(foe, 10, 5.0, true)
	_check(arena._enemy_ice_rate(0) == 0.0, "Escudo escarchado 3 congela")
	_open(1, {Upgrade.FROST_SHIELD: 2})
	foe = _foe(0, Vector2(540, 400))
	arena.wet_enemies[0] = 4.0
	_hit(foe, 10, 5.0, true)
	_check(arena.chilled_enemies[0].time == 4.0 and arena.chilled_enemies[0].lock >= 4.0, "Escudo escarchado 2 dura el doble")
	_open(1, {Upgrade.ROCK_STAMINA: 3})
	foe = _foe(0, Vector2(540, 400))
	arena.combat.stamina = 10.0
	_hit(foe, 10, 60.0, true)
	_check(arena.combat.guard_break == 0.0 and arena.combat.stamina > 0.0 and arena.combat.hp == 38, "Aguante de roca 3 salva la guardia")
	_hit(foe, 10, 60.0, true)
	_check(arena.combat.guard_break > 0.0, "Pero no dos veces seguidas")
	_open(1, {Upgrade.STEADY_GUARD: 3})
	foe = _foe(0, Vector2(540, 400))
	_hit(foe, 10, 50.0, true)
	_check(arena.combat.stamina == 100.0, "Guardia firme 3: el primer golpe no cuesta")
	_hit(foe, 10, 50.0, true)
	_check(is_equal_approx(arena.combat.stamina, 100.0 - 50.0 * 0.65 * 0.6), "Guardia firme 2: un 35 % menos")
	_open(1, {Upgrade.GUARD_WAVE: 3})
	foe = _foe(0, Vector2(615, 400))
	arena.guard_parries = 1
	arena._guard_released()
	_check(foe.position.x > 660.0 and arena.wave_echo > 0.0, "Onda de guardia 3 llega más lejos y deja otra en camino")
	_open(1, {Upgrade.SHIELD_BASH: 3})
	foe = _foe(0, Vector2(540, 400))
	arena.guard_parries = 1
	arena._guard_released()
	_check(arena.shield_bash_time == 2.5, "Golpe de escudo 2 da 2,5 s")
	_strike()
	_check(foe.phase == "stun", "Golpe de escudo 3 aturde")
	_open(1, {Upgrade.WIND_WALL: 3})
	_foe(0, Vector2(600, 400))
	_foe(1, Vector2(700, 400))
	arena._deflect_shot(Vector2(520, 400))
	for _frame in 120:
		arena._step_projectiles(1.0 / 60.0)
	_check(arena.enemies[0].hp == 200 - 11 and arena.enemies[1].hp == 200 - 11 and arena.projectiles.is_empty(), "Muro de viento 3 alcanza a dos, con la mitad más de daño")
	_open(1, {Upgrade.WALL_STEP: 3})
	foe = _foe(0, Vector2(535, 400))
	arena.guarding = true
	arena._wall_push(Vector2(4, 0))
	_check(foe.position.x > 535.0 and arena._guard_pace() == 0.85, "Paso de muralla 3 aparta al avanzar")

func _test_attack_ranks() -> void:
	_open(1)
	var foe := _foe(0, Vector2(540, 400))
	_strike()
	var light: int = 200 - int(foe.hp)
	_open(1, {Upgrade.LIGHT_EDGE: 3})
	foe = _foe(0, Vector2(540, 400), 900)
	for _swing in 3:
		foe.position = Vector2(540, 400)
		_strike()
	_check(foe.hp == 900 - 3 * (light + 4), "Filo ligero 2: +4")
	foe.position = Vector2(540, 400)
	_strike()
	_check(foe.hp == 900 - 5 * (light + 4), "Filo ligero 3: el cuarto hace el doble")
	_open(1, {Upgrade.HEAVY_EDGE: 3, Upgrade.QUICK_STEP: 3, Upgrade.SAVIA_HUNTER: 3})
	_foe(0, Vector2(540, 400), 1)
	arena.combat.hp = 20
	arena.combat.stamina = 10.0
	arena.heavy_paid = 50.0
	_strike(true)
	_check(arena.combat.stamina == 60.0, "Peso contundente 3 devuelve la estamina al derrotar")
	_check(arena.haste_time == 3.0 and arena.combat.hp == 21, "Paso ágil 3 acelera y Cazador de savia 3 cura")
	_open(1, {Upgrade.GALE_CUT: 2, Upgrade.EMBER_SPREAD: 3})
	_foe(0, Vector2(670, 400))
	_foe(1, Vector2(755, 400))
	arena.wet_enemies[0] = 4.0
	_strike(false, 2)
	_check(arena.chilled_enemies.has(0), "Corte de vendaval 2 llega más lejos")
	for _load in 3:
		arena._apply_burn(0)
	_check(arena.burns.has(1) and arena.burns[1].stacks == 2, "Brasa viajera 3: más lejos y con dos cargas")
	_open(1, {Upgrade.EMBER_SPREAD: 1})
	_foe(0, Vector2(600, 400), 900)
	_foe(1, Vector2(695, 400), 900)
	for _load in 3:
		arena._apply_burn(1)
	arena.burns[1].time = 0.5
	for _load in 3:
		arena._apply_burn(0)
	_check(arena.burns[1].stacks == 3 and arena.burns[1].time == 3.0, "Brasa viajera renueva al que ya ardía y conserva sus cargas")
	for _step in 120:
		arena._step_fire(0.1)
	_check(arena.burns.is_empty(), "Dos enemigos juntos no se renuevan sin fin")

func _test_pulse_ranks() -> void:
	_open(1, {Upgrade.EMBER_PULSE: 3, Upgrade.WATER_PULSE: 3, Upgrade.EFFICIENT_PULSE: 3})
	_foe(0, Vector2(560, 400))
	_foe(1, Vector2(560, 430))
	arena.aim = Vector2.RIGHT
	arena.wet_enemies[0] = 4.0
	arena._start_pulse()
	_check(arena.burns.has(0) and arena.burns.has(1), "Pulso de ascuas 3 prende a quien no ardía")
	_check(arena.chilled_enemies.has(0) and arena.wet_enemies.get(1, 0.0) == 6.0, "Pulso de marea 3 frena a los mojados y moja 6 s")
	_check(is_equal_approx(arena.combat.mana, 100.0 - 17.0 / 2.0), "Pulso eficiente 3 devuelve la mitad al alcanzar a dos")
	_open(1, {Upgrade.EMBER_PULSE: 2})
	_foe(0, Vector2(560, 400))
	arena.aim = Vector2.RIGHT
	arena._apply_burn(0)
	arena.pulse_time = 0.0
	arena._start_pulse()
	_check(arena.fire_blasts.size() == 1, "Pulso de ascuas 2 pone dos cargas y explota")

func _test_weapon_offers() -> void:
	for weapon: String in ["sword", "spear", "mace"]:
		_open(1, {}, weapon)
		var pools: Array = arena._slot_pools([])
		_check(pools[1].size() >= 5 and pools[0].size() >= 6 and not pools[2].is_empty() and pools[1].all(func(id: String) -> bool: return not pools[0].has(id) and not pools[2].has(id)), "Tres grupos sin repetir: " + weapon)
		var counts := [0, 0, 0, 0]  # ofertas con 0, 1, 2 y 3 cartas del arma
		for roll in 600:
			counts[Slots.offer(roll, arena.run_progress, pools).filter(func(id: String) -> bool: return pools[1].has(id)).size()] += 1
		_check(counts.min() > 0 and counts[0] < 270, "Al azar: de ninguna a tres cartas del arma, %s %s" % [weapon, counts])
		arena.run_progress.v = RunProgress.SLOTS_VERSION
		_check(not arena._slot_pools([])[1].any(func(id: String) -> bool: return id in Upgrade.SWORD_V13 + Upgrade.SPEAR_V13 + Upgrade.MACE_V13), "Las expediciones de antes no reciben las nuevas")

## Juega `actions` seguidas, con la entrada ya pulsada; a quien recibe los golpes se le sujeta en su sitio.
func _combo(actions: Array, hold: Dictionary = {}) -> Array:
	var steps := []
	arena.aim = Vector2.RIGHT
	arena.combat.stamina = 100.0
	for action: String in actions:
		var waited := 0
		while not arena._queue_attack(action) and waited < 120:
			_tick(hold)
			waited += 1
		waited = 0
		while not arena.pending_attack.is_empty() and waited < 120:
			arena.pending_time = 0.2
			_tick(hold)
			waited += 1
		while arena.arma.combo_queued or arena.arma.heavy_queued:
			_tick(hold)
		steps.append(arena.arma.swing_step() if arena.attack_time > 0.0 else -1)
	while arena.attack_time > 0.0:
		_tick(hold)
	return steps

func _tick(hold: Dictionary) -> void:
	arena.hitstop_remaining = 0.0
	arena.arma.step(1.0 / 60.0)
	arena._buffered_attack_step(1.0 / 60.0)
	arena._advance_attack(1.0 / 60.0)
	for index in hold:
		arena.enemies[index].position = hold[index]

func _test_sword_cards() -> void:
	var spot := {0: Vector2(545, 400)}
	var loss := func(ranks: Dictionary, actions: Array) -> int:
		_open(1, ranks)
		_foe(0, spot[0], 900)
		for action_group: Array in actions:
			_combo(action_group, spot)
		return 900 - int(arena.enemies[0].hp)
	_open(1)
	_foe(0, spot[0], 900)
	_check(_combo(["light", "light", "light", "light"], spot) == [1, 2, 3, 1], "Sin Cadena viva el remate cierra el combo")
	_open(1, {Upgrade.LIVING_CHAIN: 1})
	_foe(0, spot[0], 900)
	arena.combat.stamina = 100.0
	_check(_combo(["light", "light", "light"], spot) == [1, 2, 3], "Cadena viva empieza igual")
	_check(_combo(["light", "light"], spot) == [2, 3], "Tras el remate sigue desde el segundo, también con el margen de después")
	_check(_combo(["light"], {}) == [2] and arena.arma.links == 2, "Y cuenta los remates seguidos")
	var chain := [["light", "light", "light"], ["light", "light"], ["light", "light"]]
	var plain: int = loss.call({Upgrade.LIVING_CHAIN: 1}, chain)
	_check(loss.call({Upgrade.LIVING_CHAIN: 2}, chain) == plain + 3 * 2 + 6 * 2, "Cadena viva 2 suma 3 por remate seguido")
	_check(loss.call({Upgrade.LIVING_CHAIN: 3}, chain) == plain + 18 + 24, "Cadena viva 3: el tercer remate, el doble")
	# Punto débil
	_open(1, {Upgrade.WEAK_POINT: 3})
	_foe(0, spot[0], 73)  # 12 + 15 + 18 del combo y 28 del pesado: solo lo derrota el 50 % de más
	arena.enemies[0].hp = 80
	_foe(1, Vector2(700, 400))
	_combo(["light", "light", "light"], spot)
	_check(arena.arma.marks.has(0) and arena.arma.heavy_cost(50.0) == 25.0, "Punto débil marca y abarata el pesado")
	_combo(["heavy"], spot)
	_check(arena.enemies[0].hp == 0 and arena.arma.marks.has(1) and not arena.arma.marks.has(0), "El pesado derrota al marcado y la marca pasa al más cercano")
	arena.arma.step(5.0)
	_check(arena.arma.marks.is_empty() and arena.arma.heavy_cost(50.0) == 50.0, "La marca caduca")
	# Doble tajo
	var heavies: int = loss.call({}, [["heavy", "heavy"]])
	_check(loss.call({Upgrade.DOUBLE_CUT: 1}, [["heavy", "heavy"]]) == heavies + 10, "Doble tajo: +10 el segundo")
	_open(1, {Upgrade.DOUBLE_CUT: 3})
	_foe(0, spot[0], 900)
	_combo(["heavy"], spot)
	arena._queue_attack("heavy")
	arena.combat.stamina = 0.0
	arena._buffered_attack_step(0.01)
	_check(arena.attack_time > 0.0 and arena.arma.swing_step() == 4, "Doble tajo 2: el segundo sale sin estamina")
	while not arena.attack_resolved:
		_tick(spot)
	_check(arena.enemies[0].phase == "stun" and arena.enemies[0].time > 1.0, "Doble tajo 3 aturde más")
	# Paso de esgrima
	for rank in [1, 2, 3]:
		_open(1, {Upgrade.FENCER_STEP: rank})
		_foe(0, Vector2(670, 400), 900)
		arena.arma.late_time = 0.1
		arena.arma.late_light = 2
		_combo(["light"])
		_check((arena.enemies[0].hp < 900) == (rank >= 2), "Paso de esgrima %d: con rango 2 llega a 170" % rank)
		_check((arena.player.x > arena.enemies[0].position.x) == (rank == 3), "Solo el rango 3 atraviesa (%d)" % rank)
	# Corta-proyectiles
	for rank in [0, 1, 2, 3]:
		_open(1, {Upgrade.SHOT_CUTTER: rank} if rank > 0 else {})
		arena.projectiles = [{"position": Vector2(545, 400), "direction": Vector2.LEFT, "time": 1.0}] as Array[Dictionary]
		_combo(["light"])
		_check(arena.projectiles.size() == (0 if rank in [1, 2] else 1) and (rank < 3 or (arena.projectiles[0].deflected and arena.projectiles[0].direction == Vector2.RIGHT)), "Corta-proyectiles %d" % rank)
		_check(arena.combat.stamina == (85.0 if rank >= 2 else 75.0), "Cortar devuelve estamina desde el rango 2 (%d)" % rank)
		arena.projectiles = [{"position": Vector2(545, 400), "direction": Vector2.LEFT, "time": 1.0}] as Array[Dictionary]
		_combo(["heavy"])
		_check(arena.projectiles.size() == (0 if rank == 2 else 1), "Los pesados cortan desde el rango 2 (%d)" % rank)

func _test_spear_cards() -> void:
	_open(1, {Upgrade.DEEP_TIPS: 3, Upgrade.HARVEST: 3}, "spear")
	var foe := _foe(0, Vector2(590, 400), 900)
	for _tip in 12:
		arena.arma._nail(0, 1)
	_check(arena.arma.tips[0].count == 9 and arena.arma.tips[0].time == 10.0, "Puntas hondas: nueve y 10 s")
	arena.combat.stamina = 10.0
	arena.combat.hp = 20
	_strike(true)
	_check(foe.hp == 900 - 72 and foe.phase == "stun", "Arrancar seis o más aturde")
	_check(arena.combat.stamina == 55.0 and arena.combat.hp == 21, "Cosecha 3: 5 por punta y 1 de vida")
	_open(1, {Upgrade.BALLAST: 3}, "spear")
	foe = _foe(0, Vector2(590, 400))
	arena.arma._nail(0, 2)
	_check(is_equal_approx(arena._enemy_time_rate(0), 0.84) and arena._enemy_time_rate(1) == 1.0 and not arena.arma.pins(0), "Lastre frena por punta, solo a quien las lleva")
	arena.arma._nail(0, 4)
	_check(arena._is_slime_jumper(0) and arena.arma.pins(0) and arena._enemy_time_rate(0) >= 0.5, "Con seis no puede saltar y nunca baja de la mitad")
	arena.heavy_hint_seen = true  # si no, el primer aviso de salto lo apunta en la campaña
	for loaded: bool in [true, false]:
		if not loaded:
			arena.arma.tips.clear()
		foe.position = Vector2(590, 400)
		foe.phase = "chase"
		foe.alert = true
		for _frame in 20:
			arena._step_enemies(1.0 / 60.0)
		_check((foe.phase == "chase") == loaded, "Saltador %s" % ("sujeto" if loaded else "libre"))
	for rank in [1, 2, 3]:
		_open(1, {Upgrade.RETURN_EDGE: rank}, "spear")
		foe = _foe(0, Vector2(700, 400))
		var between := _foe(1, Vector2(600, 405))
		var aside: Dictionary = _foe(range(2, arena.enemies.size()).filter(func(i: int) -> bool: return arena._enemy_available(i))[0], Vector2(600, 500))
		arena.arma._nail(0, 3)
		_strike(true)
		_check(foe.hp == 200 - 24 and between.hp == 200 - 9 * mini(rank, 2) and aside.hp == 200, "Vuelta afilada %d hiere solo al que cruza" % rank)
		_check(arena.arma.tips.has(1) == (rank == 3) and not arena.arma.tips.has(0), "Y a rango 3 le deja una punta (%d)" % rank)

func _test_mace_cards() -> void:
	var third: int = range(2, arena.enemies.size()).filter(func(i: int) -> bool: return arena._enemy_available(i))[0]
	for rank in [0, 1, 2, 3]:
		_open(1, {Upgrade.IRON_BODY: rank} if rank > 0 else {}, "mace")
		var foe := _foe(0, Vector2(540, 400))
		arena.arma.mace_charging = true
		_hit(foe)
		_check(arena.combat.hp == 38 - [10, 7, 5, 5][rank], "Cuerpo de hierro %d" % rank)
		_check(is_equal_approx(arena.arma.mace_charge(), 1.0 / 3.0 if rank == 3 else 0.0), "Solo a rango 3 el golpe carga (%d)" % rank)
		arena.arma.mace_charging = false
		_hit(foe)
		_check(arena.combat.hp == 28 - [10, 7, 5, 5][rank], "Sin cargar no protege (%d)" % rank)
	for rank in [0, 1, 2, 3]:
		_open(1, {Upgrade.AVALANCHE: rank} if rank > 0 else {}, "mace")
		_foe(0, Vector2(540, 400), 1)
		_foe(1, Vector2(650, 400), 5)  # fuera del pesado sin carga, a 110 del primero
		_foe(third, Vector2(760, 400), 5)  # a 110 del segundo
		arena.attack_charge = 0.0
		var alive: Array = arena._near(arena.player, 400.0)
		_strike(true)
		var fallen := alive.filter(func(i: int) -> bool: return arena.enemies[i].hp == 0)
		_check(fallen == [[0], [0], [0, 1], [0, 1, third]][rank], "Avalancha %d: %s de %s" % [rank, fallen, alive])

func _test_mace_and_spear() -> void:
	_open(1, {Upgrade.TREMOR: 3, Upgrade.INERTIA: 3, Upgrade.WHIRL: 3}, "mace")
	var foe := _foe(0, Vector2(545, 400), 400)
	arena.attack_charge = 1.0
	_strike(true)
	_check(arena.tremor.time == 5.0 and arena.chilled_enemies.has(0), "Temblor 2 dura 5 s y Remolino 3 frena también a los de cerca")
	_check(arena.arma.mace_stored_charge == 0.5, "Inercia 3: el pesado cargado guarda media carga")
	var before: int = foe.hp
	arena._advance_tremor(1.1)
	_check(foe.hp == before - 3, "Temblor 3 daña a quien pisa")
	_open(1, {Upgrade.CRASH: 3}, "mace")
	for added in arena.sendero_enemies:
		added.zone = arena.zone  # en la entrada solo hay dos enemigos
	var extra: int = arena._sendero_first_enemy()
	var group := [0, 1, extra]
	_foe(group[0], Vector2(540, 400))
	_foe(group[1], Vector2(590, 400))
	_foe(group[2], Vector2(560, 455))
	var crashed: Array[int] = []
	arena.arma._mace_push(group[0], arena.player, 60.0, crashed)
	_check(group.all(func(i: int) -> bool: return arena.enemies[i].hp == 186), "Choque 3 golpea a los dos y al de al lado")
	_open(1, {Upgrade.SPEAR_TIP: 3, Upgrade.PIERCE: 3}, "spear")
	_foe(0, Vector2(540, 400))
	_foe(1, Vector2(590, 400))
	arena.attack_direction = Vector2.RIGHT
	_strike()
	var near: int = 200 - int(arena.enemies[0].hp)
	_check(near > 0 and 200 - int(arena.enemies[1].hp) == near + 6 + 3, "Atravesar 3 con la primera estocada: punta +6 y detrás +3")
	_check(arena.arma.tips[0].count == 1 and arena.arma.tips[1].count == 2, "Punta certera 3 clava dos")

func _test_oblivion() -> void:
	_open(3, {Upgrade.GUARD_WAVE: 3})
	arena.player = arena.OBLIVION_POINT
	arena._interact_fork()
	_check(not arena.altar_open, "El piso 3 no tiene altar del olvido")
	_open(4)
	arena.player = arena.OBLIVION_POINT
	_check(arena._interact_fork() and not arena.altar_open, "Sin mejoras no hay nada que olvidar")
	_open(4, {Upgrade.TIDE_WALL: 3, Upgrade.GUARD_WAVE: 1, Upgrade.FROST_SHIELD: 2, Upgrade.BARK: 3})
	arena.player = arena.OBLIVION_POINT
	arena._interact_fork()
	_check(arena.altar_open and not arena.choose_upgrade(Upgrade.SHIELD_BASH), "El altar se abre y sin elegir qué olvidar no da nada")
	var before: Dictionary = arena.run_progress.duplicate(true)
	arena.hud.forget_picked.emit(Upgrade.GUARD_WAVE)
	var cards: Array = arena._altar_offer()
	_check(cards.size() == 3 and not cards.any(func(id: String) -> bool: return before.choices.has(id)), "Tres cartas que no llevas, tampoco la olvidada")
	arena._toggle_pause()
	_check(arena.altar_open and arena.altar_forget.is_empty(), "Esc vuelve a la lista")
	arena.pick_forgotten(Upgrade.BARK)
	_check(arena._altar_offer() == cards, "Mirar otra mejora no baraja las cartas")
	arena._toggle_pause()
	arena._toggle_pause()
	_check(not arena.altar_open and arena.run_progress == before, "Irse no gasta nada")
	_check(arena._left_dormant(Upgrade.TIDE_WALL) == [Upgrade.FROST_SHIELD] and arena._left_dormant(Upgrade.GUARD_WAVE).is_empty(), "Avisa de lo que se queda sin agua")
	_check(Upgrade.synergies_with(before.choices, Upgrade.TIDE_WALL) == ["Onda de marea"], "Avisa de las sinergias que se pierden")
	arena._interact_fork()
	arena.pick_forgotten(Upgrade.BARK)
	var card: String = arena._altar_offer()[0]
	arena.hud.upgrade_chosen.emit(card)
	_check(not arena.altar_open and arena.run_progress.ranks.get(card) == 2 and not arena.run_progress.ranks.has(Upgrade.BARK) and arena.run_progress.choices.size() == 4, "La nueva entra con un rango menos")
	_check(arena.combat.max_hp() == 47 and arena.combat.hp == 47, "Olvidar Corteza baja la vida máxima")
	arena._interact_fork()
	_check(not arena.altar_open, "Solo se usa una vez por piso")
	_open(2, {Upgrade.GUARD_WAVE: 1})
	arena.run_upgrade = Upgrade.IMPULSE
	arena.player = arena.OBLIVION_POINT
	var key := InputEventAction.new()
	key.action = "exit_route"
	key.pressed = true
	arena.quiet_time = 0.0
	arena._unhandled_input(key)
	_check(not arena.altar_open, "En combate, la tecla no abre el altar")
	arena.quiet_time = arena.COMBAT_END_DELAY
	arena._unhandled_input(key)
	_check(arena.altar_open, "Fuera de combate, la tecla abre el altar")
	_check(Slots.altar_ready(Slots.next_floor(Slots.next_floor(arena.run_progress))), "Dos pisos después hay otro")
	_open(2, {Upgrade.GUARD_WAVE: 1})
	arena.player = arena.OBLIVION_POINT
	arena._interact_fork()
	arena.pick_forgotten(Upgrade.GUARD_WAVE)
	card = arena._altar_offer()[0]
	arena.choose_upgrade(card)
	_check(arena.run_progress.ranks == {card: 1}, "Con rango 1, la nueva entra a rango 1")

var store := TestStore.new()

func _open_campaign() -> void:
	if is_instance_valid(campaign):
		root.remove_child(campaign)
		campaign.queue_free()
	campaign = Campaign.instantiate()
	campaign.store = store
	campaign.ascent_in_expeditions = true  # las Laderas siguen apartadas del juego
	root.add_child(campaign)
	campaign.layout_rng.seed = 5

func _resume() -> void:
	_open_campaign()
	campaign.depart()
	arena = campaign.route
	arena.set_physics_process(false)

func _kill(index: int) -> void:
	arena.enemies[index].hp = 0
	arena.combat.mark_defeated(index, arena.enemies.size(), false)
	arena.run_progress.drops.append([index, arena.player.x, arena.player.y, arena.zone])

func _kill_room() -> void:
	for index in arena.enemies.size():
		if arena._enemy_available(index):
			_kill(index)
	arena.quiet_time = arena.COMBAT_END_DELAY

## Reanudar no puede cambiar nada: ni las cartas, ni los usos, ni la vida.
func _check_resumed(step: String) -> void:
	arena._save()
	var progress: Dictionary = arena.run_progress.duplicate(true)
	var cards: Array = arena._current_upgrade_offer()
	var health := [arena.combat.hp, arena.combat.max_hp(), arena.combat.second_beat]
	_check(arena.save_error.is_empty(), "%s: se guarda" % step)
	_resume()
	_check(arena.run_progress == progress and arena._current_upgrade_offer() == cards, "%s: reanudar conserva mejoras, usos y cartas" % step)
	_check([arena.combat.hp, arena.combat.max_hp(), arena.combat.second_beat] == health, "%s: y la vida" % step)

func _test_campaign() -> void:
	_open_campaign()
	var state: Dictionary = campaign.state.duplicate(true)
	campaign.depart()
	_check(not campaign.route.run_progress.has("ranks"), "El Guerrero base sigue con las ofertas de antes")
	for style: String in [Estilos.COUNTER, Estilos.BERSERKER]:
		state.style = style
		state.active_run = {}
		_check(store.write(state), "Se puede preparar la partida")
		_resume()
		_check(arena._slots() and arena.run_progress.floor == 1, "La expedición de %s sale con huecos y rangos" % style)
		_resume()
		_check(arena._slots() and (arena.counter_style if style == Estilos.COUNTER else arena.berserker_style), "Y se retoma (%s)" % style)
	state.style = Estilos.GUARDIAN
	state.active_run = {}
	_check(store.write(state), "Se puede preparar la partida")
	_resume()
	var zones = arena.Zones
	_check(arena._slots() and not arena.ascent_practice and arena.run_progress.floor == 1, "La expedición del Guardián sale con huecos y rangos")
	_kill_room()
	arena.choose_upgrade(arena.upgrade_offer[0])
	arena._collect_experience()
	arena._enter_zone(zones.FOREST)
	_kill_room()
	arena._collect_experience()
	_check(arena.run_progress.earned == 1 and arena._current_upgrade_offer().size() == 3, "Cinco cristales abren tres cartas")
	_check(store.read().active_run.run_progress.earned == 1, "El nivel se guarda con el cristal que lo da")
	_check_resumed("Oferta pendiente")
	var first: Array = arena._current_upgrade_offer()
	store.fail = true
	arena.reroll_offer()
	_check(arena._current_upgrade_offer() == first and arena.run_progress.rerolls == 2, "Si no se guarda, el cambio de cartas se deshace")
	_check(not arena.choose_upgrade(first[0]) and arena.run_progress.ranks.is_empty() and arena.upgrade_pending(), "Y la elección también")
	store.fail = false
	arena.reroll_offer()
	_check(arena.run_progress.rerolls == 1 and arena._current_upgrade_offer() != first, "El cambio de cartas gasta un uso")
	_check_resumed("Cartas cambiadas")
	arena.choose_upgrade(arena._current_upgrade_offer()[0])
	for room: String in [zones.GROVE, zones.CROSSING, zones.STONES]:
		arena._enter_zone(room)
		_kill_room()
	# dos niveles más, con las cartas que interesan a la prueba
	arena.run_progress.choices = [Upgrade.TIDE_WALL, Upgrade.BARK, Upgrade.SECOND_BEAT]
	arena.run_progress.ranks = {Upgrade.TIDE_WALL: 1, Upgrade.BARK: 1, Upgrade.SECOND_BEAT: 1}
	arena.run_progress.drops = []
	arena.run_progress.merge({"xp": 15, "earned": 3, "level": 3}, true)
	arena._refresh_vitals()
	_check(arena.combat.max_hp() == 44 and arena.combat.hp == 44, "Corteza sube la vida en la campaña")
	_check_resumed("Sendero")
	arena._choose_branch(arena.Fork.RIVER)
	_kill_room()
	arena._enter_zone(zones.THRESHOLD)
	_kill_room()
	arena.run_progress.beat_floor = 1
	arena.run_progress.drops = []
	arena._refresh_vitals()
	_check_resumed("Segundo latido gastado")
	var hp_before: int = arena.enemies[arena._ram_index()].hp
	store.fail = true
	_check(not arena._enter_zone(zones.SLOPE) and arena.run_progress.floor == 1 and arena.combat.max_hp() == 44, "Si no se guarda, no se sube de piso")
	store.fail = false
	_check(arena._enter_zone(zones.SLOPE), "El guardián abre las Laderas")
	_check(arena.run_progress.floor == 2 and arena.run_progress.earned == 4 and arena.run_progress.rerolls == 2 and arena.combat.max_hp() == 47 and arena.combat.hp == 47, "Las Laderas son el piso 2: un nivel, un cambio de cartas y 3 de vida")
	_check_resumed("Laderas")
	_check(arena.enemies[arena._ram_index()].hp == hp_before and arena._test_floors() == 0, "Los enemigos de la campaña no se endurecen por el piso")
	arena.choose_upgrade(arena._current_upgrade_offer()[0])
	_check(arena.run_progress.choices.size() == 4, "El cuarto hueco se llena al llegar")
	_kill_room()
	arena._collect_experience()
	while arena.upgrade_pending():
		_check(arena._current_upgrade_offer().all(func(id: String) -> bool: return arena.run_progress.choices.has(id)), "Con los huecos llenos, las cartas suben rangos")
		arena.choose_upgrade(arena._current_upgrade_offer()[0])
	arena._enter_zone(zones.LOOKOUT)
	_kill_room()
	arena._collect_experience()
	while arena.upgrade_pending():
		arena.choose_upgrade(arena._current_upgrade_offer()[0])
	_check(arena.run_progress.level == 6, "Sendero y Laderas dan seis niveles")
	_check_resumed("Mirador")
	_kill_room()
	_check(arena._clear_terrain_position(zones.LOOKOUT_ALTAR, arena.PLAYER_RADIUS) == zones.LOOKOUT_ALTAR, "Se llega al altar del Mirador")
	arena.player = zones.LOOKOUT_ALTAR
	arena._interact_fork()
	_check(arena.altar_open, "El Mirador tiene altar del olvido")
	arena.pick_forgotten(Upgrade.BARK)
	var card: String = arena._altar_offer()[0]
	var before: Dictionary = arena.run_progress.duplicate(true)
	store.fail = true
	_check(not arena.choose_upgrade(card) and arena.run_progress == before and arena.altar_open, "Si no se guarda, no se olvida nada")
	store.fail = false
	_check(arena.choose_upgrade(card) and arena.run_progress.altar_floor == 2, "El altar cambia la mejora")
	_check_resumed("Altar usado")
	arena.player = zones.LOOKOUT_ALTAR
	arena.quiet_time = arena.COMBAT_END_DELAY
	arena._interact_fork()
	_check(not arena.altar_open, "Reanudar no devuelve el uso del altar")
	for cheat: Dictionary in [{"rerolls": 9}, {"level": 2}, {"floor": 1}, {"earned": 9}, {"altar_floor": 5}, {"v": 11}, {"choices": []}, {"ranks": {}}]:
		var forged: Dictionary = store.read()
		forged.active_run.run_progress.merge(cheat, true)
		_check(not store.write(forged), "El guardado rechaza cuentas imposibles: %s" % cheat)
	var old: Dictionary = store.read()
	old.active_run = {}
	store.write(old)
	_resume()
	arena.run_progress = {"v": 11, "xp": 0, "choices": [], "drops": []}
	arena._save()
	_kill_room()
	arena.choose_upgrade(arena.upgrade_offer[0])
	arena._enter_zone(zones.FOREST)
	_kill_room()
	arena._collect_experience()
	_resume()
	_check(not arena._slots() and arena.upgrade_pending() and arena._current_upgrade_offer().size() == 2, "Una expedición empezada antes termina con sus ofertas")
	for file: String in [store.path(), store.path() + ".bak"]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)

func _test_floors() -> void:
	_open(2, {Upgrade.LIGHT_EDGE: 2})
	arena.combat.hp = 20
	arena.combat.mana = 33.0
	arena.combat.accept_retaliation_pact()
	arena.run_upgrade = Upgrade.IMPULSE
	var seed_before: int = arena.layout_seed
	arena._finish_route("won")
	await process_frame
	await process_frame
	var next = campaign.route
	_check(next != arena and next.run_progress.floor == 3 and next.run_progress.earned == 7 and next.layout_seed != seed_before, "Vencer al guardián abre otro bosque")
	_check(next.run_progress.ranks == {Upgrade.LIGHT_EDGE: 2} and next.run_upgrade == Upgrade.IMPULSE and next.combat.mana == 33.0, "Se conservan mejoras, rangos y maná")
	_check(next.combat.max_hp() == roundi(44 * 0.8) and next.combat.hp >= 22, "El jefe da vida máxima y la cura, también con el pacto")
	_check(next.run_progress.rerolls == 4, "Y un cambio de cartas")
	next._finish_route("lost")
	for _frame in 4:
		await process_frame
