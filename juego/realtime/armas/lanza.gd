extends "res://realtime/armas/espada.gd"
## La lanza: pelea a distancia. Tres estocadas en línea que pegan solo al primero (tras el parry
## atraviesan a todos) y de cerca hacen menos daño; el pesado barre lo pegado y salta hacia atrás.
## Cada estocada deja una punta clavada, y el pesado las arranca todas a la vez, estén donde estén.
## El Guardián también clava al bloquear, y el Contraataque también arranca con el parry.
## Hereda de la espada el combo, el remate y las poses. Las cifras son de prueba.

const SPEAR_REACH := 96.0
const SPEAR_CLOSE := 35.0 # más cerca no pega el filo, sino el asta
const SPEAR_CLOSE_RATIO := 0.6
const SPEAR_AIM := 0.93 # ≈ ±21°: una línea
const SPEAR_WIND_RATIO := 1.25
const SPEAR_FIRST_DAMAGE := 8
const SPEAR_SECOND_DAMAGE := 9
const SPEAR_FINISHER_DAMAGE := 12
# Más rápidas que los cortes de la espada; las poses heredadas se cortan antes de acabar.
const SPEAR_FIRST_DURATION := 0.22
const SPEAR_FIRST_IMPACT := 0.075
const SPEAR_SECOND_DURATION := 0.28
const SPEAR_SECOND_IMPACT := 0.085
const SPEAR_FINISHER_DURATION := 0.32
const SPEAR_FINISHER_IMPACT := 0.10
# Pesado: barrido corto en círculo y salto atrás, sin carga ni segundo golpe.
const SPEAR_HEAVY_REACH := 40.0
const SPEAR_HEAVY_DAMAGE := 16
const SPEAR_HOP_DISTANCE := 45.0 # cae a la distancia de la punta
const SPEAR_HOP_TIME := 0.14
# Guardián: parar cuesta más que con la espada (1.0) y menos que con el mazo (1.6).
const SPEAR_GUARD_COST_RATIO := 1.3
const SPEAR_HOLD_DISTANCE := 60.0 # a quien salta o carga lo deja a esta distancia
const SPEAR_HOLD_STUN := 0.35
const SPEAR_RIPOSTE_DISTANCE := 70.0 # la réplica deja a Caelan a esta distancia, dentro de la punta

const TIP_DAMAGE := 8 # al arrancarla
const TIP_LIMIT := 6 # por enemigo
const TIP_BLOCK := 2 # Guardián: las que se clava quien golpea su bloqueo o recibe un proyectil devuelto
const TIP_TIME := 6.0 # cada punta nueva lo renueva
const TIP_HEAVY_COST := 25.0 # el pesado, si hay algo que arrancar: así cabe tras los tres ligeros
const THROW_REACH := 260.0 # las seis lanzas de Espacio
const THROW_TIME := 0.14 # lo que se ve volar cada una
const SLAM_LIFT := 26.0 # solo dibujo: lo que sube la base antes de golpear el suelo
const SLAM_LENGTH := 62.0
const SLAM_HOLD := 0.14 # lo que se queda plantada
const REAP_TIME := 0.22 # lo que tardan las puntas en volver a la mano
const DEEP_TIP_LIMIT := 9 # Puntas hondas
const DEEP_TIP_TIME := 10.0
const DEEP_TIP_STUN := 1.0
const FULL_TIPS := 6 # las que piden los rangos 3 de Puntas hondas y Lastre
const BALLAST_LIMIT := 0.5
const HARVEST_HEAL := 4
const RETURN_DAMAGE := 3 # Vuelta afilada: por cada punta que lo cruza
const RETURN_WIDTH := 10.0

var tips := {} # índice de enemigo -> {count, time}
var parry_tip := -1
var flights: Array[Dictionary] = [] # solo dibujo: {from, to, count, time, total}; to INF, vuelve a Caelan
var tip_landed := false  # el último golpe medido acertó con la punta
var slammed := false # solo dibujo: el último golpe arrancó puntas
var hop_left := 0.0 # lo que queda del salto atrás
var hop_direction := Vector2.ZERO


