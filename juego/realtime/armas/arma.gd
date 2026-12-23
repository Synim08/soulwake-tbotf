extends RefCounted
## Un arma de Caelan. La arena guarda lo común (entrada, estamina, enemigos, elementos, parry) y
## llama al arma en puntos fijos: al pulsar con un ataque en curso, al empezar desde parado, al
## fijar los tiempos del golpe y al acabarlo. Cada arma lleva su propio combo o su carga.

var arena  # la arena que la lleva en la mano


func _init(owner) -> void:
	arena = owner


## Con un ataque en curso: true si la pulsación encadena el combo del arma.
func queue(_action: String) -> bool:
	return false


## Desde parado: empieza el ligero o el pesado. False si no puede (estamina, parry).
func begin(heavy: bool) -> bool:
	return arena._start_attack(heavy)


## [duración, impacto] del golpe que empieza.
func timing(_heavy: bool, _second: bool, _follow_up: bool) -> Array:
	return [0.28, 0.095]


## Ira que da un pesado que acierta.
func heavy_rage() -> float:
	return arena.RAGE_HEAVY


## Multiplica el coste en estamina de sus golpes.
func stamina_ratio() -> float:
	return 1.0


## Al acabar un golpe: true si empezó el siguiente del combo.
func chain() -> bool:
	return false


## Si el siguiente ligero sería el remate del combo.
func finisher_ready() -> bool:
	return false


## Si ocupa a Caelan sin un golpe en curso (el mazo cargando): no guarda, no bebe, no ataca.
func busy() -> bool:
	return false


## Cada cuadro de combate.
func step(_delta: float) -> void:
	pass


## Corta lo que esté preparando (pausa, rotura de guardia, reinicio). refund devuelve lo pagado.
func cancel(_refund: bool = false) -> void:
	pass


## Pierde lo acumulado entre golpes al cambiar de sala o reiniciar.
func drop_stored() -> void:
	pass


## Multiplica el paso de Caelan mientras está ocupado.
func pace() -> float:
	return 1.0


## Tras el bucle de golpes, si alguno acertó.
func after_hits() -> void:
	pass


## Un enemigo alcanzado que sigue en pie.
func on_hit(_index: int) -> void:
	pass


## Un proyectil devuelto alcanza a un enemigo que sigue en pie.
func on_deflect_hit(_index: int) -> void:
	pass


## Daño aparte del golpe, donde estén los enemigos. Apunta a los derrotados y devuelve los alcanzados.
## Se llama tras cada golpe y, con `parry`, al acertar un parry.
func reap(_defeated_now: Array[int], _parry: bool = false) -> Array[int]:
	return []


## Lo que cuesta el pesado que va a empezar, partiendo de su coste normal. `follow_up`: es el segundo del combo.
func heavy_cost(cost: float, _follow_up: bool = false) -> float:
	return cost


## Daño del golpe contra ese enemigo en concreto. `heavy`: cuenta como pesado.
func against(_index: int, damage: int, _heavy: bool) -> int:
	return damage


## Si Caelan está atravesando a un enemigo: no chocan.
func passing() -> bool:
	return false


## Ritmo de un enemigo por lo que el arma le ha dejado encima.
func enemy_pace(_index: int) -> float:
	return 1.0


## Si el arma le impide saltar.
func pins(_index: int) -> bool:
	return false


## Daño que va a recibir Caelan, según lo que esté haciendo con el arma.
func soften(damage: int) -> int:
	return damage


## Caelan ha perdido vida por un golpe.
func on_hurt() -> void:
	pass


## Trazos propios en la vista 3D: [desde, hasta, ancho en píxeles, color].
func strokes_3d(_vista) -> Array:
	return []


## Una vez por golpe, tras repartirlo entre los enemigos (haya acertado o no).
func after_strike() -> void:
	pass


## Distancias entre las que la réplica deja a Caelan del enemigo: avanza si está más lejos, retrocede si más cerca.
func riposte_range() -> Vector2:
	return Vector2(0.0, arena.RIPOSTE_STOP_DISTANCE)


## El ligero del combo que dispara Corte de ruptura, Impulso y Corte y parada.
func combo_step() -> int:
	return 2


## Si el Viento de la herrería alimenta Corte de vendaval con esta arma.
func wind_cuts() -> bool:
	return true


## Multiplica lo que cuesta parar un golpe como Guardián.
func guard_cost_ratio() -> float:
	return 1.0


## Al parar un golpe como Guardián. index: quien lo dio (-1 si nadie o un proyectil);
## rushing: si venía saltando o cargando contra Caelan.
func on_block(_index: int = -1, _rushing: bool = false) -> void:
	pass


## Tras un parry a `index` (-1 si no hay enemigo marcado). Devuelve los derrotados.
func on_parry(_index: int, _projectile: bool) -> Array[int]:
	return []


## Marcas propias en el suelo (por ejemplo, el área de carga).
func draw_ground(_lienzo: Node2D) -> void:
	pass
