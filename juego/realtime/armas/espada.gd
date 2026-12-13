extends "res://realtime/armas/arma.gd"
## La espada: dos ligeros y un remate si los dos acertaron, y un pesado en dos tiempos.
## Aquí viven sus cifras, el estado de su combo y sus poses; el mazo hereda las poses.

const CaelanVisual = preload("res://realtime/caelan_sprite.gd")
const Upgrade = preload("res://realtime/run_upgrade.gd")

const COMBO_WINDOW := 0.18 # últimos 180 ms del primer ligero para preparar el segundo
const COMBO_SECOND_DURATION := 0.36 # segundo ligero con una recuperación algo mayor
const COMBO_SECOND_IMPACT := 0.11
const COMBO_SECOND_DAMAGE := 15
# Remate: tercer ligero, solo si los dos primeros acertaron. Estocada recta.
const FINISHER_DAMAGE := 18
const FINISHER_REACH := 76.0
const FINISHER_AIM_THRESHOLD := 0.80
const FINISHER_DURATION := 0.40
const FINISHER_IMPACT := 0.13
const FINISHER_PREPARATION := 0.06
const FINISHER_SWEEP_TIME := 0.12
# Segundo pesado: barrido de vuelta encadenado en la ventana final del primero.
const HEAVY_SECOND_DAMAGE := 22
const HEAVY_SECOND_COST_RATIO := 0.5
const HEAVY_COMBO_WINDOW := 0.20
const COMBO_GRACE := 0.15 # tras acabar el golpe, aún se puede seguir el combo este tiempo
const HEAVY_SECOND_DURATION := 0.60
const HEAVY_SECOND_IMPACT := 0.24
const HEAVY_SECOND_PREPARATION := 0.10
const HEAVY_SECOND_SWEEP_TIME := 0.18
# Animación ligera: opción 3 (apertura corta + barrido amplio) con el acabado
# técnico de la opción 4 (anticipación breve y recuperación controlada).
# Las fases cambian solo la animación; los momentos de impacto se conservan.
# Cada ligero tiene su propia zona de impacto. La estela deriva de estos valores:
# el primero abre con un corte realmente corto, el segundo barre un área mayor.
const LIGHT_FIRST_DAMAGE := 12
const LIGHT_FIRST_AIM_THRESHOLD := 0.78 # ≈ ±39°: cono compacto del primer ligero
const LIGHT_SECOND_AIM_THRESHOLD := 0.52 # ≈ ±59°: barrido amplio del segundo
const LIGHT_FIRST_REACH := 60.0 # alcance del filo; el radio del slime cuenta aparte
const LIGHT_SECOND_REACH := 68.0
const LIGHT_FIRST_SWEEP_RADIUS := LIGHT_FIRST_REACH - 4.0
const LIGHT_SECOND_SWEEP_RADIUS := LIGHT_SECOND_REACH - 1.0
const HEAVY_DAMAGE := 28 # antes 23: el combo ligero (12 + 15) ya superaba al pesado por estamina
const LIGHT_FIRST_PREPARATION := 0.040
const LIGHT_SECOND_PREPARATION := 0.052
const LIGHT_FIRST_SWEEP_TIME := 0.112
const LIGHT_SECOND_SWEEP_TIME := 0.132
# Opción 2 corporal: impulso dibujado, NO desplazamiento del jugador.
# El segundo ligero adelanta un poco más el torso; los pies se quedan detrás
# parte del movimiento para sugerir apoyo e inercia sin mover las colisiones.
const LIGHT_FIRST_BODY_PUSH := 5.0
const LIGHT_SECOND_BODY_PUSH := 7.0
const LIGHT_BODY_BACKSWING := 1.8
const LIGHT_FOOT_LAG_FACTOR := 0.42
# Estelas temporales: cada segmento representa una posición anterior del filo.
# Historia = longitud de cola; fade = tiempo que persiste después del barrido.
const TRAIL_FIRST_HISTORY := 0.064
const TRAIL_SECOND_HISTORY := 0.088
const TRAIL_HEAVY_HISTORY := 0.155
const TRAIL_FIRST_FADE := 0.060
const TRAIL_SECOND_FADE := 0.092
const TRAIL_HEAVY_FADE := 0.155
const TRAIL_SEGMENTS := 12
# El golpe pesado conserva su duración (0,69 s) y contacto (0,32 s).
# Solo se anima la espada para que la estela acompañe un barrido real.
const HEAVY_PREPARATION := 0.225
const HEAVY_SWEEP_TIME := 0.185
const HEAVY_VISUAL_RADIUS := 90.0

