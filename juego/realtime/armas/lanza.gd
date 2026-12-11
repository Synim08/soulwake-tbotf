extends "res://realtime/armas/espada.gd"
## La lanza: pelea a distancia. Tres estocadas en línea que pegan solo al primero (tras el parry
## atraviesan a todos) y no pegan de cerca; el pesado barre lo pegado y salta hacia atrás.
## Hereda de la espada el combo, el remate y las poses. Las cifras son de prueba.

const SPEAR_REACH := 96.0
const SPEAR_MIN_REACH := 35.0 # punta muerta: más cerca, la estocada no pega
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

var hop_left := 0.0 # lo que queda del salto atrás
var hop_direction := Vector2.ZERO


## Las suyas y las del combo de la espada que le saltan en la tercera estocada (combo_step);
## Corte de vendaval no, porque su Viento alarga la estocada.
static func own_upgrades() -> Array:
	return Upgrade.SPEAR_UPGRADES + [Upgrade.BREAKING_CUT, Upgrade.IMPULSE, Upgrade.CUT_AND_PARRY]


func timing(heavy: bool, second: bool, follow_up: bool) -> Array:
	if heavy:
		return super(heavy, second, follow_up)
	if follow_up:
		return [SPEAR_FINISHER_DURATION, SPEAR_FINISHER_IMPACT]
	return [SPEAR_SECOND_DURATION, SPEAR_SECOND_IMPACT] if second else [SPEAR_FIRST_DURATION, SPEAR_FIRST_IMPACT]


## Con un golpe en curso: encadena las estocadas como la espada, pero no hay segundo pesado.
func queue(action: String) -> bool:
	return false if action == "heavy" else super(action)


func strike(heavy_effects: bool) -> Dictionary:
	var golpe := super(heavy_effects)
	golpe.min_reach = 0.0
	golpe.single = false
	if arena.attack_heavy:
		golpe.reach = SPEAR_HEAVY_REACH
		golpe.aim = -1.0 # en círculo: también lo que está detrás
		golpe.damage = SPEAR_HEAVY_DAMAGE
		golpe.fire = false
		return golpe
	var finisher := light_combo_step == 3
	golpe.reach = SPEAR_REACH * (SPEAR_WIND_RATIO if arena.weapon_addons.has("wind") else 1.0)
	golpe.aim = SPEAR_AIM
	golpe.damage = SPEAR_HEAVY_DAMAGE
	if not heavy_effects:
		golpe.damage = SPEAR_FINISHER_DAMAGE if finisher else (SPEAR_SECOND_DAMAGE if light_combo_step == 2 else SPEAR_FIRST_DAMAGE)
	golpe.fire = arena.weapon_addons.has("fire") and finisher
	golpe.min_reach = SPEAR_MIN_REACH
	golpe.single = not arena.attack_riposte and not (finisher and arena._level_upgrade(Upgrade.PIERCE))  # Atravesar
	golpe.tip = -1.0  # Punta certera: desde esta distancia pega más; -1, nunca
	if arena._level_upgrade(Upgrade.SPEAR_TIP):
		golpe.tip = 0.0 if arena.attack_riposte and arena._synergy("Parada a la punta") else golpe.reach * Upgrade.SPEAR_TIP_FROM
	return golpe


func damage_at(golpe: Dictionary, distance: float) -> int:
	var tip: float = golpe.get("tip", -1.0)
	return golpe.damage + (Upgrade.SPEAR_TIP_DAMAGE if tip >= 0.0 and distance >= tip else 0)


## Corte de ruptura, Impulso y Corte y parada salen con el remate: dos estocadas son demasiado rápidas.
func combo_step() -> int:
	return 3


## La réplica no lo mete en la punta muerta: avanza o retrocede hasta la punta.
func riposte_range() -> Vector2:
	return Vector2(SPEAR_RIPOSTE_DISTANCE, SPEAR_RIPOSTE_DISTANCE)


## El Viento alarga la estocada; no lanza el Corte de vendaval.
func wind_cuts() -> bool:
	return false


## Tras el barrido del pesado, Caelan salta hacia atrás.
func after_strike() -> void:
	if arena.attack_heavy:
		hop_direction = -arena.attack_direction
		hop_left = SPEAR_HOP_TIME


## El salto ocupa a Caelan, pero no lo hace invulnerable.
func busy() -> bool:
	return hop_left > 0.0


## Avanza el salto; _slide lo para contra rocas y bordes.
func step(delta: float) -> void:
	if hop_left <= 0.0:
		return
	var dt := minf(delta, hop_left)
	hop_left -= dt
	arena.player = arena._slide(arena.player, hop_direction * SPEAR_HOP_DISTANCE * (dt / SPEAR_HOP_TIME), arena.PLAYER_RADIUS)


func cancel(_refund: bool = false) -> void:
	hop_left = 0.0


func guard_cost_ratio() -> float:
	return SPEAR_GUARD_COST_RATIO


## Guardián: a quien salta o carga contra Caelan, la punta lo detiene a su distancia.
func on_block(index: int = -1, rushing: bool = false) -> void:
	if rushing and _hold_at_tip(index):
		var enemy: Dictionary = arena.enemies[index]
		enemy.phase = "stun"
		enemy.time = SPEAR_HOLD_STUN
		enemy.duration = SPEAR_HOLD_STUN


## Lanza y parada: el parry cuerpo a cuerpo aleja al atacante hasta la punta (el aturdido ya lo pone el parry).
func on_parry(index: int, projectile: bool) -> Array[int]:
	if not projectile and arena._level_upgrade(Upgrade.SPEAR_PARRY):
		_hold_at_tip(index)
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


## Las estocadas no dejan estela de arco; el pesado conserva la de la espada.
func sword_trail_window(step: int, elapsed: float) -> Dictionary:
	if step == 0 or step == 4:
		return super(step, elapsed)
	return {"start": 0.0, "end": 0.0, "alpha": 0.0, "thick": 0.0}


## El asta desde detrás de la mano hasta la punta, y una hoja de hueso con filo de tinta.
func draw_3d(vista, mano: Vector3, dir: Vector2, view: Node2D) -> void:
	var largo := float(view.sword_length)
	var cola: Vector3 = mano - vista._en_suelo(dir, 10.0)
	var cuello: Vector3 = mano + vista._en_suelo(dir, largo - 12.0)
	var punta: Vector3 = mano + vista._en_suelo(dir, largo)
	vista._cinta(cola, cuello, 3.0, Color("554435"))
	vista._cinta(cuello, punta, 5.0, Color("281820"))
	vista._cinta(cuello + vista._en_suelo(dir, 1.5), punta - vista._en_suelo(dir, 1.5), 3.0, Color("d9cbb0") * Color(1.3, 1.3, 1.3))
