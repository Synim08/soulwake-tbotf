extends Control
## La espada de la herrería, en grande y en diagonal, con sus huecos sobre la hoja:
## llenos con el color del añadido, vacíos con el borde a trazos y cerrados con un candado.

const Forge = preload("res://realtime/forge.gd")
const BONE := Color("d9cbb0")
const PLUM := Color("281820")
const STEEL := Color("b9b2a6")

var slots := 1  # huecos abiertos por el temple
var worn: Array = []  # añadidos puestos, en orden
var pop := [1.0, 1.0, 1.0]  # escala de cada hueco, para que caigan y salten (campaign.gd los anima)
var flash := [0.0, 0.0, 0.0]  # anillo de tinta que se abre al encajar un añadido
var covered := -1  # hueco cuya runa aún no se ve: la pone el martillazo
var hammer_slot := -1
var hammer := 1.0  # avance del martillazo: 0 entra, HIT golpea, 1 se ha ido
var sparks := 0.0
var eject_id := ""  # la runa que se quita salta fuera de la hoja
var eject_slot := 0
var eject := 1.0

const HIT := 0.55


func set_hammer(value: float, i: int) -> void:
	hammer = value
	hammer_slot = i
	queue_redraw()


func set_sparks(value: float) -> void:
	sparks = value
	queue_redraw()


func set_eject(value: float) -> void:
	eject = value
	queue_redraw()


func slot_center(i: int) -> Vector2:
	return _hilt().lerp(_tip(), 0.22 + 0.22 * i)


func slot_radius() -> float:
	return size.x * 0.05 * 1.25


func _tip() -> Vector2:
	return Vector2(size.x * 0.86, size.y * 0.06)


func _hilt() -> Vector2:  # donde la hoja se junta con la guarda
	return Vector2(size.x * 0.30, size.y * 0.70)


func set_pop(value: float, i: int) -> void:  # value primero: tween_method + bind(i)
	pop[i] = value
	queue_redraw()


func set_flash(value: float, i: int) -> void:
	flash[i] = value
	queue_redraw()


func _draw() -> void:
	var s := size
	var tip := _tip()
	var hilt := _hilt()
	var along := (tip - hilt).normalized()
	var across := along.orthogonal()
	var half := s.x * 0.05
	# hoja
	var blade := PackedVector2Array([hilt + across * half, hilt + along * (hilt.distance_to(tip) - half * 2.2) + across * half, tip,
		hilt + along * (hilt.distance_to(tip) - half * 2.2) - across * half, hilt - across * half])
	draw_colored_polygon(blade, STEEL)
	draw_line(hilt, tip - along * half, BONE.darkened(0.15), 2.0)  # el filo central
	draw_polyline(blade + PackedVector2Array([blade[0]]), PLUM, 4.0)
	# guarda, puño y pomo
	var guard := PackedVector2Array([hilt + across * half * 3.2 - along * 6, hilt + across * half * 3.2 + along * 8,
		hilt - across * half * 3.2 + along * 8, hilt - across * half * 3.2 - along * 6])
	draw_colored_polygon(guard, BONE)
	draw_polyline(guard + PackedVector2Array([guard[0]]), PLUM, 4.0)
	var grip_end := hilt - along * s.x * 0.20
	draw_line(hilt - along * 6, grip_end, PLUM, half * 1.5 + 4)
	draw_line(hilt - along * 6, grip_end, Color("7a5238"), half * 1.5)
	draw_circle(grip_end - along * 8, half * 1.1 + 2, PLUM)
	draw_circle(grip_end - along * 8, half * 1.1, BONE)
	# huecos repartidos por la hoja
	for i in Forge.MAX_SLOTS:
		var center := slot_center(i)
		var r: float = half * 1.25 * pop[i]
		if r < 1.0:
			continue
		if flash[i] > 0.0:
			_salpicadura(center, Forge.ADDON_COLORS[worn[i]] if i < worn.size() else BONE, 1.0 - flash[i], i)
		draw_circle(center, r + 3, PLUM)
		if i >= slots:
			draw_circle(center, r, Color("3b2a30"))
			_candado(center, r * 0.55)
		elif i < worn.size() and i != covered:
			_runa(center, r, worn[i], 1.0)
		else:
			draw_circle(center, r, Color("3b2a30"))
			for k in 12:  # borde a trazos: hueco libre
				var a := TAU * k / 12.0
				draw_arc(center, r - 3, a, a + TAU / 24.0, 4, BONE, 2.0)


	if eject < 1.0 and Forge.ADDONS.has(eject_id):  # sube, gira y cae fuera de la hoja
		var c := slot_center(eject_slot)
		draw_set_transform(c + Vector2(120 * eject, -150 * eject + 360 * eject * eject), eject * 7.0)
		_runa(Vector2.ZERO, slot_radius(), eject_id, 1.0 - eject * eject * eject)
		draw_set_transform(Vector2.ZERO)
	if hammer_slot >= 0:
		_draw_hammer()


