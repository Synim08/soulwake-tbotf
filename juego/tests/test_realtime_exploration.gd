extends SceneTree

const Route = preload("res://realtime/exploration.tscn")
const STEP := 1.0 / 60.0
var route
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, detail: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(detail)

func _advance(frames: int) -> void:
	for _frame in frames:
		route._physics_process(STEP)

func _run() -> void:
	route = Route.instantiate()
	root.add_child(route)
	route.set_physics_process(false)
	_check(route.exploration and route.enemies.size() == 4 and not route.save_enabled, "The route starts with two pairs and does not write the arena save")

	# The first pair can hear its own alert but the other pair stays idle.
	# This approach is inside pursuit range, just outside the initial 270-unit sight radius.
	route.player = Vector2(75, 315)
	_advance(24)
	_check(route.enemies[0].phase == "idle", "The extended pursuit range does not extend initial detection")
	route.player = Vector2(395, 420)
	_advance(5)
	_check(route.enemies[0].phase == "idle", "Being behind an enemy does not trigger its vision")
	route.player = Vector2(250, 420)
	_advance(4)
	_check(route.enemies[0].phase == "alert" and not route.enemies[0].alert, "Detection has a readable buildup")
	_advance(16)
	_check(route.enemies[0].alert and route.enemies[1].alert and route.enemies[2].phase == "idle" and route.enemies[3].phase == "idle", "The first pair alerts nearby allies only")
	_check(not route._exit_open(), "Combat closes the exit")

	# A physical retreat ends combat after the search and quiet window.
	route.player = Vector2(645, 420)
	route.enemies[0].position = route.enemies[0].home
	route._step_enemies(STEP)
	_check(route.enemies[0].alert and route.enemies[0].search == 0.0, "An alerted slime still sees the player beyond the old pursuit limits")
	route.player = Vector2(250, 420)
	Input.action_press("move_left")
	Input.action_press("move_up")
	_advance(100)
	Input.action_release("move_left")
	Input.action_release("move_up")
	_advance(100)
	_check(route._exit_open() and not route.enemies[0].alert and not route.enemies[1].alert, "Retreating and staying clear ends combat without killing the first group")
	route.combat.mana = 0.0
	route.quiet_time = route.COMBAT_END_DELAY
	_advance(120)
	_check(route.combat.mana == 0.0, "Mana does not recover immediately outside combat")
	_advance(150)
	_check(is_equal_approx(route.combat.mana, route.Combat.MANA_FLOOR), "Rest recovers only to the mana floor")

	# The second pair is reachable in the same scene.
	route.player = Vector2(710, 215)
	_advance(24)
	_check(route.enemies[2].alert, "Reaching the second group starts a new fight in the same scene")
	route.player = route.EXIT_POINT
	_check(not route._try_exit() and route.combat.status == "active", "Interacting with the exit during combat is refused")

	route.restart()
	route.player = Vector2(461, 318)
	route.enemies[0].position = Vector2(666, 318)
	route.enemies[0].home = route.enemies[0].position
	_advance(22)
	_check(route.enemies[0].phase == "idle", "The intact trunk blocks line of sight")
	route.trunk_broken = true
	_advance(22)
	_check(route.enemies[0].alert, "Clearing the trunk opens line of sight")

	route.restart()
	route.player = Vector2(245, 420)
	route.aim = Vector2.RIGHT
	route.combat.mana = 24.0
	route.enemies[0].phase = "tell"
	route.enemies[0].time = 0.45
	_check(route._queue_attack("pulse"), "A pulse can be buffered before it is affordable")
	route._buffered_attack_step(STEP)
	_check(route.pending_attack == "pulse" and route.pulse_time == 0.0, "The pulse waits in the buffer for mana")
	route.combat.gain_mana(5.0)
	route._buffered_attack_step(STEP)
	_check(route.pulse_time > 0.0 and route.pending_attack.is_empty() and route.combat.mana == 4.0 and route.enemies[0].phase == "stun", "The pulse spends mana once and interrupts the announced leap")
	route.restart()
	route.player = Vector2(260, 420)
	route.attack_direction = Vector2.LEFT
	route.combat.mana = 20.0
	route._resolve_attack()
	_check(route.combat.mana == 20.0, "Missing a basic attack generates no mana")
	route.attack_direction = Vector2.RIGHT
	route._resolve_attack()
	_check(route.combat.mana == 25.0, "A landed light attack generates five mana")

	route.restart()
	for index in route.enemies.size():
		route.combat.mark_defeated(index, route.enemies.size(), false)
	_check(route.combat.status == "active", "Defeating every slime leaves the player free to continue")
	route.player = route.EXIT_POINT
	var interact := InputEventAction.new()
	interact.action = "exit_route"
	interact.pressed = true
	route._unhandled_input(interact)
	_check(route.combat.status == "won" and route.hud.get_node("PracticeMenu").visible, "Interacting outside combat completes the route")
	print("Exploración: %d comprobaciones, %d fallos." % [checks, failures])
	quit(1 if failures else 0)
