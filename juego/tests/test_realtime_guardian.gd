extends SceneTree

const Route = preload("res://realtime/exploration.tscn")
const Upgrade = preload("res://realtime/run_upgrade.gd")
const FRAME := 1.0 / 60.0

var arena
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(label)

func _setup(upgrade: String) -> Dictionary:
	if is_instance_valid(arena):
		arena.free()
	arena = Route.instantiate()
	arena.campaign_route = true
	root.add_child(arena)
	arena.set_physics_process(false)
	arena.combat.mark_defeated(2, arena.enemies.size(), false)
	if not upgrade.is_empty():
		arena.combat.mark_defeated(0, arena.enemies.size(), false)
		arena.combat.mark_defeated(1, arena.enemies.size(), false)
		arena.choose_upgrade(upgrade)
	var boss: Dictionary = arena.enemies[arena.BOSS_INDEX]
	arena.player = boss.position - Vector2(98, 0)
	arena.aim = Vector2.RIGHT
	arena.combat.mana = 20.0
	boss.phase = "chase"
	boss.alert = true
	return boss

func _frames(count: int) -> void:
	for _frame in count:
		arena._step_enemies(FRAME)

func _run() -> void:
	var boss := _setup(Upgrade.RESONANT_GUARD)
	arena.guarding = true
	_frames(1)
	_check(boss.phase == "dash_tell" and boss.time == arena.BOSS_DASH_TELL, "El guardián comienza con un embate anunciado")
	var dash_target: Vector2 = boss.target
	arena.player += Vector2(0, 14)
	_frames(8)
	_check(boss.target == dash_target and boss.phase == "dash_tell", "La trayectoria queda fijada cuando aparece la señal")
	_frames(34)
	_check(boss.phase == "recover" and boss.position == dash_target and boss.dash_hit, "El embate impacta una vez y deja una apertura")
	_check(arena.combat.hp == arena.Combat.HEALTH_MAX - 4 and is_equal_approx(arena.combat.stamina, 100.0 - arena.BOSS_DASH_GUARD_COST * arena.Combat.BLOCK_STAMINA_RATIO) and arena.combat.mana == 20.0 + Upgrade.GUARD_MANA, "Bloquear de frente reduce daño, gasta estamina y activa Bloqueo resonante una vez")
	_frames(49)
	_check(boss.phase == "tell" and boss.duration == arena.BOSS_LEAP_TELL and boss.duration > arena.BOSS_DASH_TELL, "Tras el embate, el guardián anuncia el salto fuerte")

	boss = _setup("")
	_frames(1)
	arena.player += Vector2(0, 52)
	_frames(42)
	_check(boss.phase == "recover" and not boss.dash_hit and arena.combat.hp == arena.Combat.HEALTH_MAX, "Sin mejora, salir del corredor evita el embate")

	boss = _setup("")
	_frames(43)
	_check(arena.combat.hp == arena.Combat.HEALTH_MAX - arena.BOSS_DASH_DAMAGE and arena.combat.mana == 20.0, "El embate sin defensa daña una sola vez y no otorga maná")

	boss = _setup("")
	arena.guarding = true
	arena.combat.stamina = 10.0
	_frames(43)
	_check(arena.combat.guard_break > 0.0 and arena.combat.stamina == 0.0, "Bloquear el embate sin estamina suficiente rompe la guardia")

	boss = _setup(Upgrade.BREAKING_CUT)
	arena.boss_dash_next = false
	_frames(1)
	arena.player = boss.position - Vector2(49, 0)
	arena.attack_direction = Vector2.RIGHT
	arena.arma.light_combo_step = 1
	arena._resolve_attack()
	_check(boss.phase == "tell", "El primer ligero deja el aviso en curso")
	arena.player = boss.position - Vector2(49, 0)
	arena.arma.light_combo_step = 2
	arena._resolve_attack()
	_check(boss.phase == "stun" and boss.time == Upgrade.CUT_STUN, "Corte de ruptura cancela el salto fuerte con el segundo ligero")

	boss = _setup("")
	arena.boss_dash_next = false
	_frames(1)
	arena.player = boss.position - Vector2(49, 0)
	arena.attack_direction = Vector2.RIGHT
	arena.arma.light_combo_step = 2
	arena._resolve_attack()
	_check(boss.phase == "tell", "Sin la mejora, el segundo ligero no sustituye una esquiva o un pulso")
	while boss.phase == "tell" and boss.time > arena.BOSS_LEAP_LOCK:
		_frames(1)
	var landing: Vector2 = boss.target
	arena.player = landing + Vector2(0, 112)
	_frames(50)
	_check(boss.target == landing and boss.position == landing and arena.combat.hp == arena.Combat.HEALTH_MAX, "Sin mejora, el salto se esquiva cuando el círculo queda fijo")

	boss = _setup("")
	boss.position = Vector2(685, 319)
	arena.player = Vector2(585, 319)
	var end: Vector2 = arena._boss_dash_target(boss.position)
	_check(end.x > arena.TRUNK.end.x + arena.ENEMY_RADIUS and end.x < boss.position.x, "El corredor de embate termina antes del tronco")
	boss.position = Vector2(673, 319)
	arena._start_enemy_attack(boss, arena.BOSS_INDEX, true)
	_check(boss.phase == "tell", "Si el tronco impide anunciar un corredor legible, el guardián usa el salto")

	# Los ataques de ira del Berserker le hacen daño, pero no lo empujan ni lo aturden.
	for id: String in ["sword", "mace", "spear"]:
		boss = _setup("")
		arena.berserker_style = true
		arena.weapon = id
		arena.rage = 100.0
		arena.player = boss.position - Vector2(60, 0)
		var stood: Vector2 = boss.position
		var hp: int = boss.hp
		arena._start_fury()
		for frame in 120:
			if arena.fury.is_empty():
				break
			arena.arma.step(FRAME)
			arena._advance_attack(FRAME)
		_check(boss.hp == hp - {"sword": 48, "mace": 70, "spear": 36}[id] and boss.position == stood and boss.phase == "chase", "El jefe recibe el ataque de ira sin empuje ni aturdimiento: " + id)

	# La última es la lanza: deja seis puntas, y el pesado las arranca desde lejos.
	_check(arena.arma.tips[arena.BOSS_INDEX].count == 6, "Las seis lanzas se clavan en el jefe")
	arena.rage = 0.0
	arena.player = boss.position + Vector2(-250, 0)
	arena.attack_time = 0.0
	arena.combat.stamina = 25.0
	var nailed: int = boss.hp
	var still: Vector2 = boss.position
	arena._start_attack(true)
	arena._advance_attack(arena.HEAVY_IMPACT_TIME)
	_check(boss.hp == nailed - 48 and boss.position == still and boss.phase == "chase", "El jefe pierde 8 por punta, sin empuje ni aturdimiento")

	print("Guardián: %d comprobaciones, %d fallos." % [checks, failures])
	quit(1 if failures else 0)
