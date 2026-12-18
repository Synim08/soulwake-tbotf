extends Node
## El pueblo en tiempo real (D35): Caelan camina libre como en el bosque, a la misma velocidad,
## choca con las casas y usa los carteles. Solo lleva la lógica, en píxeles como arena.gd;
## realtime/pueblo_3d.gd lo dibuja como maqueta.

signal interact(target: String)

const Arena = preload("res://realtime/arena.gd")
const FIELD := Rect2(64, 64, 1024, 640)  # lo caminable; fuera queda el bosque
const BODY := 18.0  # radio de Caelan
const REACH := 80.0  # distancia a la que un cartel o edificio se puede usar
const START := Vector2(608, 544)
const HOUSES := {"patio": Rect2(256, 128, 256, 128), "botica": Rect2(704, 128, 256, 128), "ayuntamiento": Rect2(192, 400, 256, 128)}

var enabled := true
var botica := false  # la Botica reconstruida enciende su casa
var forge := false  # la Herrería reconstruida ocupa la casa del patio
var slope_test_visible := false
var forest_test_visible := false
var at := START
var facing := Vector2.DOWN
var moving := false
var nearest := ""


func objects() -> Array:
	var items := [
		{"id": "depart", "name": "Salir al bosque", "at": Vector2(992, 416), "kind": "exit"},
		{"id": "projects", "name": "Botica de campaña", "at": Vector2(800, 288), "kind": "building"},
		{"id": "forge", "name": "Herrería", "at": Vector2(352, 288), "kind": "building"},
		{"id": "hall", "name": "Ayuntamiento", "at": Vector2(288, 560), "kind": "building"},
	]
	if slope_test_visible:
		items.append({"id": "slope_test", "name": "Laderas · prueba", "at": Vector2(672, 480), "kind": "exit"})
	if forest_test_visible:  # bosque de prueba: se quita cuando haya pisos de verdad
		for i in 3:
			items.append({"id": "forest_test_%d" % (1 + i * 3), "name": "Prueba · piso %d" % (1 + i * 3), "at": Vector2(560 + i * 130, 660), "kind": "exit"})
	return items


func refresh() -> void:
	nearest = ""
	var best := REACH
	for item in objects():
		var d := at.distance_to(item.at)
		if d <= best:
			best = d
			nearest = item.id


func _open(p: Vector2) -> bool:
	if not FIELD.grow(-BODY).has_point(p):
		return false
	for house: Rect2 in HOUSES.values():
		if house.grow(BODY).has_point(p):
			return false
	return true


func walk(direction: Vector2, delta: float) -> void:
	## Cada eje por separado, para resbalar a lo largo de casas y bordes.
	moving = enabled and direction != Vector2.ZERO
	if not moving:
		return
	facing = direction.normalized()
	var step := direction.limit_length(1.0) * Arena.PLAYER_SPEED * delta
	for axis: Vector2 in [Vector2(step.x, 0), Vector2(0, step.y)]:
		if _open(at + axis):
			at += axis
	refresh()


func activate() -> void:
	if enabled and not nearest.is_empty():
		interact.emit(nearest)


func _key(a: Key, b: Key) -> float:
	return 1.0 if Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b) else 0.0


func _process(delta: float) -> void:
	walk(Vector2(_key(KEY_D, KEY_RIGHT) - _key(KEY_A, KEY_LEFT), _key(KEY_S, KEY_DOWN) - _key(KEY_W, KEY_UP)), delta)


func _unhandled_key_input(event: InputEvent) -> void:
	if enabled and event.is_pressed() and not event.is_echo() and event is InputEventKey \
			and (event as InputEventKey).physical_keycode in [KEY_E, KEY_SPACE]:
		activate()
		get_viewport().set_input_as_handled()
