extends Control
## La espada de la herrería, en grande y en diagonal, con sus huecos sobre la hoja:
## llenos con el color del añadido, vacíos con el borde a trazos y cerrados con un candado.

const Forge = preload("res://realtime/forge.gd")
const BONE := Color("d9cbb0")
const PLUM := Color("281820")
const STEEL := Color("b9b2a6")

var slots := 1  # huecos abiertos por el temple
var weapon := "sword"  # la pestaña: espada, mazo (cabeza gorda con los huecos) o lanza (huecos en el asta)
var locked := false  # el arma aún no está forjada: solo se ve su silueta, sin huecos
var reveal := 1.0  # forjar el arma: la brocha la pinta del pomo (0) a la punta (1)
var hammer_at := Vector2.INF  # el martillo golpea aquí en vez de en un hueco (al forjar)
var splats: Array = []  # [punto, avance 0..1]: tinta que salta con cada golpe de la forja
const SILHOUETTE := Color("3b2a30")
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
	if weapon == "mace":  # en triángulo sobre la cara cuadrada: dos abajo y uno arriba
		var along := (_tip() - _hilt()).normalized()
		var side := _head_start().distance_to(_tip())
		var spots := [Vector2(0.27, -0.24), Vector2(0.27, 0.24), Vector2(0.72, 0.0)]
		return _head_start() + along * side * spots[i].x + along.orthogonal() * side * spots[i].y
	if weapon == "spear":  # en fila sobre el asta, bajo la hoja
		return _hilt().lerp(_tip(), 0.04 + 0.2 * i)
	return _hilt().lerp(_tip(), 0.22 + 0.22 * i)


func _head_start() -> Vector2:  # donde el mango del mazo entra en la cabeza
	return _hilt().lerp(_tip(), 0.46)


func slot_radius() -> float:
	return size.x * 0.05 * 1.25


func _tip() -> Vector2:
	if weapon == "mace":  # la cabeza cuadrada sobresale por los lados: la punta baja para no tapar las pestañas
		return Vector2(size.x * 0.80, size.y * 0.22)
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
	if weapon == "mace":
		_draw_mace(half, along, across)
	elif weapon == "spear":
		_draw_spear(half, along, across)
	else:
		_draw_sword(s, tip, hilt, half, along, across)
	for k in splats.size():
		_salpicadura(splats[k][0], PLUM.lightened(0.15), splats[k][1], 7 + k)
	# huecos repartidos por la hoja (o por la cabeza del mazo)
	for i in (0 if locked or reveal < 1.0 else Forge.MAX_SLOTS):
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
	_draw_tail()


## Un punto del eje del arma: 0 en el pomo, 1 en la punta.
func axis_point(f: float) -> Vector2:
	return _pommel().lerp(_tip(), f)


func _pommel() -> Vector2:
	return _hilt() - (_tip() - _hilt()).normalized() * (size.x * 0.16 + 8.0)


func set_reveal(value: float) -> void:
	reveal = value
	queue_redraw()


## Un golpe de la forja: la tinta sale disparada desde `at` y se seca.
func splat(at: Vector2) -> void:
	var entry := [at, 0.0]
	splats.append(entry)
	var t := create_tween()
	t.tween_method(func(e: float) -> void:
		entry[1] = e
		queue_redraw(), 0.0, 1.0, 0.7)
	t.tween_callback(func() -> void: splats.erase(entry))


func _draw_mace(half: float, along: Vector2, across: Vector2) -> void:
	var start := _head_start()
	var grip_end := _hilt() - along * size.x * 0.16
	var tip := _tip()
	var w := start.distance_to(tip) * 0.5  # media anchura: la cabeza es un bloque cuadrado
	var bevel := 8.0  # esquinas apenas achaflanadas
	var head := PackedVector2Array([start + across * (w - bevel), start + along * bevel + across * w, tip - along * bevel + across * w, tip + across * (w - bevel),
		tip - across * (w - bevel), tip - along * bevel - across * w, start + along * bevel - across * w, start - across * (w - bevel)])
	var grip := half * 0.75 + 2.0
	var handle := PackedVector2Array([grip_end + across * grip, start + along * 4 + across * grip, start + along * 4 - across * grip, grip_end - across * grip])
	var knob := PackedVector2Array()
	for k in 20:
		knob.append(_pommel() + Vector2.from_angle(TAU * k / 20.0) * (half * 1.1 + 2))
	var parts := [handle, knob, head]
	if locked:
		_veil(parts, w, along, across)
		return
	draw_line(start, grip_end, PLUM, half * 1.5 + 4)  # mango(start, grip_end, PLUM, half * 1.5 + 4)  # mango
	draw_line(start, grip_end, Color("7a5238"), half * 1.5)
	for k in 3:  # tiras de cuero del puño
		var at := grip_end.lerp(_hilt(), 0.2 + 0.3 * k)
		draw_line(at - across * half * 0.75, at + across * half * 0.75 + along * 6, PLUM, 2.0)
	draw_circle(grip_end - along * 8, half * 1.1 + 2, PLUM)
	draw_circle(grip_end - along * 8, half * 1.1, BONE)
	draw_colored_polygon(head, STEEL)
	for k in 2:  # dos aros de hierro que cierran la cabeza
		var at := start.lerp(tip, 0.08 + 0.84 * k)
		draw_line(at + across * w, at - across * w, BONE.darkened(0.15), 5.0)
	draw_polyline(head + PackedVector2Array([head[0]]), PLUM, 4.0)
	_veil(parts, w, along, across)