# Torbellino (Espacio del Berserker): tres vueltas seguidas y un golpe en cada una. La pose dura las tres.
const SPIN_STEP := 5
const SPIN_TURNS := 3
const SPIN_DURATION := 0.90
const SPIN_PREPARATION := 0.06
const SPIN_SWEEP_TIME := 0.72

var light_combo_step := 0 # 0: sin combo, 1: primer ligero, 2: segundo ligero, 3: remate
var heavy_combo_step := 0 # 0: sin pesado, 1: primer pesado, 2: segundo pesado
var combo_queued := false # solo se permite encadenar una vez
var heavy_queued := false
var first_light_connected := false
var second_light_connected := false
var late_time := 0.0 # lo que queda de COMBO_GRACE; la arena lo descuenta y lo anula al empezar otro golpe
var late_light := 0 # el ligero que se puede seguir tarde: 1 o 2; 0, ninguno
var late_heavy := false


## Desde parado: sigue el combo si el golpe anterior acaba de terminar. La réplica tras un parry empieza de cero.
func begin(heavy: bool) -> bool:
	if late_time > 0.0 and arena.parry_followup <= 0.0:
		if heavy and late_heavy:
			return arena._start_attack(true, false, true)
		if not heavy and late_light > 0:
			return arena._start_attack(false, late_light == 1, late_light == 2)
	return super(heavy)


func drop_stored() -> void:
	late_time = 0.0


## Con un ataque en curso: ¿esta pulsación encadena el combo?
func queue(action: String) -> bool:
	if action == "light" and (light_combo_step == 1 or finisher_ready()) and arena.attack_time <= COMBO_WINDOW:
		combo_queued = true
		return true
	if action == "heavy" and heavy_combo_step == 1 and arena.attack_time <= HEAVY_COMBO_WINDOW:
		heavy_queued = true
		return true
	return action == "light" and light_combo_step >= 2 and not finisher_pending() and not finisher_ready()  # fuera del remate, ningún golpe extra se cuela


## Duración e impacto del golpe que empieza.
func timing(heavy: bool, second: bool, follow_up: bool) -> Array:
	if heavy:
		return [HEAVY_SECOND_DURATION, HEAVY_SECOND_IMPACT] if follow_up else [0.69, arena.HEAVY_IMPACT_TIME]
	if follow_up:
		return [FINISHER_DURATION, FINISHER_IMPACT]
	return [COMBO_SECOND_DURATION, COMBO_SECOND_IMPACT] if second else [0.28, 0.095]


## Al acabar un golpe: empieza el siguiente del combo si estaba en cola; si no, el combo se cierra.
func chain() -> bool:
	if combo_queued and light_combo_step in [1, 2] and arena.combat.status == "active":
		if arena._start_attack(false, light_combo_step == 1, light_combo_step == 2):
			return true
	elif heavy_queued and heavy_combo_step == 1 and arena.combat.status == "active":
		if arena._start_attack(true, false, true):
			return true
	late_light = light_combo_step if light_combo_step == 1 or finisher_ready() else 0
	late_heavy = heavy_combo_step == 1 and queue("heavy")  # solo el arma que tiene segundo pesado
	late_time = COMBO_GRACE
	light_combo_step = 0
	heavy_combo_step = 0
	heavy_queued = false
	combo_queued = false
	return false

## Mejoras de expedición que solo tienen sentido con esta arma: no se ofrecen con las demás.
static func own_upgrades() -> Array:
	return [Upgrade.BREAKING_CUT, Upgrade.IMPULSE, Upgrade.GALE_CUT, Upgrade.CUT_AND_PARRY]  # dependen del combo


## El ataque de Espacio del Berserker: ritmo, pose («step»), paso de Caelan y lo que pega, con las claves de strike().
func fury() -> Dictionary:
	return {"name": "Torbellino", "swings": SPIN_TURNS, "duration": SPIN_DURATION / SPIN_TURNS, "impact": 0.15, "step": SPIN_STEP, "pace": 1.0,
		"reach": 96.0, "aim": -1.0, "damage": 16, "push": 60.0, "stun": arena.HEAVY_STUN, "quick": true,
		"fire": false, "burns": 1, "slam": false, "whirl": false}


