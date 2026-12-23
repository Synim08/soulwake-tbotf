extends "res://realtime/armas/espada.gd"
## El mazo: dos ligeros lentos que empujan y un pesado que se carga y pega en círculo.
## Hereda de la espada sus poses y los tiempos del pesado. Remolino y Temblor deciden aquí
## cuándo salen; su efecto en el suelo (atraer, agrietar) es de la arena.

const Combat = preload("res://realtime/combat_state.gd")
const Forge = preload("res://realtime/forge.gd")

const CRASH_MARGIN := 14.0 # Choque: mira un poco más allá de donde llega el empujón
const CRASH_BOUNCE := 10.0 # Choque: el empujado rebota hacia atrás
const MACE_LIGHT_FIRST_DAMAGE := 22  # antes 16: el mazazo tarda más y aplasta
const MACE_LIGHT_SECOND_DAMAGE := 20
const MACE_LIGHT_AIM_THRESHOLD := 0.30 # ≈ ±72°
const MACE_SLAM_REACH := 105.0  # mango largo a dos manos (antes 86 los dos ligeros)
const MACE_SLAM_AIM := 0.80  # ≈ ±37°: el mazazo cae de frente
const MACE_SWEEP_REACH := 95.0
const MACE_SLAM_STEP := 10.0  # avanza al caer
const MACE_SLAM_FALL := 0.12  # lo que tarda en caer la cabeza desde arriba hasta el impacto
const MACE_LENGTH_RATIO := 1.1
const MACE_HITSTOP_LIGHT := 0.08  # el mazo pesa: pausa más larga que la espada (45 y 60 ms)
const MACE_HITSTOP_HEAVY := 0.10
const MACE_PUSH_SECOND := 48.0
const MACE_LIGHT_FIRST_DURATION := 0.75  # mazazo: casi todo es levantarlo (antes 0.60 y 0.24)
const MACE_LIGHT_FIRST_IMPACT := 0.40
const MACE_LIGHT_SECOND_DURATION := 0.69
const MACE_LIGHT_SECOND_IMPACT := 0.29
const MACE_STAMINA_RATIO := 1.35
const MACE_CHARGE_FULL := 0.8 # carga completa
const MACE_CHARGE_HOLD := 0.6 # lo que aguanta en alto antes de que el golpe salga solo
const MACE_SLAM_DAMAGE_MIN := 30
const MACE_SLAM_DAMAGE_MAX := 50
const MACE_SLAM_RADIUS_MIN := 70.0
const MACE_SLAM_RADIUS_MAX := 110.0  # antes 140: limpiaba la sala entera
const MACE_SLAM_EDGE_RATIO := 0.1  # baja en línea del centro (100 %) al borde (10 %); aturde igual
const MACE_SLAM_STUN_MIN := 0.6
const MACE_SLAM_STUN_MAX := 1.2
const MACE_CHARGE_PACE := 0.35
const MACE_GUARD_COST_RATIO := 1.6 # Guardián con mazo: parar cuesta más...
const MACE_STORED_PER_BLOCK := 1.0 / 3.0 # ...y cada golpe parado carga el pesado
const LEAP_DISTANCE := 110.0  # Derrumbe
const AVALANCHE_RADIUS := 80.0
var mace_charging := false
var mace_charge_time := 0.0 # segundos mantenidos, incluido el límite
var mace_charge_paid := 0.0 # estamina pagada al empezar, por si una pausa la cancela
var mace_stored_charge := 0.0 # 0-1: carga ganada bloqueando (Guardián); se pierde al cambiar de sala


static func own_upgrades() -> Array:
	return [Upgrade.CRASH, Upgrade.INERTIA, Upgrade.WHIRL, Upgrade.TREMOR, Upgrade.MACE_PARRY] + Upgrade.MACE_V13


func queue(action: String) -> bool:
	return false if action == "heavy" else super(action)  # el mazo carga el pesado; no hay segundo pesado


func begin(heavy: bool) -> bool:
	return _begin_mace_charge() if heavy else super(false)


func busy() -> bool:
	return mace_charging