## Salpicadura de tinta al encajar (`e` de 0 a 1): un borrón pequeño detrás de la runa y muchas
## gotas sueltas, casi todas finas y alguna gorda, que salen estiradas, caen redondas y se secan.
func _salpicadura(center: Vector2, tinta: Color, e: float, seed: int) -> void:
	var r := slot_radius()
	var burst := 1.0 - pow(1.0 - minf(e * 2.2, 1.0), 3.0)  # salen disparadas y se posan
	var alpha := 1.0 - smoothstep(0.5, 1.0, e)
	var borron := PackedVector2Array()
	for k in 24:
		var a := TAU * k / 24.0
		borron.append(center + Vector2.from_angle(a) * r * (1.05 + 0.35 * burst) * (1.0 + 0.14 * sin(a * 5.0 + seed * 2.1)))
	draw_colored_polygon(borron, Color(tinta, alpha * 0.85))
	for l in 28:
		var h1 := fmod(sin(l * 12.9898 + seed * 78.233) * 43758.5453, 1.0)
		var h2 := absf(fmod(sin(l * 39.346 + seed * 11.135) * 24634.6345, 1.0))
		var h3 := absf(fmod(sin(l * 73.156 + seed * 52.235) * 12345.6789, 1.0))
		var dir := Vector2.from_angle(TAU * h1)
		var lejos := r * (1.3 + 4.8 * pow(h2, 0.7)) * burst
		var gordo := r * (0.1 + 0.4 * h3 * h3) * (1.0 - 0.3 * e)  # casi todas finas
		var estela := (1.0 - burst) * 3.0  # en vuelo se estiran hacia atrás
		for s2 in 3:
			var p := center + dir * (lejos - s2 * gordo * estela)
			var g := gordo * (1.0 - s2 * 0.3)
			draw_circle(p, g + 1.5, Color(PLUM, alpha))
			draw_circle(p, g, Color(tinta, alpha))


func _runa(center: Vector2, r: float, id: String, alpha: float) -> void:
	draw_circle(center, r + 3, Color(PLUM, alpha))
	draw_circle(center, r, Color(Forge.ADDON_COLORS[id], alpha))
	var font := get_theme_default_font()
	var letra: String = Forge.ADDONS[id].substr(0, 1)
	var fs := int(r * 1.1)
	var w := font.get_string_size(letra, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(font, center + Vector2(-w / 2.0, fs * 0.36), letra, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(PLUM, alpha))


## El martillo golpea de lado, perpendicular a la hoja, como sobre el yunque: la mano queda junto a
## la guarda y la cabeza describe un arco desde arriba a la izquierda (fuera del catálogo).
func _draw_hammer() -> void:
	var c := slot_center(hammer_slot)
	var r := slot_radius()
	var along := (_tip() - _hilt()).normalized()
	var away := along.orthogonal()  # el lado de la hoja que mira arriba a la izquierda
	if sparks > 0.0:  # chispas desde el punto del golpe, hacia fuera de la hoja
		var top := c + away * r
		for k in 9:
			var dir := away.rotated((k - 4) * 0.36 + 0.15 * sin(k * 2.3))
			var near := 6.0 + (1.0 - sparks) * (36.0 + 22.0 * fmod(k * 0.618, 1.0))
			draw_line(top + dir * near, top + dir * (near + 4.0 + 12.0 * sparks), Color("ffe6a0", sparks), 2.5)
	if hammer >= 1.0:
		return
	const HEAD := 27.0  # media cabeza, de cara a cara
	const HANDLE := 95.0
	var hit := c + away * (r + HEAD)  # la cara de la cabeza toca la runa
	var hand := hit - along * HANDLE
	var swing: float  # cuánto se aleja la cabeza de la hoja, en radianes, girando sobre la mano
	var alpha := 1.0
	if hammer < 0.4:
		var k := hammer / 0.4
		swing = lerpf(2.1, 1.6, 1.0 - (1.0 - k) * (1.0 - k))
		alpha = k
	elif hammer < HIT:
		var k := (hammer - 0.4) / (HIT - 0.4)
		swing = lerpf(1.6, 0.0, k * k)
	else:
		var k := (hammer - HIT) / (1.0 - HIT)
		swing = lerpf(0.0, 0.55, 1.0 - (1.0 - k) * (1.0 - k))
		alpha = 1.0 - k
	var arm := (along * HANDLE).rotated(-swing)  # de la mano a la cabeza
	draw_set_transform(hand + arm, (-arm).angle())  # x: de la cabeza a la mano; +y: hacia fuera de la hoja
	draw_line(Vector2.ZERO, Vector2(HANDLE + 10, 0), Color(PLUM, alpha), 13.0)  # mango
	draw_line(Vector2.ZERO, Vector2(HANDLE + 10, 0), Color(Color("7a5238"), alpha), 8.0)
	draw_rect(Rect2(-16, -HEAD, 32, HEAD * 2), Color(PLUM, alpha))  # cabeza
	draw_rect(Rect2(-13, -HEAD + 3, 26, HEAD * 2 - 6), Color(STEEL.darkened(0.15), alpha))
	draw_rect(Rect2(-13, -HEAD + 3, 26, 6), Color(BONE, alpha))  # la cara que golpea (la de -y, hacia la hoja), gastada
	draw_set_transform(Vector2.ZERO)


func _candado(center: Vector2, r: float) -> void:
	var body := Rect2(center + Vector2(-r, -r * 0.2), Vector2(r * 2, r * 1.4))
	draw_arc(center + Vector2(0, -r * 0.2), r * 0.6, PI, TAU, 8, BONE.darkened(0.3), 3.0)
	draw_rect(body, BONE.darkened(0.3))
