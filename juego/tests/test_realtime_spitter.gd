extends SceneTree

const Route = preload("res://realtime/exploration.tscn")
const Layout = preload("res://realtime/route_layout.gd")
const FRAME := 1.0 / 60.0
var arena
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, detail: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(detail)

func _start(seed_value: int, enabled: bool = true) -> Dictionary:
	if is_instance_valid(arena):
		arena.free()
	arena = Route.instantiate()
	arena.campaign_route = true
	arena.spitter_enabled = enabled
	arena.layout_seed = seed_value
	arena.zone = arena.Zones.EDGE
	root.add_child(arena)
	arena.set_physics_process(false)
	arena.branch = "edge"
	var enemy: Dictionary = arena.enemies[2]
	enemy.phase = "chase"
	enemy.alert = true
	arena.player = enemy.position - Vector2(116, 45)
	return enemy

func _shoot() -> void:
	arena._step_enemies(FRAME)
	arena._step_enemies(arena.SPIT_TELL + 0.01)

func _move_shot() -> void:
	for _i in 75:
		arena._step_projectiles(FRAME)

# El cuadro cero comienza el aviso. Los cuadros negativos son movimientos
# observables durante la recuperación del disparo anterior.
func _check_trajectory(origin: Vector2, start: Vector2, velocity_at: Callable, detail: String, wall := Rect2(), history_frames := 30, expect_hit: Variant = true) -> void:
	var enemy := _start(0)
	arena.exploration = false
	arena.route_obstacles.clear()
	if wall.has_area():
		arena.route_obstacles.append(wall)
	enemy.position = origin
	enemy.phase = "recover"
	enemy.time = (history_frames + 1) * FRAME
	arena.player = start
	var launched := false
	for frame in range(-history_frames, 100):
		if frame == 0:
			enemy.phase = "chase"
		var before: Vector2 = arena.player
		var velocity: Vector2 = velocity_at.call(frame)
		arena.player = arena._slide(before, velocity * FRAME, arena.PLAYER_RADIUS)
		var preparing: bool = enemy.phase == "spit_tell" and enemy.time > arena.SPIT_AIM_LOCK
		arena._step_enemies(FRAME, arena.player - before)
		if preparing and enemy.time <= arena.SPIT_AIM_LOCK:
			var direction: Vector2 = enemy.shot_direction
			var offset: Vector2 = arena.player - enemy.position
			var cap: float = arena.SPIT_MAX_STRAIGHT_LEAD if arena.straight_motion_time >= arena.SPIT_STRAIGHT_CONFIRM else 0.0
			_check(absf(offset.cross(direction)) <= cap + 0.1, detail + " mantiene la puntería cerca de Caelan al fijar el tiro.")
		if frame == 0:
			_check(enemy.phase == "spit_tell", detail + " tiene una línea de tiro al iniciar el aviso.")
			if enemy.phase != "spit_tell":
				return
		launched = launched or not arena.projectiles.is_empty()
		arena._step_projectiles(FRAME)
		if launched and arena.projectiles.is_empty():
			break
	if expect_hit == null:
		_check(launched, detail + " provoca un disparo.")
	elif expect_hit:
		_check(launched and arena.combat.hp == arena.Combat.HEALTH_MAX - arena.SPIT_DAMAGE, detail + " permite que el primer proyectil intercepte a Caelan.")
	else:
		_check(launched and arena.combat.hp == arena.Combat.HEALTH_MAX, detail + " permite esquivar el proyectil anunciado.")

