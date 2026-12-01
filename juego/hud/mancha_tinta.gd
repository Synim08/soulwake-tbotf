extends RefCounted
## Las piezas de la HUD como grandes salpicaduras de tinta en pixel art (D35):
## - charcos redondos fundidos a lo largo del borde, para que no se lea una caja;
## - lenguas que salen disparadas y se afinan, gotas sueltas y algún chorreón hacia abajo;
## - tinta ciruela con grano de aguada, más densa en el borde, y un filo de papel hueso alrededor,
##   como el margen de los recortables de la maqueta.
## Todo en píxeles del dibujo; quien la usa la escala con filtro nearest.

const PAPEL := Color("d9cbb0")
const TINTA := Color("281820")
const TINTA_AGUA := Color("3e2834")
const BORDE := Color("160c12")
const AGUADA := Color("4a3242")
const AGUADA_GRANO := Color("56394c")
const AGUADA_BORDE := Color("2e1c28")
const RESERVA := 5  # anillo libre: gotas y púas que pasan de pad no se cortan contra el borde de la imagen


## Imagen de (w + 2·(pad + RESERVA)) al cuadrado: la mancha cubre el rectángulo central de w × h
## y salpica hasta unos pad píxeles más allá.
## sobria: una aguada para piezas que van dentro de otra mancha (los botones de un menú):
## más clara, sin púas ni gotas ni filo de papel, para no amontonar bordes.
static func imagen(w: int, h: int, pad: int, semilla: int, sobria := false) -> Image:
	var rng := RandomNumberGenerator.new()
	rng.seed = semilla
	var ancho := w + 2 * (pad + RESERVA)
	var alto := h + 2 * (pad + RESERVA)
	var tinta := PackedByteArray()
	tinta.resize(ancho * alto)
	var c := Vector2(ancho, alto) / 2.0
	var r0 := Rect2(c - Vector2(w, h) / 2.0, Vector2(w, h))
	# el cuerpo: un rectángulo de esquinas redondas, algo metido hacia dentro
	var esquina := minf(6.0, h / 3.0)
	var cuerpo := r0.grow(-2.0)
	_rect(tinta, ancho, cuerpo.grow_individual(-esquina, 0, -esquina, 0))
	_rect(tinta, ancho, cuerpo.grow_individual(0, -esquina, 0, -esquina))
	for p in [cuerpo.position, Vector2(cuerpo.end.x, cuerpo.position.y), cuerpo.end, Vector2(cuerpo.position.x, cuerpo.end.y)]:
		_circulo(tinta, ancho, alto, p + (cuerpo.get_center() - p).sign() * esquina, esquina)
	# lóbulos a lo largo del borde
	var perimetro := 2.0 * (w + h)
	for i in int(perimetro / 5.0):
		var t := rng.randf() * perimetro
		var p := _en_el_borde(r0, t)
		_circulo(tinta, ancho, alto, p + Vector2(rng.randf_range(-3, 3), rng.randf_range(-3, 3)), rng.randf_range(1.5, minf(3.0 if sobria else 8.0, h * 0.5)))
	if not sobria:
		# púas: salpicones finos y afilados que salen del borde, como el borrón de los golpes
		for i in maxi(10, int(perimetro / 5.0)):
			var p := _en_el_borde(r0, rng.randf() * perimetro)
			var dir := ((p - c) / Vector2(w, h)).normalized().rotated(rng.randf_range(-0.4, 0.4))
			var largo := rng.randf_range(pad * 0.45, pad - 1.0)
			var grueso := rng.randf_range(1.5, 3.0)
			var pasos := int(largo * 2.0)
			for k in pasos + 1:
				var f := float(k) / pasos
				_circulo(tinta, ancho, alto, p + dir * largo * f, grueso * (1.0 - f))
			if rng.randf() < 0.35:  # alguna púa suelta una gota más allá
				_circulo(tinta, ancho, alto, p + dir * (largo + rng.randf_range(2.0, 4.0)), 0.5)
		# lenguas disparadas, con su gota al final
		for i in maxi(3, w / 16):
			var a := rng.randf() * TAU
			var dir := Vector2(cos(a), sin(a))
			var base := c + Vector2(dir.x * w, dir.y * h) * 0.45
			var largo := rng.randf_range(pad * 0.7, pad - 1.0)
			var fin := base + Vector2(dir.x, dir.y * 0.8) * largo
			for k in 6:
				var f := k / 5.0
				_circulo(tinta, ancho, alto, base.lerp(fin, f), 3.4 * (1.0 - f) + 0.5)
			if rng.randf() < 0.7:
				_circulo(tinta, ancho, alto, fin + Vector2(dir.x * 3.0, dir.y * 2.4), 1.2)
		# gotas sueltas
		for i in 6 + w / 8:
			var a := rng.randf() * TAU
			var p := c + Vector2(cos(a) * (w / 2.0 + rng.randf_range(4.0, pad - 2.0)), sin(a) * (h / 2.0 + rng.randf_range(3.0, pad - 2.0)))
			_circulo(tinta, ancho, alto, p, [0.5, 0.5, 1.0, 1.0, 1.0, 2.0, 3.0][rng.randi() % 7])
		# chorreones que caen del borde inferior
		if h >= 20:
			for i in 2:
				var x := rng.randf_range(r0.position.x + 6.0, r0.end.x - 6.0)
				var largo := rng.randi_range(3, pad - 1)
				_rect(tinta, ancho, Rect2(x - 1.0, r0.end.y - 2.0, 2.0, largo + 2.0))
				_circulo(tinta, ancho, alto, Vector2(x, r0.end.y + largo), 1.5)
		# borde roído: algún píxel del filo se queda sin tinta (fuera del cuerpo, para no tocar el texto)
		var roido := tinta.duplicate()
		for y in alto:
			for x in ancho:
				if tinta[y * ancho + x] and not r0.grow(-1.0).has_point(Vector2(x, y)) and rng.randf() < 0.3:
					for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
						if not _hay(tinta, ancho, alto, x + d.x, y + d.y):
							roido[y * ancho + x] = 0
							break
		tinta = roido
	# color: papel alrededor, borde denso, aguada con grano por dentro
	var img := Image.create(ancho, alto, false, Image.FORMAT_RGBA8)
	for y in alto:
		for x in ancho:
			if tinta[y * ancho + x]:
				var borde := false
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2)]:
					if not _hay(tinta, ancho, alto, x + d.x, y + d.y):
						borde = true
						break
				if sobria:
					img.set_pixel(x, y, AGUADA_BORDE if borde else (AGUADA_GRANO if rng.randf() < 0.18 else AGUADA))
				else:
					img.set_pixel(x, y, Color(BORDE, 0.94) if borde else Color(TINTA_AGUA if rng.randf() < 0.18 else TINTA, 0.94))
			elif not sobria:
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]:
					if _hay(tinta, ancho, alto, x + d.x, y + d.y):
						img.set_pixel(x, y, PAPEL)
						break
	return img


