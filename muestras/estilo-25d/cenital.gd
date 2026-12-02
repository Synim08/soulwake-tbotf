extends "res://main.gd"
## Muestra cenital: la profundidad es la altura, no la distancia, y funciona en las ocho direcciones.
## Cada capa elevada se aleja del centro de la pantalla en proporción a su altura (factor f):
## posición = base + (base − centro_cámara) · (f − 1). f < 1 está por debajo del suelo, f > 1 por encima.

const W := 2400
const H := 1600
const PUENTE_X := 1200.0
const VIDA := Vector2(420, 360)  # centro de la zona ya recuperada
const LUNA := Vector2(1, 0.7)  # todas las sombras caen hacia abajo a la derecha

var elevados: Array = []  # [nodo, base, f]
var copas: Array = []  # [nodo, radio]
var camara: Camera2D


func _ready() -> void:
	rng.seed = 11
	ruido = NoiseTexture2D.new()
	ruido.seamless = true
	ruido.noise = FastNoiseLite.new()
	ruido.noise.frequency = 0.02
	tex_luz = _textura_luz()

	var cm := CanvasModulate.new()
	cm.color = Color(0.78, 0.80, 0.94)
	add_child(cm)
	_entorno()
	_luna()

	_hondonada()
	_suelo()
	_puente()
	_grietas()

	mundo = Node2D.new()
	mundo.y_sort_enabled = true
	add_child(mundo)
	_arboles()
	for d in [[Vector2(1500, 420), 16, 9], [Vector2(2050, 1000), 20, 10], [Vector2(900, 1380), 14, 7],
			[Vector2(1900, 1420), 12, 8], [Vector2(260, 900), 15, 8]]:
		_losa(d[0], d[1], d[2])
	_flores_recuperadas()
	_crear_caelan(Vector2(620, 560))
	camara = caelan.get_children().filter(func(n: Node) -> bool: return n is Camera2D)[0]
	camara.limit_right = W
	camara.limit_bottom = H
	_crear_centinela(Vector2(1780, 700))

	_esporas_cenital()
	_niebla_cenital(Rect2(0, 0, W, H), 0.13)
	_primer_plano()
	_interfaz()
	aviso.text = "Muestra cenital · Flechas/WASD en ocho direcciones · Espacio junto al centinela"
	if "--capturar" in OS.get_cmdline_user_args():
		_capturar()


func rio_y(x: float) -> float:
	return 1120.0 + sin(x * 0.003) * 110.0


func elevar(n: Node2D, base: Vector2, f: float) -> Node2D:
	n.position = base
	elevados.append([n, base, f])
	return n


# --- Luz de luna: dirección fija para todo el piso ---
func _luna() -> void:
	var l := DirectionalLight2D.new()
	l.color = Color("#9fb8d8")
	l.energy = 0.35
	l.height = 0.6
	l.rotation = LUNA.angle()
	add_child(l)


# --- Hondonada: queda por debajo del suelo (f < 1) y se ve a través del hueco ---
func _hondonada() -> void:
	var r := Dibujo.new(func(c: CanvasItem) -> void:
		var o := Vector2(W, H) / 2.0
		for x in range(-200, W + 200, P):
			var y0 := rio_y(x)
			for y in range(int(y0) - 80, int(y0) + 80, P):
				var d := absf(y - y0) / 80.0
				var col := Color("#03080b").lerp(Color("#0e2a33"), 1.0 - d)
				if (x / P + y / P) % 3 == 0:
					col = col.darkened(0.15)
				c.draw_rect(Rect2(Vector2(x, y) - o, Vector2(P, P)), col))
	r.z_index = -5
	add_child(elevar(r, Vector2(W, H) / 2.0, 0.9))
	var almas := emisivo(Dibujo.new(func(c: CanvasItem) -> void:
		var o := Vector2(W, H) / 2.0
		var q := RandomNumberGenerator.new()
		q.seed = 4
		for i in 260:  # corriente de almas en el fondo del barranco
			var x := q.randf_range(-200, W + 200)
			var y := rio_y(x) + q.randf_range(-22, 22)
			c.draw_rect(Rect2(Vector2(x, y) - o, Vector2(P * q.randi_range(2, 4), P)), VORTICE.darkened(0.2))), 1.7)
	almas.z_index = -4
	add_child(elevar(almas, Vector2(W, H) / 2.0, 0.9))
	for x in [300, 900, 1600, 2200]:
		var l := luz(self, Vector2(x, rio_y(x)), VORTICE, 0.5, 1.4)
		elevar(l, l.position, 0.9)