## Lo que pega este golpe: alcance, cono (aim), daño base y lo propio del arma.
func strike(heavy_effects: bool) -> Dictionary:
	var light_second := light_combo_step == 2
	var finisher := light_combo_step == 3
	var heavy: bool = arena.attack_heavy
	var heavy_damage := HEAVY_SECOND_DAMAGE if heavy_combo_step == 2 else HEAVY_DAMAGE
	return {
		"reach": 92.0 if heavy else (FINISHER_REACH if finisher else (LIGHT_SECOND_REACH if light_second else LIGHT_FIRST_REACH)),
		"aim": 0.44 if heavy else (FINISHER_AIM_THRESHOLD if finisher else (LIGHT_SECOND_AIM_THRESHOLD if light_second else LIGHT_FIRST_AIM_THRESHOLD)),
		"damage": heavy_damage if heavy_effects else (FINISHER_DAMAGE if finisher else (COMBO_SECOND_DAMAGE if light_second else LIGHT_FIRST_DAMAGE)),
		"fire": arena.weapon_addons.has("fire") and (finisher or (heavy and heavy_combo_step == 2)),  # runa de Fuego
		"burns": 1,
		"slam": false,
		"whirl": false,
		"stun": arena.HEAVY_STUN,
	}


## Daño a `distance` de Caelan.
func damage_at(golpe: Dictionary, _distance: float) -> int:
	return golpe.damage


## Retroceso lejos de Caelan, sujeto a los bordes y al tronco.
func knockback(index: int, heavy_effects: bool, _defeated_now: Array[int]) -> void:
	var enemy: Dictionary = arena.enemies[index]
	var push: float = arena.KNOCKBACK_HEAVY if heavy_effects else arena.KNOCKBACK_LIGHT
	enemy.position = arena._slide(enemy.position, arena.player.direction_to(enemy.position) * push, arena.ENEMY_RADIUS)


## La hoja en la vista 3D, desde la mano.
func draw_3d(vista, mano: Vector3, dir: Vector2, view: Node2D) -> void:
	var cruz: Vector3 = mano + vista._en_suelo(dir, 4.0)
	var punta: Vector3 = mano + vista._en_suelo(dir, float(view.sword_length))
	vista._cinta(cruz, punta, 6.0 if view.sword_heavy else 5.0, Color("554435"))
	vista._cinta(cruz + vista._en_suelo(dir, 2.0), punta, 3.0, Color("efe1b1") * Color(1.4, 1.4, 1.4))
	var travesano: Vector3 = vista._en_suelo(dir.orthogonal(), 4.0)
	vista._cinta(cruz - travesano, cruz + travesano, 2.5, Color("ad853f"))
	vista._cinta(mano, cruz, 2.5, Color("43302a"))