## La lanza: asta larga de madera con regatón y una hoja de punta, tinta D35.
func _draw_spear(half: float, along: Vector2, across: Vector2) -> void:
	var tip := _tip()
	var neck := _hilt().lerp(tip, 0.62)  # donde la hoja sale del asta
	var butt := _pommel()
	var r := half * 0.55  # media anchura del asta
	var w := half * 1.5  # media anchura de la hoja
	var shaft := PackedVector2Array([butt + across * r, neck + across * r, neck - across * r, butt - across * r])
	var belly := neck.lerp(tip, 0.35)
	var head := PackedVector2Array([neck + across * w * 0.45, belly + across * w, tip, belly - across * w, neck - across * w * 0.45])
	var parts := [shaft, head]
	if locked:
		_veil(parts, w, along, across)
		return
	draw_colored_polygon(shaft, Color("7a5238"))
	draw_polyline(shaft + PackedVector2Array([shaft[0]]), PLUM, 4.0)
	draw_colored_polygon(head, STEEL)
	draw_line(neck, tip - along * half, BONE.darkened(0.15), 2.0)  # el nervio de la hoja
	draw_polyline(head + PackedVector2Array([head[0]]), PLUM, 4.0)
	for k in 2:  # ataduras de cuero bajo la hoja
		var at := neck - along * (6.0 + 9.0 * k)
		draw_line(at + across * (r + 2.0), at - across * (r + 2.0), PLUM, 3.0)
	draw_circle(butt, r + 3.0, PLUM)  # regatón
	draw_circle(butt, r + 1.0, BONE)
	_veil(parts, w, along, across)


## Sin forjar, la silueta; forjándose, lo que la brocha aún no ha pintado y la brocha.
## w: media anchura de lo que barre la brocha.
func _veil(parts: Array, w: float, along: Vector2, across: Vector2) -> void:
	if locked:  # la silueta en tinta, con un filo de hueso para que se lea
		for part: PackedVector2Array in parts:
			draw_colored_polygon(part, SILHOUETTE)
			draw_polyline(part + PackedVector2Array([part[0]]), Color(BONE, 0.3), 2.0)
		return
	if reveal >= 1.0:
		return
	# lo que la brocha aún no ha pintado sigue en silueta
	var edge := axis_point(reveal)
	var far := 2000.0
	var rest := PackedVector2Array([edge + across * far, edge + across * far + along * far, edge - across * far + along * far, edge - across * far])
	for part: PackedVector2Array in parts:
		for piece in Geometry2D.intersect_polygons(part, rest):
			draw_colored_polygon(piece, SILHOUETTE)
	# la brocha va y viene de lado a lado mientras avanza
	var sweep := sin(reveal * TAU * 4.0) * w * 0.8
	var bristle := edge + across * sweep
	var back := (-along * 0.35 - across * signf(cos(reveal * TAU * 4.0)) * 0.9).normalized()
	draw_line(bristle + back * 22, bristle + back * 70, PLUM, 9.0)  # mango de la brocha
	draw_line(bristle + back * 22, bristle + back * 70, Color("7a5238"), 5.0)
	draw_line(bristle + back * 12, bristle + back * 24, PLUM, 13.0)  # virola
	draw_line(bristle + back * 12, bristle + back * 24, STEEL, 9.0)
	var side := back.orthogonal()
	var tuft := PackedVector2Array([bristle + back * 13 + side * 7, bristle + side * 3, bristle - side * 3, bristle + back * 13 - side * 7])
	draw_colored_polygon(tuft, PLUM)  # pelo cargado de tinta


func _draw_sword(s: Vector2, tip: Vector2, hilt: Vector2, half: float, along: Vector2, across: Vector2) -> void:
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



func _draw_tail() -> void:
	if eject < 1.0 and Forge.ADDONS.has(eject_id):  # sube, gira y cae fuera de la hoja
		var c := slot_center(eject_slot)
		draw_set_transform(c + Vector2(120 * eject, -150 * eject + 360 * eject * eject), eject * 7.0)
		_runa(Vector2.ZERO, slot_radius(), eject_id, 1.0 - eject * eject * eject)
		draw_set_transform(Vector2.ZERO)
	if hammer_slot >= 0 or hammer_at != Vector2.INF:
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
	var c := hammer_at if hammer_at != Vector2.INF else slot_center(hammer_slot)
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