## Derrumbe: salta hacia donde apuntas y, al caer, golpea alrededor.
func fury() -> Dictionary:
	var golpe := super()
	golpe.merge({"name": "Derrumbe", "swings": 1, "quick": false, "duration": 0.69, "impact": 0.32, "step": 0, "pace": 0.0, "leap": LEAP_DISTANCE,
		"reach": 100.0, "damage": 70, "push": 0.0, "stun": MACE_SLAM_STUN_MAX, "wave": true}, true)
	return golpe


func step(delta: float) -> void:
	_mace_charge_step(delta)
	if arena.fury.is_empty() and not arena.attack_heavy and light_combo_step == 1 and arena.attack_time > 0.0 and not arena.attack_resolved:
		var elapsed: float = arena.attack_duration - arena.attack_time
		var falling := clampf(minf(elapsed + delta, arena.attack_impact) - maxf(elapsed, arena.attack_impact - MACE_SLAM_FALL), 0.0, delta)
		arena.player = arena._slide(arena.player, arena.attack_direction * MACE_SLAM_STEP * falling / MACE_SLAM_FALL, arena.PLAYER_RADIUS)
	if not arena.fury.is_empty() and not arena.attack_resolved:
		var left: float = arena.attack_impact - (arena.attack_duration - arena.attack_time)
		var dt := clampf(left, 0.0, delta)
		arena.player = arena._slide(arena.player, arena.attack_direction * LEAP_DISTANCE * dt / arena.attack_impact, arena.PLAYER_RADIUS)  # para contra rocas y bordes


func cancel(refund: bool = false) -> void:
	if refund and mace_charging:  # al volver no debe salir un golpe que nadie soltó
		arena.combat.stamina = minf(arena.combat.STAMINA_MAX, arena.combat.stamina + mace_charge_paid)
	_cancel_mace_charge()


func drop_stored() -> void:
	super()
	mace_stored_charge = 0.0


func pace() -> float:
	return MACE_CHARGE_PACE


func timing(heavy: bool, second: bool, follow_up: bool) -> Array:
	if heavy:
		return super(heavy, second, follow_up)
	return [MACE_LIGHT_SECOND_DURATION, MACE_LIGHT_SECOND_IMPACT] if second else [MACE_LIGHT_FIRST_DURATION, MACE_LIGHT_FIRST_IMPACT]


func _swing_action(step: int) -> String:
	match step:
		0: return "mace_heavy"
		1: return "mace_slam"
		2: return "mace_sweep"
	return super(step)


func _blade_length(_step: int, extension: float) -> float:
	return lerpf(19.0, 41.0, extension)  # el mango largo no se encoge en los ligeros


func _swing_duration(step: int) -> float:
	match step:
		1: return MACE_LIGHT_FIRST_DURATION
		2: return MACE_LIGHT_SECOND_DURATION
	return super(step)


## Mazazo y pesado: la cabeza sube (lift 1 = en vertical) y cae de frente en el impacto.
## Barrido: el de vuelta de la espada, con su impacto donde cae el daño del mazo.
func _swing_pose(step: int, elapsed: float) -> Dictionary:
	if step == 2:
		var pose: Dictionary = super(2, _sweep_time(elapsed))
		pose.lift = 0.0
		return pose
	if step != 1 and step != 0:
		return super(step, elapsed)
	var impact: float = MACE_LIGHT_FIRST_IMPACT if step == 1 else arena.HEAVY_IMPACT_TIME
	var top: float = impact - MACE_SLAM_FALL if step == 1 else HEAVY_PREPARATION
	var lift: float
	if elapsed < top:
		lift = arena._light_ease(elapsed / top)
	else:
		lift = 1.0 - clampf((elapsed - top) / (impact - top), 0.0, 1.0)
		lift = lift * lift  # cae acelerando
	return {"blade_offset": 0.0, "extension": 1.0 if elapsed >= impact else 1.0 - lift * 0.4, "lift": lift}


## Tiempo de la pose de la espada para `elapsed` segundos del barrido del mazo, con el impacto alineado.
func _sweep_time(elapsed: float) -> float:
	if elapsed <= MACE_LIGHT_SECOND_IMPACT:
		return elapsed * COMBO_SECOND_IMPACT / MACE_LIGHT_SECOND_IMPACT
	return COMBO_SECOND_IMPACT + (elapsed - MACE_LIGHT_SECOND_IMPACT) * (COMBO_SECOND_DURATION - COMBO_SECOND_IMPACT) / (MACE_LIGHT_SECOND_DURATION - MACE_LIGHT_SECOND_IMPACT)