# Opción 4: control y elegancia sobre los dos cortes de la opción 3.
# Cada arco usa el cono de impacto de su golpe (acos del umbral de apuntado).
# El golpe 1 tiene menos alcance y ángulo; el golpe 2 abre el barrido en sentido
# contrario. El contacto sigue resolviéndose una vez por ataque, sin cambiar tiempos.
# Una fase de anticipación breve coloca la espada, la fase activa la mueve
# con aceleración continua y la recuperación asienta espada y cuerpo en neutral.
# La punta parte y termina en la postura de reposo (extension=0), por lo que
# tampoco salta al iniciar el segundo golpe ni al volver a caminar.
func _light_swing_pose(elapsed: float, step: int) -> Dictionary:
	var second: bool = step == 2
	var finisher: bool = step == 3
	var windup: float = LIGHT_SECOND_PREPARATION if second else LIGHT_FIRST_PREPARATION
	var swing_time: float = LIGHT_SECOND_SWEEP_TIME if second else LIGHT_FIRST_SWEEP_TIME
	var total: float = COMBO_SECOND_DURATION if second else 0.28
	var half_angle: float = acos(LIGHT_SECOND_AIM_THRESHOLD if second else LIGHT_FIRST_AIM_THRESHOLD)
	var start_angle: float = half_angle if second else -half_angle
	var end_angle: float = -half_angle if second else half_angle
	var neutral_angle: float = 0.0
	var forward_lean: float = LIGHT_SECOND_BODY_PUSH if second else LIGHT_FIRST_BODY_PUSH
	var twist_sign: float = -1.0 if second else 1.0
	var twist_amount: float = 2.4 if second else 1.7
	if finisher:  # estocada: la hoja apenas gira y el cuerpo se lanza hacia delante
		windup = FINISHER_PREPARATION
		swing_time = FINISHER_SWEEP_TIME
		total = FINISHER_DURATION
		start_angle = 0.28
		end_angle = 0.0
		forward_lean = 9.0
		twist_amount = 1.0
	var time: float = clampf(elapsed, 0.0, total)
	var blade_angle: float = neutral_angle
	var progress: float = 0.0
	var extension: float = 0.0
	var lean: float = 0.0
	var torso_twist: float = 0.0
	var body_dip: float = 0.0
	var phase: String = "preparation"
	var t: float = 0.0
	if time < windup:
		t = arena._light_ease(time / windup)
		blade_angle = lerpf(neutral_angle, start_angle, t)
		extension = t
		lean = lerpf(0.0, -LIGHT_BODY_BACKSWING, t)
		torso_twist = lerpf(0.0, -twist_sign * twist_amount * 0.75, t)
		body_dip = lerpf(0.0, 1.2, t)
	elif time < windup + swing_time:
		phase = "swing"
		t = arena._light_ease((time - windup) / swing_time)
		progress = t
		blade_angle = lerpf(start_angle, end_angle, t)
		extension = 1.0
		lean = lerpf(-LIGHT_BODY_BACKSWING, forward_lean, t)
		torso_twist = lerpf(-twist_sign * twist_amount * 0.75, twist_sign * twist_amount, t)
		body_dip = lerpf(1.2, -0.8, t)
	else:
		phase = "recovery"
		progress = 1.0
		var recover_time: float = total - windup - swing_time
		t = arena._light_ease((time - windup - swing_time) / recover_time)
		blade_angle = lerpf(end_angle, neutral_angle, t)
		lean = lerpf(forward_lean, 0.0, t)
		torso_twist = lerpf(twist_sign * twist_amount, 0.0, t)
		body_dip = lerpf(-0.8, 0.0, t)
		# La espada acorta su extensión únicamente en la segunda mitad
		# de la recuperación, coincidiendo con el arma del reposo.
		extension = 1.0 - arena._light_ease((t - 0.50) / 0.50)

	# Estela sincronizada con el filo: no aparece en la preparación,
	# sigue una porción reciente del arco y se desvanece al recuperar.
	var trail: Dictionary = _trail_window(time, windup, swing_time,
		TRAIL_SECOND_HISTORY if second or finisher else TRAIL_FIRST_HISTORY,
		TRAIL_SECOND_FADE if second or finisher else TRAIL_FIRST_FADE)
	var alpha: float = float(trail.alpha)
	var tail_length: float = 0.39 if second else 0.45
	var tail: float = maxf(0.0, progress - tail_length)
	return {
		"phase": phase,
		"blade_offset": blade_angle,
		"arc_from": lerpf(start_angle, end_angle, tail),
		"arc_to": lerpf(start_angle, end_angle, progress),
		"alpha": alpha,
		"radius": FINISHER_REACH - 2.0 if finisher else (LIGHT_SECOND_SWEEP_RADIUS if second else LIGHT_FIRST_SWEEP_RADIUS),
		"width": 6.0 if second or finisher else 3.5,
		"extension": extension,
		"body_lean": lean,
		"torso_twist": torso_twist,
		"body_dip": body_dip,
		"foot_lag": maxf(0.0, lean) * LIGHT_FOOT_LAG_FACTOR,
	}

# La cola de la estela recorre SOLO posiciones del barrido activo.
# Al entrar en recuperación se congela en la trayectoria final y se desvanece;
# no dibuja un arco adelantado al arma ni vuelve a aparecer al guardar la espada.
func _trail_window(elapsed: float, preparation: float, swing_time: float, history: float, fade_time: float) -> Dictionary:
	var end_swing: float = preparation + swing_time
	if elapsed <= preparation:
		return {"start": preparation, "end": preparation, "alpha": 0.0}
	var head: float = minf(elapsed, end_swing)
	var tail: float = maxf(preparation, head - history)
	var appearing: float = arena._light_ease((head - preparation) / 0.018)
	var fading: float = 1.0 - arena._light_ease(maxf(0.0, elapsed - end_swing) / fade_time)
	return {"start": tail, "end": head, "alpha": appearing * fading}