# --- Suelo como imagen: el barranco es transparente para que se vea la capa inferior ---
func _suelo() -> void:
	var ancho := W / P
	var alto := H / P
	var img := Image.create(ancho, alto, false, Image.FORMAT_RGBA8)
	var n := FastNoiseLite.new()
	n.frequency = 0.006
	n.seed = 2
	var q := RandomNumberGenerator.new()
	q.seed = 8
	for gy in alto:
		for gx in ancho:
			var x := gx * P
			var y := gy * P
			var d := absf(y - rio_y(x))
			if d < 50:
				img.set_pixel(gx, gy, Color(0, 0, 0, 0))
				continue
			var col := PETROLEO_M.darkened(0.12).lerp(PIZARRA.darkened(0.12), n.get_noise_2d(x, y) * 0.3 + 0.5)
			var vida := clampf(1.0 - Vector2(x, y).distance_to(VIDA) / 900.0, 0.0, 1.0)
			col = col.lerp(Color("#2e4d3a"), vida * 0.75)
			var camino := absf(y - (560.0 + sin(x * 0.0035) * 80.0))
			var bajada := absf(x - PUENTE_X - sin(y * 0.01) * 16.0) if y > 560 else 999.0
			var c := minf(camino, bajada)
			if c < 34:
				col = col.lerp(HUESO.darkened(0.5), (1.0 - c / 34.0) * 0.55)
			if d < 60:  # labio del barranco: el borde norte recibe luna, el sur cae en sombra
				col = col.lightened(0.25) if y < rio_y(x) else col.darkened(0.5)
			if (gx + gy) % 2 == 0 and q.randf() < 0.3:
				col = col.darkened(0.1)
			img.set_pixel(gx, gy, col)
	var s := Sprite2D.new()
	s.texture = ImageTexture.create_from_image(img)
	s.centered = false
	s.scale = Vector2(P, P)
	add_child(s)
	add_child(Dibujo.new(func(c: CanvasItem) -> void:  # huesos de la zona muerta
		for i in 70:
			var p := Vector2(q.randf_range(80, W - 80), q.randf_range(80, H - 80))
			if p.distance_to(VIDA) > 800 and absf(p.y - rio_y(p.x)) > 70:
				c.draw_rect(Rect2(p, Vector2(P * q.randi_range(2, 5), P)), HUESO.darkened(0.3))))


func _puente() -> void:
	var y0 := rio_y(PUENTE_X)
	var tronco := Dibujo.new(func(c: CanvasItem) -> void:
		c.draw_rect(Rect2(-18 + 10, -90 + 8, 40, 180), Color(0, 0, 0, 0.4))  # sombra hacia la luna
		c.draw_rect(Rect2(-20, -90, 40, 180), Color("#4a3a2c"))
		c.draw_rect(Rect2(-20, -90, 8, 180), Color("#6e5a40"))
		for k in range(-84, 90, 20):
			c.draw_rect(Rect2(-8, k, 20, P), Color("#3a2c22"))
		c.draw_rect(Rect2(-22, -96, 44, 10), Color("#7a654a")))  # corte del tronco caído
	tronco.position = Vector2(PUENTE_X, y0)
	add_child(tronco)


func _grietas() -> void:
	add_child(emisivo(Dibujo.new(func(c: CanvasItem) -> void:
		var q := RandomNumberGenerator.new()
		q.seed = 21
		for i in 14:
			var p := Vector2(q.randf_range(900, W - 100), q.randf_range(120, H - 120))
			if absf(p.y - rio_y(p.x)) < 80:
				continue
			for s in 8:
				c.draw_rect(Rect2(p, Vector2(P, P)), VORTICE.darkened(0.2))
				p += Vector2(P * q.randi_range(-1, 1), P * q.randi_range(0, 1)) + Vector2(0, P * 0.5)), 1.6))


# --- Árboles: tronco en el mundo (y-sort), copa elevada que se inclina hacia fuera ---
func _arboles() -> void:
	var puestos: Array[Vector2] = []
	while puestos.size() < 26:
		var p := Vector2(rng.randf_range(120, W - 120), rng.randf_range(160, H - 100))
		if absf(p.y - rio_y(p.x)) < 130 or absf(p.y - (560 + sin(p.x * 0.0035) * 80)) < 90:
			continue
		if p.distance_to(Vector2(1780, 700)) < 220 or absf(p.x - PUENTE_X) < 120:
			continue
		if puestos.any(func(o: Vector2) -> bool: return o.distance_to(p) < 190):
			continue
		puestos.append(p)
	for p in puestos:
		var vivo := p.distance_to(VIDA) < 650
		_arbol(p, vivo, rng.randi_range(70, 105))