func _sweep_back(sword_time: float) -> float:
	if sword_time <= COMBO_SECOND_IMPACT:
		return sword_time * MACE_LIGHT_SECOND_IMPACT / COMBO_SECOND_IMPACT
	return MACE_LIGHT_SECOND_IMPACT + (sword_time - COMBO_SECOND_IMPACT) * (MACE_LIGHT_SECOND_DURATION - MACE_LIGHT_SECOND_IMPACT) / (COMBO_SECOND_DURATION - COMBO_SECOND_IMPACT)


## El mazazo y el pesado dejan onda, no estela; el barrido, la del barrido de vuelta.
func sword_trail_window(step: int, elapsed: float) -> Dictionary:
	if step == 0 or step == 1:
		return {"start": 0.0, "end": 0.0, "alpha": 0.0, "thick": 0.0}
	if step != 2:
		return super(step, elapsed)
	var window: Dictionary = super(2, _sweep_time(elapsed))
	window.start = _sweep_back(window.start)
	window.end = _sweep_back(window.end)
	return window


func impact_feel(heavy_effects: bool, golpe: Dictionary) -> float:
	if not arena.attack_heavy or not arena.fury.is_empty():
		arena.shake(3.0, 0.12)
		return MACE_HITSTOP_HEAVY if heavy_effects and not golpe.get("quick", false) else MACE_HITSTOP_LIGHT
	arena.shake(lerpf(3.0, 6.0, arena.attack_charge), 0.2)
	return MACE_HITSTOP_HEAVY


func heavy_rage() -> float:  # es lento: más ira, y el doble de la base a carga completa
	return 20.0 + 15.0 * arena.attack_charge


func stamina_ratio() -> float:
	return MACE_STAMINA_RATIO


func finisher_ready() -> bool:
	return false  # el mazo no tiene remate


func finisher_pending() -> bool:
	return false


func strike(heavy_effects: bool) -> Dictionary:
	var golpe := super(heavy_effects)
	golpe.fire = false  # Fuego en el mazo: solo la carga completa
	if not arena.attack_heavy:
		var slam := light_combo_step == 1
		golpe.reach = MACE_SLAM_REACH if slam else MACE_SWEEP_REACH
		golpe.aim = MACE_SLAM_AIM if slam else MACE_LIGHT_AIM_THRESHOLD
		if slam:  # la onda pequeña donde cae la cabeza; solo se ve
			arena.mace_wave = {"position": arena.player + arena.attack_direction * MACE_SLAM_REACH * 0.8, "radius": 30.0}
		if not heavy_effects:
			golpe.damage = MACE_LIGHT_SECOND_DAMAGE if light_combo_step == 2 else MACE_LIGHT_FIRST_DAMAGE
		return golpe
	var charge: float = arena.attack_charge
	var reach := lerpf(MACE_SLAM_RADIUS_MIN, MACE_SLAM_RADIUS_MAX, charge)
	golpe.reach = reach
	golpe.damage = roundi(lerpf(MACE_SLAM_DAMAGE_MIN, MACE_SLAM_DAMAGE_MAX, charge))
	golpe.aim = -1.0 # la onda golpea alrededor
	arena.mace_wave = {"position": arena.player, "radius": reach}
	golpe.slam = true
	golpe.stun = lerpf(MACE_SLAM_STUN_MIN, MACE_SLAM_STUN_MAX, charge)
	golpe.fire = arena.weapon_addons.has("fire") and charge >= 1.0
	golpe.burns = 2 if golpe.fire else 1  # el mazazo cargado deja dos cargas de golpe
	golpe.whirl = charge >= 1.0 and arena._level_upgrade(Upgrade.WHIRL)
	if charge >= 1.0 and arena._level_upgrade(Upgrade.TREMOR):
		var seconds: float = Upgrade.TREMOR_DURATION if arena._rank(Upgrade.TREMOR) == 1 else 5.0
		arena.tremor = {"position": arena.player, "radius": reach, "time": seconds, "total": seconds, "touched": [], "stun": MACE_SLAM_STUN_MAX}
	return golpe