static func _hay(tinta: PackedByteArray, ancho: int, alto: int, x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < ancho and y < alto and tinta[y * ancho + x] != 0


static func _rect(tinta: PackedByteArray, ancho: int, r: Rect2) -> void:
	var alto := tinta.size() / ancho
	for y in range(maxi(0, floori(r.position.y)), mini(alto, ceili(r.end.y))):
		for x in range(maxi(0, floori(r.position.x)), mini(ancho, ceili(r.end.x))):
			tinta[y * ancho + x] = 1


static func _circulo(tinta: PackedByteArray, ancho: int, alto: int, p: Vector2, r: float) -> void:
	for y in range(maxi(0, floori(p.y - r)), mini(alto, ceili(p.y + r) + 1)):
		for x in range(maxi(0, floori(p.x - r)), mini(ancho, ceili(p.x + r) + 1)):
			if Vector2(x + 0.5, y + 0.5).distance_to(p) <= r + 0.5:
				tinta[y * ancho + x] = 1


static func _en_el_borde(r: Rect2, t: float) -> Vector2:
	var w := r.size.x
	var h := r.size.y
	if t < w:
		return r.position + Vector2(t, 0)
	if t < w + h:
		return Vector2(r.end.x, r.position.y + t - w)
	if t < 2 * w + h:
		return Vector2(r.end.x - (t - w - h), r.end.y)
	return Vector2(r.position.x, r.end.y - (t - 2 * w - h))