## Las suyas y las del combo de la espada que le saltan en la tercera estocada (combo_step);
## Corte de vendaval no, porque su Viento alarga la estocada.
static func own_upgrades() -> Array:
	return Upgrade.SPEAR_UPGRADES + Upgrade.SPEAR_V13 + [Upgrade.BREAKING_CUT, Upgrade.IMPULSE, Upgrade.CUT_AND_PARRY]


func timing(heavy: bool, second: bool, follow_up: bool) -> Array:
	if heavy:
		return super(heavy, second, follow_up)
	if follow_up:
		return [SPEAR_FINISHER_DURATION, SPEAR_FINISHER_IMPACT]
	return [SPEAR_SECOND_DURATION, SPEAR_SECOND_IMPACT] if second else [SPEAR_FIRST_DURATION, SPEAR_FIRST_IMPACT]


## Con un golpe en curso: encadena las estocadas como la espada, pero no hay segundo pesado.
func queue(action: String) -> bool:
	return false if action == "heavy" else super(action)


## Seis lanzas arrojadas hacia donde se apunta en cada momento: cruzan a todos los de la línea y dejan una punta en cada uno.
func fury() -> Dictionary:
	var golpe := super()
	golpe.merge({"name": "Seis lanzas", "swings": 6, "duration": 0.14, "impact": 0.05, "step": 3, "pace": 0.45,
		"reach": THROW_REACH, "aim": 0.999, "damage": 6, "push": 0.0, "stun": 0.0}, true)
	return golpe


func on_hit(index: int) -> void:
	if arena.attack_heavy and arena.fury.is_empty():
		return
	_nail(index, 2 if tip_landed and arena._rank(Upgrade.SPEAR_TIP) >= 3 else 1)


## Muro de viento: la bola devuelta lleva las puntas clavadas y se las deja a quien alcanza.
func on_deflect_hit(index: int) -> void:
	if arena.guardian_style:
		_nail(index, TIP_BLOCK)


func _nail(index: int, count: int) -> void:
	tips[index] = {"count": mini(tips.get(index, {"count": 0}).count + count, _tip_limit()), "time": DEEP_TIP_TIME if arena._rank(Upgrade.DEEP_TIPS) >= 2 else TIP_TIME}


func _tip_limit() -> int:
	return DEEP_TIP_LIMIT if arena._level_upgrade(Upgrade.DEEP_TIPS) else TIP_LIMIT


## Lastre.
func enemy_pace(index: int) -> float:
	if not tips.has(index) or not arena._level_upgrade(Upgrade.BALLAST):
		return 1.0
	var slow := minf(BALLAST_LIMIT, tips[index].count * (0.05 if arena._rank(Upgrade.BALLAST) == 1 else 0.08))
	return 1.0 - slow * (0.5 if arena._elite_or_boss(index) else 1.0)


func pins(index: int) -> bool:
	return tips.has(index) and tips[index].count >= FULL_TIPS and arena._rank(Upgrade.BALLAST) >= 3 and not arena._elite_or_boss(index)


## Lanza y parada 2: la punta que deja el parry, ya arrancadas las de antes.
func _nail_parried() -> void:
	if parry_tip >= 0 and arena.enemies[parry_tip].hp > 0:
		_nail(parry_tip, 1)
	parry_tip = -1