func damage_at(golpe: Dictionary, distance: float) -> int:
	return mace_slam_damage(golpe.damage, distance, golpe.reach) if golpe.slam else golpe.damage


func knockback(index: int, heavy_effects: bool, defeated_now: Array[int]) -> void:
	if heavy_effects:
		super(index, heavy_effects, defeated_now)
		return
	if light_combo_step == 1:  # el mazazo aplasta: no empuja, y ningún ligero interrumpe
		return
	_mace_push(index, arena.player, MACE_PUSH_SECOND * (2.0 if arena.weapon_addons.has("wind") else 1.0), defeated_now)


func after_hits() -> void:
	var rank: int = arena._rank(Upgrade.INERTIA)
	if (second_light_connected and rank >= 1) or (rank >= 3 and arena.attack_heavy and arena.fury.is_empty() and arena.attack_charge >= 1.0):
		mace_stored_charge = maxf(mace_stored_charge, Upgrade.INERTIA_CHARGE if rank == 1 else 0.5)


## Avalancha: los que mueren por el pesado golpean a los que tienen cerca.
func reap(defeated_now: Array[int], parry: bool = false) -> Array[int]:
	var reached: Array[int] = []
	var rank: int = arena._rank(Upgrade.AVALANCHE)
	if rank == 0 or parry or not arena.attack_heavy or not arena.fury.is_empty():
		return reached
	var damage := roundi(lerpf(MACE_SLAM_DAMAGE_MIN, MACE_SLAM_DAMAGE_MAX, arena.attack_charge) * 0.5)
	var falling := defeated_now.duplicate()
	while not falling.is_empty():
		for index: int in arena._near(arena.enemies[falling.pop_front()].position, AVALANCHE_RADIUS * (1.0 if rank == 1 else 1.5)):
			_wound(index, damage, defeated_now)
			reached.append(index)
			if rank >= 3 and arena.enemies[index].hp == 0:
				falling.append(index)
	return reached


func soften(damage: int) -> int:
	if not mace_charging or not arena._level_upgrade(Upgrade.IRON_BODY):
		return damage
	return maxi(1, roundi(damage * (0.7 if arena._rank(Upgrade.IRON_BODY) == 1 else 0.5)))


func on_hurt() -> void:
	if mace_charging and arena._rank(Upgrade.IRON_BODY) >= 3:
		mace_charge_time = maxf(mace_charge_time, minf(MACE_CHARGE_FULL, mace_charge_time + MACE_CHARGE_FULL / 3.0))


func wind_cuts() -> bool:
	return false  # el Viento del mazo empuja


func guard_cost_ratio() -> float:
	return MACE_GUARD_COST_RATIO


func on_block(_index: int = -1, _rushing: bool = false) -> void:
	mace_stored_charge = minf(1.0, mace_stored_charge + MACE_STORED_PER_BLOCK)


func on_parry(index: int, projectile: bool) -> Array[int]:
	var derrotados: Array[int] = []
	if index >= 0 and not projectile and arena._level_upgrade(Upgrade.MACE_PARRY):
		var rank: int = arena._rank(Upgrade.MACE_PARRY)
		var foe: Dictionary = arena.enemies[index]
		if rank >= 2 and foe.phase == "stun":
			foe.time += arena.PARRY_EXTRA_STUN
			foe.duration = foe.time
		_mace_push(index, arena.player, MACE_PUSH_SECOND, derrotados, rank >= 3)  # con Choque: Parada contra el muro
	return derrotados


func draw_ground(_lienzo: Node2D) -> void:
	_draw_mace_reach()


