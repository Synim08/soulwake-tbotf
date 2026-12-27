extends SceneTree
## El resumen de estados elementales que lee la vista 3D (realtime/estados_elementales.gd).

const Route = preload("res://realtime/exploration.tscn")
const Estados = preload("res://realtime/estados_elementales.gd")
const VACIO := {"quemadura": 0, "mojado": false, "hielo": -1.0, "prisa": false, "lento": false}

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

func _run() -> void:
	arena = Route.instantiate()
	arena.campaign_route = true
	root.add_child(arena)
	arena.set_physics_process(false)
	_check(arena._enemy_available(0), "El enemigo 0 empieza vivo")
	_check(Estados.de_enemigo(arena, 0) == VACIO, "Sin estados, todo vacío")
	arena.burns[0] = {"stacks": 3, "tick": 0.5, "time": 3.0}
	_check(Estados.de_enemigo(arena, 0).quemadura == 3, "Tres cargas de quemadura")
	arena.wet_enemies[0] = 4.0
	_check(Estados.de_enemigo(arena, 0).mojado, "Mojado")
	arena.chilled_enemies[0] = {"time": 1.0, "lock": 3.0, "rate": 0.0}
	_check(is_equal_approx(Estados.de_enemigo(arena, 0).hielo, 0.0), "Congelado: hielo 0")
	arena.chilled_enemies[0].rate = 0.5
	_check(is_equal_approx(Estados.de_enemigo(arena, 0).hielo, 0.5), "Ralentizado: hielo 0,5")
	arena.sap_haste[0] = 2.0
	_check(Estados.de_enemigo(arena, 0) == {"quemadura": 3, "mojado": true, "hielo": 0.5, "prisa": true, "lento": false}, "Los cuatro estados a la vez")
	arena._probar_efectos_elementales()
	_check(arena.fire_blasts.size() == 1 and not arena.gale_flash.is_empty() and not arena.lightning_arcs.is_empty(), "F9 lanza explosión, vendaval y descarga")
	arena.combat.mark_defeated(0, arena.enemies.size(), false)
	_check(Estados.de_enemigo(arena, 0) == VACIO, "Un enemigo caído no muestra estados aunque sigan en los diccionarios")
	arena.player_wet_time = 1.0
	_check(Estados.de_caelan(arena) == {"mojado": true}, "Caelan mojado")
	arena.player_wet_time = 0.0
	_check(Estados.de_caelan(arena) == {"mojado": false}, "Caelan seco")
	print("Estados elementales: %d comprobaciones, %d fallos." % [checks, failures])
	quit(1 if failures else 0)