func _arbol(pos: Vector2, vivo: bool, radio: int) -> void:
	var tronco := Dibujo.new(func(c: CanvasItem) -> void:
		var som := LUNA.normalized() * 40
		c.draw_circle(som + Vector2(0, -6), radio * 0.55, Color(0, 0, 0, 0.32))  # sombra de la copa
		c.draw_rect(Rect2(-14, -6, 28, 10), Color(0, 0, 0, 0.35))
		for k in 3:  # raíces
			c.draw_rect(Rect2(-22 + k * 16, -4, 10, 6), Color("#2e2520"))
		c.draw_rect(Rect2(-9, -64, 18, 62), Color("#3a2e26"))
		c.draw_rect(Rect2(-9, -64, 5, 62), Color("#56463a")))
	tronco.position = pos
	mundo.add_child(tronco)

	var q := RandomNumberGenerator.new()
	q.seed = int(pos.x * 7 + pos.y)
	var copa := Dibujo.new(func(c: CanvasItem) -> void:
		if vivo:
			for i in 260:
				var a := q.randf() * TAU
				var rr := sqrt(q.randf()) * radio
				var v := Vector2(cos(a), sin(a) * 0.85) * rr
				var luz_luna := clampf(-v.normalized().dot(LUNA.normalized()) * rr / radio, 0.0, 1.0)
				var col := Color("#163a33").lerp(Color("#2f6a55"), luz_luna)
				c.draw_rect(Rect2(v.snapped(Vector2(P, P)), Vector2(P * 3, P * 3)), col)
		else:
			for b in 7:  # ramas desnudas desde el centro
				var a := b * TAU / 7 + q.randf() * 0.5
				var p := Vector2.ZERO
				for s in int(radio / 8.0):
					p += Vector2(cos(a), sin(a)).snapped(Vector2(0.5, 0.5)) * 8 + Vector2(q.randf_range(-3, 3), q.randf_range(-3, 3))
					c.draw_rect(Rect2(p.snapped(Vector2(P, P)), Vector2(P * 2, P * 2)), Color("#2a2228"))
					if s % 3 == 2:
						c.draw_rect(Rect2((p + Vector2(8, -6)).snapped(Vector2(P, P)), Vector2(P, P)), Color("#2a2228")))
	copa.z_index = 10
	add_child(elevar(copa, pos + Vector2(0, -60), 1.12))
	copas.append([copa, radio])
	if vivo:
		var flores := emisivo(Dibujo.new(func(c: CanvasItem) -> void:
			for i in 10:
				var a := q.randf() * TAU
				var v := Vector2(cos(a), sin(a)) * q.randf_range(0.2, 0.85) * radio
				c.draw_rect(Rect2(v.snapped(Vector2(P, P)), Vector2(P * 2, P * 2)), FLORACION if i % 3 else VORTICE)), 1.8)
		flores.z_index = 11
		add_child(elevar(flores, pos + Vector2(0, -60), 1.12))
		copas.append([flores, radio])


func _flores_recuperadas() -> void:
	for i in 80:
		var a := rng.randf() * TAU
		var p := VIDA + Vector2(cos(a), sin(a)) * sqrt(rng.randf()) * 620
		if absf(p.y - rio_y(p.x)) < 70 or p.x < 40 or p.y < 40:
			continue
		var f := Flor.new(FLORACION if rng.randf() < 0.55 else VORTICE, rng.randi_range(2, 4))
		f.position = p
		mundo.add_child(emisivo(f, 1.0 + rng.randf() * 1.6))
	for p in [Vector2(250, 280), Vector2(640, 380), Vector2(380, 640)]:
		luz(self, p, FLORACION if p.x > 300 else MUSGO, 0.7, 2.2)


func _primer_plano() -> void:
	# hojas y raíces muy altas (f = 1.3): solo en el borde del recinto, nunca sobre el área de juego
	var negro := Color("#05080a")
	var q := RandomNumberGenerator.new()
	q.seed = 30
	var bordes: Array[Vector2] = []
	for x in range(0, W + 1, 260):
		bordes.append_array([Vector2(x, -20), Vector2(x, H + 20)])
	for y in range(0, H + 1, 260):
		bordes.append_array([Vector2(-20, y), Vector2(W + 20, y)])
	for b in bordes:
		var radio := q.randi_range(60, 120)
		var mata := Dibujo.new(func(c: CanvasItem) -> void:
			for i in 90:
				var a := q.randf() * TAU
				c.draw_rect(Rect2((Vector2(cos(a), sin(a)) * sqrt(q.randf()) * radio).snapped(Vector2(P, P)), Vector2(P * 3, P * 3)), negro))
		mata.z_index = 20
		add_child(elevar(mata, b, 1.3))