## Mango largo a dos manos y una cabeza gorda que brilla con la carga y tiembla en el límite.
## En el mazazo y el pesado la cabeza sube (lift) por encima de Caelan y cae de frente.
func draw_3d(vista, mano: Vector3, dir: Vector2, view: Node2D) -> void:
	var largo := float(view.sword_length) * MACE_LENGTH_RATIO
	var carga: float = mace_charge() if mace_charging else mace_stored_charge
	var limite := clampf((mace_charge_time - MACE_CHARGE_FULL) / MACE_CHARGE_HOLD, 0.0, 1.0) if mace_charging else 0.0
	var lift := 1.0 if mace_charging else (float(_swing_pose(swing_step(), arena.swing_elapsed()).get("lift", 0.0)) if arena.attack_time > 0.0 else 0.0)
	var t := Time.get_ticks_msec() / 1000.0
	var temblor: Vector3 = Vector3(sin(t * 91.0), 0.0, cos(t * 77.0)) * limite * 3.0 * vista.K
	var punta: Vector3 = mano + vista._en_suelo(dir, largo * (1.0 - lift)) + Vector3.UP * largo * lift * vista.K + temblor
	vista._cinta(mano, punta, 4.0, Color("43302a"))
	var lado: Vector3 = vista._en_suelo(dir.orthogonal(), 8.0)
	var cabeza: Vector3 = punta.lerp(mano, 4.0 / maxf(largo, 1.0))
	vista._cinta(cabeza - lado, cabeza + lado, 15.0, Color("281820"))  # borde de tinta
	vista._cinta(cabeza - lado * 0.8, cabeza + lado * 0.8, 10.0, Color("6a5a52").lerp(Color("f3e6c4") * Color(1.6, 1.6, 1.6), carga))

## Daño del mazazo a `distance` del centro: entero en el centro, la mitad en el borde.
func mace_slam_damage(base: int, distance: float, reach: float) -> int:
	return maxi(1, roundi(base * lerpf(1.0, MACE_SLAM_EDGE_RATIO, clampf(distance / reach, 0.0, 1.0))))


func mace_charge() -> float:
	return clampf(mace_charge_time / MACE_CHARGE_FULL, 0.0, 1.0)


func _begin_mace_charge() -> bool:
	if arena.parry_time > 0.0:
		return false
	var cost: float = Combat.HEAVY_COST * MACE_STAMINA_RATIO * (Forge.STAMINA_RATIO if arena.weapon_addons.has("stamina") else 1.0)
	if not arena.combat.spend_attack(true, cost):
		return false
	if arena.parry_followup > 0.0:  # Contraataque: tras el parry sale cargado al instante
		arena.attack_charge = 1.0
		return arena._start_attack(true, false, false, true)
	mace_charging = true
	mace_charge_time = mace_stored_charge * MACE_CHARGE_FULL
	mace_stored_charge = 0.0
	mace_charge_paid = cost
	return true


func _mace_charge_step(delta: float) -> void:
	if not mace_charging:
		return
	if arena.combat.guard_break > 0.0:
		_cancel_mace_charge()
		return
	if arena._heavy_held():
		mace_charge_time += delta
	if not arena._heavy_held() or mace_charge_time >= MACE_CHARGE_FULL + MACE_CHARGE_HOLD:
		_release_mace_charge()


func _release_mace_charge() -> void:
	var charge := mace_charge()
	arena.heavy_paid = mace_charge_paid
	_cancel_mace_charge()
	arena.attack_charge = charge
	arena._start_attack(true, false, false, true)


func _cancel_mace_charge() -> void:
	mace_charging = false
	mace_charge_time = 0.0
	mace_charge_paid = 0.0