## El pesado y el parry arrancan todas las puntas. La ira sube su daño; las mejoras no, que se sumarían por cada punta.
func reap(defeated_now: Array[int], parry: bool = false) -> Array[int]:
	slammed = not parry and _ripping()
	var reached: Array[int] = []
	if not parry and not slammed:
		return reached
	var raged: float = 1.0 + arena.RAGE_DAMAGE * arena.rage / arena.RAGE_MAX
	var ripped := 0
	var crossed := {} # enemigo -> puntas que lo cruzan al volver
	for index: int in tips:
		var enemy: Dictionary = arena.enemies[index]
		if not arena._enemy_available(index):
			continue
		flights.append({"from": enemy.position, "to": Vector2.INF, "count": tips[index].count, "time": REAP_TIME, "total": REAP_TIME})
		ripped += tips[index].count
		if arena._level_upgrade(Upgrade.RETURN_EDGE):
			for other in arena.enemies.size():
				var at: Vector2 = arena.enemies[other].position
				if other != index and arena._enemy_available(other) and at.distance_to(Geometry2D.get_closest_point_to_segment(at, enemy.position, arena.player)) <= arena.ENEMY_RADIUS + RETURN_WIDTH:
					crossed[other] = crossed.get(other, 0) + tips[index].count
		if enemy.hp <= 0:
			continue
		_wound(index, roundi(tips[index].count * TIP_DAMAGE * raged), defeated_now)
		if enemy.hp > 0 and tips[index].count >= FULL_TIPS and arena._rank(Upgrade.DEEP_TIPS) >= 3 and enemy.phase != "air" and not arena._elite_or_boss(index):
			arena._stun_enemy(index, DEEP_TIP_STUN)
		reached.append(index)
	tips.clear()
	for index: int in crossed:
		if arena.enemies[index].hp <= 0:
			continue
		_wound(index, roundi(crossed[index] * RETURN_DAMAGE * mini(2, arena._rank(Upgrade.RETURN_EDGE)) * raged), defeated_now)
		if not reached.has(index):
			reached.append(index)
		if arena.enemies[index].hp > 0 and arena._rank(Upgrade.RETURN_EDGE) >= 3:
			_nail(index, 1)
	if ripped > 0 and arena._level_upgrade(Upgrade.HARVEST):
		arena.combat.stamina = minf(arena.combat.STAMINA_MAX, arena.combat.stamina + ripped * (3.0 if arena._rank(Upgrade.HARVEST) == 1 else 5.0))
		if ripped >= HARVEST_HEAL and arena._rank(Upgrade.HARVEST) >= 3:
			arena.combat.hp = mini(arena.combat.max_hp(), arena.combat.hp + 1)
	_nail_parried()
	return reached


## El golpe en curso es un pesado con puntas que arrancar.
func _ripping() -> bool:
	return arena.attack_heavy and arena.fury.is_empty() and not tips.is_empty()


func heavy_cost(cost: float, _follow_up: bool = false) -> float:
	return cost if tips.is_empty() else minf(cost, TIP_HEAVY_COST)


func drop_stored() -> void:
	super()
	tips.clear()
	flights.clear()


func strike(heavy_effects: bool) -> Dictionary:
	var golpe := super(heavy_effects)
	golpe.single = false
	if arena.attack_heavy:
		golpe.reach = SPEAR_HEAVY_REACH
		golpe.aim = -1.0 # en círculo: también lo que está detrás
		golpe.damage = SPEAR_HEAVY_DAMAGE
		golpe.fire = false
		golpe.wave = _ripping()  # grietas en el suelo, del tamaño del barrido
		return golpe
	var finisher := light_combo_step == 3
	golpe.reach = SPEAR_REACH * (SPEAR_WIND_RATIO if arena.weapon_addons.has("wind") else 1.0)
	golpe.aim = SPEAR_AIM
	golpe.damage = SPEAR_HEAVY_DAMAGE
	if not heavy_effects:
		golpe.damage = SPEAR_FINISHER_DAMAGE if finisher else (SPEAR_SECOND_DAMAGE if light_combo_step == 2 else SPEAR_FIRST_DAMAGE)
	golpe.fire = arena.weapon_addons.has("fire") and finisher
	golpe.close = SPEAR_CLOSE
	golpe.single = not arena.attack_riposte and not ((finisher or arena._rank(Upgrade.PIERCE) >= 3) and arena._level_upgrade(Upgrade.PIERCE))  # Atravesar
	golpe.pierce = 3 if arena._rank(Upgrade.PIERCE) >= 2 and not golpe.single else 0
	golpe.tip = -1.0  # Punta certera: desde esta distancia pega más; -1, nunca
	if arena._level_upgrade(Upgrade.SPEAR_TIP):
		golpe.tip = 0.0 if arena.attack_riposte and arena._synergy("Parada a la punta") else golpe.reach * Upgrade.SPEAR_TIP_FROM
	return golpe