func _test_trajectories() -> void:
	var origin := Vector2(520, 330)
	var start := Vector2(370, 210)
	var stride := Vector2(0, 190)
	_check_trajectory(origin, start, func(frame: int) -> Vector2:
		return stride if frame >= -4 else Vector2.ZERO, "Un arranque lateral")
	# Un stick nunca da dos lecturas idénticas: ±2° de rumbo y ±1 % de velocidad en cada cuadro.
	_check_trajectory(origin, start, func(frame: int) -> Vector2:
		return stride.rotated(deg_to_rad(2.0) * sin(frame * 2.3)) * (1.0 + 0.01 * cos(frame * 3.7)) if frame >= -12 else Vector2.ZERO, "Un cruce lateral con el temblor de un stick")
	_check_trajectory(origin, start, func(frame: int) -> Vector2:
		return Vector2.ZERO if frame >= -4 else stride, "Una frenada antes del aviso")
	_check_trajectory(origin, start, func(frame: int) -> Vector2:
		return Vector2.RIGHT * 190.0 if frame >= -5 else stride, "Un cambio de rumbo sostenido")
	_check_trajectory(origin, Vector2(370, 330), func(frame: int) -> Vector2:
		return Vector2.DOWN.rotated((frame + 30) * FRAME * 1.1) * 140.0, "Una curva sostenida con mando", Rect2(), 30, null)
	_check_trajectory(Vector2(470, 270), Vector2(400, 165), func(_frame: int) -> Vector2:
		return Vector2(1, 1).normalized() * 165.0, "El deslizamiento diagonal junto a una pared", Rect2(490, 100, 36, 460))
	# 24 cuadros por lado a la velocidad de Caelan dan un radio de unos 127 px.
	var history := 132
	_check_trajectory(Vector2(500, 320), Vector2(451, 203), func(frame: int) -> Vector2:
		var side := floori(float(frame + history) / 24.0)
		return Vector2.RIGHT.rotated(side * PI / 4.0) * arena.PLAYER_SPEED, "Un círculo repetido con las ocho direcciones del teclado", Rect2(), history)

	# El vídeo muestra vueltas pequeñas de medio segundo. Esta elipse varía de
	# ritmo dentro de cada vuelta y se desplaza lentamente hacia un lado.
	var compact_loop := func(frame: int) -> Vector2:
		var phase := TAU * frame / 31.0
		var previous_phase := TAU * (frame - 1) / 31.0
		var pos := Vector2(18.0 * cos(phase), 14.0 * sin(phase))
		var previous := Vector2(18.0 * cos(previous_phase), 14.0 * sin(previous_phase))
		return (pos - previous) / FRAME + Vector2(5, 0)
	var loop_start := Vector2(540, 390)
	var shooter := Vector2(525, 250)
	_check_trajectory(shooter, loop_start, compact_loop, "Repetir vueltas cerradas de medio segundo", Rect2(), 124, null)
	_check_trajectory(shooter, loop_start, func(frame: int) -> Vector2:
		return Vector2.RIGHT * 160.0 if frame >= -2 else compact_loop.call(frame), "Salir del bucle justo antes del aviso", Rect2(), 124)
	_check_trajectory(shooter, loop_start, func(frame: int) -> Vector2:
		return Vector2.RIGHT * 240.0 if frame >= 26 else compact_loop.call(frame), "Salir del bucle cuando ya se fijó el tiro", Rect2(), 124, false)