# Preparación / barrido / recuperación del arma pesada. El impacto sigue
# resolviéndose por _advance_attack() a los 0,32 segundos, como antes.
func _heavy_swing_pose(elapsed: float, back: bool = false) -> Dictionary:
	var total: float = HEAVY_SECOND_DURATION if back else 0.69
	var time: float = clampf(elapsed, 0.0, total)
	var windup: float = HEAVY_SECOND_PREPARATION if back else HEAVY_PREPARATION
	var sweep_time: float = HEAVY_SECOND_SWEEP_TIME if back else HEAVY_SWEEP_TIME
	# Opción 5 · corte en arco amplio: la espada describe un barrido grande,
	# casi horizontal, con bastante presencia visual sin cambiar hitbox ni daño.
	var start_angle: float = 1.12 if back else -1.18
	var end_angle: float = -1.18 if back else 1.12
	var neutral_angle: float = 0.0
	var offset: float = neutral_angle
	var extension: float = 0.0
	var lean: float = 0.0
	var torso_twist: float = 0.0
	var body_dip: float = 0.0
	var phase: String = "preparation"
	var t: float = 0.0
	if time < windup:
		t = arena._light_ease(time / windup)
		offset = lerpf(neutral_angle, start_angle, t)
		extension = t
		lean = lerpf(0.0, -4.2, t)
		torso_twist = lerpf(0.0, -3.6, t)
		body_dip = lerpf(0.0, 2.2, t)
	elif time < windup + sweep_time:
		phase = "swing"
		t = arena._light_ease((time - windup) / sweep_time)
		offset = lerpf(start_angle, end_angle, t)
		extension = 1.0
		lean = lerpf(-4.2, 6.6, t)
		torso_twist = lerpf(-3.6, 3.8, t)
		body_dip = lerpf(2.2, -1.4, t)
	else:
		phase = "recovery"
		var recover_time: float = total - windup - sweep_time
		t = arena._light_ease((time - windup - sweep_time) / recover_time)
		offset = lerpf(end_angle, neutral_angle, t)
		lean = lerpf(6.6, 0.0, t)
		torso_twist = lerpf(3.8, 0.0, t)
		body_dip = lerpf(-1.4, 0.0, t)
		extension = 1.0 - arena._light_ease((t - 0.46) / 0.54)
	var trail: Dictionary = _trail_window(time, windup, sweep_time, TRAIL_HEAVY_HISTORY, TRAIL_HEAVY_FADE)
	return {
		"phase": phase,
		"blade_offset": offset,
		"extension": extension,
		"body_lean": lean,
		"torso_twist": torso_twist,
		"body_dip": body_dip,
		"foot_lag": maxf(0.0, lean) * 0.42,
		"radius": HEAVY_VISUAL_RADIUS + 8.0,
		"alpha": float(trail.alpha),
	}

# Desplazamiento lateral mínimo del hombro; la espada sale del mismo brazo
# que acompaña el corte. También se usa al calcular las estelas históricas.
func _light_weapon_offset(pose: Dictionary, facing: Vector2) -> Vector2:
	return Vector2(-facing.y, facing.x) * float(pose.torso_twist) * 0.42 + Vector2(0.0, float(pose.body_dip) * 0.28)

func _light_sprite_row_offset(pose: Dictionary, facing: Vector2, row: int) -> Vector2:
	var sideways: Vector2 = Vector2(-facing.y, facing.x)
	if row < 8: # cabeza, acompaña con una fracción del giro
		return (sideways * float(pose.torso_twist) * 0.58 + Vector2(0.0, float(pose.body_dip) * 0.45)).round()
	if row < 14: # hombros y torso, transmiten el impulso principal
		return (sideways * float(pose.torso_twist) + Vector2(0.0, float(pose.body_dip))).round()
	return (-facing * float(pose.foot_lag)).round() # apoyo de los pies