func damage_at(golpe: Dictionary, distance: float) -> int:
	var tip: float = golpe.get("tip", -1.0)
	tip_landed = tip >= 0.0 and distance >= tip
	if tip_landed:
		return golpe.damage + Upgrade.SPEAR_TIP_DAMAGE * mini(2, arena._rank(Upgrade.SPEAR_TIP))
	return roundi(golpe.damage * SPEAR_CLOSE_RATIO) if distance < golpe.get("close", 0.0) else golpe.damage


## Corte de ruptura, Impulso y Corte y parada salen con el remate: dos estocadas son demasiado rápidas.
func combo_step() -> int:
	return 3


## La réplica pega con el filo: avanza o retrocede hasta la punta.
func riposte_range() -> Vector2:
	return Vector2(SPEAR_RIPOSTE_DISTANCE, SPEAR_RIPOSTE_DISTANCE)


## El Viento alarga la estocada; no lanza el Corte de vendaval.
func wind_cuts() -> bool:
	return false


## Tras el barrido del pesado, Caelan salta hacia atrás.
func after_strike() -> void:
	if not arena.fury.is_empty():
		var end: Vector2 = arena.player
		while end.distance_to(arena.player) < THROW_REACH and arena.FIELD.has_point(end) and not arena._path_blocked(arena.player, end + arena.attack_direction * 10.0):
			end += arena.attack_direction * 10.0
		flights.append({"from": arena.player, "to": end, "count": 1, "time": THROW_TIME, "total": THROW_TIME})
	elif arena.attack_heavy:
		hop_direction = -arena.attack_direction
		hop_left = SPEAR_HOP_TIME


## El salto ocupa a Caelan, pero no lo hace invulnerable.
func busy() -> bool:
	return hop_left > 0.0


## Las puntas caducan; luego avanza el salto: _slide lo para contra rocas y bordes.
func step(delta: float) -> void:
	var ripping: bool = arena.attack_time > 0.0 and not arena.attack_resolved and _ripping()
	for index: int in tips.keys():
		if ripping:
			break  # con el pesado ya en el aire no caducan: se pagó por arrancarlas
		tips[index].time -= delta
		if tips[index].time <= 0.0:
			tips.erase(index)
	for flight in flights:
		flight.time -= delta
	flights = flights.filter(func(flight: Dictionary) -> bool: return flight.time > 0.0)
	if hop_left <= 0.0:
		return
	var dt := minf(delta, hop_left)
	hop_left -= dt
	arena.player = arena._slide(arena.player, hop_direction * SPEAR_HOP_DISTANCE * (dt / SPEAR_HOP_TIME), arena.PLAYER_RADIUS)


func cancel(_refund: bool = false) -> void:
	hop_left = 0.0


func guard_cost_ratio() -> float:
	return SPEAR_GUARD_COST_RATIO


## Guardián: quien golpea el bloqueo se clava, y a quien salta o carga la punta lo detiene a su distancia.
func on_block(index: int = -1, rushing: bool = false) -> void:
	if index >= 0:
		_nail(index, TIP_BLOCK)
	if rushing and _hold_at_tip(index):
		var enemy: Dictionary = arena.enemies[index]
		enemy.phase = "stun"
		enemy.time = SPEAR_HOLD_STUN
		enemy.duration = SPEAR_HOLD_STUN


## Lanza y parada: el parry cuerpo a cuerpo aleja al atacante hasta la punta (el aturdido ya lo pone el parry).
func on_parry(index: int, projectile: bool) -> Array[int]:
	if not projectile and arena._level_upgrade(Upgrade.SPEAR_PARRY):
		_hold_at_tip(index)
		var rank: int = arena._rank(Upgrade.SPEAR_PARRY)
		if index >= 0 and rank >= 2:
			parry_tip = index  # se clava tras el arranque del propio parry (reap)
			var foe: Dictionary = arena.enemies[index]
			if rank >= 3 and foe.phase == "stun":
				foe.time += arena.PARRY_EXTRA_STUN
				foe.duration = foe.time
	return []