func _run() -> void:
	var enemy := _start(0)
	_check(arena._is_spitter(2) and arena.route_obstacles.has(Layout.SPITTER_COVER), "El claro activa al escupidor y su cobertura")
	arena._step_enemies(FRAME)
	_check(Vector2(enemy.shot_direction).is_equal_approx(Vector2(enemy.position).direction_to(arena.player)), "Sin movimiento el escupidor apunta directamente a Caelan.")
	_check(enemy.phase == "spit_tell" and arena.projectiles.is_empty(), "Se anuncia el disparo antes de que salga")
	var initial_heading: Vector2 = enemy.shot_direction
	arena.player.y += 28
	while enemy.time > arena.SPIT_AIM_LOCK:
		arena._step_enemies(FRAME)
	var heading: Vector2 = enemy.shot_direction
	_check(heading != initial_heading and heading.is_equal_approx(Vector2(enemy.position).direction_to(arena.player)), "El escupidor corrige la mira antes de fijar el tiro.")
	arena.player.y -= 64
	arena._step_enemies(arena.SPIT_TELL + 0.01)
	_check(enemy.phase == "recover" and arena.projectiles.size() == 1 and arena.projectiles[0].direction == heading, "La dirección fijada al final del aviso se mantiene al disparar")
	_check(arena.projectiles[0].get("slime_spit", false) and enemy.has("strafe_target"), "El escupidor de la Linde usa el disparo interceptable y planea su paso lateral")
	_move_shot()
	_check(arena.combat.hp == arena.Combat.HEALTH_MAX, "Esquivar de lado evita el disparo")

	enemy = _start(0)
	arena.aim = arena.player.direction_to(enemy.position)
	arena.guarding = true
	_shoot()
	_move_shot()
	_check(arena.combat.hp == 35 and is_equal_approx(arena.combat.stamina, 100.0 - arena.SPIT_GUARD_COST * arena.Combat.BLOCK_STAMINA_RATIO), "Bloquear de frente reduce el daño y consume la estamina prevista una vez")

	enemy = _start(0)
	_shoot()
	_move_shot()
	_check(arena.combat.hp == 31 and arena.projectiles.is_empty(), "Un disparo sin defensa impacta una sola vez")

	enemy = _start(0)
	var rock := Layout.SPITTER_COVER
	arena.player = Vector2(rock.position.x - 14.0, rock.get_center().y)
	arena.projectiles.append({"position": Vector2(rock.end.x + 50, arena.player.y), "direction": Vector2.LEFT, "time": 1.0})
	_move_shot()
	_check(arena.combat.hp == arena.Combat.HEALTH_MAX and arena.projectiles.is_empty(), "La roca detiene el proyectil incluso si Caelan está pegado al otro lado")

	enemy = _start(0)
	arena.player = enemy.position - Vector2(65, 20)
	arena.aim = arena.player.direction_to(enemy.position)
	arena._step_enemies(FRAME)
	_check(arena._start_pulse() and enemy.phase == "stun" and arena.projectiles.is_empty(), "El pulso interrumpe la preparación")
	var saved: Dictionary = arena.snapshot_run()
	enemy = _start(0, false)
	arena.restore_run(saved)
	_check(arena._is_spitter(2), "La expedición conserva el escupidor al reanudar")
	enemy = arena.enemies[2]
	enemy.hp = 1
	arena.combat.mark_defeated(0, 4, false)
	arena.combat.mark_defeated(1, 4, false)
	arena.player = enemy.position - Vector2(49, 0)
	arena.attack_direction = Vector2.RIGHT
	arena._resolve_attack()
	_check(arena.cargo_count() == 2 and arena._edge_reward(), "Vencer al escupidor entrega la misma madera y Pulso de savia que el otro encuentro")

	enemy = _start(2)
	arena.player = enemy.position - Vector2(60, 0)
	arena._step_enemies(FRAME)
	_check(not arena._is_spitter(2) and enemy.phase == "tell" and enemy.short_leap, "El saltador del paso estrecho usa el salto corto de cerca")
	enemy = _start(0, false)
	_check(not arena._is_spitter(2) and not arena.route_obstacles.has(Layout.SPITTER_COVER), "Una expedición anterior conserva su encuentro original")

	enemy = _start(0)
	arena.route_obstacles.clear()
	enemy.position = Vector2(600, 320)
	arena.player = Vector2(330, 320)
	_shoot()
	_check(enemy.phase == "recover" and is_equal_approx(enemy.time, 0.56), "El escupidor dispara a 270 unidades y se recupera en 0,56 segundos.")
	arena.projectiles.clear()
	arena._step_enemies(0.57)
	arena._step_enemies(FRAME)
	_check(enemy.phase == "spit_tell", "El escupidor prepara otro tiro al recuperar si sigue teniendo un blanco.")

	enemy = _start(0)
	arena.route_obstacles.clear()
	enemy.position = Vector2(490, 320)
	arena.player = Vector2(390, 290)
	enemy.phase = "recover"
	enemy.time = 2.0
	for frame in 18:
		arena.player.y += 100 * FRAME
		arena._step_enemies(FRAME, Vector2(0, 100) * FRAME)
	enemy.phase = "chase"
	arena.player.y += 100 * FRAME
	arena._step_enemies(FRAME, Vector2(0, 100) * FRAME)
	while enemy.phase == "spit_tell":
		arena.player.y += 100 * FRAME
		arena._step_enemies(FRAME, Vector2(0, 100) * FRAME)
	var aim: Vector2 = enemy.shot_direction
	_check(aim.y > 0.5, "El escupidor adelanta un cruce lateral.")
	var origin: Vector2 = arena.projectiles[0].position
	arena._step_projectiles(FRAME)
	_check(is_equal_approx(origin.distance_to(arena.projectiles[0].position), 434.0 * FRAME), "El proyectil del escupidor viaja a 434 unidades por segundo.")
	for tick in 45:
		arena.player.y += 100 * FRAME
		arena._step_projectiles(FRAME)
	_check(arena.combat.hp < arena.Combat.HEALTH_MAX, "Mantener el rumbo durante el aviso y el vuelo permite la intercepción.")
	# Tras disparar se aparta hacia el lado desde el que sigue viendo a Caelan.
	enemy = _start(0)
	enemy.position = Vector2(500, 320)
	arena.player = Vector2(300, 320)
	arena.route_obstacles.assign([Rect2(400, 350, 30, 60)])
	enemy.shot_direction = Vector2.LEFT
	enemy.erase("strafe_sign")
	arena._plan_slime_strafe(enemy)
	_check(enemy.strafe_target.y < 320.0 and not arena._path_blocked(enemy.strafe_target, arena.player, arena.SPIT_RADIUS), "El paso lateral evita quedar tapado por una roca.")
	arena.route_obstacles.clear()
	arena._plan_slime_strafe(enemy)
	var first_side: float = enemy.strafe_target.y
	arena._plan_slime_strafe(enemy)
	_check(signf(first_side - 320.0) != signf(enemy.strafe_target.y - 320.0), "Con los dos lados despejados, el paso lateral sigue alternando.")
	_test_trajectories()
	print("Slime escupidor: %d comprobaciones, %d fallos." % [checks, failures])
	quit(1 if failures else 0)