## Número de golpe para poses, estela y vista: 1, 2, 3 ligeros; 0 primer pesado; 4 segundo pesado.
func swing_step() -> int:
	if not arena.fury.is_empty():
		return arena.fury.step
	if arena.attack_heavy:
		return 4 if heavy_combo_step == 2 else 0
	return maxi(1, light_combo_step)

func finisher_ready() -> bool:
	return light_combo_step == 2 and first_light_connected and second_light_connected

## El segundo ligero aún no ha impactado: la pulsación espera a saber si habrá remate.
func finisher_pending() -> bool:
	return light_combo_step == 2 and first_light_connected and not arena.attack_resolved

func _swing_action(step: int) -> String:
	if step in [0, 4, SPIN_STEP]:
		return "heavy"
	return "light_second" if step == 2 else "light_first"

func _swing_duration(step: int) -> float:
	match step:
		0: return 0.69
		2: return COMBO_SECOND_DURATION
		3: return FINISHER_DURATION
		4: return HEAVY_SECOND_DURATION
		SPIN_STEP: return SPIN_DURATION
	return 0.28

func _swing_pose(step: int, elapsed: float) -> Dictionary:
	if step == 0 or step == 4:
		return _heavy_swing_pose(elapsed, step == 4)
	if step == SPIN_STEP:
		return {"blade_offset": TAU * SPIN_TURNS * clampf((elapsed - SPIN_PREPARATION) / SPIN_SWEEP_TIME, 0.0, 1.0), "extension": 1.0}
	return _light_swing_pose(elapsed, step)

func _blade_length(step: int, extension: float) -> float:
	var full_length := 41.0 if step in [0, 4, SPIN_STEP] else (40.0 if step == 3 else (34.0 if step == 2 else 30.0))
	return lerpf(19.0, full_length, extension)

## El arma en un instante del golpe: mano (desplazamiento sobre el sprite), dirección del filo
## en el plano del suelo y largo. La usan la estela 2D y la vista 3D.
func sword_sample(step: int, facing: float, sample_time: float) -> Dictionary:
	var pose: Dictionary = _swing_pose(step, sample_time)
	var body := facing + (float(pose.blade_offset) if step == SPIN_STEP else 0.0)  # en el giro, el cuerpo va con la hoja
	return {
		"grip": CaelanVisual.grip_offset(_swing_action(step), Vector2.from_angle(body), sample_time / _swing_duration(step)),
		"direction": Vector2.from_angle(facing + float(pose.blade_offset)),
		"length": _blade_length(step, float(pose.extension)),
	}

func _trail_point(origin: Vector2, facing: float, sample_time: float, step: int, inset: float = 0.0) -> Vector2:
	var sample := sword_sample(step, facing, sample_time)
	return origin + sample.grip + sample.direction * (float(sample.length) - inset)

## Tramo visible de la estela (inicio, cabeza, opacidad) y su grosor.
func sword_trail_window(step: int, elapsed: float) -> Dictionary:
	var heavy: bool = step in [0, 4, SPIN_STEP]
	var second: bool = step == 2 or step == 3
	var preparation: float = HEAVY_PREPARATION if heavy else (LIGHT_SECOND_PREPARATION if second else LIGHT_FIRST_PREPARATION)
	var swing_time: float = HEAVY_SWEEP_TIME if heavy else (LIGHT_SECOND_SWEEP_TIME if second else LIGHT_FIRST_SWEEP_TIME)
	match step:
		3:
			preparation = FINISHER_PREPARATION
			swing_time = FINISHER_SWEEP_TIME
		4:
			preparation = HEAVY_SECOND_PREPARATION
			swing_time = HEAVY_SECOND_SWEEP_TIME
		SPIN_STEP:
			preparation = SPIN_PREPARATION
			swing_time = SPIN_SWEEP_TIME
	var history: float = TRAIL_HEAVY_HISTORY if heavy else (TRAIL_SECOND_HISTORY if second else TRAIL_FIRST_HISTORY)
	var fade: float = TRAIL_HEAVY_FADE if heavy else (TRAIL_SECOND_FADE if second else TRAIL_FIRST_FADE)
	var state: Dictionary = _trail_window(elapsed, preparation, swing_time, history, fade)
	# Más anchura y duración en el pesado; el primer ligero conserva un trazo fino.
	state["thick"] = 11.0 if heavy else (7.0 if second else 4.0)
	return state