## Aparta al enemigo hasta la distancia de la punta. Jefes y élites no: una carga de jefe
## parada a la fuerza dejaría de ser amenaza. Devuelve si lo ha tratado.
func _hold_at_tip(index: int) -> bool:
	if index < 0 or arena._elite_or_boss(index):
		return false
	var enemy: Dictionary = arena.enemies[index]
	var dist: float = arena.player.distance_to(enemy.position)
	if dist < SPEAR_HOLD_DISTANCE:
		var away: Vector2 = arena.player.direction_to(enemy.position) if dist > 0.01 else arena.aim.normalized()  # encima: delante de la punta
		enemy.position = arena._slide(enemy.position, away * (SPEAR_HOLD_DISTANCE - dist), arena.ENEMY_RADIUS)
	return true


# --- En pantalla: la estocada es la lanza fija hacia delante, que sale y vuelve. ---
# Recoge, clava (la punta llega entera justo en el impacto), sostiene y vuelve.

func _swing_duration(step: int) -> float:
	match step:
		1: return SPEAR_FIRST_DURATION
		2: return SPEAR_SECOND_DURATION
		3: return SPEAR_FINISHER_DURATION
	return super(step)


func _swing_pose(step: int, elapsed: float) -> Dictionary:
	if step == 0 or step == 4:
		return super(step, elapsed)
	var finisher := step == 3
	var total := _swing_duration(step)
	var impact: float = timing(false, step == 2, finisher)[1]
	var gather := impact * 0.45 # recoge la lanza
	var hold := impact + (0.06 if finisher else 0.03) # sostiene la punta fuera
	var lunge := 9.0 if finisher else 4.5
	var t := clampf(elapsed, 0.0, total)
	var extension := 1.0
	var lean := lunge
	var dip := -0.8
	var phase := "swing"
	if t < gather:
		phase = "preparation"
		var k: float = arena._light_ease(t / gather)
		extension = lerpf(0.0, -0.2, k) # la punta se retira un poco
		lean = lerpf(0.0, -2.5, k)
		dip = lerpf(0.0, 1.0, k)
	elif t < impact:
		var k := (t - gather) / (impact - gather)
		k = 1.0 - (1.0 - k) * (1.0 - k) # sale rápida y frena al llegar
		extension = lerpf(-0.2, 1.0, k)
		lean = lerpf(-2.5, lunge, k)
		dip = lerpf(1.0, -0.8, k)
	elif t >= hold:
		phase = "recovery"
		var k: float = arena._light_ease((t - hold) / (total - hold))
		extension = 1.0 - k
		lean = lerpf(lunge, 0.0, k)
		dip = lerpf(-0.8, 0.0, k)
	return {
		"phase": phase,
		"blade_offset": [0.0, 0.06, -0.06, 0.0][step], # la primera y la segunda se abren un poco a cada lado
		"arc_from": 0.0,
		"arc_to": 0.0,
		"alpha": 0.0,
		"radius": SPEAR_REACH,
		"width": 0.0,
		"extension": extension,
		"body_lean": lean,
		"torso_twist": 0.5 if finisher else 0.3,
		"body_dip": dip,
		"foot_lag": maxf(0.0, lean) * LIGHT_FOOT_LAG_FACTOR,
	}


func _blade_length(step: int, extension: float) -> float:
	return lerpf(30.0, 44.0 if step == 0 or step == 4 else 66.0, extension)


## Arrancar es un golpe al suelo con la base del asta. Cuánto está de pie la lanza: 0, como siempre; 1, vertical.
func _slam_upright() -> float:
	if not arena.attack_heavy or arena.attack_time <= 0.0 or not (slammed if arena.attack_resolved else _ripping()):
		return 0.0
	var elapsed: float = arena.swing_elapsed()
	if elapsed < arena.attack_impact:
		return arena._light_ease(minf(1.0, elapsed / (arena.attack_impact * 0.4)))
	return 1.0 - arena._light_ease(clampf((elapsed - arena.attack_impact - SLAM_HOLD) / (arena.attack_duration - arena.attack_impact - SLAM_HOLD), 0.0, 1.0))