## Empuje del mazo: aleja al enemigo de `from`. Con Choque, estrellarlo contra una roca u otro enemigo duele.
## Quien lo llame corrige `from` si el enemigo va en el aire (el bucle del ataque ya lo hace).
func _mace_push(index: int, from: Vector2, distance: float, defeated_now: Array[int], force_crash: bool = false) -> void:
	var enemy: Dictionary = arena.enemies[index]
	var start: Vector2 = enemy.position
	var direction := from.direction_to(start)
	if not force_crash and not arena._level_upgrade(Upgrade.CRASH):
		enemy.position = arena._slide(start, direction * distance, arena.ENEMY_RADIUS)
		return
	# Choque: cualquier enemigo en el camino del empujón (un poco más allá) lo frena al tocarlo.
	var length := distance + CRASH_MARGIN
	var travel := distance
	var struck: Array[int] = []
	var touch: float = arena.ENEMY_RADIUS * 2.0
	for other in arena.enemies.size():
		if other == index or not arena._enemy_available(other) or arena.enemies[other].hp <= 0:
			continue
		var to_other: Vector2 = Vector2(arena.enemies[other].position) - start
		var along := to_other.dot(direction)
		var side := absf(to_other.cross(direction))
		if along <= 0.0 or side >= touch:
			continue
		var contact := along - sqrt(touch * touch - side * side)  # donde se tocan los dos círculos
		if contact <= length:
			struck.append(other)
			travel = minf(travel, maxf(0.0, contact))
	var crashed: bool = not struck.is_empty() or arena._path_blocked(start, start + direction * length, arena.ENEMY_RADIUS)  # el borde del campo no cuenta
	enemy.position = arena._slide(start, direction * travel, arena.ENEMY_RADIUS)
	if crashed:
		enemy.position = arena._slide(enemy.position, -direction * CRASH_BOUNCE, arena.ENEMY_RADIUS)
		arena.hitstop_remaining = maxf(arena.hitstop_remaining, arena.HITSTOP_CRASH)
		for other in struck:
			_crash_hit(other, defeated_now)
		_crash_hit(index, defeated_now)
		if arena._rank(Upgrade.CRASH) >= 3:
			for beside: int in arena._near(enemy.position, 70.0):
				if beside != index and not struck.has(beside):
					_crash_hit(beside, defeated_now)


func _crash_hit(index: int, defeated_now: Array[int]) -> void:
	var enemy: Dictionary = arena.enemies[index]
	var applied: int = mini(enemy.hp, Upgrade.CRASH_DAMAGE if arena._rank(Upgrade.CRASH) <= 1 else 14)
	enemy.hp -= applied
	enemy.hit_flash = arena.HIT_FLASH_DURATION
	arena._float_damage(enemy.position, applied, Color("f7da9a"))
	arena.impact_sparks.append({"position": enemy.position, "time": arena.INTERRUPT_FLASH_DURATION, "heavy_interrupt": true, "crash": true})
	if enemy.hp == 0:
		if not defeated_now.has(index):
			defeated_now.append(index)
	elif enemy.phase != "stun" or float(enemy.time) < Upgrade.CRASH_STUN:  # nunca acorta un aturdimiento más largo
		arena._stun_enemy(index, Upgrade.CRASH_STUN)


## Mientras carga el mazo: el área que cubrirá el golpe, en tinta. Crece con la carga, con el borde
## a trazos que giran; llena, el borde se cierra y late hasta que suelta o sale solo.
func _draw_mace_reach() -> void:
	if not mace_charging:
		return
	var charge := mace_charge()
	var radius := lerpf(MACE_SLAM_RADIUS_MIN, MACE_SLAM_RADIUS_MAX, charge)
	var ink := Color("281820")
	var clock := Time.get_ticks_msec() / 1000.0
	arena.lienzo.draw_circle(arena.player, radius, Color(ink, 0.10 + 0.08 * charge))
	for k in range(1, 4):  # más oscuro hacia el centro, donde pega más
		arena.lienzo.draw_circle(arena.player, radius * (1.0 - 0.25 * k), Color(ink, 0.06))
	if charge >= 1.0:
		var beat := 0.5 + 0.5 * sin(clock * 14.0)
		arena.lienzo.draw_arc(arena.player, radius, 0.0, TAU, 64, Color(ink, 0.75 + 0.25 * beat), 4.0 + 2.0 * beat, true)
		arena.lienzo.draw_arc(arena.player, radius - 7.0, 0.0, TAU, 64, Color("d9cbb0", 0.35 * beat), 2.0, true)
		return
	var dashes := 20
	var spin := clock * 1.6
	for k in dashes:
		var a := spin + TAU * k / dashes
		arena.lienzo.draw_arc(arena.player, radius, a, a + TAU / dashes * 0.55, 6, Color(ink, 0.55 + 0.3 * charge), 3.0, true)
	arena.lienzo.draw_arc(arena.player, MACE_SLAM_RADIUS_MAX, 0.0, TAU, 64, Color(ink, 0.12), 1.5, true)  # hasta dónde puede llegar