func _niebla_cenital(area: Rect2, densidad: float) -> void:
	var n := ColorRect.new()
	n.position = area.position
	n.size = area.size
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	n.z_index = 5
	var m := ShaderMaterial.new()
	m.shader = load("res://niebla_cenital.gdshader")
	m.set_shader_parameter("ruido", ruido)
	m.set_shader_parameter("densidad", densidad)
	n.material = m
	add_child(n)


func _esporas_cenital() -> void:
	var p := GPUParticles2D.new()
	p.amount = 120
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.position = Vector2(W, H) / 2.0
	p.z_index = 6
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(W / 2.0, H / 2.0, 0)
	m.gravity = Vector3(5, 3, 0)
	m.initial_velocity_min = 2
	m.initial_velocity_max = 8
	m.spread = 180
	m.scale_min = 2
	m.scale_max = 4
	var g := Gradient.new()
	g.set_color(0, Color(VORTICE, 0))
	g.set_color(1, Color(FLORACION, 0))
	g.add_point(0.5, Color(VORTICE_FOCO, 0.9))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	m.color_ramp = gt
	p.process_material = m
	add_child(emisivo(p, 1.8))


# --- Movimiento libre a la misma velocidad en todas las direcciones ---
func _puede_pisar(p: Vector2) -> bool:
	return absf(p.y - rio_y(p.x)) > 56 or absf(p.x - PUENTE_X) < 18


func _process(delta: float) -> void:
	var v := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	v += Vector2(float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)),
		float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W)))
	v = v.limit_length(1.0)
	var destino := (caelan.position + v * 240.0 * delta).clamp(Vector2(60, 90), Vector2(W - 60, H - 40))
	if _puede_pisar(destino):
		caelan.position = destino
	if v != Vector2.ZERO:
		dir_actual = ("right" if v.x > 0 else "left") if absf(v.x) > absf(v.y) else ("front" if v.y > 0 else "back")
	var estado := "run" if v != Vector2.ZERO else "idle"
	caelan.texture = hojas["%s_%s" % [dir_actual, estado]]
	var cuadros := 8 if estado == "run" else 4
	caelan.hframes = cuadros
	tiempo_anim += delta * (12.0 if estado == "run" else 4.0)
	caelan.frame = int(tiempo_anim) % cuadros
	if not liberado and Input.is_action_just_pressed("ui_accept") \
			and caelan.position.distance_to(centinela.position) < 200:
		_liberar()
	_actualizar_alturas(delta)


func _actualizar_alturas(delta: float) -> void:
	var c := camara.get_screen_center_position()
	for e in elevados:
		e[0].position = e[1] + (e[1] - c) * (e[2] - 1.0)
	# la copa se aclara si hay alguien debajo: el combate nunca queda oculto
	var cuerpos := [caelan.position + Vector2(0, -30)]
	if is_instance_valid(centinela) and not liberado:
		cuerpos.append(centinela.position + Vector2(0, -40))
	for k in copas:
		var copa: Node2D = k[0]
		var tapa := cuerpos.any(func(p: Vector2) -> bool: return p.distance_to(copa.position) < k[1] * 1.05)
		copa.self_modulate.a = move_toward(copa.self_modulate.a, 0.28 if tapa else 1.0, delta * 4.0)


# --- Capturas: godot --path . res://cenital.tscn -- --capturar ---
func _capturar() -> void:
	var shots := ProjectSettings.globalize_path("res://capturas/cenital-")
	await _foto(shots + "1-recuperada.png", 1.2)
	caelan.position = Vector2(PUENTE_X, rio_y(PUENTE_X) + 30)
	dir_actual = "back"
	await _foto(shots + "2-puente.png", 0.8)
	var copa_cerca: Node2D = copas.reduce(func(a, b) -> Array:
		return a if a[0].position.distance_to(Vector2(560, 760)) < b[0].position.distance_to(Vector2(560, 760)) else b)[0]
	caelan.position = elevados.filter(func(e) -> bool: return e[0] == copa_cerca)[0][1] + Vector2(10, 50)
	dir_actual = "front"
	await _foto(shots + "3-bajo-copa.png", 1.0)
	caelan.position = Vector2(1600, 760)
	dir_actual = "right"
	await _foto(shots + "4-antes.png", 0.8)
	_liberar()
	await _foto(shots + "5-despues.png", 3.4)
	get_tree().quit()