## Las estocadas no dejan estela de arco; el pesado conserva la de la espada.
func sword_trail_window(step: int, elapsed: float) -> Dictionary:
	if (step == 0 or step == 4) and _slam_upright() == 0.0:
		return super(step, elapsed)
	return {"start": 0.0, "end": 0.0, "alpha": 0.0, "thick": 0.0}


## El asta desde detrás de la mano hasta la punta, y una hoja de hueso con filo de tinta.
func draw_3d(vista, mano: Vector3, dir: Vector2, view: Node2D) -> void:
	if not arena.fury.is_empty() and arena.attack_resolved:
		return  # esa lanza ya ha salido volando
	var largo := float(view.sword_length)
	var cola: Vector3 = mano - vista._en_suelo(dir, 10.0)
	var punta: Vector3 = mano + vista._en_suelo(dir, largo)
	var upright := _slam_upright()
	if upright > 0.0:
		var p: float = minf(1.0, arena.swing_elapsed() / arena.attack_impact)
		var lift: float = SLAM_LIFT * (smoothstep(0.0, 0.6, p) if p < 0.75 else 1.0 - pow((p - 0.75) / 0.25, 2.0))  # sube despacio y cae de golpe
		var base := Vector3(mano.x, vista.a_3d(arena.player).y + lift * vista.K, mano.z)
		cola = cola.lerp(base, upright)
		punta = punta.lerp(base + Vector3.UP * SLAM_LENGTH * vista.K, upright)
	var eje := cola.direction_to(punta)
	var cuello: Vector3 = punta - eje * 12.0 * vista.K
	vista._cinta(cola, cuello, 3.0, Color("554435"))
	vista._cinta(cuello, punta, 5.0, Color("281820"))
	vista._cinta(cuello + eje * 1.5 * vista.K, punta - eje * 1.5 * vista.K, 3.0, Color("d9cbb0") * Color(1.3, 1.3, 1.3))


## Las puntas clavadas, en abanico sobre cada enemigo, y las lanzas en vuelo.
func strokes_3d(vista) -> Array:
	var strokes := []
	var bone := Color("d9cbb0").srgb_to_linear()
	for index: int in tips:
		if not arena._enemy_available(index) or not vista.cuerpos.has(index):
			continue
		var center: Vector3 = vista.cuerpos[index].position
		for k in int(tips[index].count):
			var out := Vector3.UP.rotated(Vector3.BACK, ((_tip_limit() - 1) * 0.5 - k) * 0.36)
			strokes.append([center + out * 0.38 + Vector3(0, 0, 0.08), center + out * 0.75 + Vector3(0, 0, 0.08), 2.0, bone])
	if arena.guardian_style:
		for shot: Dictionary in arena.projectiles:
			if shot.get("deflected", false):
				var ball: Vector3 = vista.a_3d(shot.position, 0.5) + Vector3(0, 0, 0.08)
				var back := Vector3(-shot.direction.x, shot.direction.y, 0)  # clavadas por detrás, en abanico
				for k in TIP_BLOCK:
					var out := back.rotated(Vector3.BACK, (k - (TIP_BLOCK - 1) * 0.5) * 0.9)
					strokes.append([ball + out * 0.1, ball + out * 0.42, 2.0, bone])
	for flight in flights:
		var p: float = 1.0 - flight.time / flight.total
		if flight.to != Vector2.INF:  # una lanza arrojada
			var way: Vector2 = flight.from.direction_to(flight.to)
			var head: Vector2 = flight.from.lerp(flight.to, p)
			strokes.append([vista.a_3d(head - way * 46.0, 0.5), vista.a_3d(head, 0.5), 3.0, bone])
			continue
		for k in int(flight.count):  # puntas de vuelta: salen sueltas, unas antes que otras, y se juntan en la mano
			var start: Vector2 = flight.from + Vector2.from_angle(k * 2.4) * 22.0
			var at := start.lerp(arena.player, clampf(p * 1.5 - 0.1 * k, 0.0, 1.0))
			if at.distance_to(arena.player) > 8.0:
				strokes.append([vista.a_3d(at, 0.5), vista.a_3d(at + at.direction_to(arena.player) * 14.0, 0.5), 2.0, bone])
	return strokes
