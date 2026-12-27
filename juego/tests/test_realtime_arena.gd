extends SceneTree
const Mazo = preload("res://realtime/armas/mazo.gd")

const Arena = preload("res://realtime/arena.tscn")
const Store = preload("res://realtime/run_store.gd")
var checks := 0
var failures := 0
var arena

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, detail: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(detail)

# 0.1.22: verifica que las hojas cambien píxeles reales de la parte superior,
# no solamente los pies del personaje. El dibujo procede de cuadros completos.
func _count_frame_changes(tex: Texture2D, first_frame: int, second_frame: int, from_row: int, to_row: int, frame_width: int = 36) -> int:
	var sheet: Image = tex.get_image()
	var changed: int = 0
	for y in range(from_row, to_row):
		for x in range(frame_width):
			if sheet.get_pixel(first_frame * frame_width + x, y) != sheet.get_pixel(second_frame * frame_width + x, y):
				changed += 1
	return changed

func run() -> void:
	arena = Arena.instantiate()
	root.add_child(arena)
	arena.set_physics_process(false)
	check(not arena.save_enabled, "The test cannot write to the prototype slot")
	check(arena.player == arena.ENTRANCE, "New run starts at the entrance")

	arena.player = Vector2(442,319)
	arena.attack_direction = Vector2.RIGHT
	arena.combat.potions = 0
	arena.enemies[0].position = Vector2(676,319)
	check(arena._slide(arena.player, Vector2(60,0), arena.PLAYER_RADIUS) == arena.player, "Intact trunk blocks movement")
	arena.attack_heavy = false
	arena._resolve_attack()
	check(not arena.trunk_broken and arena.combat.charge == 0, "Misses and light hits against the trunk cannot charge a potion")
	arena.attack_heavy = true
	arena._resolve_attack()
	check(arena.trunk_broken and arena._slide(arena.player, Vector2(60,0), arena.PLAYER_RADIUS).x == 502 and arena.combat.charge == 0, "Heavy attack opens a path without giving a potion charge")

	arena.enemies[0].position = Vector2(503,309)
	arena.enemies[1].position = Vector2(514,330)
	arena.attack_heavy = false
	arena._resolve_attack()
	check(arena.enemies[0].hp == 36 and arena.enemies[1].hp == 46 and arena.combat.charge == 1, "One swing hitting two enemies charges the potion once")
	for index in 3:
		# Vuelve a acercarlos para comprobar la recarga sin que el retroceso saque al slime del alcance.
		arena.enemies[0].position = Vector2(503,309)
		arena.enemies[1].position = Vector2(514,330)
		arena._resolve_attack()
	check(arena.combat.potions == 1 and arena.combat.charge == 0 and arena.combat.defeated == [0], "Four damaging attacks restore a potion, and only the defeated slime is cleared")
	arena.combat.hp = 29
	arena.combat.stamina = 5
	check(arena.combat.drink(), "Drinking can begin below the stamina cost of an attack")
	check(arena.combat.hp == 29 and arena.combat.potions == 0, "Drinking spends a charge immediately and delays healing")
	arena.combat.tick(arena.Combat.POTION_DRINK_TIME)
	check(arena.combat.hp == arena.Combat.HEALTH_MAX and arena.combat.potions == 0, "Healing occurs on completion without spending another charge")
	arena.combat.hp = 22
	arena.combat.charge = 2

	var snapshot: Dictionary = arena.combat.snapshot()
	# Isolate the physical save using a path unique to this process's test.
	var disk := Store.new()
	disk.slot = "user://test_real_combat_%d.json" % OS.get_process_id()
	check(disk.write(snapshot, true, false, true), "Save can write the actual snapshot")
	var data: Dictionary = disk.candidates()[0] if not disk.candidates().is_empty() else {}
	check(not data.is_empty() and arena.combat.restore(data.get("combat", {}),2), "Snapshot survives JSON roundtrip")
	arena._reset_positions()
	check(arena.player == arena.ENTRANCE and arena.combat.hp == 22 and arena.combat.stamina == snapshot.stamina and arena.combat.potions == 0 and arena.combat.charge == 2, "Reload moves player to entrance and preserves health and resources")
	check(arena.combat.defeated == [0] and arena.enemies[1].hp == 58 and data.get("broken_trunk") == true, "Reload keeps defeated enemies and trunk state while healing the survivor")
	arena.player = Vector2(410,390)
	arena.enemies[1].position = Vector2(520,390)
	arena.enemies[1].phase = "chase"
	arena._step_enemies(1.0/60)
	check(arena.enemies[1].phase == "tell", "Slime announces its leap during exploration")
	var marked: Vector2 = arena.enemies[1].target
	arena.player += Vector2(0,75)
	arena._step_enemies(0.2)
	var tracked: Vector2 = arena.enemies[1].target
	check(tracked != marked and marked.distance_to(tracked) <= arena.TELL_TRACK_SPEED * 0.2 + 0.01, "The telegraph follows the player, but slower than the player can run")
	arena.enemies[1].time = arena.TELL_LOCK - 0.05
	arena.player += Vector2(0,70)
	arena._step_enemies(0.05)
	check(arena.enemies[1].target == tracked, "The telegraph locks shortly before the leap")
	arena.enemies[1].time = 0.001
	arena._step_enemies(0.016)
	arena.enemies[1].time = 0.001
	arena._step_enemies(0.016)
	check(arena.combat.hp == 22, "Moving out of the circle avoids the impact")
	arena.player = arena.enemies[1].position
	arena.aim = arena.player.direction_to(arena.enemies[1].from)
	arena.guarding = true
	arena._enemy_impact(1)
	check(arena.combat.guard_break > 0 and arena.combat.hp == 17 and arena.combat.stamina == 0, "Strong impact breaks an underfunded frontal guard and applies reduced damage")
	arena.combat.tick(1)
	arena.guarding = false
	arena.combat.hp = 12
	arena.player = arena.enemies[1].position
	arena._enemy_impact(1)
	check(arena.combat.hp == 0 and arena.combat.status == "lost", "Fatal impact resolves defeat immediately")
	check(disk.write(arena.combat.snapshot(), true, false, true) and disk.candidates()[0].combat.status == "lost", "Defeat is the most recent valid saved result")
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(disk.slot + suffix):
			DirAccess.remove_absolute(disk.slot + suffix)

	arena.restart()
	arena.set_physics_process(false)
	arena.player = Vector2(240,410)
	arena.enemies[0].position = Vector2(325,410)
	arena.enemies[1].position = Vector2(360,450)
	for enemy in arena.enemies: enemy.phase = "chase"
	arena._step_enemies(1.0/60)
	check(arena.enemies[0].phase == "tell" and arena.enemies[1].phase == "chase", "Only one landing attack is announced at a time")
	arena.enemies[0].phase = "chase"
	arena._step_enemies(1.0/60)
	check(arena.enemies[1].phase == "tell" and arena.enemies[0].phase == "chase", "The second slime can take its turn even when both are ready")
	arena.attack_direction = Vector2.RIGHT
	arena.attack_heavy = true
	arena.enemies[0].hp = 12
	arena.enemies[1].hp = 12
	arena._resolve_attack()
	check(arena.combat.status == "active" and arena.combat.defeated == [0], "An enemy outside the swing does not die")
	arena.player = Vector2(310,447)
	arena._resolve_attack()
	check(arena.combat.status == "won" and arena.combat.defeated == [0,1], "Defeating both slimes resolves the encounter")

	# Heavy attacks stun a slime that is chasing or telegraphing; light hits and mid-leap slimes are not affected
	arena.restart()
	arena.set_physics_process(false)
	arena.player = Vector2(240,410)
	arena.attack_direction = Vector2.RIGHT
	arena.enemies[0].position = Vector2(300,410)
	arena.enemies[0].phase = "tell"
	arena.enemies[0].time = 0.5
	arena.enemies[0].duration = 0.82
	arena.attack_heavy = false
	arena._resolve_attack()
	check(arena.enemies[0].phase == "tell" and arena.enemies[0].hp == 36, "A light hit does not interrupt the warning")
	arena.attack_heavy = true
	arena._resolve_attack()
	check(arena.enemies[0].phase == "stun" and arena.enemies[0].time == arena.HEAVY_STUN and arena.enemies[0].hp == 36 - arena.arma.HEAVY_DAMAGE, "A heavy hit interrupts the warning and stuns the slime")
	arena.enemies[0].phase = "air"
	arena.enemies[0].hp = 48
	arena._resolve_attack()
	check(arena.enemies[0].phase == "air", "A slime in mid-leap cannot be stunned")
	arena.enemies[0].phase = "stun"
	arena.enemies[0].time = 0.1
	arena._step_enemies(0.2)
	check(arena.enemies[0].phase == "chase", "The slime recovers from the stun")

	# The second slime can start its warning while the first one recovers
	arena.restart()
	arena.set_physics_process(false)
	arena.player = Vector2(240,410)
	arena.enemies[0].position = Vector2(325,410)
	arena.enemies[1].position = Vector2(360,450)
	arena.enemies[0].phase = "recover"
	arena.enemies[0].time = 0.5
	arena.enemies[1].phase = "chase"
	arena._step_enemies(1.0/60)
	check(arena.enemies[1].phase == "tell" and arena.enemies[0].phase == "recover", "The second slime starts its warning while the first one recovers")

	# Warnings overlap: the second slime waits only until the first warning is nearly over, never through the leap
	arena.restart()
	arena.set_physics_process(false)
	arena.player = Vector2(240,410)
	arena.enemies[0].position = Vector2(325,410)
	arena.enemies[1].position = Vector2(360,450)
	arena.enemies[0].phase = "tell"
	arena.enemies[0].time = 0.8
	arena.enemies[0].duration = 0.82
	arena.enemies[1].phase = "chase"
	arena._step_enemies(1.0/60)
	check(arena.enemies[1].phase == "chase", "The second slime waits while the first warning has plenty of time left")
	arena.enemies[0].time = arena.OVERLAP_WINDOW - 0.05
	arena._step_enemies(1.0/60)
	check(arena.enemies[1].phase == "tell" and arena.enemies[0].phase == "tell", "Both warnings can be visible at the same time near the end of the first")
	arena.restart()
	arena.set_physics_process(false)
	arena.player = Vector2(240,410)
	arena.enemies[0].position = Vector2(325,410)
	arena.enemies[1].position = Vector2(360,450)
	arena.enemies[0].phase = "air"
	arena.enemies[0].time = 0.1
	arena.enemies[0].duration = arena.SLIME_JUMP_DURATION
	arena.enemies[1].phase = "chase"
	arena._step_enemies(1.0/60)
	check(arena.enemies[1].phase == "chase", "The second slime never starts its warning while the first is mid-leap")

	arena.restart()
	arena.set_physics_process(false)
	var slime: Dictionary = arena.enemies[0]
	slime.position = Vector2(400, 300)
	slime.phase = "tell"
	slime.time = arena.TELL_LOCK + 0.005
	slime.duration = 0.82
	slime.target = Vector2(475, 280)
	arena.player = Vector2(475, 288)
	var previous_target: Vector2 = slime.target
	var frame := 1.0 / 60.0
	var trunk_clearance: Rect2 = arena.TRUNK.grow(arena.ENEMY_RADIUS)
	arena._step_enemies(frame)
	var locked_target: Vector2 = slime.target
	check(not trunk_clearance.has_point(locked_target), "Tracking across a corner keeps the warning clear of the trunk")
	check(previous_target.distance_to(locked_target) <= arena.TELL_TRACK_SPEED * frame + 0.001 and slime.position.distance_to(locked_target) <= arena.LEAP_RANGE + 0.001, "Obstacle correction respects tracking speed and leap range")
	for step in 40:
		arena._step_enemies(frame)
	check(slime.phase == "recover" and slime.position == locked_target and not trunk_clearance.has_point(slime.position), "The slime lands at the safe position shown by its warning")

	# Input buffer: a press made during an attack is remembered briefly, and old presses expire
	arena.restart()
	arena.set_physics_process(false)
	var stamina_before: float = arena.combat.stamina
	arena.attack_time = 0.1
	arena.pending_attack = "light"
	arena.pending_time = arena.INPUT_BUFFER
	arena._buffered_attack_step(0.05)
	check(arena.pending_attack == "light" and arena.attack_time == 0.1 and arena.combat.stamina == stamina_before, "A press during an attack is remembered, not lost")
	arena.attack_time = 0.0
	arena._buffered_attack_step(0.125)
	check(arena.attack_time > 0.0 and not arena.attack_heavy and arena.pending_attack.is_empty() and arena.combat.stamina == stamina_before - arena.Combat.LIGHT_COST, "A buffered attack still starts when the player becomes free after 175 ms")
	arena.attack_time = 0.5
	arena.pending_attack = "heavy"
	arena.pending_time = arena.INPUT_BUFFER
	var stamina_now: float = arena.combat.stamina
	arena._buffered_attack_step(arena.INPUT_BUFFER + 0.01)
	arena.attack_time = 0.0
	arena._buffered_attack_step(0.01)
	check(arena.pending_attack.is_empty() and arena.combat.stamina == stamina_now, "An old press expires instead of triggering a late attack")

	arena.restart()
	arena.set_physics_process(false)
	var light_cost: float = arena.Combat.LIGHT_COST
	arena.combat.stamina = light_cost - 1.0
	arena.pending_attack = "light"
	arena.pending_time = arena.INPUT_BUFFER
	arena._buffered_attack_step(frame)
	check(arena.pending_attack == "light" and arena.attack_time == 0.0 and arena.combat.stamina == light_cost - 1.0, "Insufficient stamina keeps the press buffered without spending stamina")
	arena.combat.tick(frame * 3.0)
	var recovered_stamina: float = arena.combat.stamina
	arena._buffered_attack_step(frame * 3.0)
	check(arena.pending_attack.is_empty() and arena.attack_time > 0.0 and is_equal_approx(arena.combat.stamina, recovered_stamina - light_cost), "The buffered attack starts and spends stamina once recovery covers its cost")
	# Combo ligero de dos golpes: ventana de entrada, coste propio, daño y límite de dos.
	arena.restart()
	arena.set_physics_process(false)
	arena.player = Vector2(240,410)
	arena.aim = Vector2.RIGHT
	arena.enemies[0].position = Vector2(295,410)
	arena.enemies[1].position = Vector2(850,417)
	arena.combat.potions = 0
	check(arena._start_attack(false) and arena.arma.light_combo_step == 1 and is_equal_approx(arena.combat.stamina, 75.0), "First light hit costs 25 stamina and starts the combo")
	arena.pending_attack = "light"
	arena.pending_time = arena.INPUT_BUFFER
	arena._buffered_attack_step(0.02)
	check(not arena.arma.combo_queued and arena.pending_attack == "light", "An early second press waits in the existing input buffer")
	arena._advance_attack(0.11)
	check(arena.enemies[0].hp == 36 and arena.combat.charge == 1, "First light swing deals 12 damage and one potion charge")
	arena._buffered_attack_step(0.01)
	check(arena.arma.combo_queued and arena.pending_attack.is_empty(), "The second press is captured inside the combo window")
	arena._advance_attack(0.18)
	check(arena.arma.light_combo_step == 2 and is_equal_approx(arena.attack_time, arena.arma.COMBO_SECOND_DURATION) and is_equal_approx(arena.combat.stamina, 50.0), "Queued second swing starts after first, costing a further 25 stamina")
	arena._advance_attack(arena.arma.COMBO_SECOND_IMPACT)
	check(arena.enemies[0].hp == 21 and arena.combat.charge == 2, "Second light swing deals 15 damage and independently charges the potion")
	arena.pending_attack = "light"
	arena.pending_time = arena.INPUT_BUFFER
	arena._buffered_attack_step(0.01)
	check(arena.pending_attack == "light" and not arena.arma.combo_queued, "A press right after the second hit waits for the finisher window")
	arena.pending_attack = ""
	arena._advance_attack(arena.arma.COMBO_SECOND_DURATION)
	check(arena.attack_time == 0.0 and arena.arma.light_combo_step == 0 and is_equal_approx(arena.combat.stamina, 50.0), "The two-hit combo ends without a free or automatic third strike")

	arena.restart()
	arena.set_physics_process(false)
	check(arena._start_attack(false), "A single light attack starts without needing a second input")
	arena._advance_attack(0.28)
	check(arena.attack_time == 0.0 and arena.arma.light_combo_step == 0 and is_equal_approx(arena.combat.stamina, 75.0), "Single light swings remain available without chaining")

	arena.restart()
	arena.set_physics_process(false)
	arena.combat.stamina = 45.0
	check(arena._start_attack(false), "First swing starts with just 45 stamina")
	arena._advance_attack(0.11)
	arena.pending_attack = "light"
	arena.pending_time = arena.INPUT_BUFFER
	arena._buffered_attack_step(0.01)
	arena._advance_attack(0.18)
	check(arena.arma.light_combo_step == 0 and arena.attack_time == 0.0 and is_equal_approx(arena.combat.stamina, 20.0), "Second swing is cancelled without charging stamina if only 20 remain")

	arena.restart()
	arena.set_physics_process(false)
	check(arena._start_attack(true) and arena.arma.light_combo_step == 0 and is_equal_approx(arena.attack_duration, 0.69) and is_equal_approx(arena.combat.stamina, 50.0), "Heavy attack timing and stamina remain unchanged and it is not a light combo")

	# Opción 3: gestos de apertura y cierre para el combo.
	# El primero tiene un arco y una zona de impacto más compactos;
	# el segundo invierte el barrido. Las dos acciones mantienen su gasto.
	var first_ready: Dictionary = arena.arma._light_swing_pose(0.0, 1)
	var first_impact: Dictionary = arena.arma._light_swing_pose(0.095, 1)
	var first_recovery: Dictionary = arena.arma._light_swing_pose(0.25, 1)
	var second_ready: Dictionary = arena.arma._light_swing_pose(0.0, 2)
	var second_impact: Dictionary = arena.arma._light_swing_pose(arena.arma.COMBO_SECOND_IMPACT, 2)
	var second_recovery: Dictionary = arena.arma._light_swing_pose(0.33, 2)
	check(first_ready.alpha == 0.0 and second_ready.alpha == 0.0, "Both light attacks begin with a windup, without a premature swipe")
	check(first_impact.alpha > 0.0 and second_impact.alpha > 0.0, "Both light hits show a swipe at their existing impact timings")
	check(first_recovery.alpha == 0.0 and second_recovery.alpha == 0.0, "Swipe trails disappear during the recovery of both hits")
	check(first_impact.radius < second_impact.radius and first_impact.width < second_impact.width, "The second light hit has a wider and bolder visual sweep")
	check(first_impact.arc_from < first_impact.arc_to and second_impact.arc_from > second_impact.arc_to, "The second sweep reverses the first swing direction")
	var first_late_recovery: Dictionary = arena.arma._light_swing_pose(0.27, 1)
	check(absf(float(first_late_recovery.blade_offset) - float(second_ready.blade_offset)) <= 0.05, "The first hit's recovery leads naturally into the second hit's windup")

	# Opción 4 (técnica): el arma y el cuerpo salen de reposo y regresan
	# con interpolación suave y sin variar el instante de contacto.
	var first_end: Dictionary = arena.arma._light_swing_pose(0.28, 1)
	var second_end: Dictionary = arena.arma._light_swing_pose(arena.arma.COMBO_SECOND_DURATION, 2)
	var first_preparing: Dictionary = arena.arma._light_swing_pose(0.02, 1)
	var first_swinging: Dictionary = arena.arma._light_swing_pose(0.07, 1)
	var first_early_recovery: Dictionary = arena.arma._light_swing_pose(0.17, 1)
	check(first_ready.phase == "preparation" and first_swinging.phase == "swing" and first_recovery.phase == "recovery", "The first light animation has distinct preparation, swing and recovery phases")
	check(first_preparing.alpha == 0.0 and first_early_recovery.alpha > 0.0, "No anticipation trail; the swipe fades gradually after contact")
	check(first_ready.extension == 0.0 and first_end.extension == 0.0 and second_ready.extension == 0.0 and second_end.extension == 0.0, "Both light swings join the idle weapon without a sudden change in length")
	check(is_equal_approx(float(first_end.blade_offset), float(second_ready.blade_offset)) and is_equal_approx(float(second_end.blade_offset), 0.0), "The first swing ends exactly where the second begins, and the finisher returns to neutral")
	check(is_equal_approx(float(first_end.body_lean), 0.0) and is_equal_approx(float(second_end.body_lean), 0.0) and float(first_impact.body_lean) > -1.2, "Body anticipation settles back to the unchanged collision centre")
	check(arena.arma.LIGHT_FIRST_PREPARATION < 0.095 and arena.arma.LIGHT_SECOND_PREPARATION < arena.arma.COMBO_SECOND_IMPACT, "Both quick preparations finish before the original hit timings")
	check(arena.arma.LIGHT_FIRST_PREPARATION + arena.arma.LIGHT_FIRST_SWEEP_TIME < 0.28 and arena.arma.LIGHT_SECOND_PREPARATION + arena.arma.LIGHT_SECOND_SWEEP_TIME < arena.arma.COMBO_SECOND_DURATION, "Both light attacks retain a real, controlled recovery")

	# 0.1.10: colas que siguen el movimiento del arma, con desvanecimiento
	# tras el barrido y una estela más amplia para el ataque pesado.
	var first_before: Dictionary = arena.arma._trail_window(0.02, arena.arma.LIGHT_FIRST_PREPARATION, arena.arma.LIGHT_FIRST_SWEEP_TIME, arena.arma.TRAIL_FIRST_HISTORY, arena.arma.TRAIL_FIRST_FADE)
	var first_during: Dictionary = arena.arma._trail_window(0.095, arena.arma.LIGHT_FIRST_PREPARATION, arena.arma.LIGHT_FIRST_SWEEP_TIME, arena.arma.TRAIL_FIRST_HISTORY, arena.arma.TRAIL_FIRST_FADE)
	var first_after: Dictionary = arena.arma._trail_window(0.185, arena.arma.LIGHT_FIRST_PREPARATION, arena.arma.LIGHT_FIRST_SWEEP_TIME, arena.arma.TRAIL_FIRST_HISTORY, arena.arma.TRAIL_FIRST_FADE)
	var first_gone: Dictionary = arena.arma._trail_window(0.25, arena.arma.LIGHT_FIRST_PREPARATION, arena.arma.LIGHT_FIRST_SWEEP_TIME, arena.arma.TRAIL_FIRST_HISTORY, arena.arma.TRAIL_FIRST_FADE)
	check(first_before.alpha == 0.0 and first_before.start == first_before.end, "First light has no sword trail during windup")
	check(first_during.alpha > 0.0 and first_during.end > first_during.start, "First sword trail is visible only once the weapon has started swinging")
	check(first_after.alpha > 0.0 and first_after.alpha < first_during.alpha, "First trail begins fading in recovery")
	check(is_equal_approx(float(first_after.end), arena.arma.LIGHT_FIRST_PREPARATION + arena.arma.LIGHT_FIRST_SWEEP_TIME), "Recovering sword does not drag the old trail into new angles")
	check(first_gone.alpha == 0.0, "The first trail is fully gone before the first light attack ends")

	var second_during: Dictionary = arena.arma._trail_window(0.11, arena.arma.LIGHT_SECOND_PREPARATION, arena.arma.LIGHT_SECOND_SWEEP_TIME, arena.arma.TRAIL_SECOND_HISTORY, arena.arma.TRAIL_SECOND_FADE)
	var second_gone: Dictionary = arena.arma._trail_window(0.33, arena.arma.LIGHT_SECOND_PREPARATION, arena.arma.LIGHT_SECOND_SWEEP_TIME, arena.arma.TRAIL_SECOND_HISTORY, arena.arma.TRAIL_SECOND_FADE)
	check(second_during.alpha > 0.0 and second_gone.alpha == 0.0, "Second light has a visible and self-fading trail")
	check(arena.arma.TRAIL_FIRST_HISTORY < arena.arma.TRAIL_SECOND_HISTORY and arena.arma.TRAIL_SECOND_HISTORY < arena.arma.TRAIL_HEAVY_HISTORY, "Tail length increases from first to second to heavy")
	check(arena.arma.TRAIL_FIRST_FADE < arena.arma.TRAIL_SECOND_FADE and arena.arma.TRAIL_SECOND_FADE < arena.arma.TRAIL_HEAVY_FADE, "Heavy trail remains visible longest")

	var heavy_ready: Dictionary = arena.arma._heavy_swing_pose(0.0)
	var heavy_windup: Dictionary = arena.arma._heavy_swing_pose(0.12)
	var heavy_impact: Dictionary = arena.arma._heavy_swing_pose(0.32)
	var heavy_finish: Dictionary = arena.arma._heavy_swing_pose(0.69)
	var heavy_tail: Dictionary = arena.arma._trail_window(0.49, arena.arma.HEAVY_PREPARATION, arena.arma.HEAVY_SWEEP_TIME, arena.arma.TRAIL_HEAVY_HISTORY, arena.arma.TRAIL_HEAVY_FADE)
	var heavy_gone: Dictionary = arena.arma._trail_window(0.61, arena.arma.HEAVY_PREPARATION, arena.arma.HEAVY_SWEEP_TIME, arena.arma.TRAIL_HEAVY_HISTORY, arena.arma.TRAIL_HEAVY_FADE)
	check(heavy_ready.phase == "preparation" and heavy_ready.alpha == 0.0 and heavy_ready.extension == 0.0, "Heavy starts in the idle pose without premature trail")
	check(heavy_windup.phase == "preparation" and heavy_windup.alpha == 0.0 and heavy_windup.extension > 0.0, "Heavy sword prepares while the trail remains hidden")
	check(heavy_impact.phase == "swing" and heavy_impact.alpha > 0.0, "Heavy sword is sweeping at its unchanged 320 ms hit timing")
	check(heavy_finish.phase == "recovery" and heavy_finish.alpha == 0.0 and is_equal_approx(float(heavy_finish.extension), 0.0) and is_equal_approx(float(heavy_finish.blade_offset), 0.0), "Heavy returns to the exact neutral weapon pose")
	check(heavy_tail.alpha > 0.0 and heavy_tail.alpha < 1.0 and heavy_gone.alpha == 0.0, "Heavy trail persists into recovery but fades completely")
	check(arena.arma.HEAVY_PREPARATION < 0.32 and arena.arma.HEAVY_PREPARATION + arena.arma.HEAVY_SWEEP_TIME > 0.32, "Heavy damage moment remains inside its moving sword swing")
	check(arena.arma.HEAVY_VISUAL_RADIUS > arena.arma.LIGHT_SECOND_SWEEP_RADIUS, "Heavy trail is larger than either light trail")

	var first_head_early: Vector2 = arena.arma._trail_point(Vector2.ZERO, 0.0, arena.arma.LIGHT_FIRST_PREPARATION + 0.012, 1)
	var first_head_late: Vector2 = arena.arma._trail_point(Vector2.ZERO, 0.0, arena.arma.LIGHT_FIRST_PREPARATION + 0.085, 1)
	var second_head_early: Vector2 = arena.arma._trail_point(Vector2.ZERO, 0.0, arena.arma.LIGHT_SECOND_PREPARATION + 0.012, 2)
	var second_head_late: Vector2 = arena.arma._trail_point(Vector2.ZERO, 0.0, arena.arma.LIGHT_SECOND_PREPARATION + 0.085, 2)
	check(first_head_early.y < first_head_late.y and second_head_early.y > second_head_late.y, "Light trails follow opposing sword directions, not static full arcs")
	check(first_head_early.distance_to(first_head_late) > 5.0 and second_head_early.distance_to(second_head_late) > 5.0, "Sword trail geometry advances with attack animation")

	# 0.1.11: opción 2, impulso del cuerpo sin desplazamiento del jugador.
	var first_prepared: Dictionary = arena.arma._light_swing_pose(arena.arma.LIGHT_FIRST_PREPARATION, 1)
	var second_prepared: Dictionary = arena.arma._light_swing_pose(arena.arma.LIGHT_SECOND_PREPARATION, 2)
	var first_swing_finish: Dictionary = arena.arma._light_swing_pose(arena.arma.LIGHT_FIRST_PREPARATION + arena.arma.LIGHT_FIRST_SWEEP_TIME, 1)
	var second_swing_finish: Dictionary = arena.arma._light_swing_pose(arena.arma.LIGHT_SECOND_PREPARATION + arena.arma.LIGHT_SECOND_SWEEP_TIME, 2)
	check(is_equal_approx(float(first_ready.body_lean), 0.0) and is_equal_approx(float(second_ready.body_lean), 0.0), "Both light moves start from the same neutral body position")
	check(is_equal_approx(float(first_prepared.body_lean), -arena.arma.LIGHT_BODY_BACKSWING) and is_equal_approx(float(second_prepared.body_lean), -arena.arma.LIGHT_BODY_BACKSWING), "Both preparations lean back before pushing forward")
	check(float(first_impact.body_lean) > 0.0 and float(second_impact.body_lean) > 0.0, "The body commits forward during the original hit moments")
	check(is_equal_approx(float(first_swing_finish.body_lean), arena.arma.LIGHT_FIRST_BODY_PUSH), "First hit gains a visible but contained five-pixel impulse")
	check(is_equal_approx(float(second_swing_finish.body_lean), arena.arma.LIGHT_SECOND_BODY_PUSH) and float(second_swing_finish.body_lean) > float(first_swing_finish.body_lean), "Second hit has a stronger body impulse")
	check(is_equal_approx(float(first_end.body_lean), 0.0) and is_equal_approx(float(second_end.body_lean), 0.0), "Both hits return exactly to the same idle body position")
	check(is_equal_approx(float(first_ready.torso_twist), 0.0) and is_equal_approx(float(second_ready.torso_twist), 0.0) and is_equal_approx(float(first_end.torso_twist), 0.0) and is_equal_approx(float(second_end.torso_twist), 0.0), "Torso turn begins and ends at neutral")
	check(float(first_swing_finish.torso_twist) > 0.0 and float(second_swing_finish.torso_twist) < 0.0, "Shoulders alternate direction between opening cut and return sweep")
	check(float(first_prepared.body_dip) > 0.0 and float(first_swing_finish.body_dip) < 0.0, "Small compression before the cut is released during the strike")
	check(is_equal_approx(float(first_prepared.foot_lag), 0.0) and float(first_swing_finish.foot_lag) > 0.0 and float(second_swing_finish.foot_lag) > float(first_swing_finish.foot_lag), "Feet stay planted during preparation and then lag the moving torso")
	check(float(first_swing_finish.foot_lag) < float(first_swing_finish.body_lean) and float(second_swing_finish.foot_lag) < float(second_swing_finish.body_lean), "Feet support the motion without following the sprite rigidly")
	var first_torso: Vector2 = arena.arma._light_sprite_row_offset(first_swing_finish, Vector2.RIGHT, 10)
	var second_torso: Vector2 = arena.arma._light_sprite_row_offset(second_swing_finish, Vector2.RIGHT, 10)
	check(first_torso.y > 0.0 and second_torso.y < 0.0, "The two cuts show opposite lateral shoulder motion in sprite rows")
	var foot_right: Vector2 = arena.arma._light_sprite_row_offset(second_swing_finish, Vector2.RIGHT, 16)
	var foot_up: Vector2 = arena.arma._light_sprite_row_offset(second_swing_finish, Vector2.UP, 16)
	check(foot_right.x < 0.0 and is_zero_approx(foot_right.y) and foot_up.y > 0.0 and is_zero_approx(foot_up.x), "Foot anchoring works for horizontal and vertical facing")
	check(arena.arma._light_weapon_offset(first_ready, Vector2.RIGHT) == Vector2.ZERO and arena.arma._light_weapon_offset(first_end, Vector2.RIGHT) == Vector2.ZERO, "Hand and sword connect seamlessly to idle at both ends")
	var sample_time: float = arena.arma.LIGHT_SECOND_PREPARATION + arena.arma.LIGHT_SECOND_SWEEP_TIME
	var sample_pose: Dictionary = arena.arma._light_swing_pose(sample_time, 2)
	var grip: Vector2 = arena.CaelanVisual.grip_offset("light_second", Vector2.RIGHT, sample_time / arena.arma.COMBO_SECOND_DURATION)
	var expected_tip: Vector2 = grip + Vector2.from_angle(float(sample_pose.blade_offset)) * arena.arma._blade_length(2, float(sample_pose.extension))
	check(arena.arma._trail_point(Vector2.ZERO, 0.0, sample_time, 2).distance_to(expected_tip) < 0.001, "The sword trail starts from the matching full-body frame's grip")
	var player_before_poses: Vector2 = arena.player
	arena.arma._light_swing_pose(0.095, 1)
	arena.arma._light_sprite_row_offset(second_swing_finish, Vector2.UP, 12)
	var heavy_pose: Dictionary = arena.arma._heavy_swing_pose(0.32)
	check(arena.player == player_before_poses and not is_zero_approx(float(heavy_pose.body_lean)), "The heavy attack can lean visually without the pose moving the player")

	# Animación del impacto: freno, destello y retroceso según el peso del ataque.
	arena.restart()
	arena.set_physics_process(false)
	arena.player = Vector2(240,410)
	arena.attack_direction = Vector2.RIGHT
	arena.enemies[0].position = Vector2(300,410)
	arena.attack_heavy = false
	arena._resolve_attack()
	check(arena.enemies[0].position == Vector2(300 + arena.KNOCKBACK_LIGHT, 410), "Light attacks push a slime back slightly")
	check(arena.hitstop_remaining == arena.HITSTOP_LIGHT and arena.enemies[0].hit_flash > 0 and arena.impact_sparks.size() == 1, "Effective hits trigger 45 ms of hitstop and a white flash")
	var frozen_position: Vector2 = arena.enemies[0].position
	var frozen_flash: float = arena.enemies[0].hit_flash
	var frozen_hp: int = arena.enemies[0].hp
	arena._physics_process(0.02)
	check(arena.hitstop_remaining > 0 and arena.enemies[0].position == frozen_position and arena.enemies[0].hit_flash == frozen_flash and arena.enemies[0].hp == frozen_hp, "Hitstop freezes movement and the visual flash")
	arena._physics_process(0.04)
	check(arena.hitstop_remaining == 0.0, "Hitstop ends after the specified time")
	arena.enemies[0].position = Vector2(300,410)
	arena.attack_heavy = true
	arena._resolve_attack()
	check(arena.enemies[0].position == Vector2(300 + arena.KNOCKBACK_HEAVY,410) and arena.KNOCKBACK_HEAVY > arena.KNOCKBACK_LIGHT, "Heavy attacks have a stronger pushback")
	check(arena.hitstop_remaining == arena.HITSTOP_HEAVY, "Heavy attacks freeze the action for 60 ms")
	arena.restart()
	arena.set_physics_process(false)
	arena.combat.hp = 15
	arena.attack_time = 0.3
	check(not arena._try_drink() and not arena.combat.is_drinking(), "Potion cannot interrupt an attack")
	arena.attack_time = 0.0
	arena.guarding = true
	check(not arena._try_drink() and not arena.combat.is_drinking(), "Potion cannot interrupt a block")
	arena.guarding = false
	arena.pending_attack = "heavy"
	arena.pending_time = arena.INPUT_BUFFER
	check(arena._try_drink() and arena.combat.is_drinking() and arena.pending_attack.is_empty(), "Drinking starts only while free and clears buffered attacks")
	arena.pending_attack = "light"
	arena.pending_time = arena.INPUT_BUFFER
	arena._buffered_attack_step(0.01)
	check(arena.pending_attack.is_empty() and arena.attack_time == 0.0 and not arena.combat.can_block(), "Drinking prevents attack buffering and guard")
	check(arena.DRINK_MOVE_MULTIPLIER < 1.0 and arena.combat.hp == 15 and arena.combat.potions == 1, "Drinking reduces movement and spends a charge before healing")
	var player_before_drink_move: Vector2 = arena.player
	Input.action_press("move_right")
	arena._physics_process(0.1)
	Input.action_release("move_right")
	check(is_equal_approx(arena.player.x - player_before_drink_move.x, arena.PLAYER_SPEED * arena.DRINK_MOVE_MULTIPLIER * 0.1), "Movement is physically reduced to 32 percent during drinking")
	check(arena.combat.is_drinking(), "The drinking action continues while moving")
	arena.combat.tick(arena.Combat.POTION_DRINK_TIME)
	check(not arena.combat.is_drinking() and arena.combat.hp == 28 and arena.combat.potions == 1, "Potion completes after 450 ms and heals 35 percent of max HP")
	# Lo que se ve es lo que golpea: los arcos se derivan de la zona real de impacto
	var first_swing_end: Dictionary = arena.arma._light_swing_pose(arena.arma.LIGHT_FIRST_PREPARATION + arena.arma.LIGHT_FIRST_SWEEP_TIME, 1)
	var second_swing_end: Dictionary = arena.arma._light_swing_pose(arena.arma.LIGHT_SECOND_PREPARATION + arena.arma.LIGHT_SECOND_SWEEP_TIME, 2)
	check(is_equal_approx(absf(float(first_swing_end.arc_to)), acos(arena.arma.LIGHT_FIRST_AIM_THRESHOLD)) and is_equal_approx(absf(float(second_swing_end.arc_to)), acos(arena.arma.LIGHT_SECOND_AIM_THRESHOLD)), "Each light sweep ends exactly at the edge of its real hit cone")
	check(arena.arma.LIGHT_FIRST_REACH - arena.arma.LIGHT_FIRST_SWEEP_RADIUS <= 6.0 and arena.arma.LIGHT_SECOND_REACH - arena.arma.LIGHT_SECOND_SWEEP_RADIUS <= 6.0, "The drawn arcs reach as far as the attacks actually do")
	check(arena.arma.LIGHT_FIRST_AIM_THRESHOLD > arena.arma.LIGHT_SECOND_AIM_THRESHOLD, "The first light has a narrower real hit cone than the second")
	check(arena.arma.LIGHT_FIRST_REACH < arena.arma.LIGHT_SECOND_REACH and first_swing_end.radius < second_swing_end.radius, "The first light has a shorter real hit reach and visual trail")
	check(absf(float(first_swing_end.arc_to)) < absf(float(second_swing_end.arc_to)), "The first visual sweep has a smaller angular range")
	# Un slime en el ángulo lateral del segundo golpe no debe recibir el primero.
	arena.restart()
	arena.set_physics_process(false)
	arena.player = Vector2(240, 410)
	arena.attack_direction = Vector2.RIGHT
	arena.attack_heavy = false
	arena.enemies[0].position = arena.player + Vector2.from_angle(deg_to_rad(50.0)) * 75.0
	arena.enemies[1].position = Vector2(850, 417)
	arena.arma.light_combo_step = 1
	arena._resolve_attack()
	check(arena.enemies[0].hp == 48, "The opening slash misses a slime at 50 degrees")
	arena.arma.light_combo_step = 2
	arena._resolve_attack()
	check(arena.enemies[0].hp == 48 - arena.arma.COMBO_SECOND_DAMAGE, "The second sweep hits that slime at 50 degrees")
	# Lo mismo para el alcance: a 83 px solo conecta el segundo golpe.
	arena.restart()
	arena.set_physics_process(false)
	arena.player = Vector2(240, 410)
	arena.attack_direction = Vector2.RIGHT
	arena.attack_heavy = false
	arena.enemies[0].position = arena.player + Vector2.RIGHT * 83.0
	arena.enemies[1].position = Vector2(850, 417)
	arena.arma.light_combo_step = 1
	arena._resolve_attack()
	check(arena.enemies[0].hp == 48, "The opening slash cannot hit beyond its shorter reach")
	arena.arma.light_combo_step = 2
	arena._resolve_attack()
	check(arena.enemies[0].hp == 48 - arena.arma.COMBO_SECOND_DAMAGE, "The wider second slash hits at the same distance")
	arena.restart()
	arena.set_physics_process(false)
	arena.player = Vector2(240,410)
	arena.attack_direction = Vector2.RIGHT
	arena.attack_heavy = false
	arena.arma.light_combo_step = 1
	arena.enemies[0].position = Vector2(240.0 + arena.arma.LIGHT_FIRST_REACH + arena.ENEMY_RADIUS - 1.0, 410)
	arena._resolve_attack()
	check(arena.enemies[0].hp == 48 - arena.arma.LIGHT_FIRST_DAMAGE, "A slime at the very edge of the first light sweep is hit")
	arena.enemies[0].position = Vector2(240.0 + arena.arma.LIGHT_FIRST_REACH + arena.ENEMY_RADIUS + 3.0, 410)
	var hp_before_miss: int = arena.enemies[0].hp
	arena._resolve_attack()
	check(arena.enemies[0].hp == hp_before_miss, "A slime just beyond the first light sweep is not hit")
	arena.enemies[0].position = arena.player + Vector2.from_angle(deg_to_rad(50.0)) * 56.0
	arena._resolve_attack()
	check(arena.enemies[0].hp == hp_before_miss - arena.arma.LIGHT_FIRST_DAMAGE, "The first light hits a slime whose body overlaps the edge of the sweep")
	arena.enemies[0].hp = 48
	arena.enemies[0].position = arena.player + Vector2.from_angle(deg_to_rad(70.0)) * 70.0
	arena.attack_heavy = true
	arena._resolve_attack()
	check(arena.enemies[0].hp == 48 - arena.arma.HEAVY_DAMAGE, "The heavy hits a slime whose body overlaps the edge of its sweep")
	arena.enemies[0].hp = 48
	arena.enemies[0].position = arena.player
	arena._resolve_attack()
	check(arena.enemies[0].hp == 48 - arena.arma.HEAVY_DAMAGE, "A heavy hits a slime at the player's exact position")

	# El pesado compensa su lentitud: más daño por estamina que el combo ligero
	var combo_per_stamina: float = float(arena.arma.LIGHT_FIRST_DAMAGE + arena.arma.COMBO_SECOND_DAMAGE) / (2.0 * arena.Combat.LIGHT_COST)
	var heavy_per_stamina: float = float(arena.arma.HEAVY_DAMAGE) / arena.Combat.HEAVY_COST
	check(heavy_per_stamina > combo_per_stamina, "The heavy attack deals more damage per stamina than the two-hit light combo")

	# Poción: la pulsación se lee por evento y se recuerda hasta quedar libre
	arena.restart()
	arena.set_physics_process(false)
	arena.combat.hp = 15
	var potion_press := InputEventAction.new()
	potion_press.action = "potion"
	potion_press.pressed = true
	arena.attack_time = 0.1
	arena._unhandled_input(potion_press)
	check(is_equal_approx(arena.potion_buffer, arena.INPUT_BUFFER), "A potion press is remembered even while attacking")
	arena._potion_step(0.05)
	check(not arena.combat.is_drinking() and arena.potion_buffer > 0.0, "The remembered potion waits while the attack lasts")
	arena.attack_time = 0.0
	arena._potion_step(0.05)
	check(arena.combat.is_drinking() and arena.potion_buffer == 0.0, "The remembered potion starts as soon as the player is free")
	arena.restart()
	arena.set_physics_process(false)
	arena.combat.hp = 15
	arena.guarding = true
	arena.potion_buffer = arena.INPUT_BUFFER
	arena._potion_step(arena.INPUT_BUFFER + 0.01)
	check(arena.potion_buffer == 0.0 and not arena.combat.is_drinking() and arena.combat.message == "No puedes beber mientras atacas o bloqueas.", "A potion press that never finds a free moment expires with a notice")

	# Ataques durante la bebida: los del principio se descartan; los del último tramo se conservan
	arena.restart()
	arena.set_physics_process(false)
	arena.combat.hp = 15
	arena._try_drink()
	arena.pending_attack = "light"
	arena.pending_time = arena.INPUT_BUFFER
	arena._buffered_attack_step(0.01)
	check(arena.pending_attack.is_empty(), "A press early in the drink is still discarded")
	arena.combat.drink_time = arena.DRINK_INPUT_WINDOW - 0.02
	arena.pending_attack = "light"
	arena.pending_time = arena.INPUT_BUFFER
	arena._buffered_attack_step(0.01)
	check(arena.pending_attack == "light" and arena.attack_time == 0.0, "A press in the last stretch of the drink is kept")
	arena.combat.tick(0.2)
	arena._buffered_attack_step(0.01)
	check(not arena.combat.is_drinking() and arena.attack_time > 0.0 and arena.pending_attack.is_empty(), "The kept attack starts right after the drink ends")

	# 0.1.9: arbitraje de entradas. Solo queda en cola la última acción posible.
	var light_press := InputEventAction.new()
	light_press.action = "light"
	light_press.pressed = true
	var heavy_press := InputEventAction.new()
	heavy_press.action = "heavy"
	heavy_press.pressed = true

	arena.restart()
	arena.set_physics_process(false)
	arena.combat.hp = 20
	arena.attack_time = 0.12
	arena._unhandled_input(light_press)
	check(arena.pending_attack == "light" and arena.potion_buffer == 0.0, "A light attack is initially buffered")
	arena._unhandled_input(potion_press)
	check(arena.pending_attack.is_empty() and arena.pending_time == 0.0 and arena.potion_buffer == arena.INPUT_BUFFER, "A later valid potion replaces a buffered light attack")
	arena.attack_time = 0.0
	arena._potion_step(0.01)
	arena._buffered_attack_step(0.01)
	check(arena.combat.is_drinking() and arena.attack_time == 0.0, "After light then potion, only the potion starts")

	arena.restart()
	arena.set_physics_process(false)
	arena.combat.hp = 20
	arena.attack_time = 0.12
	arena._unhandled_input(potion_press)
	arena._unhandled_input(heavy_press)
	check(arena.potion_buffer == 0.0 and arena.pending_attack == "heavy", "A later heavy attack replaces a pending potion")
	arena.attack_time = 0.0
	arena._potion_step(0.01)
	arena._buffered_attack_step(0.01)
	check(not arena.combat.is_drinking() and arena.attack_heavy and arena.attack_time > 0.0 and arena.combat.potions == arena.Combat.POTION_MAX, "After potion then heavy, only the heavy attack starts")

	arena.restart()
	arena.set_physics_process(false)
	arena.attack_time = 0.12
	arena._unhandled_input(light_press)
	arena._unhandled_input(heavy_press)
	check(arena.pending_attack == "heavy", "The latest attack type replaces the earlier light input")
	arena._unhandled_input(light_press)
	check(arena.pending_attack == "light", "A later light input can replace a heavy input")

	arena.restart()
	arena.set_physics_process(false)
	arena.combat.hp = 20
	check(arena._start_attack(false), "The first light starts before a combo-versus-potion test")
	arena.attack_time = 0.08
	arena._unhandled_input(light_press)
	arena._buffered_attack_step(0.01)
	check(arena.arma.combo_queued, "A second light is committed inside the combo window")
	arena._unhandled_input(potion_press)
	check(not arena.arma.combo_queued and arena.pending_attack.is_empty() and arena.potion_buffer > 0.0, "A later potion cancels even an already committed second light")
	arena._advance_attack(0.08)
	arena._potion_step(0.01)
	check(arena.combat.is_drinking() and arena.arma.light_combo_step == 0, "The combo ends and the later potion begins instead of a second light")

	arena.restart()
	arena.set_physics_process(false)
	arena.combat.hp = 20
	check(arena._start_attack(false), "The first light starts before a potion-versus-combo test")
	arena.attack_time = 0.08
	arena._unhandled_input(potion_press)
	arena._unhandled_input(light_press)
	arena._buffered_attack_step(0.01)
	check(arena.arma.combo_queued and arena.potion_buffer == 0.0, "A later second-light command overrides the potion")
	arena._advance_attack(0.08)
	check(arena.arma.light_combo_step == 2 and not arena.combat.is_drinking(), "Only the queued second light starts when the first ends")

	arena.restart()
	arena.set_physics_process(false)
	arena.attack_time = 0.12
	arena._unhandled_input(heavy_press)
	arena._unhandled_input(potion_press)
	check(arena.pending_attack == "heavy" and arena.potion_buffer == 0.0, "A potion at full health cannot erase a valid buffered attack")
	arena.combat.hp = 15
	arena.combat.potions = 0
	arena._unhandled_input(potion_press)
	check(arena.pending_attack == "heavy" and arena.potion_buffer == 0.0, "A potion without charges cannot erase a valid buffered attack")

	arena.restart()
	arena.set_physics_process(false)
	arena.combat.hp = 20
	arena.arma.light_combo_step = 2
	arena.attack_time = 0.20
	arena._unhandled_input(potion_press)
	arena._unhandled_input(light_press)
	check(arena.potion_buffer == arena.INPUT_BUFFER and arena.pending_attack.is_empty(), "Invalid third light does not override a pending potion")

	arena.restart()
	arena.set_physics_process(false)
	arena.combat.hp = 20
	check(arena._try_drink(), "Drinking can start before input-gate checks")
	arena._unhandled_input(heavy_press)
	check(arena.pending_attack.is_empty() and arena.attack_time == 0.0, "An attack during early drinking cannot interrupt or queue")
	arena.combat.drink_time = arena.DRINK_INPUT_WINDOW - 0.02
	arena._unhandled_input(heavy_press)
	arena._unhandled_input(light_press)
	check(arena.pending_attack == "light" and arena.potion_buffer == 0.0, "The last attack in the final drinking window is chosen")
	arena.combat.tick(0.2)
	arena._buffered_attack_step(0.01)
	check(not arena.combat.is_drinking() and arena.attack_time > 0.0 and not arena.attack_heavy, "The final buffered light starts after healing finishes")

	arena.restart()
	arena.set_physics_process(false)
	arena._unhandled_input(heavy_press)
	arena._toggle_pause()
	check(arena.paused and arena.pending_attack.is_empty() and arena.potion_buffer == 0.0, "Pausing cancels all buffered actions")
	arena._toggle_pause()
	check(not arena.paused and arena.pending_attack.is_empty(), "Unpausing does not replay canceled inputs")

	# 0.1.12: slime con peso. Las dimensiones son exclusivamente visuales;
	# el salto, la colisión, la recuperación y el daño siguen intactos.
	arena.restart()
	arena.set_physics_process(false)
	var visual_slime: Dictionary = arena.enemies[0].duplicate()
	visual_slime.hit_flash = 0.0
	visual_slime.phase = "idle"
	var idle_shape: Dictionary = arena._slime_visual_pose(visual_slime)
	check(idle_shape.width == 41.0 and idle_shape.height == 26.0 and idle_shape.dust == 0.0, "Idle slime keeps original proportions")
	visual_slime.phase = "tell"
	visual_slime.time = 0.7
	visual_slime.duration = 0.82
	var early_tell: Dictionary = arena._slime_visual_pose(visual_slime)
	visual_slime.time = 0.0
	var late_tell: Dictionary = arena._slime_visual_pose(visual_slime)
	check(early_tell.width > idle_shape.width and early_tell.height < idle_shape.height, "Tell begins by compressing the body")
	check(late_tell.width > early_tell.width and late_tell.height < early_tell.height, "Final tell squashes more strongly before leap")
	visual_slime.phase = "air"
	visual_slime.duration = arena.SLIME_JUMP_DURATION
	visual_slime.time = arena.SLIME_JUMP_DURATION
	var takeoff: Dictionary = arena._slime_visual_pose(visual_slime)
	visual_slime.time = arena.SLIME_JUMP_DURATION / 2.0
	var apex_shape: Dictionary = arena._slime_visual_pose(visual_slime)
	check(takeoff.height > idle_shape.height and takeoff.width < idle_shape.width, "Leaping slimes are tall and narrow")
	check(apex_shape.elevation == 43.0 and apex_shape.height < takeoff.height, "Airborne silhouette stays linked to original 43 px jump arc")
	visual_slime.time = 0.0
	var falling: Dictionary = arena._slime_visual_pose(visual_slime)
	check(falling.elevation == 0.0 and falling.height == takeoff.height, "Slime stretches again just before landing")
	visual_slime.phase = "recover"
	visual_slime.time = arena.RECOVER_TIME
	var first_contact: Dictionary = arena._slime_visual_pose(visual_slime)
	check(first_contact.width > late_tell.width and first_contact.height < late_tell.height, "Landing has a noticeably heavier squash than the tell")
	check(first_contact.dust > 0.99, "Dust appears exactly on impact")
	visual_slime.time = arena.RECOVER_TIME - 0.145
	var bounce_shape: Dictionary = arena._slime_visual_pose(visual_slime)
	check(bounce_shape.height > idle_shape.height and bounce_shape.width < idle_shape.width, "Slime briefly rebounds taller than its normal shape")
	visual_slime.time = arena.RECOVER_TIME - 0.240
	var recovered_shape: Dictionary = arena._slime_visual_pose(visual_slime)
	check(recovered_shape.width == idle_shape.width and recovered_shape.height == idle_shape.height, "Visual animation has finished before enemy recovery ends")
	check(recovered_shape.dust == 0.0, "Landing dust fades completely before recovery ends")
	visual_slime.phase = "idle"
	visual_slime.hit_flash = arena.HIT_FLASH_DURATION
	var flattened_hit: Dictionary = arena._slime_visual_pose(visual_slime)
	check(flattened_hit.width > idle_shape.width and flattened_hit.height < idle_shape.height, "Hits add a short visual squash")
	visual_slime.hit_flash = 0.0
	check(arena._slime_visual_pose(visual_slime) == idle_shape, "After the flash the slime returns to its neutral silhouette")
	visual_slime.phase = "air"
	visual_slime.time = arena.SLIME_JUMP_DURATION / 2.0
	var flight_without_hit: Dictionary = arena._slime_visual_pose(visual_slime)
	visual_slime.hit_flash = arena.HIT_FLASH_DURATION
	check(arena._slime_visual_pose(visual_slime) == flight_without_hit, "Being hit in air does not distort the leap trajectory")
	check(arena.RECOVER_TIME == 0.72 and arena.SLIME_JUMP_DURATION == (0.23 / 1.2) and arena.ENEMY_RADIUS == 19.0, "Enemy recovery, jump duration and collision radius remain unchanged")

	# 0.1.13: reposo con cambio de peso; todo es visual, pies y física anclados.
	arena.restart()
	arena.set_physics_process(false)
	var neutral: Dictionary = arena._idle_weight_pose(0.0, 1.0)
	var left_weight: Dictionary = arena._idle_weight_pose(arena.IDLE_WEIGHT_CYCLE * 0.25, 1.0)
	var right_weight: Dictionary = arena._idle_weight_pose(arena.IDLE_WEIGHT_CYCLE * 0.75, 1.0)
	var finish_idle: Dictionary = arena._idle_weight_pose(arena.IDLE_WEIGHT_CYCLE, 1.0)
	check(neutral.torso == Vector2.ZERO and finish_idle.torso.distance_to(Vector2.ZERO) < 0.001, "Idle weight shift begins and ends at the same neutral pose")
	check(left_weight.torso.x > 2.0 and right_weight.torso.x < -2.0, "Idle stance alternates weight to both sides")
	check(is_equal_approx(left_weight.torso.x, -right_weight.torso.x), "Left and right body shifts are symmetric")
	check(left_weight.feet == Vector2.ZERO and right_weight.feet == Vector2.ZERO, "Feet remain anchored while torso shifts")
	check(arena._idle_sprite_offset(left_weight, 16, 4) == Vector2.ZERO and arena._idle_sprite_offset(right_weight, 17, 6) == Vector2.ZERO, "Foot pixel rows never move")
	check(arena._idle_sprite_offset(left_weight, 10, 5).x > arena._idle_sprite_offset(left_weight, 4, 5).x, "Torso shifts more than head to suggest supported weight")
	check(left_weight.weapon.x > 0.0 and right_weight.weapon.x < 0.0, "Resting sword follows the shoulder and torso")
	check(arena._idle_weight_pose(arena.IDLE_WEIGHT_CYCLE * 0.25, 0.0).torso == Vector2.ZERO, "Idle pose completely disappears at zero blend")
	var original_player_position: Vector2 = arena.player
	arena._advance_idle(arena.IDLE_BLEND_TIME, Vector2.ZERO)
	check(is_equal_approx(arena.idle_blend, 1.0) and arena.idle_elapsed > 0.0, "Standing still activates an idle loop smoothly")
	arena._advance_idle(arena.IDLE_BLEND_TIME, Vector2.RIGHT)
	check(is_equal_approx(arena.idle_blend, 0.0) and arena.idle_elapsed == 0.0, "Walking removes idle and resets the cycle")
	arena._advance_idle(arena.IDLE_BLEND_TIME, Vector2.ZERO)
	arena.attack_time = 0.20
	arena._advance_idle(arena.IDLE_BLEND_TIME, Vector2.ZERO)
	check(is_equal_approx(arena.idle_blend, 0.0), "Attack disables idle even without movement input")
	arena.attack_time = 0.0
	arena.guarding = true
	arena._advance_idle(0.1, Vector2.ZERO)
	check(arena.idle_blend == 0.0, "Blocking does not trigger idle")
	arena.guarding = false
	arena.combat.hp = 15
	check(arena._try_drink(), "Drinking can start before checking idle exclusion")
	arena._advance_idle(0.1, Vector2.ZERO)
	check(arena.idle_blend == 0.0, "Drinking does not trigger idle")
	check(arena.player == original_player_position and arena.PLAYER_RADIUS == 12.0 and arena.PLAYER_SPEED == 242.4, "Idle updates never change position, collision radius or speed")
	check(arena.arma.LIGHT_FIRST_DAMAGE == 12 and arena.arma.COMBO_SECOND_DAMAGE == 15 and arena.arma.HEAVY_DAMAGE == 28, "Idle update preserves all attack damage")

	# 0.1.14: carrera equilibrada, animación ligada a distancia real y sin sprint.
	arena.restart()
	arena.set_physics_process(false)
	var p0: Dictionary = arena._run_cycle_pose(0.0, 1.0)
	var p25: Dictionary = arena._run_cycle_pose(arena.RUN_CYCLE_DISTANCE * 0.25, 1.0)
	var p50: Dictionary = arena._run_cycle_pose(arena.RUN_CYCLE_DISTANCE * 0.50, 1.0)
	var p75: Dictionary = arena._run_cycle_pose(arena.RUN_CYCLE_DISTANCE * 0.75, 1.0)
	var p_end: Dictionary = arena._run_cycle_pose(arena.RUN_CYCLE_DISTANCE, 1.0)
	check((p0.left_leg as Vector2).length() < 0.001 and (p_end.left_leg as Vector2).length() < 0.001, "Run cycle starts and finishes at the same neutral stride")
	check((p25.left_leg as Vector2).y < -2.5 and (p25.right_leg as Vector2).y > 2.5, "Left and right legs alternate with a visible step")
	check((p75.left_leg as Vector2).y > 2.5 and (p75.right_leg as Vector2).y < -2.5, "Opposite half of run cycle reverses the supporting legs")
	check((p25.left_leg as Vector2).distance_to(-(p75.left_leg as Vector2)) < 0.001, "Alternating leg movements are symmetric")
	check((p25.left_arm as Vector2).y > 0.0 and (p25.right_arm as Vector2).y < 0.0, "Arms counter-swing on opposite sides")
	check((p25.head as Vector2).length() < (p25.left_leg as Vector2).length(), "Head remains more stable than stride")
	check(is_equal_approx((p25.torso as Vector2).y, (p75.torso as Vector2).y), "Torso bob is symmetric on both steps")
	check(absf((p50.torso as Vector2).y) < 0.001, "Mid-cycle step transition returns torso to baseline")
	check((arena._run_sprite_offset(p25, 16, 4)).y < 0.0 and (arena._run_sprite_offset(p25, 16, 7)).y > 0.0, "Foot sprite regions move independently")
	check((arena._run_sprite_offset(p25, 10, 2)).y > (arena._run_sprite_offset(p25, 10, 9)).y, "Arm pixels animate in contrary directions")
	check((arena._run_cycle_pose(arena.RUN_CYCLE_DISTANCE * 0.25, 0.0).left_leg as Vector2) == Vector2.ZERO, "Running pose disappears at zero blend")
	check((p25.weapon as Vector2).length() < 2.0, "Resting weapon follows subtly rather than jumping during run")
	arena._advance_run(arena.RUN_BLEND_TIME, 30.0)
	check(is_equal_approx(arena.run_blend, 1.0) and is_equal_approx(arena.run_distance, 30.0), "Actual distance activates run and advances its cycle")
	arena._advance_run(arena.RUN_BLEND_TIME, 0.0)
	check(is_equal_approx(arena.run_blend, 0.0) and arena.run_distance == 0.0, "Blocking against an obstacle stops the run loop")
	arena._advance_run(arena.RUN_BLEND_TIME, arena.RUN_CYCLE_DISTANCE + 10.0)
	check(is_equal_approx(arena.run_distance, 10.0), "Running phase wraps smoothly after a complete cycle")
	arena.attack_time = 0.20
	arena._advance_run(arena.RUN_BLEND_TIME, 20.0)
	check(arena.run_blend == 0.0 and arena.run_distance == 0.0, "An active attack takes priority over running")
	arena.attack_time = 0.0
	arena.guarding = true
	arena._advance_run(0.08, 8.0)
	check(arena.run_blend == 0.0, "Guarding does not activate the running animation")
	arena.guarding = false
	arena.combat.hp = 20
	check(arena._try_drink(), "Drinking starts to test the exclusion of running")
	arena._advance_run(0.08, 8.0)
	check(arena.run_blend == 0.0, "Drinking does not activate the running animation")
	check(is_equal_approx(arena.PLAYER_SPEED, 242.4) and arena.PLAYER_RADIUS == 12.0 and arena.RUN_CYCLE_DISTANCE > 0.0, "Running does not add sprint or change collision size and speed")
	check(arena.arma.LIGHT_FIRST_DAMAGE == 12 and arena.arma.COMBO_SECOND_DAMAGE == 15 and arena.arma.HEAVY_DAMAGE == 28, "Run update preserves light combo and heavy damage")
	# 0.1.15: arranque, frenado y giro ágiles. Solo animación: la física responde igual.
	arena.restart()
	arena.set_physics_process(false)
	var base_player_015: Vector2 = arena.player
	var start_zero_015: Dictionary = arena._motion_transition_pose("start", 0.0, Vector2.ZERO, Vector2.RIGHT)
	var start_mid_015: Dictionary = arena._motion_transition_pose("start", arena.MOTION_TRANSITION_TIME * 0.5, Vector2.ZERO, Vector2.RIGHT)
	var start_end_015: Dictionary = arena._motion_transition_pose("start", arena.MOTION_TRANSITION_TIME, Vector2.ZERO, Vector2.RIGHT)
	check(start_zero_015.torso == Vector2.ZERO and (start_end_015.torso as Vector2).length() < 0.001, "Start animation begins and finishes in a neutral pose")
	check((start_mid_015.torso as Vector2).x > 2.3 and (start_mid_015.head as Vector2).x < (start_mid_015.torso as Vector2).x, "Start leans forward with a steadier head")
	check((start_mid_015.fabric as Vector2).x < 0.0 and (start_mid_015.weapon as Vector2).x > 0.0, "Fabric trails acceleration while sword grip follows the body")
	check(start_mid_015.feet == Vector2.ZERO and arena._motion_transition_sprite_offset(start_mid_015, 17, 4) == Vector2.ZERO, "Visual acceleration does not slide the feet")
	arena._advance_motion_transition(0.02, Vector2(4, 0))
	check(arena.motion_event == "start" and arena.motion_was_moving, "Movement from rest immediately triggers start pose")
	check(arena.motion_event_elapsed > 0.0 and arena.motion_event_elapsed < arena.MOTION_TRANSITION_TIME, "Start pose begins in the first moving physics frame")
	arena._advance_motion_transition(0.02, Vector2(4, 0.2))
	check(arena.motion_event == "start" and arena.motion_event_elapsed > 0.02, "Small course correction does not restart the transition")
	arena._advance_motion_transition(0.02, Vector2(0, 4))
	check(arena.motion_event == "turn" and arena.motion_to_direction == Vector2.DOWN, "A ninety-degree turn immediately replaces the start transition")
	var turn_mid_015: Dictionary = arena._motion_transition_pose("turn", 0.06, Vector2.RIGHT, Vector2.LEFT)
	check((turn_mid_015.torso as Vector2).x < -2.5 and (turn_mid_015.fabric as Vector2).x > 2.0, "Reversal moves torso toward the new direction and cloak trails")
	check(turn_mid_015.feet == Vector2.ZERO and arena._motion_transition_sprite_offset(turn_mid_015, 16, 7) == Vector2.ZERO, "Turning does not slide grounded foot pixels")
	arena._advance_motion_transition(0.02, Vector2.ZERO)
	check(arena.motion_event == "stop" and not arena.motion_was_moving, "No real displacement triggers visual stopping immediately")
	var stop_mid_015: Dictionary = arena._motion_transition_pose("stop", 0.06, Vector2.DOWN, Vector2.ZERO)
	check((stop_mid_015.torso as Vector2).y > 2.0 and (stop_mid_015.head as Vector2).y > 1.0, "Stopping preserves a brief forward body follow-through")
	arena._advance_motion_transition(arena.MOTION_TRANSITION_TIME, Vector2.ZERO)
	check(arena.motion_event.is_empty() and arena.motion_event_elapsed == arena.MOTION_TRANSITION_TIME, "Stop event finishes within 0.12 seconds")
	arena._advance_motion_transition(0.02, Vector2(0, -4))
	check(arena.motion_event == "start" and arena.motion_to_direction == Vector2.UP, "Running again starts in the new travel direction")
	arena.attack_time = 0.20
	arena._advance_motion_transition(0.02, Vector2(5, 0))
	check(arena.motion_event.is_empty() and not arena.motion_was_moving, "Attack removes movement transition without affecting input")
	arena.attack_time = 0.0
	arena.guarding = true
	arena._advance_motion_transition(0.02, Vector2(5, 0))
	check(arena.motion_event.is_empty(), "Blocking takes precedence over running transitions")
	arena.guarding = false
	arena.combat.hp = 12
	check(arena._try_drink(), "Drinking starts for movement-transition exclusion test")
	arena._advance_motion_transition(0.02, Vector2(5, 0))
	check(arena.motion_event.is_empty(), "Drinking takes precedence over running transitions")
	check(arena.player == base_player_015 and arena.PLAYER_SPEED == 242.4 and arena.PLAYER_RADIUS == 12.0, "Motion transition helpers never move the player or change physics")
	check(arena.arma.LIGHT_FIRST_DAMAGE == 12 and arena.arma.COMBO_SECOND_DAMAGE == 15 and arena.arma.HEAVY_DAMAGE == 28, "Motion transition leaves attack damage unchanged")
	arena.restart()
	check(arena.motion_event.is_empty() and not arena.motion_was_moving and arena.motion_last_direction == Vector2.ZERO, "Restart clears transition history")
	# 0.1.18: reacción visual mínima al daño. No añade aturdimiento ni mueve la hitbox.
	arena.restart()
	arena.set_physics_process(false)
	var still_018: Vector2 = arena.player
	var untouched_018: Dictionary = arena._hurt_visual_pose(arena.HURT_VISUAL_DURATION, Vector2.RIGHT)
	var peak_018: Dictionary = arena._hurt_visual_pose(arena.HURT_VISUAL_DURATION * 0.5, Vector2.RIGHT)
	var recovered_018: Dictionary = arena._hurt_visual_pose(0.0, Vector2.RIGHT)
	check(untouched_018.is_empty() or (untouched_018.torso as Vector2).length() < 0.001, "Damage recoil begins without a pose jump")
	check(recovered_018.is_empty(), "Damage recoil ends in neutral after 100 ms")
	check(is_equal_approx((peak_018.torso as Vector2).length(), arena.HURT_TORSO_SHIFT), "Damage recoil torso moves just 1.8 visual pixels")
	check((peak_018.head as Vector2).length() < (peak_018.torso as Vector2).length(), "Head reacts less than torso")
	check(peak_018.feet == Vector2.ZERO and arena._hurt_sprite_offset(peak_018, 17, 5) == Vector2.ZERO, "Damage reaction does not move the feet")
	check(arena._hurt_sprite_offset(peak_018, 10, 5).length() <= 2.1, "Pixel shift of shoulders remains minimal")
	check((arena._hurt_visual_pose(arena.HURT_VISUAL_DURATION * 0.5, Vector2.LEFT).torso as Vector2).x < 0.0, "Recoil follows the impact direction")
	check(arena.player == still_018 and arena.PLAYER_RADIUS == 12.0, "Pose calculations do not alter physical position or collisions")
	arena.player = Vector2(380, 440)
	arena.enemies[0].position = Vector2(390, 440)
	arena.enemies[0].from = Vector2(430, 440)
	arena.guarding = false
	arena._enemy_impact(0)
	check(arena.combat.hp == arena.Combat.HEALTH_MAX - 8 and is_equal_approx(arena.hurt_visual_time, arena.HURT_VISUAL_DURATION), "Accepted enemy damage triggers recoil without changing damage")
	check(arena.hurt_visual_direction.x < 0.0, "Recoil moves away from the enemy hit")
	arena._enemy_impact(0)
	check(arena.combat.hp == arena.Combat.HEALTH_MAX - 8 and is_equal_approx(arena.hurt_visual_time, arena.HURT_VISUAL_DURATION), "Invulnerable repeated impact does not restart the animation")
	arena._advance_hit_effects(arena.HURT_VISUAL_DURATION / 2.0)
	check(is_equal_approx(arena.hurt_visual_time, arena.HURT_VISUAL_DURATION / 2.0), "Recoil clock advances alongside hit effects")
	arena._advance_hit_effects(arena.HURT_VISUAL_DURATION)
	check(arena.hurt_visual_time == 0.0, "Recoil finishes within 100 ms")
	arena.combat.hp = 20
	arena.combat.invulnerable = 0.0
	arena.combat.potions = 1
	check(arena._try_drink(), "Pocion can start normally before a hit")
	arena.player = Vector2(380, 440)
	arena._enemy_impact(0)
	check(not arena.combat.is_drinking() and arena.combat.potions == 0 and arena.hurt_visual_time > 0.0, "Taking damage while drinking shows recoil and cancels healing")
	check(arena.combat.hp == 12 and arena.Combat.POTION_DRINK_TIME == 0.45 and arena.HURT_VISUAL_DURATION == 0.10, "Damage, potion time and short visual recoil remain separate")
	arena.restart()
	check(arena.hurt_visual_time == 0.0 and arena.hurt_visual_direction == Vector2.ZERO, "Restart clears recoil state")
	check(arena.arma.LIGHT_FIRST_DAMAGE == 12 and arena.arma.COMBO_SECOND_DAMAGE == 15 and arena.arma.HEAVY_DAMAGE == 28, "Minimal recoil preserves existing attack damage")

	# 0.1.20: Caelan variante A en pixel art nativo de 36x54.
	check(arena._caelan_texture(Vector2.DOWN) == arena.CAELAN_FRONT, "Caelan front view selected when looking downward")
	check(arena._caelan_texture(Vector2.UP) == arena.CAELAN_BACK, "Caelan back view selected when looking upward")
	check(arena._caelan_texture(Vector2.LEFT) == arena.CAELAN_SIDE_LEFT, "Redesigned side view used when looking left")
	check(arena._caelan_texture(Vector2.RIGHT) == arena.CAELAN_SIDE_RIGHT, "Redesigned side view used when looking right")
	check(arena.CAELAN_FRONT.get_width() == 36 and arena.CAELAN_FRONT.get_height() == 54, "Caelan frontal sprite has native 36x54 pixel size")
	check(arena.CAELAN_SIDE_LEFT.get_width() == 36 and arena.CAELAN_BACK.get_height() == 54, "Side and back sprites use the same pixel grid")
	check(arena.CAELAN_SPRITE_HEIGHT == 72.0 and arena.CAELAN_GRID_ROWS == 18 and arena.CAELAN_GRID_COLUMNS == 12, "Caelan now draws at 72 px while preserving the original frame grid")
	check(arena.CAELAN_WEAPON_Y == -24.0 and arena.CAELAN_POTION_Y_SHIFT == -10.0, "Weapon and potion visual anchors follow enlarged character")
	check(arena.CAELAN_SIDE_RIGHT.get_width() == 36 and arena.CAELAN_SIDE_RIGHT.get_height() == 54, "Right facing sprite matches the other native assets")
	check(FileAccess.file_exists("res://realtime/assets/caelan_front.png") and FileAccess.file_exists("res://realtime/assets/caelan_side.png") and FileAccess.file_exists("res://realtime/assets/caelan_side_right.png") and FileAccess.file_exists("res://realtime/assets/caelan_back.png"), "All four ingame sprite textures are packaged")
	check(arena.PLAYER_RADIUS == 12.0 and arena.PLAYER_SPEED == 242.4, "New sprite does not change collision radius or physical speed")
	check(arena.arma.LIGHT_FIRST_DAMAGE == 12 and arena.arma.COMBO_SECOND_DAMAGE == 15 and arena.arma.HEAVY_DAMAGE == 28, "New art does not change combat damage")
	check(is_equal_approx(float(arena.Combat.POTION_DRINK_TIME), 0.45), "Potion timing remains unchanged with new character art")
	check(arena.HURT_VISUAL_DURATION == 0.10 and arena.MOTION_TRANSITION_TIME == 0.12, "Hit and locomotion timing remain unchanged")

	# 0.1.21: hojas de animación de Caelan, con reposo y carrera en cuatro vistas.
	check(arena.CAELAN_IDLE_FRAMES == 4 and arena.CAELAN_RUN_FRAMES == 8, "Idle has four frames and running eight")
	check(arena._caelan_animation_sheet(Vector2.DOWN, false) == arena.CAELAN_IDLE_FRONT, "Idle uses front sprite sheet")
	check(arena._caelan_animation_sheet(Vector2.UP, true) == arena.CAELAN_RUN_BACK, "Running uses back sprite sheet")
	check(arena._caelan_animation_sheet(Vector2.LEFT, true) == arena.CAELAN_RUN_LEFT, "Running uses left sprite sheet")
	check(arena._caelan_animation_sheet(Vector2.RIGHT, false) == arena.CAELAN_IDLE_RIGHT, "Idle uses right sprite sheet")
	check(arena.CAELAN_IDLE_FRONT.get_width() == 144 and arena.CAELAN_IDLE_FRONT.get_height() == 54, "Idle sprite sheet dimensions are valid")
	check(arena.CAELAN_RUN_RIGHT.get_width() == 320 and arena.CAELAN_RUN_RIGHT.get_height() == 54, "Run sprite sheet dimensions are valid")
	check(arena._caelan_animation_frame(0.0, 150.0, 8) == 0, "Running cycle starts at frame 0")
	check(arena._caelan_animation_frame(37.5, 150.0, 8) == 2, "Running at quarter distance reaches frame 2")
	check(arena._caelan_animation_frame(75.0, 150.0, 8) == 4, "Running at half distance reaches frame 4")
	check(arena._caelan_animation_frame(150.0, 150.0, 8) == 0, "Running cycle wraps to first frame")
	check(arena._caelan_animation_frame(1.6, 3.2, 4) == 2, "Idle uses the independent 3.2 second cycle")
	check(arena._caelan_animation_frame(0.0, 0.0, 8) == 0, "Invalid cycle length is safe")
	check(arena.arma.LIGHT_FIRST_DAMAGE == 12 and arena.arma.COMBO_SECOND_DAMAGE == 15 and arena.arma.HEAVY_DAMAGE == 28, "Animation keeps damage values")
	check(arena.PLAYER_RADIUS == 12.0 and arena.PLAYER_SPEED == 242.4, "Animation preserves collision radius and speed")

	# 0.1.23: tamaño de pantalla más legible sin reescalar texturas fuente ni hitbox.
	check(arena.CAELAN_SPRITE_HEIGHT == 72.0, "Enlarged Caelan displays at 72 px high")
	check(is_equal_approx(arena.CAELAN_SPRITE_HEIGHT / 54.0, 4.0 / 3.0), "Caelan size has predictable 4/3 visual scaling")
	check(arena.CAELAN_FRONT.get_size() == Vector2(36,54), "Base pixel art remains 36 by 54 native pixels")
	check(arena.PLAYER_RADIUS == 12.0 and arena.PLAYER_SPEED == 242.4, "Player speed and collision radius unchanged by visual scaling")
	check(arena.Combat.POTION_DRINK_TIME == 0.45 and arena.arma.HEAVY_DAMAGE == 28, "Potion timing and heavy damage unchanged")

	# 0.1.23.1: normaliza la altura visible de TODOS los fotogramas de carrera.
	for running_sheet in [arena.CAELAN_RUN_FRONT, arena.CAELAN_RUN_BACK, arena.CAELAN_RUN_LEFT, arena.CAELAN_RUN_RIGHT]:
		check(running_sheet.get_size() == Vector2(320, 54), "Run sheet has eight 40 x 54 frames")
		var image: Image = running_sheet.get_image()
		for index in range(arena.CAELAN_RUN_FRAMES):
			var sprite_frame: Image = image.get_region(Rect2i(index * 40, 0, 40, 54))
			var visible: Rect2i = sprite_frame.get_used_rect()
			check(visible.size.y == 49 and visible.end.y == 52, "Run frames have consistent height and grounded feet")
	check(arena.CAELAN_IDLE_FRONT.get_size() == Vector2(144, 54), "Idle sheet size stays unchanged")
	check(arena.CAELAN_SPRITE_HEIGHT == 72.0 and arena.PLAYER_RADIUS == 12.0, "Sprite enlargement preserves collision radius")

	# 0.1.22: diferencias comprobables en el cuerpo completo.
	for running_sheet in [arena.CAELAN_RUN_FRONT, arena.CAELAN_RUN_BACK, arena.CAELAN_RUN_LEFT, arena.CAELAN_RUN_RIGHT]:
		check(_count_frame_changes(running_sheet, 1, 3, 0, 27, 40) > 25, "Run animation changes upper body, head and arms")
		check(_count_frame_changes(running_sheet, 1, 3, 27, 54, 40) > 25, "Run animation changes legs and cape")
	for idle_sheet in [arena.CAELAN_IDLE_FRONT, arena.CAELAN_IDLE_BACK, arena.CAELAN_IDLE_LEFT, arena.CAELAN_IDLE_RIGHT]:
		check(_count_frame_changes(idle_sheet, 0, 2, 0, 27) > 10, "Idle animation changes upper-body pose")

	# 0.1.23.2: prueba de integración de SpriteFrames/AnimatedSprite2D en escena.
	var caelan_node: Node2D = arena.get_node_or_null("Caelan")
	check(caelan_node != null, "Editor 2D has an instance of Caelan.tscn in the arena")
	if caelan_node != null:
		var animated: AnimatedSprite2D = caelan_node.get_node("AnimatedSprite2D")
		var animator: AnimationPlayer = caelan_node.get_node("AnimationPlayer")
		check(animated != null and animator != null, "Caelan scene exposes AnimatedSprite2D and AnimationPlayer")
		if animated != null:
			for direction in ["front", "back", "left", "right"]:
				var idle_name: StringName = StringName("idle_" + direction)
				var run_name: StringName = StringName("run_" + direction)
				check(animated.sprite_frames.has_animation(idle_name), "SpriteFrames has idle_" + direction)
				check(animated.sprite_frames.has_animation(run_name), "SpriteFrames has run_" + direction)
				check(animated.sprite_frames.get_frame_count(idle_name) == 4, "Idle has four editable whole-body frames")
				check(animated.sprite_frames.get_frame_count(run_name) == 8, "Run has eight editable whole-body frames")
				for name in [idle_name, run_name]:
					var texture: AtlasTexture = animated.sprite_frames.get_frame_texture(name, 0)
					check(texture.atlas.resource_path == "res://realtime/assets/caelan_simple/caelan_action_poses.png" and texture.region.size == Vector2(64, 64), "Movement uses the simplified atlas for %s" % name)
				for action in arena.CaelanVisual.FRAME_STARTS:
					var action_name := StringName(action + "_" + direction)
					check(animated.sprite_frames.has_animation(action_name)
						and animated.sprite_frames.get_frame_count(action_name) == arena.CaelanVisual.FRAME_STARTS[action].size(),
						"The %s sequence matches its timing markers" % action_name)
			arena.restart()
			arena.aim = Vector2.UP
			arena.idle_blend = 1.0
			arena._update_caelan_visual()
			check(arena.caelan_scene_active and animated.animation == &"idle_back", "Idle uses editable SpriteFrames in the arena")
			check(is_equal_approx(animated.scale.y, arena.CaelanVisual.ART_SCALE), "Idle uses the simplified character scale")
			arena.aim = Vector2.RIGHT
			arena.idle_blend = 0.0
			arena.run_blend = 1.0
			arena.run_distance = arena.RUN_CYCLE_DISTANCE / 2.0
			arena._update_caelan_visual()
			check(animated.animation == &"run_right" and animated.frame == 4, "Running uses the distance-synchronised editable frame")
			arena.aim = Vector2.DOWN
			arena._update_caelan_visual()
			check(animated.animation == &"run_front" and animated.frame == 4, "Frontal running plays the same sequence shown in Sprite Frames")
			arena.aim = Vector2.RIGHT
			check(is_equal_approx(animated.scale.y, arena.CaelanVisual.ART_SCALE), "Running uses the simplified character scale")
			check(arena._start_attack(false), "The scene can start a light attack")
			arena._update_caelan_visual()
			check(arena.caelan_scene_active and caelan_node.visible and animated.animation == &"light_first_right", "Combat uses an editable full-body animation")
			check(is_equal_approx(animated.scale.y, arena.CaelanVisual.ART_SCALE), "Combat keeps the action atlas scale")
			check(caelan_node.sword_length > 0.0 and caelan_node.sword_grip == arena.CaelanVisual.grip_offset("light_first", Vector2.RIGHT, 0.0), "The rendered sword is attached to the first frame's grip")
			arena.restart()
			arena.aim = Vector2.LEFT
			arena.visual_movement = Vector2.RIGHT
			arena.run_blend = 1.0
			arena._update_caelan_visual()
			check(animated.animation == &"backstep_left", "Moving away from the aim uses the backstep without changing aim")
			arena.restart()

	_test_counter_combat(arena)
	_test_elemental_trial(arena)
	_test_elemental_builds(arena)
	_test_burn_blast_cooldown(arena)
	_test_gale_cut(arena)
	_test_elemental_resistance(arena)
	_test_ice_trial(arena)
	_test_ice_shatter(arena)
	_test_guardian_style(arena)
	_test_guardian_upgrades(arena)
	_test_counter_tanda_3(arena)
	_test_essences(arena)
	_test_sword_combo(arena)
	_test_mace_lights(arena)
	_test_mace_weight(arena)
	_test_mace_charge(arena)
	_test_mace_upgrades(arena)
	_test_weapon_switch(arena)
	_test_spear_lights(arena)
	_test_spear_heavy(arena)
	_test_spear_tips(arena)
	_test_spear_styles(arena)
	_test_spear_upgrades(arena)
	_test_combo_grace(arena)
	_test_breaking_cut(arena)
	_test_mace_styles(arena)
	_test_mace_runes(arena)
	_test_weapon_addons(arena)
	_test_guardian_projectile_cost(arena)
	_test_rage(arena)
	_test_fury(arena)
	print("Realtime arena: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)

func _test_counter_combat(arena) -> void:
	var progress = arena.RunProgress
	var upgrades = arena.Upgrade
	var chosen: Array = []
	for level in range(3):
		var offer: Array = progress.offer(19, chosen, true, progress.LEGACY_VERSION)
		check(upgrades.COUNTER_NAMES.has(offer[0]) and not chosen.has(offer[0]), "Each of the first three choices can offer a distinct counter upgrade")
		chosen.append(offer[0])
	arena.restart()
	arena.counter_style = true
	arena.run_progress = progress.fresh()
	arena.run_progress.choices = chosen
	arena.player = Vector2(277, 430)
	arena.aim = Vector2.RIGHT
	var hp: int = arena.combat.hp
	var foe: Dictionary = arena.enemies[0]
	foe.position = arena.player + Vector2(-35, 0)
	foe.phase = "air"
	check(arena._start_parry(), "Counter style spends stamina and opens a short parry")
	check(arena.combat.stamina == arena.Combat.STAMINA_MAX - arena.PARRY_COST, "Stamina is spent before the impact is confirmed")
	arena._advance_parry(0.170)
	check(arena.parry_time > 0.0 and arena.parry_recovery == 0.0 and not arena._start_parry(), "The wider parry still accepts hits at 170 ms and cannot be refreshed while active")
	arena._apply_enemy_hit(foe.position, Vector2.LEFT, 8, 25.0, false, foe)
	check(arena.combat.hp == hp and foe.phase == "stun" and arena.combat.stamina == arena.Combat.STAMINA_MAX, "A parry from behind stuns the attacker and restores stamina up to the cap")
	check(arena.parry_flash > 0.0 and arena._start_parry(), "A confirmed parry displays success and allows another parry immediately")
	arena.combat.stamina = 9.0
	foe.position = arena.player + Vector2(0, 35)
	arena._apply_enemy_hit(foe.position, Vector2.DOWN, 8, 25.0, false, foe)
	check(arena.combat.hp == hp and arena.parry_recovery == 0.0, "A second parry immediately stops a hit from the side")
	check(arena.combat.stamina == 9.0 + arena.Combat.LIGHT_COST, "A successful parry restores the cost of one light attack")
	var other: Dictionary = arena.enemies[1]
	foe.position = arena.player + Vector2(35, 0)
	other.position = foe.position + Vector2(arena.PULSE_REACH - 12, 0)
	other.phase = "tell"
	check(arena.player.distance_to(other.position) > arena.PULSE_REACH and arena._start_pulse() and other.phase == "stun" and arena._pulse_origin() == foe.position, "Remote pulse can interrupt an attacker beyond Caelan's pulse range")
	arena.pulse_time = 0.0
	arena.arma.light_combo_step = 2
	arena.attack_time = 0.12
	arena.attack_resolved = true
	arena.combo_connected = false
	check(not arena._start_parry(), "A missed second light cannot cancel recovery")
	arena.combo_connected = true
	arena.aim = Vector2.LEFT
	arena.combat.stamina = arena.PARRY_COST
	check(arena._start_parry() and arena.attack_time == 0.0, "Cut and parry cancels the recovery of a confirmed second light")
	other.phase = "idle"
	arena.projectiles.append({"position": arena.player + Vector2(22, 0), "direction": Vector2.LEFT, "time": 1.0})
	arena._step_projectiles(0.04)
	check(arena.projectiles.is_empty() and arena.combat.hp == hp and other.phase == "idle", "A projectile parried from behind vanishes without stunning its distant sender")
	var before: Vector2 = arena.player
	check(arena.combat.stamina == arena.Combat.LIGHT_COST, "A parry started with the minimum stamina funds a light attack")
	Input.action_press("move_down")
	var started: bool = arena._start_attack(false)
	Input.action_release("move_down")
	check(started and arena.player.y > before.y + 20 and arena.parry_followup == 0.0, "A lateral input after a parry moves Caelan as the light attack starts")
	var after_sidestep: Vector2 = arena.player
	arena._advance_attack(arena.attack_impact)
	check(arena.player.is_equal_approx(after_sidestep) and arena.combat.stamina == 0.0, "Without a target in the aimed direction, the riposte preserves the sidestep and pays the light cost")
	arena.attack_time = 0.0
	arena.combat.stamina = arena.Combat.STAMINA_MAX
	check(arena._start_parry(), "Parry can be readied again")
	arena._advance_parry(arena.PARRY_WINDOW + 0.001)
	arena._apply_enemy_hit(foe.position, Vector2.RIGHT, 8, 25.0, false, foe)
	check(arena.combat.hp == hp - 8 and not arena._start_parry(), "An expired parry takes full damage and has recovery")
	check(arena.combat.stamina == arena.Combat.STAMINA_MAX - arena.PARRY_COST, "A missed parry does not refund its stamina cost")
	check(arena._start_attack(false), "A failed parry cooldown does not block normal attacks")
	arena.attack_time = 0.0
	arena._advance_parry(arena.PARRY_RECOVERY)
	check(arena._start_parry(), "Parry becomes available after the missed attempt cooldown")
	arena.route_obstacles.clear()
	arena.player = Vector2(400, 300)
	arena.combat.invulnerable = 0.0
	arena.combat.stamina = 40.0
	foe.position = arena.player + Vector2(-36, 0)
	other.position = arena.player + Vector2.from_angle(deg_to_rad(47.0)) * 148.0
	var other_hp: int = other.hp
	var foe_hp: int = foe.hp
	arena._apply_enemy_hit(foe.position, Vector2.LEFT, 8, 25.0, false, foe)
	arena.aim = Vector2.RIGHT
	check(arena._queue_attack("light"), "The regular light command queues a riposte")
	arena._buffered_attack_step(0.01)
	arena._advance_attack(arena.attack_impact + 0.001)
	check(arena.RIPOSTE_DAMAGE * 3 >= 58, "A riposte takes at least a third of the toughest slime")
	check(other.hp == other_hp - arena.RIPOSTE_DAMAGE and foe.hp == foe_hp, "A riposte can reach and hit a different enemy outside the normal light cone with the riposte damage")
	arena.attack_time = 0.0
	foe.position = arena.player + Vector2(31, 12)
	var close_start: Vector2 = arena.player
	check(arena._start_parry(), "A close enemy can be parried again")
	arena._apply_enemy_hit(foe.position, Vector2.RIGHT, 8, 25.0, false, foe)
	var close_hp: int = foe.hp
	check(arena._start_attack(false), "A close riposte starts as a light")
	arena._advance_attack(arena.attack_impact + 0.001)
	check(arena.player.is_equal_approx(close_start) and foe.hp == close_hp - arena.RIPOSTE_DAMAGE, "A riposte hits an adjacent target without pushing Caelan past it")
	arena.attack_time = 0.0
	arena.combat.stamina = arena.PARRY_COST
	foe.position = arena.player
	foe.hp = 30
	check(arena._start_parry(), "A leaping slime can be parried at the player's feet")
	arena._apply_enemy_hit(foe.position, Vector2.RIGHT, 8, 25.0, false, foe)
	check(arena._queue_attack("light"), "A light input queues the point-blank riposte")
	arena._buffered_attack_step(0.01)
	arena._advance_attack(arena.attack_impact + 0.001)
	check(foe.hp == 30 - arena.RIPOSTE_DAMAGE, "The riposte damages a slime that landed at the player's exact position")
	arena.attack_time = 0.0
	arena.hitstop_remaining = 0.0
	arena.combat.stamina = arena.PARRY_COST
	arena.player = Vector2(400, 400)
	var moving_start: Vector2 = arena.player
	arena.pad_aim = true
	arena.aim = Vector2.UP
	other.position = Vector2(850, 450)
	foe.position = moving_start + Vector2(130, 0)
	foe.hp = 30
	check(arena._start_parry(), "A moving riposte begins with a parry")
	arena._apply_enemy_hit(foe.position, Vector2.RIGHT, 8, 25.0, false, foe)
	Input.action_press("move_left")
	Input.action_press("move_down")
	check(arena._queue_attack("light"), "The player can queue a riposte while holding movement")
	for frame in 6:
		arena._physics_process(1.0 / 60.0)
	Input.action_release("move_left")
	Input.action_release("move_down")
	check(arena.player.x > moving_start.x + 20.0 and arena.player.y > moving_start.y + 5.0 and foe.hp == 30 - arena.RIPOSTE_DAMAGE, "A riposte approaches the parried enemy while retaining sideways input")

func _test_elemental_trial(arena) -> void:
	var progress = arena.RunProgress
	var upgrade = arena.Upgrade
	check(progress.offer(19, [], true, progress.ICE_VERSION)[0] == upgrade.EMBER_HEAVY and not progress.offer(19, [], true, progress.LEGACY_VERSION).has(upgrade.EMBER_HEAVY), "New counter runs offer embers first without changing legacy offers")
	arena.restart()
	arena.counter_style = true
	arena.run_progress = progress.fresh()
	arena.run_progress.choices = [upgrade.EMBER_HEAVY]
	arena.zone = arena.Zones.FOREST
	arena._configure_fire_trial()
	check(arena.fire_grass.size() == 3 and arena.fire_water != Vector2.INF, "The fire trial locates grass and water")
	if arena.fire_grass.size() != 3:
		return
	arena.zone = ""
	arena.player = arena.fire_grass[0] - Vector2(60, 0)
	arena.aim = Vector2.RIGHT
	var foe: Dictionary = arena.enemies[0]
	foe.position = arena.player + Vector2(0, 40)
	foe.phase = "air"
	check(arena._start_parry(), "Player can open the elemental combo with the regular parry")
	arena._apply_enemy_hit(foe.position, Vector2.DOWN, 8, 25.0, false, foe)
	foe.position = arena.player + Vector2(35, 0)
	check(arena._start_attack(true) and arena.attack_has_embers, "Heavy attack consumes the successful parry for embers")
	arena._advance_attack(0.35)
	check(arena.burns.has(0) and arena.grass_fires.has(0), "The heavy impact burns the enemy and ignites nearby grass")
	arena._ignite_grass(2)
	check(not arena.grass_fires.has(2) and not arena._touches_grass_fire(arena.fire_water), "Water prevents grass on its edge from catching")
	arena.player = arena.fire_grass[0]
	var hp: int = arena.combat.hp
	arena._step_fire(0.60)
	check(arena.combat.hp == hp - 2 and arena.grass_fires.has(1), "Grass fire damages its creator and spreads to the dry neighbor")
	foe.hp = 6
	var other: Dictionary = arena.enemies[1]
	other.position = foe.position + Vector2(30, 0)
	var other_hp: int = other.hp
	arena._apply_burn(0)
	arena._apply_burn(0)
	check(not arena.burns.has(0) and arena.fire_blasts.size() == 1 and other.hp == other_hp - 10, "Three stacks explode and damage enemies in range")
	check(arena.combat.defeated.has(0) and arena.run_progress.drops.size() == 1, "An elemental kill grants exactly one experience drop")
	for tick in 8:
		arena._step_fire(0.60)
	check(arena.grass_fires.is_empty(), "Grass fire expires without spreading indefinitely")

func _test_elemental_builds(arena) -> void:
	var upgrade = arena.Upgrade
	var progress = arena.RunProgress
	var choices := [upgrade.EMBER_HEAVY]
	check(progress.offer(71, choices, true, progress.ICE_VERSION) == [upgrade.EMBER_PULSE, upgrade.EMBER_SPREAD], "A fire source unlocks the two burn paths")
	var no_fire: Array = progress.offer(71, [upgrade.LIGHT_EDGE], true, progress.ICE_VERSION)
	check(no_fire.has(upgrade.WATER_PULSE) and not no_fire.has(upgrade.EMBER_PULSE) and not no_fire.has(upgrade.EMBER_SPREAD), "Water introduces an element while dependent fire offers stay hidden")
	choices.append(upgrade.EMBER_PULSE)
	check(progress.offer(71, choices, true, progress.ICE_VERSION).has(upgrade.WATER_PULSE), "Water can join the fire build at level three")
	check(not progress.offer(71, [upgrade.EMBER_HEAVY], true, progress.EMBER_VERSION).has(upgrade.EMBER_PULSE), "The earlier version retains its offer pool")

	arena.restart()
	arena.counter_style = true
	arena.run_progress = progress.fresh()
	arena.run_progress.choices = [upgrade.EMBER_HEAVY, upgrade.EMBER_PULSE, upgrade.WATER_PULSE]
	arena.player = Vector2(290, 430)
	arena.aim = Vector2.RIGHT
	arena.combat.mana = 100
	var foe: Dictionary = arena.enemies[0]
	var other: Dictionary = arena.enemies[1]
	foe.position = arena.player + Vector2(55, 0)
	other.position = arena.player + Vector2(83, 0)
	arena.fire_grass.assign([foe.position])
	arena._ignite_grass(0)
	arena._apply_burn(0)
	check(arena.fire_water == Vector2.INF and arena._start_pulse(), "Both pulse effects work independently of a natural puddle")
	check(arena.wet_enemies.has(0) and arena.wet_enemies.has(1) and arena.grass_fires.is_empty(), "Water wets both targets and extinguishes flames in the cone")
	check(arena.burns[0].stacks == 2 and not arena.burns.has(1), "Ember pulse adds a charge only to burning enemies")
	arena._step_fire(4.05)
	check(arena.wet_enemies.is_empty(), "Wet status expires away from water")

	arena.run_progress.choices = [upgrade.EMBER_HEAVY, upgrade.EMBER_SPREAD]
	var other_hp: int = other.hp
	for stack in 3:
		arena._apply_burn(0)
	check(other.hp == other_hp - 10 and arena.burns[1].stacks == 1, "Traveling ember spreads one stack to an unburned survivor in the blast")

func _test_burn_blast_cooldown(arena) -> void:
	arena.restart()
	var foe: Dictionary = arena.enemies[0]
	var initial_hp: int = foe.hp
	for stack in 3:
		arena._apply_burn(0)
	check(foe.hp == initial_hp - 10 and arena.burns[0].stacks == 3, "The first blast preserves the three burn stacks")
	arena._apply_burn(0)
	check(foe.hp == initial_hp - 10 and arena.burns[0].stacks == 3, "Refresh cannot bypass the blast cooldown or exceed three stacks")
	for tick in 19:
		arena._step_fire(0.1)
	var before: int = foe.hp
	check(arena.fire_blasts.is_empty() and arena.burns[0].stacks == 3, "The burn stays active before the cooldown expires")
	arena._step_fire(0.11)
	check(arena.fire_blasts.size() == 1 and foe.hp <= before - 10 and arena.burns[0].stacks == 3, "An eligible burn blasts again after the cooldown without a new application")
	for tick in 21:
		arena._step_fire(0.1)
	check(arena.fire_blasts.is_empty() and not arena.burns.has(0), "An expired burn cannot blast again")

func _test_gale_cut(arena) -> void:
	var upgrade = arena.Upgrade
	var progress = arena.RunProgress
	var build := [upgrade.EMBER_HEAVY, upgrade.EMBER_PULSE, upgrade.WATER_PULSE]
	check(progress.offer(71, build, true, progress.ICE_VERSION).has(upgrade.GALE_CUT), "The fourth offer gives an established fire build a source of wind")
	check(not progress.offer(71, build, true, progress.WATER_VERSION).has(upgrade.GALE_CUT), "Earlier expeditions retain their fourth offer")
	check(not progress.offer(71, [upgrade.LIGHT_EDGE, upgrade.QUICK_STEP, upgrade.WATER_PULSE], true, progress.ICE_VERSION).has(upgrade.GALE_CUT), "A build without fire is not offered this combination")
	arena.restart()
	arena.counter_style = true
	arena.run_progress = progress.fresh()
	arena.run_progress.choices = build + [upgrade.GALE_CUT]
	arena.player = Vector2(290, 430)
	arena.attack_direction = Vector2.RIGHT
	arena.attack_heavy = false
	var origin: Dictionary = arena.enemies[0]
	var wet_target: Dictionary = arena.enemies[1]
	var dry_target := wet_target.duplicate(true)
	arena.enemies.append(dry_target)
	origin.position = arena.player + Vector2(108, 0)
	wet_target.position = origin.position + Vector2(64, 0)
	dry_target.position = origin.position + Vector2(20, -48)
	arena.fire_water = wet_target.position
	arena.wet_enemies[0] = 2.5
	var initial := Vector3i(origin.hp, wet_target.hp, dry_target.hp)
	arena._apply_burn(0)
	arena.arma.light_combo_step = 1
	arena._resolve_attack()
	check(arena.lightning_arcs.is_empty(), "The first light cannot release the gale")
	arena.arma.light_combo_step = 2
	arena._resolve_attack()
	check(arena.lightning_arcs.size() == 2 and origin.hp == initial.x - 8 and wet_target.hp == initial.y - 6 and dry_target.hp == initial.z, "The second light ignites a discharge beyond sword reach and jumps into water, skipping dry targets")
	check(arena.wet_enemies[0] == 2.5 and arena.burns.has(0), "The discharge preserves wet timing and the existing burn")
	arena._step_fire(0.3)
	check(arena.lightning_arcs.is_empty() and is_equal_approx(arena.wet_enemies[0], 2.2), "Lightning feedback expires while wet time keeps counting normally")
	arena._resolve_attack()
	check(wet_target.hp == initial.y - 12 and arena.lightning_arcs.size() == 2, "A later gale can reuse the wet target while the state lasts")

func _test_elemental_resistance(arena) -> void:
	arena.restart()
	var foe: Dictionary = arena.enemies[0]
	foe.spec = foe.spec.duplicate()
	foe.spec.elemental_resistances = {arena.ELEMENT_FIRE: 30}
	var initial: int = foe.hp
	arena._apply_burn(0)
	arena._apply_burn(0)
	arena._step_fire(0.66)
	check(foe.hp == initial - 1, "A dry fire-resistant enemy reduces a two-stack burn tick")
	arena.wet_enemies[0] = arena.WET_DURATION
	arena._step_fire(0.65)
	check(arena._elemental_resistance(0, arena.ELEMENT_FIRE) == 20 and foe.hp == initial - 3, "Wet lowers resistance and raises damage on the current burn")
	check(arena._elemental_resistance(0, arena.ELEMENT_LIGHTNING) == 0, "Wet cannot lower a neutral resistance below zero")
	arena._apply_burn(0)
	check(foe.hp == initial - 11, "The wet fire-resistant enemy takes eight damage from the explosion")
	arena._step_fire(arena.WET_DURATION)
	check(arena._elemental_resistance(0, arena.ELEMENT_FIRE) == 30, "The original resistance returns when the enemy dries")
	arena._apply_burn(0)
	arena._apply_burn(0)
	var before: int = foe.hp
	arena._apply_burn(0)
	check(foe.hp == before - 7, "The dry fire-resistant enemy takes seven damage from the explosion")

func _test_ice_trial(arena) -> void:
	var progress = arena.RunProgress
	var upgrade = arena.Upgrade
	check(progress.offer(17, [], true, progress.VERSION, true) == [upgrade.WATER_PULSE], "The ice trial fixes the first offer to water")
	check(progress.offer(17, [upgrade.WATER_PULSE], true, progress.VERSION, true) == [upgrade.GALE_CUT], "The ice trial fixes the second offer to wind")
	arena.restart()
	arena.player = Vector2(290, 430)
	arena.attack_direction = Vector2.RIGHT
	var foe: Dictionary = arena.enemies[0]
	foe.position = arena.player + Vector2(95, 0)
	foe.phase = "tell"
	foe.time = 0.8
	arena.wet_enemies[0] = 4.0
	arena._resolve_gale_cut(0.5)
	check(not arena.wet_enemies.has(0) and arena._enemy_ice_rate(0) == 0.0, "Gale freezes a wet target and spends wet")
	arena._step_enemies(0.1)
	check(is_equal_approx(foe.time, 0.8), "Freeze halts an enemy windup")
	arena._step_fire(1.9)
	check(arena._enemy_ice_rate(0) == 0.0, "The freeze lasts two seconds")
	arena._step_fire(0.2)
	arena.wet_enemies[0] = 4.0
	arena._resolve_gale_cut(0.5)
	check(arena._enemy_ice_rate(0) == 1.0 and arena.wet_enemies.has(0), "The same target cannot be refrozen during its cooldown")
	arena.restart()
	arena.campaign_route = true
	arena.zone = arena.Zones.RIDGE
	arena.wet_enemies[0] = 4.0
	arena._apply_ice(0)
	check(is_equal_approx(arena._enemy_ice_rate(0), 0.55) and arena.chilled_enemies[0].time == 2.0, "A boss is slowed by ice instead of frozen")

func _test_ice_shatter(arena) -> void:
	arena.campaign_route = false
	arena.zone = ""
	arena.restart()
	arena.run_progress = arena.RunProgress.fresh()
	arena.run_progress.choices = [arena.Upgrade.GALE_CUT]
	arena.player = Vector2(290, 430)
	arena.attack_direction = Vector2.RIGHT
	var foe: Dictionary = arena.enemies[0]
	foe.hp = 100
	foe.position = arena.player + Vector2(35, 0)
	arena.wet_enemies[0] = 4.0
	arena.arma.light_combo_step = 2
	arena._resolve_attack()
	check(foe.hp == 100 - arena.arma.COMBO_SECOND_DAMAGE and arena._enemy_ice_rate(0) == 0.0, "The freezing blow does not shatter its own ice")
	arena._apply_burn(0)
	arena._step_fire(0.66)
	check(arena._enemy_ice_rate(0) == 0.0, "Periodic burn damage leaves the freeze active")
	arena.attack_direction = Vector2.LEFT
	arena.arma.light_combo_step = 1
	arena._resolve_attack()
	check(arena._enemy_ice_rate(0) == 0.0, "A missed blow leaves the freeze active")
	arena.attack_direction = Vector2.RIGHT
	foe.position = arena.player + Vector2(35, 0)
	var before: int = foe.hp
	arena._resolve_attack()
	check(foe.hp == before - roundi(arena.arma.LIGHT_FIRST_DAMAGE * 1.3) and arena._enemy_ice_rate(0) == 1.0, "A direct hit receives the bonus and thaws the target")
	check(arena.chilled_enemies.has(0), "Shattering leaves the reapplication delay active")
	before = foe.hp
	foe.position = arena.player + Vector2(35, 0)
	arena._resolve_attack()
	check(foe.hp == before - arena.arma.LIGHT_FIRST_DAMAGE, "The next hit deals its ordinary damage after shattering")

## Un golpe del arma sobre el primer enemigo, con `rage` de ira. Devuelve el daño hecho.
func _raged_swing(arena, rage: float, heavy := false, targets := 1) -> int:
	for index in targets:
		var foe: Dictionary = arena.enemies[index]
		foe.hp = 40
		foe.phase = "chase"
		foe.position = arena.player + Vector2(35, 8 * index)
	arena.rage = rage
	arena.attack_direction = Vector2.RIGHT
	arena.attack_heavy = heavy
	arena._resolve_attack()
	arena.attack_heavy = false
	return 40 - int(arena.enemies[0].hp)


func _raged_hit(arena, rage: float, damage: int) -> int:
	arena.combat.hp = 38
	arena.combat.invulnerable = 0.0
	arena.rage = rage
	arena._apply_enemy_hit(arena.player + Vector2(40, 0), Vector2.RIGHT, damage, 20.0)
	return 38 - int(arena.combat.hp)


func _test_rage(arena) -> void:
	arena.restart()
	arena.weapon = "sword"
	arena.run_progress = {}
	arena.weapon_addons = []
	arena.guardian_style = false
	arena.counter_style = false
	arena.aim = Vector2.RIGHT
	var light: int = arena.arma.LIGHT_FIRST_DAMAGE
	_raged_swing(arena, 0.0)
	_raged_hit(arena, 0.0, 10)
	check(arena.rage == 0.0, "Sin ser Berserker, ni golpear ni recibir da ira")

	arena.berserker_style = true
	check(_raged_swing(arena, 0.0) == light and arena.rage == 8.0, "Un ligero acertado da 8 de ira y sin ira pega lo normal")
	_raged_swing(arena, 0.0, false, 2)
	check(arena.rage == 8.0, "Un golpe a dos enemigos da ira una vez")
	arena.enemies[1].position = arena.player + Vector2(400, 0)
	_raged_swing(arena, 0.0, true)
	check(arena.rage == 15.0, "Un pesado acertado da 15")
	arena.enemies[0].position = arena.player + Vector2(400, 0)
	arena.enemies[1].position = arena.player + Vector2(400, 0)
	arena.rage = 0.0
	arena._resolve_attack()
	check(arena.rage == 0.0, "Un golpe al aire no da ira")
	check(_raged_swing(arena, 50.0) == roundi(light * 1.15), "A media barra pega un 15 % más")
	check(_raged_swing(arena, 100.0) == roundi(light * 1.3) and arena.rage == 100.0, "Con la barra llena pega un 30 % más, y no pasa de 100")

	check(_raged_hit(arena, 0.0, 10) == 10 and arena.rage == 20.0, "Recibir un golpe da 20 de ira; sin ira duele entero")
	check(_raged_hit(arena, 50.0, 10) == 8, "A media barra recibe un 20 % menos")
	check(_raged_hit(arena, 100.0, 10) == 6, "Con la barra llena recibe un 40 % menos")
	check(_raged_hit(arena, 100.0, 1) == 1 and _raged_hit(arena, 0.0, 0) == 0, "Un golpe de 1 sigue haciendo 1, y uno de 0 no hace nada")
	arena.rage = 10.0
	arena.combat.invulnerable = 1.0
	arena._apply_enemy_hit(arena.player + Vector2(40, 0), Vector2.RIGHT, 10, 20.0)
	check(arena.rage == 10.0, "Un golpe ignorado no da ira")

	arena.player = Vector2(470, 500)
	var at: Vector2 = arena.player
	arena.attack_time = 0.2
	_raged_hit(arena, 0.0, 10)
	check(arena.player == at, "Atacando, un golpe no mueve al Berserker")
	arena.attack_time = 0.0
	_raged_hit(arena, 0.0, 10)
	check(arena.player != at, "Sin atacar, el golpe sí lo empuja")

	arena.rage = 0.0
	arena._gain_rage(60.0)
	arena._advance_rage(2.0)
	check(is_equal_approx(arena.rage, 60.0), "La ira aguanta 2 s")
	arena._advance_rage(2.0)
	check(is_equal_approx(arena.rage, 50.0), "Después baja 5 por segundo")
	arena._advance_rage(11.0)
	check(arena.rage == 0.0, "La ira no baja de 0")

	Input.action_press("guard")
	arena.combat.hp = 38
	for enemy in arena.enemies:
		enemy.position = Vector2(900, 150)
	arena._physics_process(1.0 / 60.0)
	check(not arena.guarding, "El Berserker no bloquea")
	Input.action_release("guard")
	arena.rage = 40.0
	arena._sync()
	check(arena.compact_hud.get_node("Hero/Rage").visible and arena.compact_hud.get_node("Hero/RageValue").text == "Ira 40", "La barra de ira se ve")
	arena.rage = 100.0
	arena._sync()
	check(arena.compact_hud.get_node("Hero/RageValue").text == "¡Ira!", "La barra llena destaca")
	arena.restart()
	check(arena.rage == 0.0, "Reiniciar vacía la ira")
	arena.berserker_style = false
	arena._sync()
	check(not arena.compact_hud.get_node("Hero/Rage").visible, "Las demás especializaciones no ven la barra")

## Deja a Caelan listo con `weapon` y la barra llena, y a los enemigos en `spots` (desde él). El resto, lejos.
func _fury_setup(arena, weapon: String, spots: Array) -> void:
	arena.restart()
	arena.trunk_broken = true
	arena.weapon = weapon
	arena.berserker_style = true
	arena.rage = 100.0
	arena.player = Vector2(400, 480)
	arena.aim = Vector2.RIGHT
	for index in arena.enemies.size():
		var foe: Dictionary = arena.enemies[index]
		foe.hp = 200
		foe.phase = "stun"
		foe.time = 99.0
		foe.position = arena.player + spots[index] if index < spots.size() else Vector2(1050, 150)


## Pulsa Espacio y avanza solo el ataque (sin IA) hasta que acaba.
func _fury_run(arena) -> void:
	arena._queue_attack("fury")
	arena._buffered_attack_step(0.0)
	for frame in 240:
		if arena.fury.is_empty():
			return
		arena.arma.step(1.0 / 60.0)
		arena._advance_attack(1.0 / 60.0)


func _test_fury(arena) -> void:
	# Barra completa, y solo el Berserker.
	_fury_setup(arena, "sword", [Vector2(50, 0)])
	arena.rage = 99.0
	check(not arena._queue_attack("fury") and not arena._start_fury() and arena.rage == 99.0, "Con 99 de ira, Espacio no sale ni gasta")
	# Torbellino: todos alrededor, empuja, gasta la barra y no la llena.
	_fury_setup(arena, "sword", [Vector2(50, 0), Vector2(-50, 0)])
	var behind: Vector2 = arena.enemies[1].position
	arena.combat.mana = 50.0
	arena.run_upgrade = arena.Upgrade.RESONANT_GUARD
	_fury_run(arena)
	check(arena.enemies[0].hp == 152 and arena.enemies[1].hp == 152, "Torbellino da tres vueltas de 16 por delante y por detrás")
	check(arena.enemies[1].position.x < behind.x - 30.0, "Torbellino empuja")
	check(arena.rage == 0.0 and arena.fury.is_empty() and arena.attack_time <= 0.0, "Gasta la barra entera y sus aciertos no dan ira")
	check(arena.combat.mana == 50.0 + 12.0 + arena.Upgrade.GUARD_MANA, "Bloqueo resonante salta al acertar con Espacio")
	arena.run_upgrade = ""

	# Las tres vueltas son un solo giro seguido, aunque el ratón se mueva entre medias.
	_fury_setup(arena, "sword", [])
	arena._start_fury()
	arena.aim = Vector2.UP
	var antes := 0.0
	var sigue := true
	for frame in 54:
		arena._advance_attack(1.0 / 60.0)
		if not arena.fury.is_empty():
			sigue = sigue and arena.swing_elapsed() >= antes and arena.attack_direction == Vector2.RIGHT
			antes = arena.swing_elapsed()
	check(sigue and antes > 0.8 and is_equal_approx(arena.arma._swing_pose(arena.arma.SPIN_STEP, antes).blade_offset, TAU * 3.0), "Torbellino gira tres veces sin saltos")

	# Aguante hasta el final del ataque; nada lo mueve.
	_fury_setup(arena, "sword", [])
	arena._start_fury()
	var at: Vector2 = arena.player
	arena.combat.hp = 38
	arena.combat.invulnerable = 0.0
	arena._apply_enemy_hit(arena.player + Vector2(40, 0), Vector2.RIGHT, 10, 20.0)
	check(arena.combat.hp == 32 and arena.player == at, "Mientras dura el ataque conserva el aguante de la barra llena")

	# Espera al golpe en curso, aunque sea largo y se siga pulsando.
	_fury_setup(arena, "sword", [])
	arena._start_attack(true)
	check(arena._queue_attack("fury") and not arena._queue_attack("light"), "Espacio espera al golpe en curso y otro clic no lo borra")
	arena.rage_quiet = 0.0
	for frame in 30:
		arena._advance_rage(1.0 / 60.0)
		arena._buffered_attack_step(1.0 / 60.0)
	check(arena.pending_attack == "fury" and arena.fury.is_empty() and arena.rage == 100.0, "Sigue en cola medio segundo después")
	arena.attack_time = 0.0
	arena._buffered_attack_step(1.0 / 60.0)
	check(arena.fury.get("name", "") == "Torbellino", "Al acabar el golpe, sale")

	# Pacto: carga el siguiente pesado y el propio ataque no lo gasta.
	_fury_setup(arena, "spear", [Vector2(60, 0)])
	arena.combat.accept_retaliation_pact()
	_fury_run(arena)
	check(arena.combat.pact_charged and arena.enemies[0].hp == 164, "Espacio carga la Represalia sin gastarla")
	arena.combat.pact = ""
	arena.combat.pact_charged = false

	# Seis lanzas: cruzan la línea entera, también de cerca, y cuentan como un golpe para la poción.
	_fury_setup(arena, "spear", [Vector2(25, 0), Vector2(250, 0)])
	arena.combat.potions = 0
	arena.combat.charge = 0
	_fury_run(arena)
	check(arena.enemies[0].hp == 164 and arena.enemies[1].hp == 164, "Seis lanzas de 6 cruzan a los dos")
	check(arena.combat.charge == 1 and arena.combat.potions == 0, "Las seis cargan la poción una vez")
	check(arena.arma.tips[0].count == 6 and arena.arma.tips[1].count == 6, "Y dejan seis puntas en cada uno")
	# Se pueden repartir moviendo el ratón entre una y otra.
	_fury_setup(arena, "spear", [Vector2(150, 0), Vector2(0, -150)])
	arena._start_fury()
	arena.aim = Vector2.UP
	_fury_run(arena)
	check(arena.arma.tips[0].count == 1 and arena.arma.tips[1].count == 5, "Cada lanza va adonde apuntas en ese momento")
	_fury_setup(arena, "spear", [Vector2(-60, 0)])
	_fury_run(arena)
	check(arena.enemies[0].hp == 200, "Las lanzas no pegan por detrás")

	# Detrás de una roca, nadie recibe nada.
	for id: String in ["sword", "spear"]:
		_fury_setup(arena, id, [Vector2(70, 0)])
		arena.route_obstacles.append(Rect2(430, 440, 10, 80))
		_fury_run(arena)
		check(arena.enemies[0].hp == 200, "El ataque de ira no atraviesa rocas: " + id)
		arena.route_obstacles.pop_back()

	# Derrumbe: salta, golpea al caer y aturde.
	_fury_setup(arena, "mace", [Vector2(150, 0)])
	arena.enemies[0].phase = "chase"
	_fury_run(arena)
	check(absf(arena.player.x - 510.0) < 1.0 and arena.enemies[0].hp == 130, "Derrumbe salta 110 hacia donde apuntas y hace 70 al caer")
	check(arena.enemies[0].phase == "stun" and arena.enemies[0].time == arena.arma.MACE_SLAM_STUN_MAX, "Derrumbe aturde")
	_fury_setup(arena, "mace", [])
	arena.route_obstacles.append(Rect2(460, 440, 40, 80))
	_fury_run(arena)
	check(arena.player.x < 460.0 and not arena._path_blocked(arena.player, arena.player, arena.PLAYER_RADIUS), "Derrumbe no cae dentro de una roca")
	arena.route_obstacles.pop_back()
	_fury_setup(arena, "mace", [])
	arena.player = arena.FIELD.end - Vector2(20, 20)
	arena.aim = Vector2.ONE.normalized()
	_fury_run(arena)
	check(arena.FIELD.has_point(arena.player), "Derrumbe no sale de la sala")

	# Cortes a mitad: caer, reiniciar.
	_fury_setup(arena, "spear", [])
	arena._start_fury()
	arena.restart()
	check(arena.fury.is_empty() and arena.rage == 0.0, "Reiniciar a mitad del ataque lo corta")

	# Sin respiro: solo con 50 de ira antes del golpe, y una vez aunque alcance a dos.
	const U = preload("res://realtime/run_upgrade.gd")
	for caso in [[50.0, 5.0], [49.0, 0.0]]:
		_fury_setup(arena, "sword", [Vector2(50, 0), Vector2(50, 10)])
		arena.run_progress = {"choices": [U.RELENTLESS]}
		arena.rage = caso[0]
		arena._start_attack(false)
		var left: float = arena.combat.stamina
		arena._resolve_attack()
		check(arena.enemies[0].hp < 200 and arena.enemies[1].hp < 200 and is_equal_approx(arena.combat.stamina, left + caso[1]), "Sin respiro con %d de ira: +%d de estamina" % caso)
	# Rescoldo: frena la bajada en 40 y no sube lo que ya está por debajo.
	for caso in [[60.0, 40.0], [30.0, 30.0]]:
		_fury_setup(arena, "sword", [])
		arena.run_progress = {"choices": [U.SMOLDER]}
		arena.rage = caso[0]
		arena.rage_quiet = 0.0
		arena._advance_rage(60.0)
		check(is_equal_approx(arena.rage, caso[1]), "Rescoldo: de %d se queda en %d" % caso)
	# Sed de sangre: 25 por derrota, hasta 75.
	for caidos in [1, 4]:
		_fury_setup(arena, "sword", [Vector2(50, 0), Vector2(-50, 0), Vector2(0, 50), Vector2(0, -50), Vector2(40, 40)])
		while arena.enemies.size() < 5:
			arena.enemies.append(arena.enemies[0].duplicate(true))
		for index in 5:
			arena.enemies[index].hp = 1 if index < caidos else 200
			arena.enemies[index].position = arena.player + [Vector2(50, 0), Vector2(-50, 0), Vector2(0, 50), Vector2(0, -50), Vector2(40, 40)][index]
		arena.run_progress = {"choices": [U.BLOODTHIRST], "drops": []}
		_fury_run(arena)
		check(is_equal_approx(arena.rage, minf(caidos * 25.0, 75.0)), "Sed de sangre: %d derrotas dan %d de ira" % [caidos, int(arena.rage)])
	# Furia ardiente: tres cargas por enemigo repartidas por el ataque (al primer golpe, a mitad y al final); sin ella, ninguna.
	for id: String in ["sword", "mace", "spear"]:
		for elegidas: Array in [[U.BURNING_FURY], []]:
			_fury_setup(arena, id, [Vector2(60, 0)])
			arena.burns.clear()
			arena.run_progress = {"choices": elegidas}
			arena._start_fury()
			var momentos: Array[int] = []  # cuadro en que sube cada carga
			for frame in 240:
				if arena.fury.is_empty():
					break
				arena.arma.step(1.0 / 60.0)
				arena._advance_attack(1.0 / 60.0)
				for carga in int(arena.burns.get(0, {"stacks": 0}).stacks) - momentos.size():
					momentos.append(frame)
			check(momentos.size() == 3 and momentos[0] < momentos[1] and momentos[1] < momentos[2] if elegidas.size() == 1 else momentos.is_empty(), "Furia ardiente con %s: cargas en los cuadros %s" % [id, momentos])
	arena.run_progress = {}
	arena.burns.clear()

	# La estamina del Berserker vuelve un 40 % más rápido, y otro 40 % con la barra llena.
	var gained: Array[float] = []
	for rage in [0.0, 99.0, 100.0]:
		_fury_setup(arena, "sword", [])
		arena.berserker_style = rage > 0.0
		arena.rage = rage
		arena.rage_quiet = 9.0
		arena.combat.stamina = 10.0
		arena.combat._stamina_delay = 0.0
		arena._physics_process(0.1)
		gained.append(arena.combat.stamina - 10.0)
	check(is_equal_approx(gained[1], gained[0] * 1.4) and is_equal_approx(gained[2], gained[1] * 1.4), "La estamina del Berserker vuelve un 40 % más rápido, y otro 40 % con la ira llena")
	arena.restart()
	arena.weapon = "sword"
	arena.berserker_style = false

func _test_guardian_style(arena) -> void:
	arena.restart()
	arena.guardian_style = true
	arena.aim = Vector2.RIGHT
	arena.guarding = true
	var hp: int = arena.combat.hp
	arena._apply_enemy_hit(arena.player + Vector2(-40, 0), Vector2.LEFT, 10, 20.0)
	check(arena.combat.hp == hp and arena.combat.stamina < arena.Combat.STAMINA_MAX, "Guardián para un golpe por la espalda y paga estamina")
	arena.combat.tick(0.3)
	arena.zone = arena.Zones.FOREST
	arena._configure_fire_trial()
	if arena.fire_grass.size() > 0:
		arena.zone = ""
		arena.player = arena.fire_grass[0]
		arena._ignite_grass(0)
		var stamina: float = arena.combat.stamina
		arena.fire_pulse = 0.0
		arena._step_fire(0.01)
		check(arena.combat.hp == hp and is_equal_approx(arena.combat.stamina, stamina - 8.0 * arena.Combat.BLOCK_STAMINA_RATIO), "Guardián para el fuego de la hierba con estamina")
	arena.guarding = false
	arena.guardian_style = false
	arena.restart()

func _guardian_block(arena, foe: Dictionary, choices: Array) -> void:
	arena.run_progress.choices = choices
	arena.combat.invulnerable = 0.0
	arena.combat.stamina = arena.Combat.STAMINA_MAX
	arena.guarding = true
	foe.position = arena.player + Vector2(30, 0)
	arena._apply_enemy_hit(foe.position, Vector2.RIGHT, 8, 10.0, false, foe)

func _test_guardian_tanda_2(arena, foe: Dictionary) -> void:
	var upgrade = arena.Upgrade
	arena.wet_enemies.clear()
	arena.chilled_enemies.clear()
	arena.burns.clear()
	_guardian_block(arena, foe, [upgrade.TIDE_WALL])
	check(arena.wet_enemies.has(0), "Muralla de marea moja al atacante")
	_guardian_block(arena, foe, [upgrade.FROST_SHIELD, upgrade.WATER_PULSE])
	check(arena.chilled_enemies.has(0) and is_equal_approx(arena.chilled_enemies[0].rate, arena.ICE_SLOW_MULTIPLIER), "Escudo escarchado ralentiza al mojado, sin congelarlo")
	arena.chilled_enemies.clear()
	arena.wet_enemies[0] = arena.WET_DURATION
	foe.phase = "chase"
	_guardian_block(arena, foe, [upgrade.GUARD_EMBERS, upgrade.TIDE_WALL])
	check(foe.phase == "stun" and is_equal_approx(float(foe.time), upgrade.STEAM_STUN), "Escudo de vapor aturde al mojado que paras")
	foe.phase = "chase"
	arena.burns.clear()
	arena.projectiles.clear()
	arena.run_progress.choices = [upgrade.WIND_WALL]
	arena.combat.invulnerable = 0.0
	foe.position = arena.player + Vector2(110, 0)
	var vida: int = foe.hp
	arena._apply_enemy_hit(arena.player + Vector2(12, 0), Vector2.RIGHT, 7, 22.0, true, {}, true)
	check(arena.projectiles.size() == 1 and arena.projectiles[0].get("deflected", false), "Muro de viento desvía el proyectil parado")
	arena.run_progress.choices = [upgrade.WIND_WALL, upgrade.GUARD_EMBERS]
	for i in 30:
		arena._step_projectiles(0.03)
	check(arena.projectiles.is_empty() and foe.hp < vida and arena.burns.has(0), "El proyectil desviado daña y, con Viento de brasas, quema")
	arena.run_progress.choices = [upgrade.SHIELD_BASH]
	arena.guard_parries = 0
	arena._guard_released()
	check(arena.shield_bash_time == 0.0, "Golpe de escudo pide haber parado algo")
	arena.guard_parries = 1
	arena._guard_released()
	check(arena.shield_bash_time > 0.0, "Golpe de escudo se carga al soltar tras parar")
	arena.guarding = false
	foe.position = arena.player + Vector2(30, 0)
	foe.phase = "chase"
	foe.hp = 200
	arena.attack_heavy = false
	arena.arma.light_combo_step = 1
	arena.attack_direction = Vector2.RIGHT
	arena._resolve_attack()
	check(foe.hp == 200 - arena.arma.HEAVY_DAMAGE and arena.shield_bash_time == 0.0, "Golpe de escudo: el ligero hace daño de pesado una vez")
	check(foe.phase == "chase" and not arena.attack_heavy, "Golpe de escudo: el ligero no aturde ni se vuelve pesado")
	arena.run_progress.choices = [upgrade.SHIELD_BASH, upgrade.HEAVY_EDGE]
	arena.shield_bash_time = 1.0
	foe.phase = "chase"
	foe.hp = 200
	arena._resolve_attack()
	check(foe.hp == 200 - arena.arma.HEAVY_DAMAGE - upgrade.HEAVY_EDGE_DAMAGE, "Golpe de escudo activa Filo pesado")
	arena.run_progress.choices = [upgrade.SHIELD_BASH, upgrade.GUARD_WAVE]
	arena.shield_bash_time = 1.0
	foe.phase = "stun"
	foe.hp = 200
	arena._resolve_attack()
	check(foe.hp == 200 - roundi(arena.arma.HEAVY_DAMAGE * upgrade.BASH_AFTER_WAVE_MULTIPLIER), "Golpe tras la onda: más daño al aturdido")
	foe.phase = "chase"
	for caso in [[upgrade.TIDE_WALL, false], [upgrade.FROST_SHIELD, true], [upgrade.GALE_CUT, false]]:
		arena.run_progress.choices = [upgrade.GUARD_WAVE, caso[0]]
		arena.wet_enemies.clear()
		arena.chilled_enemies.clear()
		if caso[1]:
			arena.wet_enemies[0] = arena.WET_DURATION
		arena.guard_wave_cooldown = 0.0
		arena.guard_parries = 1
		foe.position = arena.player + Vector2(60, 0)
		arena._guard_released()
		match caso[0]:
			upgrade.TIDE_WALL: check(arena.wet_enemies.has(0), "Onda de marea moja a los empujados")
			upgrade.FROST_SHIELD: check(arena.chilled_enemies.has(0) and arena.chilled_enemies[0].rate == 0.0, "Onda helada congela al mojado")
			upgrade.GALE_CUT: check(arena.player.distance_to(foe.position) > 60.0 + upgrade.GUARD_WAVE_PUSH + 1.0, "Onda de vendaval empuja más lejos")

func _test_essences(arena) -> void:
	const Store = preload("res://realtime/expedition_store.gd")
	arena.restart()
	arena.set_physics_process(false)
	check(arena.essence_counts() == {"fire": 0, "water": 0, "wind": 0}, "Esencias: se empieza sin ninguna")
	var defeated: Array[int] = []
	arena.burns[0] = {"stacks": 1, "tick": 1.0, "time": 3.0}
	arena.wet_enemies[0] = arena.WET_DURATION
	arena.enemies[0].hp = 1
	arena._damage_enemy_with_element(0, 5, arena.ELEMENT_FIRE, defeated)
	arena._finish_element_damage(defeated)
	check(arena.essences.fire == 1 and arena.essences.water == 1, "Esencias: muere quemado y mojado, suelta fuego y agua")
	arena.enemies[1].hp = 1
	arena.burns[1] = {"stacks": 1, "tick": 0.01, "time": 3.0}
	arena._step_fire(0.02)
	check(arena.combat.defeated.has(1) and arena.essences.fire == 2, "Esencias: la quemadura que mata suelta fuego")
	var snapshot: Dictionary = arena.snapshot_run()
	check(snapshot.get("essences", {}) == {"fire": 2, "water": 1, "wind": 0}, "Esencias: se guardan con la expedición")
	arena.restart()
	arena.set_physics_process(false)
	arena.player = Vector2(290, 430)
	arena.attack_direction = Vector2.RIGHT
	arena.enemies[0].position = arena.player + Vector2(95, 0)
	arena.enemies[1].position = arena.player + Vector2(95, 30)
	arena._resolve_gale_cut(0.5)
	defeated = []
	arena.enemies[0].hp = 1
	arena._damage_enemy_with_element(0, 5, arena.ELEMENT_FIRE, defeated)
	arena._finish_element_damage(defeated)
	check(arena.essences.wind == 1 and arena.essences.fire == 0, "Esencias: muere poco después de la ráfaga, suelta viento y reiniciar vacía la mochila")
	arena._step_fire(arena.GALE_ESSENCE_WINDOW + 0.1)
	defeated = []
	arena.enemies[1].hp = 1
	arena._damage_enemy_with_element(1, 5, arena.ELEMENT_FIRE, defeated)
	arena._finish_element_damage(defeated)
	check(arena.essences.wind == 1, "Esencias: pasada la ventana de la ráfaga ya no suelta viento")
	check(Store.valid_essences({"fire": 3}, Store.MAX_RUN_ESSENCE) and not Store.valid_essences({"fire": -1}, 99)
		and not Store.valid_essences({"tierra": 1}, 99) and not Store.valid_essences([1], 99), "Esencias: los guardados inválidos se rechazan")
	arena.restart()

func _press(arena, action: String) -> void:
	arena.pending_attack = action
	arena.pending_time = arena.INPUT_BUFFER
	arena._buffered_attack_step(0.01)

func _combo_setup(arena) -> Dictionary:
	arena.restart()
	arena.set_physics_process(false)
	arena.player = Vector2(240, 410)
	arena.aim = Vector2.RIGHT
	arena.enemies[1].position = Vector2(850, 417)
	var foe: Dictionary = arena.enemies[0]
	foe.position = Vector2(295, 410)
	foe.hp = 200
	return foe

## Peso del mazo: pausa más larga y sacudida, solo cuando conecta.
func _test_mace_weight(arena) -> void:
	var foe := _combo_setup(arena)
	arena.weapon = "mace"
	arena._start_attack(false)
	arena._advance_attack(Mazo.MACE_LIGHT_FIRST_IMPACT)
	check(is_equal_approx(arena.hitstop_remaining, Mazo.MACE_HITSTOP_LIGHT) and arena.shake_time > 0.0 and arena.shake_pixels == 3.0, "Mazo: el ligero que conecta pausa más y sacude")
	arena.restart()
	check(arena.shake_time == 0.0 and arena.shake_pixels == 0.0, "Reiniciar quita la sacudida")
	foe = _combo_setup(arena)
	arena.weapon = "mace"
	foe.position = Vector2(900, 100)
	arena._start_attack(false)
	arena._advance_attack(Mazo.MACE_LIGHT_FIRST_IMPACT)
	check(arena.hitstop_remaining == 0.0 and arena.shake_time == 0.0, "Mazo: el mazazo que falla no pausa ni sacude")
	foe = _mace_slam(arena, Mazo.MACE_CHARGE_FULL)
	check(is_equal_approx(arena.hitstop_remaining, Mazo.MACE_HITSTOP_HEAVY) and arena.shake_pixels == 6.0, "Mazo: el pesado cargado pausa más y sacude más")
	foe = _combo_setup(arena)
	arena.weapon = "sword"
	arena._start_attack(false)
	arena._advance_attack(0.095)
	check(is_equal_approx(arena.hitstop_remaining, arena.HITSTOP_LIGHT) and arena.shake_time == 0.0, "Espada: el ligero conserva su pausa y no sacude")

func _test_mace_lights(arena) -> void:
	var foe := _combo_setup(arena)
	arena.weapon = "mace"
	var before: float = arena.combat.stamina
	arena._start_attack(false)
	check(is_equal_approx(before - arena.combat.stamina, 25.0 * Mazo.MACE_STAMINA_RATIO), "Mazo: el ligero cuesta más estamina")
	var m = arena.arma
	check(m._swing_duration(1) == Mazo.MACE_LIGHT_FIRST_DURATION and m._swing_duration(2) == Mazo.MACE_LIGHT_SECOND_DURATION, "Mazo: la pose dura lo que el golpe")
	check(m._swing_action(1) == "mace_slam" and m._swing_action(2) == "mace_sweep" and m._swing_action(0) == "mace_heavy", "Mazo: animaciones propias")
	var Grips = preload("res://realtime/caelan_simple_grips.gd")
	var regiones := {}  # con ids repetidos en el .tres, correr a la derecha enseñaba celdas del mazo
	var compartidas := []
	var hoja: SpriteFrames = arena.caelan_view.sprite.sprite_frames
	for clip in hoja.get_animation_names():
		for i in hoja.get_frame_count(clip):
			var region: Rect2 = hoja.get_frame_texture(clip, i).region
			if regiones.get(region, clip) != clip:
				compartidas.append("%s/%s" % [regiones[region], clip])
			regiones[region] = clip
	check(compartidas.is_empty(), "Cada animación de Caelan usa sus propias celdas del atlas: %s" % [compartidas])
	check(m.CaelanVisual.FRAME_STARTS.has_all(["mace_slam", "mace_sweep", "mace_heavy"]) and Grips.FRAMES.has_all([&"mace_slam_right", &"mace_sweep_front", &"mace_heavy_back", &"mace_slam_left"]), "Mazo: el atlas tiene las poses a dos manos")
	for accion in ["mace_slam", "mace_sweep", "mace_heavy"]:
		check(arena.caelan_view.sprite.sprite_frames.get_frame_count(StringName(accion + "_right")) == m.CaelanVisual.FRAME_STARTS[accion].size(), "Mazo: %s tiene un cuadro por tramo" % accion)
	check(m._swing_pose(1, Mazo.MACE_LIGHT_FIRST_IMPACT - Mazo.MACE_SLAM_FALL).lift > 0.9 and m._swing_pose(1, Mazo.MACE_LIGHT_FIRST_IMPACT).lift < 0.1, "Mazo: arriba antes de caer, abajo en el impacto")
	check(m._swing_pose(0, m.HEAVY_PREPARATION).lift > 0.9 and m._swing_pose(0, arena.HEAVY_IMPACT_TIME).lift < 0.1, "Mazo: el pesado cae desde arriba")
	foe.phase = "tell"
	foe.time = 0.5
	arena._advance_attack(Mazo.MACE_LIGHT_FIRST_IMPACT)
	check(foe.hp == 200 - Mazo.MACE_LIGHT_FIRST_DAMAGE, "Mazo: el primer ligero hace su daño")
	check(foe.position.x - 295.0 < 1.0 and foe.phase == "tell" and foe.time == 0.5, "Mazo: el mazazo no empuja ni interrumpe")
	var after_first: float = foe.position.x
	arena._advance_attack(Mazo.MACE_LIGHT_FIRST_DURATION - Mazo.MACE_LIGHT_FIRST_IMPACT - 0.1)
	_press(arena, "light")
	check(arena.arma.combo_queued, "Mazo: el segundo ligero se encadena en la ventana final")
	arena._advance_attack(0.11)
	check(arena.arma.light_combo_step == 2, "Mazo: sale el segundo ligero")
	arena._advance_attack(Mazo.MACE_LIGHT_SECOND_IMPACT)
	check(foe.hp == 200 - Mazo.MACE_LIGHT_FIRST_DAMAGE - Mazo.MACE_LIGHT_SECOND_DAMAGE, "Mazo: el segundo ligero hace su daño")
	check(foe.position.x - after_first >= Mazo.MACE_PUSH_SECOND - 1.0 and foe.phase == "tell" and foe.time == 0.5, "Mazo: el barrido empuja sin interrumpir")
	arena._advance_attack(Mazo.MACE_LIGHT_SECOND_DURATION - Mazo.MACE_LIGHT_SECOND_IMPACT - 0.1)
	_press(arena, "light")
	arena._advance_attack(0.11)
	check(arena.arma.light_combo_step == 0 and arena.attack_time == 0.0 and not arena.arma.combo_queued, "Mazo: sin remate tras dos ligeros acertados")
	# El mazazo pega en un cono estrecho y lejos; el barrido, en un arco ancho.
	for case in [[70.0, 60.0, false, "a 70° el mazazo no llega"], [30.0, 60.0, true, "a 30° el mazazo pega"], [0.0, Mazo.MACE_SLAM_REACH + arena.ENEMY_RADIUS - 1.0, true, "el mazazo llega a 105 más el cuerpo"], [0.0, Mazo.MACE_SLAM_REACH + arena.ENEMY_RADIUS + 2.0, false, "más lejos el mazazo no llega"]]:
		foe = _combo_setup(arena)
		foe.position = arena.player + Vector2.RIGHT.rotated(deg_to_rad(case[0])) * case[1]
		arena._start_attack(false)
		arena._advance_attack(Mazo.MACE_LIGHT_FIRST_IMPACT)
		check((foe.hp < 200) == case[2], "Mazo: " + case[3])
	for case in [[60.0, 55.0, "el arco del barrido es ancho"], [0.0, Mazo.MACE_SWEEP_REACH + arena.ENEMY_RADIUS - 1.0, "el barrido llega a 95 más el cuerpo"]]:
		foe = _combo_setup(arena)
		foe.position = Vector2(900, 100)  # el mazazo no lo toca
		arena._start_attack(false)
		arena._advance_attack(Mazo.MACE_LIGHT_FIRST_DURATION - 0.1)
		_press(arena, "light")
		arena._advance_attack(0.11)
		foe.position = arena.player + Vector2.RIGHT.rotated(deg_to_rad(case[0])) * case[1]
		arena._advance_attack(Mazo.MACE_LIGHT_SECOND_IMPACT)
		check(foe.hp == 200 - Mazo.MACE_LIGHT_SECOND_DAMAGE, "Mazo: " + case[2])
	# Paso adelante al caer: en abierto avanza; contra una roca, no la atraviesa.
	for rock in [false, true]:
		foe = _combo_setup(arena)
		foe.position = Vector2(900, 100)
		arena.route_obstacles.clear()
		if rock:
			arena.route_obstacles.append(Rect2(arena.player.x + arena.PLAYER_RADIUS + 4.0, arena.player.y - 30.0, 20.0, 60.0))
		var start_x: float = arena.player.x
		arena._start_attack(false)
		for i in 40:
			arena.arma.step(0.02)
			arena._advance_attack(0.02)
		if rock:
			check(arena.player.x + arena.PLAYER_RADIUS <= arena.route_obstacles[0].position.x + 0.01, "Mazo: el paso del mazazo para contra una roca")
		else:
			check(absf(arena.player.x - start_x - Mazo.MACE_SLAM_STEP) < 0.5, "Mazo: el mazazo da un paso adelante al caer")
	arena.route_obstacles.clear()
	arena.weapon = "sword"

func _mace_upgrade_setup(arena, choices: Array) -> Dictionary:
	var foe := _combo_setup(arena)
	arena.weapon = "mace"
	arena.run_progress = arena.RunProgress.fresh()
	arena.run_progress.choices = choices
	arena.route_obstacles.clear()
	foe.phase = "chase"
	return foe

func _mace_first_light(arena) -> void:
	arena._start_attack(false)
	arena._advance_attack(Mazo.MACE_LIGHT_FIRST_IMPACT)

## El barrido, sin el mazazo antes: es el ligero que empuja (y el único que choca).
func _mace_sweep(arena) -> void:
	arena._start_attack(false, true)
	arena._advance_attack(Mazo.MACE_LIGHT_SECOND_IMPACT)

func _test_mace_upgrades(arena) -> void:
	var U = arena.Upgrade
	var first: int = Mazo.MACE_LIGHT_SECOND_DAMAGE  # Choque solo sale del barrido
	# Choque contra una roca: el empujón se frena.
	var foe := _mace_upgrade_setup(arena, [U.CRASH])
	arena.route_obstacles.assign([Rect2(foe.position.x + arena.ENEMY_RADIUS + 8.0, 380, 40, 60)])
	_mace_sweep(arena)
	check(foe.hp == 200 - first - U.CRASH_DAMAGE and foe.phase == "stun" and foe.time >= U.CRASH_STUN - 0.001, "Choque: estrellar contra una roca hace daño y aturde")
	# Sin la mejora, la misma roca no añade nada.
	foe = _mace_upgrade_setup(arena, [])
	arena.route_obstacles.assign([Rect2(foe.position.x + arena.ENEMY_RADIUS + 8.0, 380, 40, 60)])
	_mace_sweep(arena)
	check(foe.hp == 200 - first, "Choque: solo con la mejora")
	# Contra otro enemigo: los dos reciben el choque.
	foe = _mace_upgrade_setup(arena, [U.CRASH])
	var other: Dictionary = arena.enemies[1]
	other.position = foe.position + Vector2(65, 0)  # fuera del alcance del barrido, a menos de dos radios tras el empujón
	other.hp = 200
	other.phase = "chase"
	_mace_sweep(arena)
	check(foe.hp == 200 - first - U.CRASH_DAMAGE and other.hp == 200 - U.CRASH_DAMAGE and other.phase == "stun", "Choque: contra otro enemigo, los dos")
	# Un enemigo en el camino, más lejos de lo que llega el empujón por sí solo, también cuenta;
	# el empujado se para al tocarlo y rebota.
	foe = _mace_upgrade_setup(arena, [U.CRASH])
	other = arena.enemies[1]
	other.position = foe.position + Vector2(94, 0)
	other.hp = 200
	other.phase = "chase"
	_mace_sweep(arena)
	check(other.hp == 200 - U.CRASH_DAMAGE and foe.hp == 200 - first - U.CRASH_DAMAGE, "Choque: cuenta un enemigo en el camino del empujón")
	check(foe.position.x <= other.position.x - arena.ENEMY_RADIUS * 2.0 + 0.5, "Choque: el empujado no atraviesa al otro")
	check(arena.hitstop_remaining >= arena.HITSTOP_CRASH - 0.001, "Choque: pausa de impacto")
	check(arena.impact_sparks.any(func(c: Dictionary) -> bool: return c.get("crash", false)), "Choque: la chispa se pinta como un golpe pesado")
	# El borde de la sala no es un choque.
	foe = _mace_upgrade_setup(arena, [U.CRASH])
	foe.position = Vector2(arena.FIELD.end.x - arena.ENEMY_RADIUS - 5.0, 410)
	arena.player = foe.position - Vector2(55, 0)
	_mace_sweep(arena)
	check(foe.hp == 200 - first, "Choque: llegar al borde de la sala no cuenta")
	# Inercia: el segundo ligero acertado guarda un tercio de carga, sin bajar la que hubiera.
	for previa in [0.0, 0.66]:
		foe = _mace_upgrade_setup(arena, [U.INERTIA])
		arena.arma.mace_stored_charge = previa
		_mace_first_light(arena)
		arena._advance_attack(Mazo.MACE_LIGHT_FIRST_DURATION - Mazo.MACE_LIGHT_FIRST_IMPACT - 0.1)
		_press(arena, "light")
		arena._advance_attack(0.11)
		arena._advance_attack(Mazo.MACE_LIGHT_SECOND_IMPACT)
		check(is_equal_approx(arena.arma.mace_stored_charge, maxf(previa, U.INERTIA_CHARGE)), "Inercia: el segundo ligero deja %.2f de carga guardada" % maxf(previa, U.INERTIA_CHARGE))
	# Mazo y parada: el parry aparta al atacante; con espada no.
	for arma in ["mace", "sword"]:
		foe = _mace_upgrade_setup(arena, [U.MACE_PARRY])
		arena.weapon = arma
		arena.counter_style = true
		arena.parry_time = 0.2
		var antes: float = foe.position.x
		arena._try_parry(foe, false)
		var movido: float = foe.position.x - antes
		check(movido >= Mazo.MACE_PUSH_SECOND - 1.0 if arma == "mace" else is_zero_approx(movido), "Mazo y parada: %s" % arma)
	# Parar un proyectil no empuja al tirador, que está lejos.
	foe = _mace_upgrade_setup(arena, [U.MACE_PARRY])
	arena.counter_style = true
	arena.parry_time = 0.2
	var lejos: Vector2 = foe.position
	arena._try_parry(foe, true)
	check(foe.position == lejos, "Mazo y parada: un proyectil parado no empuja al tirador")
	# Parada contra el muro: con Choque, el parry contra una roca también choca.
	for elegidas in [[U.MACE_PARRY, U.CRASH], [U.MACE_PARRY]]:
		foe = _mace_upgrade_setup(arena, elegidas)
		arena.counter_style = true
		arena.parry_time = 0.2
		arena.route_obstacles.assign([Rect2(foe.position.x + arena.ENEMY_RADIUS + 8.0, 380, 40, 60)])
		arena._try_parry(foe, false)
		check(foe.hp == (200 - U.CRASH_DAMAGE if elegidas.size() == 2 else 200), "Parada contra el muro: %d mejoras" % elegidas.size())
	arena.counter_style = false
	_test_mace_whirl_tremor(arena)
	arena.weapon = "sword"
	arena.restart()

func _mace_upgrade_slam(arena, choices: Array, at: Vector2, held: float, addons: Array = [], rocks: Array[Rect2] = [], ranks: Dictionary = {}) -> Dictionary:
	# Como `_mace_slam`, con mejoras elegidas y el enemigo en `at` respecto a Caelan.
	var foe := _mace_upgrade_setup(arena, choices)
	arena.run_progress.ranks = ranks
	arena.weapon_addons = addons
	arena.route_obstacles.assign(rocks)
	foe.position = arena.player + at
	Input.action_press("heavy")
	_press(arena, "heavy")
	arena.arma._mace_charge_step(held)
	Input.action_release("heavy")
	arena.arma._mace_charge_step(0.01)
	arena._advance_attack(arena.HEAVY_IMPACT_TIME)
	return foe

func _test_mace_whirl_tremor(arena) -> void:
	var U = arena.Upgrade
	var full: float = Mazo.MACE_CHARGE_FULL
	# Remolino: con carga completa atrae a los de la mitad exterior; a medias, no.
	var foe := _mace_upgrade_slam(arena, [U.WHIRL], Vector2.DOWN * 100.0, full)
	check(arena.player.distance_to(foe.position) < 100.0 - 20.0 and not arena.whirl_trails.is_empty(), "Remolino: el pesado cargado atrae al enemigo del borde")
	foe = _mace_upgrade_slam(arena, [U.WHIRL], Vector2.DOWN * 80.0, 0.4)
	check(arena.player.distance_to(foe.position) >= 80.0, "Remolino: el pesado a medias no atrae")
	foe = _mace_upgrade_slam(arena, [U.WHIRL], Vector2.DOWN * 40.0, full)
	check(arena.player.distance_to(foe.position) >= 40.0, "Remolino: la mitad interior no se atrae")
	# El empujón del pesado no anula el tirón: quien atrae queda un 40 % más cerca, sin meterse encima.
	foe = _mace_upgrade_slam(arena, [U.WHIRL], Vector2.DOWN * 70.0, full)
	check(absf(arena.player.distance_to(foe.position) - 42.0) < 1.0, "Remolino: lo acerca un 40 %% (%s)" % arena.player.distance_to(foe.position))
	foe = _mace_upgrade_slam(arena, [U.WHIRL], Vector2.DOWN * 40.0, full, [], [], {U.WHIRL: 2})
	check(absf(arena.player.distance_to(foe.position) - 31.0) < 1.0, "Remolino 2: atrae a los pegados hasta rozarlos, no los aleja (%s)" % arena.player.distance_to(foe.position))
	arena.rage = arena.RAGE_MAX
	foe = _mace_upgrade_slam(arena, [U.WHIRL, U.AT_EDGE], Vector2.DOWN * 70.0, full, [], [], {U.AT_EDGE: 3})
	check(arena.player.distance_to(foe.position) < 50.0, "Remolino: tampoco lo anula el empujón de Al límite (%s)" % arena.player.distance_to(foe.position))
	arena.rage = 0.0
	# Remolino junto a una roca: nunca acaba dentro.
	var roca := Rect2(Vector2(240, 410) + Vector2(10, 90), Vector2(25, 20))  # 240,410: donde `_combo_setup` pone a Caelan
	foe = _mace_upgrade_slam(arena, [U.WHIRL], Vector2(60, 80), full, [], [roca])  # el tirón en x roza la roca
	check(not roca.grow(arena.ENEMY_RADIUS - 1.0).has_point(foe.position), "Remolino: no mete al enemigo en una roca")
	# Temblor: grietas de 3 s que frenan a la mitad.
	foe = _mace_upgrade_slam(arena, [U.TREMOR], Vector2.DOWN * 60.0, full)
	check(not arena.tremor.is_empty() and is_equal_approx(arena.tremor.time, U.TREMOR_DURATION), "Temblor: el pesado cargado agrieta el suelo 3 s")
	check(is_equal_approx(arena._enemy_time_rate(0), U.TREMOR_SLOW), "Temblor: dentro van a la mitad")
	arena._advance_tremor(U.TREMOR_DURATION + 0.01)
	check(arena.tremor.is_empty() and arena._enemy_time_rate(0) == 1.0, "Temblor: al secarse, velocidad normal")
	foe = _mace_upgrade_slam(arena, [U.TREMOR], Vector2.DOWN * 60.0, 0.4)
	check(arena.tremor.is_empty(), "Temblor: el pesado a medias no agrieta")
	# Temblor: corta los avisos que empiezan dentro; no aturde por estar dentro.
	foe = _mace_upgrade_slam(arena, [U.TREMOR], Vector2.DOWN * 60.0, full)
	foe.phase = "chase"
	foe.time = 0.0
	var other: Dictionary = arena.enemies[1]
	other.position = arena.player + Vector2.UP * 50.0
	other.hp = 200
	other.phase = "tell"
	other.time = 0.8
	arena._advance_tremor(0.016)
	check(other.phase == "stun", "Temblor: corta un aviso dentro de las grietas")
	check(foe.phase == "chase", "Temblor: no aturde por estar dentro")
	# Temblor: la runa del mazo, una vez por enemigo.
	foe = _mace_upgrade_slam(arena, [U.TREMOR], Vector2.DOWN * 60.0, full, ["fire"])
	other = arena.enemies[1]
	other.position = arena.player + Vector2.UP * 50.0
	other.hp = 200
	other.phase = "chase"
	for frame in 5:
		arena._advance_tremor(0.016)
	check(arena.burns.has(1) and int(arena.burns[1].stacks) == 1, "Temblor: la runa de fuego, una sola carga")
	arena.weapon_addons = []
	arena.restart()
	check(arena.tremor.is_empty() and arena.whirl_trails.is_empty(), "Temblor: reiniciar borra las grietas")

func _spear_setup(arena) -> Dictionary:
	var foe := _combo_setup(arena)
	arena.weapon = "spear"
	arena.enemies[1].hp = 200
	return foe

func _test_spear_lights(arena) -> void:
	const L = preload("res://realtime/armas/lanza.gd")
	const A = preload("res://realtime/armas/armas.gd")
	var foe := _spear_setup(arena)
	check(arena.arma.get_script() == L, "Lanza: el registro da su script")
	check(arena.arma.timing(false, false, false)[0] < 0.28, "Lanza: la estocada es más rápida que el corte")
	# Pose propia: la punta sale entera justo en el impacto, y empieza y acaba recogida.
	for paso in [[1, L.SPEAR_FIRST_IMPACT, L.SPEAR_FIRST_DURATION], [2, L.SPEAR_SECOND_IMPACT, L.SPEAR_SECOND_DURATION], [3, L.SPEAR_FINISHER_IMPACT, L.SPEAR_FINISHER_DURATION]]:
		var en_impacto: Dictionary = arena.arma._swing_pose(paso[0], paso[1])
		var antes: Dictionary = arena.arma._swing_pose(paso[0], paso[1] * 0.5)
		check(is_equal_approx(float(en_impacto.extension), 1.0) and float(antes.extension) < 1.0 and is_zero_approx(float(arena.arma._swing_pose(paso[0], paso[2]).extension)) and float(en_impacto.alpha) == 0.0, "Lanza: la estocada %d llega entera en el impacto" % paso[0])
	check(float(arena.arma._swing_pose(3, L.SPEAR_FINISHER_IMPACT).body_lean) > float(arena.arma._swing_pose(1, L.SPEAR_FIRST_IMPACT).body_lean), "Lanza: el remate se lanza más que la primera estocada")
	foe.position = Vector2(330, 410)
	arena._start_attack(false)
	arena._advance_attack(L.SPEAR_FIRST_IMPACT)
	check(foe.hp == 200 - L.SPEAR_FIRST_DAMAGE, "Lanza: la estocada llega lejos")
	foe = _spear_setup(arena)
	foe.position = Vector2(265, 410)
	arena._start_attack(false)
	arena._advance_attack(L.SPEAR_FIRST_IMPACT)
	check(foe.hp == 200 - roundi(L.SPEAR_FIRST_DAMAGE * 0.6), "Lanza: de cerca, sin el filo, un 40 % menos")
	foe = _spear_setup(arena)
	var near: Dictionary = arena.enemies[1]
	near.position = Vector2(300, 410)
	foe.position = Vector2(340, 410)
	arena._start_attack(false)
	arena._advance_attack(L.SPEAR_FIRST_IMPACT)
	check(near.hp < 200 and foe.hp == 200, "Lanza: la estocada pega solo al primero")
	foe = _spear_setup(arena)
	near = arena.enemies[1]
	near.position = Vector2(300, 410)
	foe.position = Vector2(340, 410)
	arena._start_attack(false)
	arena.attack_riposte = true
	arena._advance_attack(L.SPEAR_FIRST_IMPACT)
	check(near.hp < 200 and foe.hp < 200, "Lanza: tras el parry atraviesa a todos")
	# Remate: dos estocadas que aciertan al primero; el de detrás no cuenta.
	foe = _spear_setup(arena)
	near = arena.enemies[1]
	near.position = Vector2(300, 410)
	foe.position = Vector2(340, 410)
	arena._start_attack(false)
	arena._advance_attack(L.SPEAR_FIRST_IMPACT)
	arena._advance_attack(L.SPEAR_FIRST_DURATION - L.SPEAR_FIRST_IMPACT - 0.05)
	_press(arena, "light")
	arena._advance_attack(0.05)
	check(arena.arma.light_combo_step == 2, "Lanza: segunda estocada encadenada")
	arena._advance_attack(L.SPEAR_SECOND_IMPACT)
	check(foe.hp == 200, "Lanza: el de detrás sigue intacto tras dos estocadas")
	arena._advance_attack(L.SPEAR_SECOND_DURATION - L.SPEAR_SECOND_IMPACT - 0.05)
	_press(arena, "light")
	arena._advance_attack(0.05)
	check(arena.arma.light_combo_step == 3, "Lanza: tercera estocada tras dos aciertos")
	var before: int = near.hp
	arena._advance_attack(L.SPEAR_FINISHER_IMPACT)
	check(before - near.hp == L.SPEAR_FINISHER_DAMAGE, "Lanza: el remate hace su daño")
	foe = _spear_setup(arena)
	foe.position = Vector2(370, 410)
	arena._start_attack(false)
	arena._advance_attack(L.SPEAR_FIRST_IMPACT)
	check(foe.hp == 200, "Lanza: sin Viento no llega a 130 px")
	foe = _spear_setup(arena)
	foe.position = Vector2(370, 410)
	arena.weapon_addons = ["wind"]
	arena._start_attack(false)
	arena._advance_attack(L.SPEAR_FIRST_IMPACT)
	check(foe.hp < 200, "Lanza: el Viento alarga la estocada")
	arena.weapon_addons = []
	check(A.excluded_upgrades("sword").find(arena.Upgrade.BREAKING_CUT) == -1, "Lanza: la espada conserva sus mejoras propias")
	check(A.excluded_upgrades("spear").has(arena.Upgrade.GALE_CUT) and A.excluded_upgrades("spear").has(arena.Upgrade.CRASH) and not A.excluded_upgrades("spear").has(arena.Upgrade.IMPULSE), "Lanza: sin Corte de vendaval ni mejoras del mazo, con las del combo")
	arena.enemies[1].position = Vector2(850, 417)
	arena.weapon = "sword"
	arena.restart()

## Cada estocada clava una punta; el pesado las arranca todas, estén donde estén.
func _test_spear_tips(arena) -> void:
	const L = preload("res://realtime/armas/lanza.gd")
	var foe := _spear_setup(arena)
	var far: Dictionary = arena.enemies[1]
	foe.position = Vector2(300, 410)
	far.position = Vector2(330, 410)
	for k in 7:
		arena.attack_time = 0.0
		arena.combat.stamina = 100.0
		arena._start_attack(false)
		arena._advance_attack(L.SPEAR_FIRST_IMPACT)
		foe.position = Vector2(300, 410)
		if k == 0:
			check(arena.arma.tips.keys() == [0] and arena.arma.tips[0].count == 1, "Puntas: la estocada clava una, solo al primero")
	check(arena.arma.tips[0].count == L.TIP_LIMIT, "Puntas: caben seis")
	arena.arma.step(L.TIP_TIME - 0.1)
	check(arena.arma.tips.has(0), "Puntas: duran")
	arena.arma.step(0.2)
	check(arena.arma.tips.is_empty(), "Puntas: caducan")
	# Con el pesado ya en el aire no caducan, y el golpe abre el suelo; sin puntas, no.
	arena.arma.on_hit(0)
	arena.arma.tips[0].time = 0.1
	arena.attack_time = 0.0
	arena.combat.stamina = 100.0
	arena.mace_wave = {}
	arena._start_attack(true)
	arena.arma.step(0.2)
	check(arena.arma.tips.has(0), "Puntas: con el pesado en el aire no caducan")
	arena._advance_attack(arena.HEAVY_IMPACT_TIME)
	check(arena.arma.tips.is_empty() and arena.arma._slam_upright() == 1.0 and arena.mace_wave.radius == L.SPEAR_HEAVY_REACH, "Puntas: arrancar planta la lanza y abre el suelo")
	arena.attack_time = 0.0
	arena.combat.stamina = 100.0
	arena.mace_wave = {}
	_spear_heavy(arena)
	check(arena.arma._slam_upright() == 0.0 and arena.mace_wave.is_empty(), "Puntas: sin ninguna, el pesado es el barrido de siempre")
	arena.attack_heavy = false
	# Arrancar: lejos, a dos a la vez, a través de una roca y por la mitad de estamina.
	foe.hp = 200
	far.hp = 10
	foe.position = Vector2(700, 200)
	far.position = Vector2(800, 450)
	foe.phase = "chase"
	arena.arma.on_hit(0)
	arena.arma.on_hit(0)
	arena.arma.on_hit(1)
	arena.arma.on_hit(1)
	arena.route_obstacles.append(Rect2(500, 100, 20, 400))
	arena.attack_time = 0.0
	arena.combat.stamina = 30.0
	arena.combat.charge = 0
	arena.combat.potions = 0
	_spear_heavy(arena)
	check(is_equal_approx(arena.combat.stamina, 5.0), "Puntas: con algo que arrancar, el pesado cuesta 25")
	check(foe.hp == 200 - 2 * L.TIP_DAMAGE and far.hp == 0 and arena.combat.defeated.has(1), "Puntas: arranca las de todos, estén donde estén")
	check(foe.phase == "chase" and foe.position == Vector2(700, 200), "Puntas: arrancar no empuja ni aturde")
	check(arena.arma.tips.is_empty() and arena.combat.charge == 1, "Puntas: se gastan y cuentan como un golpe")
	arena.route_obstacles.pop_back()
	foe = _spear_setup(arena)
	arena.combat.stamina = 30.0
	check(not arena._start_attack(true), "Puntas: sin ninguna, el pesado cuesta lo de siempre")
	arena.arma.on_hit(0)
	arena.restart()
	check(arena.arma.tips.is_empty(), "Puntas: reiniciar las quita")
	arena.weapon = "sword"
	arena.restart()


## El Guardián clava al bloquear; el Contraataque arranca con el parry.
func _test_spear_styles(arena) -> void:
	const L = preload("res://realtime/armas/lanza.gd")
	for caso in [["spear", true], ["spear", false], ["sword", true]]:
		var rival := _spear_setup(arena)
		arena.weapon = caso[0]
		arena.guardian_style = caso[1]
		arena.guarding = true
		rival.phase = "chase"
		rival.position = arena.player + Vector2(-40, 0)
		arena.aim = Vector2.RIGHT if caso[1] else Vector2.LEFT  # el Guardián, de espaldas
		arena._apply_enemy_hit(rival.position, Vector2.LEFT, 10, 20.0, false, rival)
		var puntas: Dictionary = arena.arma.tips if caso[0] == "spear" else {}
		check(puntas.get(0, {"count": 0}).count == (L.TIP_BLOCK if caso == ["spear", true] else 0), "Puntas: solo el Guardián con lanza clava al bloquear: %s" % [caso])
	var foe := _spear_setup(arena)
	arena.guardian_style = true
	arena.guarding = true
	foe.phase = "chase"
	arena._apply_enemy_hit(arena.player, Vector2.LEFT, 5, 5.0, true, {}, true)
	check(arena.arma.tips.is_empty(), "Puntas: un proyectil parado no clava")
	for k in 4:
		arena.combat.stamina = 100.0
		arena._apply_enemy_hit(foe.position, Vector2.LEFT, 10, 20.0, false, foe)
	check(arena.arma.tips[0].count == L.TIP_LIMIT, "Puntas: al bloquear también caben seis")
	arena.arma.tips.clear()
	arena.combat.stamina = 1.0
	arena._apply_enemy_hit(foe.position, Vector2.LEFT, 10, 20.0, false, foe)
	check(arena.combat.guard_break > 0.0 and arena.arma.tips[0].count == L.TIP_BLOCK, "Puntas: el golpe que rompe la guardia también clava")
	arena.guardian_style = false
	arena.guarding = false
	# Muro de viento: la bola devuelta clava a quien alcanza. La del Contraataque (Devolución), no.
	for guardian in [true, false]:
		foe = _spear_setup(arena)
		arena.guardian_style = guardian
		foe.position = Vector2(300, 410)
		arena.projectiles.append({"position": Vector2(290, 410), "direction": Vector2.RIGHT, "time": 1.0, "deflected": true})
		arena._step_projectiles(0.05)
		check(foe.hp < 200 and arena.arma.tips.get(0, {"count": 0}).count == (L.TIP_BLOCK if guardian else 0), "Puntas: la bola de Muro de viento clava; Guardián: %s" % guardian)
	arena.guardian_style = false
	# Contraataque: arranca las de todos, con el parry de un golpe y con el de un proyectil.
	for proyectil in [false, true]:
		foe = _spear_setup(arena)
		var far: Dictionary = arena.enemies[1]
		far.position = Vector2(800, 450)
		far.phase = "chase"
		foe.position = Vector2(300, 410)
		arena.counter_style = true
		arena.arma.tips[0] = {"count": 1, "time": 6.0}
		arena.arma.tips[1] = {"count": 3, "time": 6.0}
		arena.combat.charge = 0
		arena.combat.potions = 0
		arena.combat.mana = 0.0
		arena.parry_time = arena.PARRY_WINDOW
		arena._apply_enemy_hit(foe.position, Vector2.RIGHT, 10, 20.0, proyectil, {} if proyectil else foe, proyectil)
		check(foe.hp == 200 - L.TIP_DAMAGE and far.hp == 200 - 3 * L.TIP_DAMAGE and arena.arma.tips.is_empty(), "Puntas: el parry las arranca todas; proyectil: %s" % proyectil)
		check(far.phase == "chase" and not arena.arma.busy() and arena.combat.charge == 1 and arena.combat.mana == 12.0, "Puntas: el parry no aturde de lejos ni salta, y cuenta como un pesado")
	# Contraataque de brasas: arrancar con el parry deja una carga de fuego en cada uno; con el pesado, no.
	for caso in [["parry", true], ["pesado", true], ["parry", false]]:
		foe = _spear_upgrade_setup(arena, [arena.Upgrade.EMBER_HEAVY] if caso[1] else [])
		arena.counter_style = true
		arena.burns.clear()
		foe.hp = 200
		foe.position = Vector2(400, 410)
		arena.enemies[1].hp = 200
		arena.enemies[1].position = Vector2(800, 450)
		arena.arma.tips[0] = {"count": 1, "time": 6.0}
		arena.arma.tips[1] = {"count": 3, "time": 6.0}
		if caso[0] == "parry":
			arena.parry_time = arena.PARRY_WINDOW
			arena._apply_enemy_hit(foe.position, Vector2.RIGHT, 10, 20.0, false, foe)
		else:
			_spear_heavy(arena)
		var cargas: Array = [0, 1].map(func(i: int) -> int: return int(arena.burns.get(i, {"stacks": 0}).stacks))
		check(cargas == ([1, 1] if caso == ["parry", true] else [0, 0]), "Puntas: Contraataque de brasas quema al arrancar: %s %s" % [caso, cargas])
	arena.burns.clear()
	arena.run_progress = {}
	foe = _spear_setup(arena)
	foe.position = Vector2(300, 410)
	arena.counter_style = true
	arena.parry_time = arena.PARRY_WINDOW
	arena._apply_enemy_hit(foe.position, Vector2.RIGHT, 10, 20.0, false, foe)
	# La réplica sale igual y vuelve a clavar.
	arena._start_attack(false)
	check(arena.attack_riposte, "Puntas: tras arrancar queda la réplica")
	arena.attack_direction = Vector2.RIGHT
	arena._advance_attack(L.SPEAR_FIRST_IMPACT)
	check(arena.arma.tips.has(0), "Puntas: la réplica vuelve a clavar")
	# Si el que ataca muere al arrancar, queda derrotado y sin réplica pendiente contra él.
	foe = _spear_setup(arena)
	arena.counter_style = true
	foe.hp = 10
	arena.arma.tips[0] = {"count": 2, "time": 6.0}
	arena.parry_time = arena.PARRY_WINDOW
	arena._apply_enemy_hit(foe.position, Vector2.RIGHT, 10, 20.0, false, foe)
	check(foe.hp == 0 and arena.combat.defeated.has(0), "Puntas: el parry puede derrotar al que ataca")
	foe = _spear_setup(arena)
	arena.counter_style = true
	arena.combat.charge = 0
	arena.parry_time = arena.PARRY_WINDOW
	arena._apply_enemy_hit(foe.position, Vector2.RIGHT, 10, 20.0, false, foe)
	check(foe.hp == 200 and arena.combat.charge == 0 and arena.arma.tips.is_empty(), "Puntas: sin ninguna, el parry es el de siempre")
	arena.counter_style = false
	arena.enemies[1].position = Vector2(850, 417)
	arena.weapon = "sword"
	arena.restart()


func _spear_upgrade_setup(arena, choices: Array) -> Dictionary:
	var foe := _spear_setup(arena)
	arena.run_progress = arena.RunProgress.fresh()
	arena.run_progress.choices = choices
	arena.route_obstacles.clear()
	foe.phase = "chase"
	return foe

func _spear_stab(arena, impact: float, duration: float, chain: bool) -> void:
	arena._advance_attack(impact)
	if chain:
		arena._advance_attack(duration - impact - 0.05)
		_press(arena, "light")
		arena._advance_attack(0.05)

func _test_spear_upgrades(arena) -> void:
	const L = preload("res://realtime/armas/lanza.gd")
	var U = arena.Upgrade
	# Punta certera: +3 en el último tercio del alcance, no más cerca.
	for caso in [[330.0, U.SPEAR_TIP_DAMAGE], [300.0, 0]]:
		var foe := _spear_upgrade_setup(arena, [U.SPEAR_TIP])
		foe.position = Vector2(caso[0], 410)
		arena._start_attack(false)
		arena._advance_attack(L.SPEAR_FIRST_IMPACT)
		check(200 - foe.hp == L.SPEAR_FIRST_DAMAGE + caso[1], "Punta certera: a %d px hace +%d" % [int(caso[0]) - 240, caso[1]])
		check(arena.impact_sparks.any(func(c: Dictionary) -> bool: return c.get("tip", false)) == (caso[1] > 0), "Punta certera: el aviso sale solo si la punta acierta (%d px)" % [int(caso[0]) - 240])
	# Atravesar: solo el remate alcanza al de detrás.
	var foe := _spear_upgrade_setup(arena, [U.PIERCE])
	var near: Dictionary = arena.enemies[1]
	near.position = Vector2(300, 410)
	foe.position = Vector2(340, 410)
	arena._start_attack(false)
	_spear_stab(arena, L.SPEAR_FIRST_IMPACT, L.SPEAR_FIRST_DURATION, true)
	_spear_stab(arena, L.SPEAR_SECOND_IMPACT, L.SPEAR_SECOND_DURATION, true)
	check(foe.hp == 200 and arena.arma.light_combo_step == 3, "Atravesar: las dos primeras estocadas siguen pegando solo al primero")
	arena._advance_attack(L.SPEAR_FINISHER_IMPACT)
	check(foe.hp == 200 - L.SPEAR_FINISHER_DAMAGE, "Atravesar: el remate alcanza al de detrás")
	# Lanza y parada: aparta al atacante hasta la punta; con espada o ante un proyectil, no.
	for caso in [["spear", false], ["sword", false], ["spear", true]]:
		foe = _spear_upgrade_setup(arena, [U.SPEAR_PARRY])
		arena.weapon = caso[0]
		arena.counter_style = true
		arena.parry_time = 0.2
		foe.position = Vector2(260, 410)
		arena._try_parry(foe, caso[1])
		var lejos: float = arena.player.distance_to(foe.position)
		var debe: bool = caso[0] == "spear" and not caso[1]
		check(absf(lejos - L.SPEAR_HOLD_DISTANCE) < 1.0 if debe else is_equal_approx(lejos, 20.0), "Lanza y parada: %s%s" % [caso[0], " con proyectil" if caso[1] else ""])
	# Parada a la punta: con las dos, la réplica de cerca cuenta como punta.
	for elegidas in [[U.SPEAR_PARRY, U.SPEAR_TIP], [U.SPEAR_TIP]]:
		foe = _spear_upgrade_setup(arena, elegidas)
		foe.position = Vector2(280, 410)
		arena._start_attack(false)
		arena.attack_riposte = true
		arena._advance_attack(L.SPEAR_FIRST_IMPACT)
		var extra: int = U.SPEAR_TIP_DAMAGE if elegidas.size() == 2 else 0
		check(200 - foe.hp == arena.RIPOSTE_DAMAGE + extra, "Parada a la punta: réplica de cerca +%d" % extra)
	# Réplica con la lanza: lleva a Caelan a la distancia de la punta, también hacia atrás.
	for inicio in [260.0, 340.0]:
		foe = _spear_upgrade_setup(arena, [])
		foe.position = Vector2(inicio, 410)
		arena._start_attack(false)
		arena.attack_riposte = true
		arena.riposte_target = 0
		arena._advance_attack(L.SPEAR_FIRST_IMPACT)
		check(absf(arena.player.x - (inicio - L.SPEAR_RIPOSTE_DISTANCE)) < 1.0 and foe.hp < 200, "Réplica con lanza desde %d px: queda a la punta (x %.0f) y pega" % [int(inicio) - 240, arena.player.x])
	arena.counter_style = false
	arena.enemies[1].position = Vector2(850, 417)
	arena.weapon = "sword"
	arena.run_progress = {}
	arena.restart()

## Deja pasar el tiempo en cuadros cortos, como el juego: primero la entrada, luego el golpe.
func _pass_time(arena, seconds: float) -> void:
	while seconds > 0.00001:
		var dt := minf(seconds, 0.005)
		arena._buffered_attack_step(dt)
		arena._advance_attack(dt)
		seconds -= dt

func _tap_light(arena) -> void:
	arena._queue_attack("light")
	arena._buffered_attack_step(0.001)

func _test_combo_grace(arena) -> void:
	for arma in ["sword", "mace", "spear"]:
		# Pulsar un poco tarde sigue el combo; demasiado tarde empieza otro.
		for caso in [[0.10, 2], [0.20, 1]]:
			_combo_setup(arena)
			arena.weapon = arma
			arena.combat.stamina = arena.combat.STAMINA_MAX
			_tap_light(arena)
			_pass_time(arena, arena.attack_duration)
			check(arena.attack_time == 0.0 and arena.arma.light_combo_step == 0, "Combo tardío: %s, el primero ha terminado" % arma)
			_pass_time(arena, caso[0])
			_tap_light(arena)
			check(arena.arma.light_combo_step == caso[1], "Combo tardío: %s a %.2f s da el golpe %d" % [arma, caso[0], caso[1]])
		# Reiniciar o cambiar de sala olvida el combo.
		_combo_setup(arena)
		arena.weapon = arma
		_tap_light(arena)
		_pass_time(arena, arena.attack_duration)
		arena.restart()
		arena.weapon = arma
		_tap_light(arena)
		check(arena.arma.light_combo_step == 1, "Combo tardío: %s empieza de cero tras reiniciar" % arma)
	# Remate: vale pulsar tarde, y también antes de que impacte el segundo, si luego acierta.
	for arma in ["sword", "spear"]:
		for caso in [["tarde", true, 3], ["pronto", true, 3], ["pronto", false, 0]]:
			var foe := _combo_setup(arena)
			arena.weapon = arma
			arena.route_obstacles.clear()
			arena.combat.stamina = arena.combat.STAMINA_MAX
			foe.phase = "stun"
			foe.time = 9.0
			_tap_light(arena)
			_pass_time(arena, arena.attack_impact)
			_tap_light(arena)
			_pass_time(arena, arena.attack_time)
			check(arena.arma.light_combo_step == 2, "Remate %s: %s llega al segundo" % [caso[0], arma])
			foe.position = arena.player + Vector2(55, 0) if caso[1] else Vector2(850, 500)
			if caso[0] == "pronto":
				_pass_time(arena, 0.02)
				_tap_light(arena)
				_pass_time(arena, arena.attack_impact - 0.02)
				_pass_time(arena, arena.attack_time)
			else:
				_pass_time(arena, arena.attack_duration)
				_pass_time(arena, 0.10)
				_tap_light(arena)
			check(arena.arma.light_combo_step == caso[2], "Remate %s: %s %s" % [caso[0], arma, "sale" if caso[2] == 3 else "no sale si el segundo falla"])
	# Pesado: la espada también encadena el segundo un poco tarde; la lanza sigue sin segundo pesado.
	for caso in [["sword", 2], ["spear", 1]]:
		_combo_setup(arena)
		arena.weapon = caso[0]
		arena.combat.stamina = arena.combat.STAMINA_MAX
		arena._start_attack(true)
		_pass_time(arena, arena.attack_duration)
		_pass_time(arena, 0.10)
		arena.arma.cancel()  # la lanza: fin del salto atrás
		arena.combat.stamina = arena.combat.STAMINA_MAX
		arena._queue_attack("heavy")
		arena._buffered_attack_step(0.001)
		check(arena.arma.heavy_combo_step == caso[1], "Pesado tardío: %s da el golpe %d" % caso)
	arena.enemies[1].position = Vector2(850, 417)
	arena.weapon = "sword"
	arena.restart()

func _test_breaking_cut(arena) -> void:
	# Corte de ruptura: el segundo ligero de la espada, la tercera estocada de la lanza.
	const L = preload("res://realtime/armas/lanza.gd")
	var foe := _combo_setup(arena)
	arena.run_upgrade = arena.Upgrade.BREAKING_CUT
	foe.phase = "tell"
	foe.time = 9.0
	arena._start_attack(false)
	arena._advance_attack(0.11)
	_press(arena, "light")
	arena._advance_attack(0.18)
	arena._advance_attack(arena.arma.COMBO_SECOND_IMPACT)
	check(foe.phase == "stun", "Corte de ruptura: con la espada interrumpe en el segundo ligero")
	foe = _spear_setup(arena)
	arena.run_upgrade = arena.Upgrade.BREAKING_CUT
	foe.position = Vector2(330, 410)
	foe.phase = "tell"
	foe.time = 9.0
	arena._start_attack(false)
	arena._advance_attack(L.SPEAR_FIRST_IMPACT)
	arena._advance_attack(L.SPEAR_FIRST_DURATION - L.SPEAR_FIRST_IMPACT - 0.05)
	_press(arena, "light")
	arena._advance_attack(0.05)
	arena._advance_attack(L.SPEAR_SECOND_IMPACT)
	check(foe.phase == "tell", "Corte de ruptura: con la lanza la segunda estocada aún no interrumpe")
	arena._advance_attack(L.SPEAR_SECOND_DURATION - L.SPEAR_SECOND_IMPACT - 0.05)
	_press(arena, "light")
	arena._advance_attack(0.05)
	arena._advance_attack(L.SPEAR_FINISHER_IMPACT)
	check(foe.phase == "stun", "Corte de ruptura: con la lanza interrumpe en la tercera estocada")
	arena.run_upgrade = ""
	# Impulso y Corte y parada: con la lanza, también la tercera estocada.
	foe = _spear_setup(arena)
	arena.run_upgrade = arena.Upgrade.IMPULSE
	arena.counter_style = true
	arena.run_progress = {"choices": [arena.Upgrade.CUT_AND_PARRY], "v": 99, "xp": 0}
	foe.position = Vector2(330, 410)
	arena._start_attack(false)
	arena._advance_attack(L.SPEAR_FIRST_IMPACT)
	arena._advance_attack(L.SPEAR_FIRST_DURATION - L.SPEAR_FIRST_IMPACT - 0.05)
	_press(arena, "light")
	arena._advance_attack(0.05)
	arena._advance_attack(L.SPEAR_SECOND_IMPACT)
	check(not arena._upgrade_is_charged(arena.Upgrade.IMPULSE), "Impulso: con la lanza la segunda estocada no lo carga")
	check(not arena._start_parry(), "Corte y parada: con la lanza la segunda estocada no se corta")
	arena._advance_attack(L.SPEAR_SECOND_DURATION - L.SPEAR_SECOND_IMPACT - 0.05)
	_press(arena, "light")
	arena._advance_attack(0.05)
	arena._advance_attack(L.SPEAR_FINISHER_IMPACT)
	check(arena._upgrade_is_charged(arena.Upgrade.IMPULSE), "Impulso: con la lanza lo carga la tercera estocada")
	check(arena._start_parry(), "Corte y parada: con la lanza se corta la tercera estocada")
	arena.counter_style = false
	arena.run_progress = {}
	arena.enemies[1].position = Vector2(850, 417)
	arena.weapon = "sword"
	arena.restart()

func _spear_heavy(arena) -> void:
	# Pulsa el pesado y deja pasar el impacto.
	arena._start_attack(true)
	arena._advance_attack(arena.HEAVY_IMPACT_TIME)

func _test_spear_heavy(arena) -> void:
	const L = preload("res://realtime/armas/lanza.gd")
	var behind := _spear_setup(arena)
	behind.position = Vector2(215, 410)
	behind.phase = "recover"
	var far: Dictionary = arena.enemies[1]
	far.position = Vector2(320, 410)
	_spear_heavy(arena)
	check(behind.hp == 200 - L.SPEAR_HEAVY_DAMAGE and far.hp == 200, "Lanza: el pesado barre solo lo pegado")
	check(arena.arma.busy(), "Lanza: tras el pesado empieza el salto")
	arena.arma.step(L.SPEAR_HOP_TIME)
	check(absf(arena.player.x - (240.0 - L.SPEAR_HOP_DISTANCE)) < 1.0 and is_equal_approx(arena.player.y, 410.0), "Lanza: tras el pesado salta hacia atrás")
	check(not arena.arma.busy() and arena.combat.invulnerable == 0.0, "Lanza: el salto acaba y no da invulnerabilidad")
	arena._advance_attack(0.69 - arena.HEAVY_IMPACT_TIME - 0.1)
	_press(arena, "heavy")
	arena._advance_attack(0.1)
	check(arena.arma.heavy_combo_step != 2, "Lanza: no hay segundo pesado")
	# Contra el borde: el salto se queda dentro.
	_spear_setup(arena)
	arena.player = Vector2(arena.FIELD.position.x + 20.0, 410)
	_spear_heavy(arena)
	arena.arma.step(L.SPEAR_HOP_TIME)
	check(arena.FIELD.grow(-arena.PLAYER_RADIUS).has_point(arena.player), "Lanza: el salto no atraviesa el borde")
	# Cortado a la mitad: no termina después.
	_spear_setup(arena)
	_spear_heavy(arena)
	arena.arma.step(L.SPEAR_HOP_TIME * 0.5)
	arena.arma.cancel()
	var quieto: Vector2 = arena.player
	arena.arma.step(0.2)
	check(arena.player == quieto and not arena.arma.busy(), "Lanza: el salto se corta al cancelar")
	# Guardián: parar cuesta más que con la espada y menos que con el mazo.
	var foe := _spear_setup(arena)
	arena.guardian_style = true
	arena.guarding = true
	foe.phase = "chase"
	foe.position = arena.player + Vector2.DOWN * 100.0
	var before: float = arena.combat.stamina
	arena._apply_enemy_hit(arena.player + Vector2(-40, 0), Vector2.LEFT, 10, 20.0)
	check(is_equal_approx(before - arena.combat.stamina, 20.0 * L.SPEAR_GUARD_COST_RATIO * 0.6), "Guardián con lanza: parar cuesta una estamina media")
	# Una embestida parada: la punta la detiene a su distancia.
	foe = _spear_setup(arena)
	arena.guardian_style = true
	arena.guarding = true
	foe.phase = "ram_charge"
	foe.position = arena.player + Vector2(20, 0)
	arena._apply_enemy_hit(foe.position, Vector2.RIGHT, 10, 20.0, true, foe)
	check(arena.player.distance_to(foe.position) >= L.SPEAR_HOLD_DISTANCE - 1.0 and foe.phase == "stun", "Guardián con lanza: la punta detiene una carga")
	# Un salto que aterriza encima: también lo detiene.
	foe = _spear_setup(arena)
	arena.guardian_style = true
	arena.guarding = true
	foe.phase = "recover"
	foe.position = arena.player + Vector2(20, 0)
	foe.from = arena.player + Vector2(90, 0)
	arena._enemy_impact(0)
	check(arena.player.distance_to(foe.position) >= L.SPEAR_HOLD_DISTANCE - 1.0 and foe.phase == "stun", "Guardián con lanza: la punta detiene un salto")
	# Un golpe que no es salto ni carga: el enemigo se queda donde está.
	foe = _spear_setup(arena)
	arena.guardian_style = true
	arena.guarding = true
	foe.phase = "chase"
	foe.position = arena.player + Vector2(20, 0)
	var antes: Vector2 = foe.position
	arena._apply_enemy_hit(foe.position, Vector2.RIGHT, 10, 20.0, false, foe)
	check(foe.position == antes, "Guardián con lanza: solo detiene saltos y cargas")
	arena.guardian_style = false
	arena.guarding = false
	arena.enemies[1].position = Vector2(850, 417)
	arena.weapon = "sword"
	arena.restart()

func _test_weapon_switch(arena) -> void:
	# Cambiar de arma deja la nueva limpia: sin restos del combo de la anterior.
	var foe := _combo_setup(arena)
	arena.weapon = "sword"
	arena._start_attack(false)
	arena._advance_attack(0.095)
	arena._advance_attack(0.28 - 0.095 - 0.1)
	_press(arena, "light")
	check(arena.arma.combo_queued, "Cambio de arma: la espada tenía un ligero en cola")
	arena.weapon = "mace"
	check(arena.arma.light_combo_step == 0 and not arena.arma.combo_queued, "Cambio de arma: el mazo empieza sin combo")
	check(arena.arma.get_script() == preload("res://realtime/armas/armas.gd").SCRIPTS["mace"], "Cambio de arma: el arma es la del registro")
	arena.restart()
	Input.action_press("heavy")
	arena.arma.begin(true)
	arena.arma.step(0.4)
	arena.arma.mace_stored_charge = 0.5
	arena.weapon = "sword"
	arena.weapon = "mace"
	Input.action_release("heavy")
	check(arena.arma.mace_charge() == 0.0 and arena.arma.mace_stored_charge == 0.0 and not arena.arma.busy(), "Cambio de arma: el mazo vuelve sin carga")
	arena.weapon = "sword"
	arena.restart()

func _mace_slam(arena, held: float) -> Dictionary:
	# Pulsa el pesado, lo mantiene `held` segundos, lo suelta y deja pasar el impacto.
	var foe := _combo_setup(arena)
	arena.weapon = "mace"
	foe.phase = "chase"
	Input.action_press("heavy")
	_press(arena, "heavy")
	if held > 0.0:
		arena.arma._mace_charge_step(held)
	Input.action_release("heavy")
	arena.arma._mace_charge_step(0.01)
	arena._advance_attack(arena.HEAVY_IMPACT_TIME)
	return foe

func _test_mace_charge(arena) -> void:
	# Pulsado: onda pequeña en todas direcciones, también detrás.
	var foe := _combo_setup(arena)
	arena.weapon = "mace"
	foe.phase = "chase"
	foe.position = arena.player + Vector2.LEFT * 60.0
	arena.enemies[1].position = arena.player + Vector2.UP * 100.0
	arena.enemies[1].hp = 200
	var before: float = arena.combat.stamina
	Input.action_press("heavy")
	_press(arena, "heavy")
	check(arena.arma.mace_charging and arena.attack_time == 0.0, "Mazo: el pesado empieza a cargar en vez de salir")
	check(is_equal_approx(before - arena.combat.stamina, 50.0 * Mazo.MACE_STAMINA_RATIO), "Mazo: la estamina se paga al empezar a cargar")
	var paid: float = arena.combat.stamina
	Input.action_release("heavy")
	arena.arma._mace_charge_step(0.01)
	check(not arena.arma.mace_charging and arena.attack_heavy and arena.attack_time > 0.0, "Mazo: al soltar sale el golpe")
	check(arena.combat.stamina == paid, "Mazo: soltar no vuelve a cobrar")
	arena._advance_attack(arena.HEAVY_IMPACT_TIME)
	check(foe.hp == 200 - arena.arma.mace_slam_damage(Mazo.MACE_SLAM_DAMAGE_MIN, 60.0, Mazo.MACE_SLAM_RADIUS_MIN), "Mazo: el pesado pulsado golpea detrás")
	check(foe.phase == "stun" and is_equal_approx(foe.time, Mazo.MACE_SLAM_STUN_MIN), "Mazo: el pesado pulsado aturde poco")
	check(arena.enemies[1].hp == 200, "Mazo: el pesado pulsado no llega lejos")
	# Cargado del todo: doble radio, más daño y aturdimiento.
	foe = _combo_setup(arena)
	arena.weapon = "mace"
	foe.phase = "chase"
	foe.position = arena.player + Vector2.DOWN * 100.0
	Input.action_press("heavy")
	_press(arena, "heavy")
	arena.arma._mace_charge_step(Mazo.MACE_CHARGE_FULL)
	check(is_equal_approx(arena.arma.mace_charge(), 1.0), "Mazo: la carga se completa a los 0,8 s")
	Input.action_release("heavy")
	arena.arma._mace_charge_step(0.01)
	arena._advance_attack(arena.HEAVY_IMPACT_TIME)
	check(foe.hp == 200 - arena.arma.mace_slam_damage(Mazo.MACE_SLAM_DAMAGE_MAX, 100.0, Mazo.MACE_SLAM_RADIUS_MAX), "Mazo: el pesado cargado llega más lejos, con menos daño en el borde")
	check(foe.phase == "stun" and is_equal_approx(foe.time, Mazo.MACE_SLAM_STUN_MAX), "Mazo: el pesado cargado aturde más")
	# A medias: interpolado.
	foe = _mace_slam(arena, 0.4)
	check(foe.hp == 200 - arena.arma.mace_slam_damage(40, 55.0, lerpf(Mazo.MACE_SLAM_RADIUS_MIN, Mazo.MACE_SLAM_RADIUS_MAX, 0.5)), "Mazo: media carga, medio camino de daño")
	# Límite: sin soltar, el golpe sale solo con carga completa.
	foe = _combo_setup(arena)
	arena.weapon = "mace"
	Input.action_press("heavy")
	_press(arena, "heavy")
	arena.arma._mace_charge_step(Mazo.MACE_CHARGE_FULL)
	arena.arma._mace_charge_step(Mazo.MACE_CHARGE_HOLD - 0.05)
	check(arena.arma.mace_charging, "Mazo: se puede mantener un rato con la carga llena")
	arena.arma._mace_charge_step(0.1)
	check(not arena.arma.mace_charging and arena.attack_time > 0.0 and is_equal_approx(arena.attack_charge, 1.0), "Mazo: pasado el límite, el golpe sale solo")
	arena._advance_attack(arena.HEAVY_IMPACT_TIME)
	check(foe.hp == 200 - arena.arma.mace_slam_damage(Mazo.MACE_SLAM_DAMAGE_MAX, 55.0, Mazo.MACE_SLAM_RADIUS_MAX), "Mazo: el golpe automático sale con todo")
	# El daño cae con la distancia: entero en el centro, la mitad en el borde.
	check(arena.arma.mace_slam_damage(50, 0.0, 110.0) == 50 and arena.arma.mace_slam_damage(50, 110.0, 110.0) == 5 and arena.arma.mace_slam_damage(50, 55.0, 110.0) == 28, "Mazo: el daño cae del 100 % en el centro al 10 % en el borde")
	foe = _combo_setup(arena)
	arena.weapon = "mace"
	foe.phase = "chase"
	foe.position = arena.player + Vector2.RIGHT * 30.0
	var far: Dictionary = arena.enemies[1]
	far.hp = 200
	far.phase = "chase"
	far.position = arena.player + Vector2.LEFT * 105.0
	Input.action_press("heavy")
	_press(arena, "heavy")
	arena.arma._mace_charge_step(Mazo.MACE_CHARGE_FULL)
	Input.action_release("heavy")
	arena.arma._mace_charge_step(0.01)
	arena._advance_attack(arena.HEAVY_IMPACT_TIME)
	check(200 - foe.hp > 200 - far.hp and far.hp < 200, "Mazo: el de cerca recibe más que el del borde")
	check(far.phase == "stun" and is_equal_approx(far.time, Mazo.MACE_SLAM_STUN_MAX), "Mazo: el del borde queda aturdido igual")
	Input.action_release("heavy")
	# Mientras carga: sin guardia y paso lento.
	foe = _combo_setup(arena)
	arena.weapon = "mace"
	foe.position = Vector2(850, 300)
	arena.set_physics_process(true)
	Input.action_press("heavy")
	_press(arena, "heavy")
	Input.action_press("guard")
	Input.action_press("move_down")
	var start: Vector2 = arena.player
	arena._physics_process(0.05)
	check(not arena.guarding, "Mazo: no se bloquea mientras carga")
	check(absf(arena.player.distance_to(start) - arena.PLAYER_SPEED * Mazo.MACE_CHARGE_PACE * 0.05) < 0.5, "Mazo: mientras carga se anda despacio")
	arena._update_caelan_visual()
	check(String(arena.caelan_view.sprite.animation).begins_with("mace_heavy") and arena.caelan_view.sprite.frame == 2, "Mazo: mientras carga, Caelan lo sostiene en alto")
	Input.action_release("guard")
	Input.action_release("move_down")
	# Romper la guardia o perder cancela sin golpe ni devolución.
	arena.combat.guard_break = 1.0
	var left: float = arena.combat.stamina
	arena.arma._mace_charge_step(0.01)
	check(not arena.arma.mace_charging and arena.attack_time == 0.0 and arena.combat.stamina == left, "Mazo: romper la guardia cancela la carga sin golpe")
	arena.combat.guard_break = 0.0
	_press(arena, "heavy")
	arena.restart()
	check(not arena.arma.mace_charging, "Mazo: reiniciar deja el mazo sin carga")
	Input.action_release("heavy")
	arena.set_physics_process(false)
	# Pausar a mitad de carga la cancela y devuelve la estamina: al volver no sale nada.
	_combo_setup(arena)
	arena.weapon = "mace"
	var full: float = arena.combat.stamina
	Input.action_press("heavy")
	_press(arena, "heavy")
	arena.paused = true
	arena._physics_process(0.05)
	arena.paused = false
	Input.action_release("heavy")
	arena._physics_process(0.01)
	check(not arena.arma.mace_charging and arena.attack_time == 0.0 and arena.combat.stamina == full, "Mazo: pausar cancela la carga sin golpe")
	# Con espada, el pesado sigue saliendo al pulsar.
	_combo_setup(arena)
	arena.weapon = "sword"
	_press(arena, "heavy")
	check(arena.attack_time > 0.0 and not arena.arma.busy(), "Espada: el pesado sale al instante")

func _test_mace_runes(arena) -> void:
	# Viento: el segundo ligero empuja el doble y el mazo nunca lanza el Corte de vendaval.
	var foe := _combo_setup(arena)
	arena.weapon = "mace"
	arena.weapon_addons = ["wind"]
	check(not arena._level_upgrade(arena.Upgrade.GALE_CUT), "Viento en el mazo: no da el Corte de vendaval")
	arena._start_attack(false)
	arena._advance_attack(Mazo.MACE_LIGHT_FIRST_IMPACT)
	check(foe.position.x - 295.0 < 1.0, "Viento en el mazo: el mazazo no empuja")
	var after_first: float = foe.position.x
	arena._advance_attack(Mazo.MACE_LIGHT_FIRST_DURATION - Mazo.MACE_LIGHT_FIRST_IMPACT - 0.1)
	_press(arena, "light")
	arena._advance_attack(0.11)
	arena._advance_attack(Mazo.MACE_LIGHT_SECOND_IMPACT)
	check(foe.position.x - after_first >= 2.0 * Mazo.MACE_PUSH_SECOND - 1.0, "Viento en el mazo: el segundo ligero empuja el doble")
	# Fuego: solo la carga completa quema, y deja dos cargas.
	arena.weapon_addons = ["fire"]
	foe = _mace_slam(arena, Mazo.MACE_CHARGE_FULL)
	check(arena.burns.has(0) and int(arena.burns[0].stacks) == 2, "Fuego en el mazo: el pesado cargado deja dos cargas")
	arena.weapon_addons = ["fire"]
	foe = _mace_slam(arena, Mazo.MACE_CHARGE_FULL * 0.5)
	check(not arena.burns.has(0), "Fuego en el mazo: sin carga completa no quema")
	arena.weapon = "sword"
	arena.weapon_addons = ["wind"]
	check(arena._level_upgrade(arena.Upgrade.GALE_CUT), "Viento en la espada: sigue dando el vendaval")
	arena.weapon_addons = []

func _test_mace_styles(arena) -> void:
	# Base: el mismo bloqueo frontal que la espada.
	var foe := _combo_setup(arena)
	arena.weapon = "mace"
	arena.guarding = true
	var hp: int = arena.combat.hp
	arena._apply_enemy_hit(arena.player + Vector2(40, 0), Vector2.RIGHT, 10, 20.0)
	check(hp - arena.combat.hp == 4, "Mazo: el bloqueo base deja pasar el 40 %")
	# Guardián: cada golpe parado cuesta más y carga el pesado.
	foe = _combo_setup(arena)
	arena.weapon = "mace"
	arena.guardian_style = true
	arena.guarding = true
	foe.phase = "chase"
	foe.position = arena.player + Vector2.DOWN * 100.0
	var before: float = arena.combat.stamina
	arena._apply_enemy_hit(arena.player + Vector2(-40, 0), Vector2.LEFT, 10, 20.0)
	check(is_equal_approx(before - arena.combat.stamina, 20.0 * Mazo.MACE_GUARD_COST_RATIO * 0.6), "Guardián con mazo: parar cuesta más estamina")
	check(is_equal_approx(arena.arma.mace_stored_charge, 1.0 / 3.0), "Guardián con mazo: un golpe parado suma un tercio")
	arena._apply_enemy_hit(arena.player + Vector2(-40, 0), Vector2.LEFT, 10, 20.0)
	arena._apply_enemy_hit(arena.player + Vector2(-40, 0), Vector2.LEFT, 10, 20.0)
	check(is_equal_approx(arena.arma.mace_stored_charge, 1.0), "Guardián con mazo: tres golpes parados llenan la carga")
	arena.guarding = false
	arena.combat.stamina = arena.Combat.STAMINA_MAX
	foe.position = arena.player + Vector2.DOWN * 60.0  # los golpes parados lo han movido
	Input.action_press("heavy")
	_press(arena, "heavy")
	Input.action_release("heavy")
	arena.arma._mace_charge_step(0.01)
	var at: float = foe.position.distance_to(arena.player)
	arena._advance_attack(arena.HEAVY_IMPACT_TIME)
	check(foe.hp == 200 - arena.arma.mace_slam_damage(Mazo.MACE_SLAM_DAMAGE_MAX, at, Mazo.MACE_SLAM_RADIUS_MAX), "Guardián con mazo: el pesado sale con la carga guardada")
	check(arena.arma.mace_stored_charge == 0.0, "Guardián con mazo: la carga guardada se gasta")
	_combo_setup(arena)
	arena.guarding = true
	arena._apply_enemy_hit(arena.player + Vector2(-40, 0), Vector2.LEFT, 10, 20.0)
	arena.guarding = false
	Input.action_press("heavy")
	_press(arena, "heavy")
	arena.arma._mace_charge_step(0.4)
	check(is_equal_approx(arena.arma.mace_charge(), 1.0 / 3.0 + 0.5), "Guardián con mazo: mantener sigue cargando desde lo guardado")
	Input.action_release("heavy")
	arena.arma._cancel_mace_charge()
	arena.arma.mace_stored_charge = 0.5
	arena.restart()
	check(arena.arma.mace_stored_charge == 0.0, "Guardián con mazo: reiniciar pierde la carga guardada")
	arena.guardian_style = false
	# Contraataque: tras un parry, el pesado sale cargado al instante.
	_combo_setup(arena)
	arena.weapon = "mace"
	arena.counter_style = true
	arena.parry_followup = 0.4
	Input.action_press("heavy")
	_press(arena, "heavy")
	Input.action_release("heavy")
	check(not arena.arma.mace_charging and arena.attack_time > 0.0 and arena.attack_charge == 1.0, "Contraataque con mazo: tras el parry el pesado sale cargado al instante")
	arena._advance_attack(arena.attack_time)
	arena.combat.stamina = arena.Combat.STAMINA_MAX
	check(arena._start_attack(false), "Contraataque con mazo: sale un ligero")
	check(not arena._start_parry(), "Contraataque con mazo: no se cancela un ataque con el parry")
	arena.counter_style = false
	arena.weapon = "sword"

func _test_sword_combo(arena) -> void:
	# Remate: tras dos ligeros acertados, una pulsación en la ventana final del segundo.
	var foe := _combo_setup(arena)
	arena._start_attack(false)
	arena._advance_attack(0.11)
	_press(arena, "light")
	arena._advance_attack(0.18)
	arena._advance_attack(arena.arma.COMBO_SECOND_IMPACT)
	check(foe.hp == 200 - 12 - 15, "Combo: los dos primeros ligeros aciertan")
	arena._advance_attack(arena.arma.COMBO_SECOND_DURATION - arena.arma.COMBO_SECOND_IMPACT - 0.1)
	_press(arena, "light")
	check(arena.arma.combo_queued, "Remate: la pulsación en la ventana del segundo queda encadenada")
	arena._advance_attack(0.1)
	check(arena.arma.light_combo_step == 3 and arena.arma.swing_step() == 3, "Remate: sale el tercer ligero")
	arena._advance_attack(arena.arma.FINISHER_IMPACT)
	check(foe.hp == 200 - 12 - 15 - arena.arma.FINISHER_DAMAGE, "Remate: hace su daño")
	arena._advance_attack(arena.arma.FINISHER_DURATION)
	check(arena.arma.light_combo_step == 0 and arena.attack_time == 0.0, "Remate: el combo termina tras el tercero")

	# Si el primero falla, no hay remate.
	foe = _combo_setup(arena)
	foe.position = Vector2(600, 410)
	arena._start_attack(false)
	arena._advance_attack(0.11)
	_press(arena, "light")
	arena._advance_attack(0.18)
	foe.position = Vector2(295, 410)
	arena._advance_attack(arena.arma.COMBO_SECOND_IMPACT)
	check(foe.hp == 200 - 15, "Combo: el primero falla y el segundo acierta")
	arena._advance_attack(arena.arma.COMBO_SECOND_DURATION - arena.arma.COMBO_SECOND_IMPACT - 0.1)
	_press(arena, "light")
	arena._advance_attack(0.1)
	check(arena.arma.light_combo_step == 0 and arena.attack_time == 0.0 and not arena.arma.combo_queued, "Remate: sin los dos aciertos no sale ni encola otro ligero")

	# Pesado en dos tiempos.
	foe = _combo_setup(arena)
	arena._start_attack(true)
	check(arena.arma.heavy_combo_step == 1 and arena.arma.swing_step() == 0, "Pesado: primer tiempo")
	_press(arena, "light")
	arena._advance_attack(0.69 - 0.1)
	check(not arena.arma.heavy_queued, "Pesado: pulsar ligero no encadena el segundo pesado")
	arena.pending_attack = ""
	check(foe.hp == 200 - arena.arma.HEAVY_DAMAGE, "Pesado: el primero acierta")
	var estamina: float = arena.combat.stamina
	_press(arena, "heavy")
	check(arena.arma.heavy_queued, "Pesado: la pulsación en la ventana final queda encadenada")
	arena._advance_attack(0.1)
	check(arena.arma.heavy_combo_step == 2 and arena.arma.swing_step() == 4 and is_equal_approx(arena.combat.stamina, estamina - arena.Combat.HEAVY_COST * arena.arma.HEAVY_SECOND_COST_RATIO), "Pesado: el segundo cuesta la mitad")
	foe.phase = "chase"
	arena._advance_attack(arena.arma.HEAVY_SECOND_IMPACT)
	check(foe.hp == 200 - arena.arma.HEAVY_DAMAGE - arena.arma.HEAVY_SECOND_DAMAGE and foe.phase == "stun", "Pesado: el segundo hace 22 y aturde")
	arena._advance_attack(arena.arma.HEAVY_SECOND_DURATION)
	check(arena.arma.heavy_combo_step == 0 and arena.attack_time == 0.0, "Pesado: el combo termina tras el segundo")

	# Sin estamina para el segundo pesado.
	foe = _combo_setup(arena)
	arena._start_attack(true)
	arena._advance_attack(0.69 - 0.1)
	arena.combat.stamina = 1.0
	_press(arena, "heavy")
	arena._advance_attack(0.1)
	check(arena.arma.heavy_combo_step == 0 and arena.attack_time == 0.0 and not arena.arma.heavy_queued, "Pesado: sin estamina el combo termina limpio")
	# Dibujo: el remate es una estocada recta y el segundo pesado barre al revés.
	var remate: Dictionary = arena.arma.sword_sample(3, 0.0, arena.arma.FINISHER_PREPARATION + arena.arma.FINISHER_SWEEP_TIME)
	var segundo: Dictionary = arena.arma.sword_sample(2, 0.0, arena.arma.LIGHT_SECOND_PREPARATION + arena.arma.LIGHT_SECOND_SWEEP_TIME)
	check(absf(remate.direction.angle()) < 0.3 and float(remate.length) > float(segundo.length), "Remate: estocada recta y más larga que el segundo")
	var vuelta_ini: Dictionary = arena.arma.sword_sample(4, 0.0, arena.arma.HEAVY_SECOND_PREPARATION)
	var vuelta_fin: Dictionary = arena.arma.sword_sample(4, 0.0, arena.arma.HEAVY_SECOND_PREPARATION + arena.arma.HEAVY_SECOND_SWEEP_TIME)
	var ida: Dictionary = arena.arma.sword_sample(0, 0.0, arena.arma.HEAVY_PREPARATION)
	check(vuelta_ini.direction.angle() > 0.0 and vuelta_fin.direction.angle() < 0.0 and ida.direction.angle() < 0.0, "Segundo pesado: barre en sentido contrario al primero")
	check(float(arena.arma.sword_trail_window(3, arena.arma.FINISHER_PREPARATION + 0.05).alpha) > 0.0 and float(arena.arma.sword_trail_window(4, arena.arma.HEAVY_SECOND_PREPARATION + 0.05).alpha) > 0.0, "Remate y segundo pesado dejan estela")
	arena.restart()

func _addon_setup(arena, addon: String) -> Dictionary:
	var foe := _combo_setup(arena)
	arena.weapon_addons = [addon]
	return foe

func _test_weapon_addons(arena) -> void:
	# Fuego: solo el remate y el segundo pesado queman.
	var foe := _addon_setup(arena, "fire")
	arena._start_attack(false)
	arena._advance_attack(0.11)
	check(not arena.burns.has(0), "Añadido de fuego: el primer ligero no quema")
	_press(arena, "light")
	arena._advance_attack(0.18)
	arena._advance_attack(arena.arma.COMBO_SECOND_IMPACT)
	check(not arena.burns.has(0), "Añadido de fuego: el segundo ligero no quema")
	arena._advance_attack(arena.arma.COMBO_SECOND_DURATION - arena.arma.COMBO_SECOND_IMPACT - 0.1)
	_press(arena, "light")
	arena._advance_attack(0.1)
	arena._advance_attack(arena.arma.FINISHER_IMPACT)
	check(arena.burns.has(0), "Añadido de fuego: el remate quema")
	foe = _addon_setup(arena, "fire")
	arena._start_attack(true)
	arena._advance_attack(0.69 - 0.1)
	arena.pending_attack = ""
	check(foe.hp < 200 and not arena.burns.has(0), "Añadido de fuego: el primer pesado no quema")
	_press(arena, "heavy")
	arena._advance_attack(0.1)
	arena._advance_attack(arena.arma.HEAVY_SECOND_IMPACT)
	check(arena.burns.has(0), "Añadido de fuego: el segundo pesado quema")
	# Agua: todo golpe moja.
	foe = _addon_setup(arena, "water")
	arena._start_attack(false)
	arena._advance_attack(0.11)
	check(foe.hp < 200 and arena.wet_enemies.has(0), "Añadido de agua: el primer ligero moja")
	# Viento: el segundo ligero lanza la ráfaga y cuenta como Corte de vendaval.
	foe = _addon_setup(arena, "wind")
	check(arena._level_upgrade(arena.Upgrade.GALE_CUT), "Añadido de viento: cuenta como tener Corte de vendaval")
	arena._start_attack(false)
	arena._advance_attack(0.11)
	check(arena.gale_flash.is_empty(), "Añadido de viento: el primer ligero no lanza ráfaga")
	_press(arena, "light")
	arena._advance_attack(0.18)
	arena._advance_attack(arena.arma.COMBO_SECOND_IMPACT)
	check(not arena.gale_flash.is_empty(), "Añadido de viento: el segundo ligero lanza la ráfaga")
	# Se guarda y se restaura con la expedición (sala limpia: la vida de prueba de 200 no es un guardado válido).
	arena.restart()
	arena.set_physics_process(false)
	var snapshot: Dictionary = arena.snapshot_run()
	check(snapshot.get("weapon_addons", []) == ["wind"], "Añadido: se guarda con la expedición")
	arena.weapon_addons = []
	arena.restore_run(snapshot)
	check(arena.weapon_addons == ["wind"], "Añadido: se conserva al reanudar")
	arena.restart()
	check(arena.weapon_addons == ["wind"], "Añadido: reiniciar la sala no lo quita")
	var legacy: Dictionary = snapshot.duplicate(true)
	legacy.erase("weapon_addons")
	legacy.weapon_addon = "fire"
	arena.restore_run(legacy)
	check(arena.weapon_addons == ["fire"], "Añadido: una expedición de un hueco carga su añadido")
	arena.weapon_addons = []
	check(not arena.snapshot_run().has("weapon_addons"), "Añadido: sin añadidos no se guarda la clave")
	# Filo, Aguante y Savia.
	var foe_edge := _addon_setup(arena, "edge")
	arena._start_attack(false)
	arena._advance_attack(0.11)
	check(foe_edge.hp == 200 - arena.arma.LIGHT_FIRST_DAMAGE - 2, "Filo: +2 en el ligero")
	foe_edge = _addon_setup(arena, "edge")
	arena._start_attack(true)
	arena._advance_attack(0.69 - 0.1)
	check(foe_edge.hp == 200 - arena.arma.HEAVY_DAMAGE - 4, "Filo: +4 en el pesado")
	_addon_setup(arena, "stamina")
	var stamina_before: float = arena.combat.stamina
	arena._start_attack(false)
	check(is_equal_approx(arena.combat.stamina, stamina_before - arena.Combat.LIGHT_COST * 0.8), "Aguante: el ligero cuesta un 20 % menos")
	_addon_setup(arena, "stamina")
	stamina_before = arena.combat.stamina
	arena._start_attack(true)
	check(is_equal_approx(arena.combat.stamina, stamina_before - arena.Combat.HEAVY_COST * 0.8), "Aguante: el pesado cuesta un 20 % menos")
	_addon_setup(arena, "")
	arena.weapon_addons = []
	arena.combat.mana = 0.0
	arena._start_attack(false)
	arena._advance_attack(0.11)
	var base_mana: float = arena.combat.mana
	_addon_setup(arena, "sap")
	arena.combat.mana = 0.0
	arena._start_attack(false)
	arena._advance_attack(0.11)
	check(is_equal_approx(arena.combat.mana, base_mana + 3.0), "Savia: +3 de maná por golpe que acierta")
	# Dos elementos a la vez.
	var foe_mix := _addon_setup(arena, "water")
	arena.weapon_addons = ["water", "fire"]
	check(not arena._level_upgrade(arena.Upgrade.GALE_CUT), "Combinar: sin viento no hay Corte de vendaval")
	arena.weapon_addons = ["water", "wind"]
	arena._start_attack(false)
	arena._advance_attack(0.11)
	check(foe_mix.hp < 200 and arena.wet_enemies.has(0) and arena._level_upgrade(arena.Upgrade.GALE_CUT), "Combinar: agua y viento funcionan juntos")
	arena.restart()

func _guarded_spit(arena, guardian: bool) -> float:
	arena.restart()
	arena.set_physics_process(false)
	arena.guardian_style = guardian
	arena.guarding = true
	arena.aim = Vector2.RIGHT
	arena.combat.invulnerable = 0.0
	arena.combat.stamina = 100.0
	arena._apply_enemy_hit(arena.player + Vector2(10, 0), Vector2.RIGHT, arena.SPIT_DAMAGE, arena.SPIT_GUARD_COST, true, {}, true)
	return 100.0 - arena.combat.stamina

func _test_guardian_projectile_cost(arena) -> void:
	var base_cost := _guarded_spit(arena, false)
	var guardian_cost := _guarded_spit(arena, true)
	check(is_equal_approx(base_cost, arena.SPIT_GUARD_COST * arena.Combat.BLOCK_STAMINA_RATIO), "Bloqueo base: el escupitajo cuesta lo de siempre")
	check(is_equal_approx(guardian_cost, base_cost * 1.3), "Guardián: bloquear un proyectil cuesta un 30 % más de estamina")
	arena.guardian_style = false
	arena.guarding = false
	arena.restart()

func _counter_parry(arena, foe: Dictionary, choices: Array) -> void:
	arena.run_progress.choices = choices
	arena.combat.invulnerable = 0.0
	arena.parry_time = 0.15
	foe.phase = "tell"
	foe.position = arena.player + Vector2(30, 0)
	arena._apply_enemy_hit(foe.position, Vector2.RIGHT, 8, 10.0, false, foe)

func _test_counter_tanda_3(arena) -> void:
	var upgrade = arena.Upgrade
	arena.restart()
	arena.counter_style = true
	arena.run_progress = arena.RunProgress.fresh()
	arena.aim = Vector2.RIGHT
	var foe: Dictionary = arena.enemies[0]
	arena.wet_enemies.clear()
	arena.chilled_enemies.clear()
	_counter_parry(arena, foe, [upgrade.TIDE_PARRY])
	check(foe.phase == "stun" and arena.wet_enemies.has(0), "Parry de marea moja al atacante")
	_counter_parry(arena, foe, [upgrade.TIDE_PARRY, upgrade.FROST_PARRY])
	check(arena.chilled_enemies.has(0) and arena.chilled_enemies[0].rate == 0.0, "Parry gélido congela al mojado")
	arena.chilled_enemies.clear()
	_counter_parry(arena, foe, [upgrade.DUEL_MARK])
	check(arena.duel_marks.has(0), "Marca de duelo marca al atacante del parry")
	foe.hp = 200
	foe.phase = "chase"
	arena.attack_heavy = false
	arena.arma.light_combo_step = 1
	arena.attack_direction = Vector2.RIGHT
	arena._resolve_attack()
	check(foe.hp == 200 - roundi(arena.arma.LIGHT_FIRST_DAMAGE * upgrade.DUEL_MARK_MULTIPLIER), "El marcado recibe un 20 % más de daño")
	arena.duel_marks[0] = 0.01
	arena.hitstop_remaining = 0.0
	arena._physics_process(0.02)
	check(not arena.duel_marks.has(0), "La marca se acaba")
	arena.burns.clear()
	arena.burns[0] = {"stacks": 1, "tick": 0.5, "time": 3.0}
	arena.duel_marks[0] = 3.0
	arena.run_progress.choices = [upgrade.EMBER_HEAVY, upgrade.DUEL_MARK]
	arena._step_fire(0.1)
	check(is_equal_approx(float(arena.burns[0].tick), 0.3), "Brasas del duelo: el marcado arde el doble de rápido")
	arena.burns.clear()
	arena.duel_marks.clear()
	arena.projectiles.clear()
	foe.phase = "chase"
	foe.position = arena.player + Vector2(120, 0)
	vida_tras_devolucion(arena, foe, upgrade)
	arena.counter_style = false
	arena.restart()

func vida_tras_devolucion(arena, foe: Dictionary, upgrade) -> void:
	arena.run_progress.choices = [upgrade.RETURN_SHOT, upgrade.EMBER_HEAVY]
	arena.combat.invulnerable = 0.0
	arena.parry_time = 0.15
	var vida: int = foe.hp
	arena._apply_enemy_hit(arena.player + Vector2(12, 0), Vector2.RIGHT, 7, 22.0, true, {}, true)
	check(arena.projectiles.size() == 1 and arena.projectiles[0].direction == Vector2.RIGHT, "Devolución: el proyectil vuelve por donde vino")
	for i in 30:
		arena._step_projectiles(0.03)
	check(foe.hp < vida and arena.burns.has(0), "Devolución daña al tirador y, con Devolución ardiente, quema")

func _test_guardian_upgrades(arena) -> void:
	var upgrade = arena.Upgrade
	arena.restart()
	arena.guardian_style = true
	arena.run_progress = arena.RunProgress.fresh()
	arena.aim = Vector2.RIGHT
	arena.guarding = true
	var foe: Dictionary = arena.enemies[0]
	foe.position = arena.player + Vector2(30, 0)
	arena.run_progress.choices = [upgrade.GUARD_EMBERS]
	arena._apply_enemy_hit(foe.position, Vector2.RIGHT, 8, 10.0, false, foe)
	check(arena.burns.has(0) and int(arena.burns[0].stacks) == 1, "Escudo de ascuas quema al atacante cuerpo a cuerpo")
	arena.burns.clear()
	arena.combat.tick(0.3)
	arena._apply_enemy_hit(foe.position, Vector2.RIGHT, 8, 10.0, true, {}, true)
	check(not arena.burns.has(0), "Escudo de ascuas no quema con proyectiles")
	check(is_equal_approx(arena._guard_pace(), 0.45), "Guardián bloquea al 45 %")
	arena.run_progress.choices = [upgrade.WALL_STEP]
	check(is_equal_approx(arena._guard_pace(), 0.70), "Paso de muralla: bloqueando al 70 %")
	arena.run_progress.choices = [upgrade.GUARD_WAVE]
	arena.guard_parries = 0
	foe.position = arena.player + Vector2(60, 0)
	arena._guard_released()
	check(foe.position == arena.player + Vector2(60, 0), "Onda de guardia: soltar sin parar nada no empuja")
	arena.guard_parries = 1
	foe.phase = "tell"
	arena._guard_released()
	check(arena.player.distance_to(foe.position) > 60.0 and arena.guard_parries == 0, "Onda de guardia: tras parar un golpe, soltar empuja")
	check(foe.phase == "stun", "Onda de guardia: corta el ataque que el enemigo preparaba")
	check(not arena.burns.has(0), "Onda de guardia sola no quema")
	check(upgrade.synergy_completed([upgrade.GUARD_EMBERS, upgrade.GUARD_WAVE], upgrade.GUARD_WAVE) == "Onda de ascuas"
		and upgrade.synergy_completed([upgrade.GUARD_WAVE], upgrade.GUARD_WAVE) == "", "Sinergia Onda de ascuas al juntar las dos")
	var lejos: Vector2 = foe.position
	foe.position = arena.player + Vector2(60, 0)
	arena.guard_parries = 1
	arena._guard_released()
	check(foe.position == arena.player + Vector2(60, 0), "Onda de guardia: espera 4 s entre ondas")
	arena.run_progress.choices = [upgrade.GUARD_WAVE, upgrade.GUARD_EMBERS]
	arena.guard_wave_cooldown = 0.0
	arena.guard_parries = 1
	arena._guard_released()
	check(arena.burns.has(0), "Onda de ascuas: la onda quema a los empujados")
	arena.run_progress.choices = [upgrade.ROCK_STAMINA]
	arena.combat.stamina = 50.0
	arena._rock_stamina(1.0, 0.0)
	check(is_equal_approx(arena.combat.stamina, 60.0), "Aguante de roca: quieto recupera 10 por segundo")
	arena._rock_stamina(1.0, 5.0)
	check(is_equal_approx(arena.combat.stamina, 60.0), "Aguante de roca: moviéndote no recupera")
	arena.combat.stamina = arena.Combat.STAMINA_MAX - 1.0
	arena._rock_stamina(1.0, 0.0)
	check(arena.combat.stamina == arena.Combat.STAMINA_MAX, "Aguante de roca no pasa del máximo")
	_test_guardian_tanda_2(arena, foe)
	arena.guarding = false
	arena.guardian_style = false
	arena.restart()
