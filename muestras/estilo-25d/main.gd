extends Node2D
## Muestra de la ruta A: pixel art 2D con luz, normales, glow, parallax y niebla.
## Tema «La muerte florece»: lo muerto es frío y apagado; solo brilla lo que vuelve a la vida.

const P := 4  # tamaño del píxel de mundo, igual que forest_room_art.gd
const ANCHO := 2600
const SUELO := 300  # línea donde empieza el terreno transitable (horizonte de la ladera)
const RECUPERADA := 1000  # x hasta donde la zona ya floreció
const EMISIVO := 3.0  # multiplicador HDR para que solo lo vivo pase el umbral del glow

# Paleta de DIRECCION-VISUAL.md ampliada con la propuesta «La muerte florece».
const PETROLEO := Color("#10242B")
const PETROLEO_M := Color("#203F43")
const PIZARRA := Color("#4A5560")
const HUESO := Color("#D9CBB0")
const LUTO := Color("#3A2340")
const CIRUELA := Color("#6B3A73")
const VORTICE := Color("#53CFC0")
const VORTICE_FOCO := Color("#D0FFF0")
const FLORACION := Color("#E0559A")
const MUSGO := Color("#7FD67A")
const AMBAR := Color("#F2A541")

class Dibujo extends Node2D:
	var pintar: Callable
	func _init(f: Callable) -> void: pintar = f
	func _draw() -> void: pintar.call(self)

class Flor extends Node2D:
	var color: Color
	var alto: int
	func _init(c: Color, h: int) -> void:
		color = c
		alto = h
	func _draw() -> void:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.5, 1.5))
		draw_rect(Rect2(-1, -alto * 3, 2, alto * 3), Color("#1f3a2a"))
		var cabeza := Vector2(0, -alto * 3)
		for d in [Vector2(-3, 0), Vector2(3, 0), Vector2(0, -3), Vector2(0, 3)]:
			draw_rect(Rect2(cabeza + d - Vector2(2, 2), Vector2(4, 4)), color)
		draw_rect(Rect2(cabeza - Vector2(1.5, 1.5), Vector2(3, 3)), Color(1, 0.95, 0.8))

var rng := RandomNumberGenerator.new()
var caelan: Sprite2D
var hojas := {}
var dir_actual := "front"
var tiempo_anim := 0.0
var centinela: Sprite2D
var centinela_luz: PointLight2D
var liberado := false
var mundo: Node2D
var ruido: NoiseTexture2D
var tex_luz: GradientTexture2D
var aviso: Label


func _ready() -> void:
	rng.seed = 7
	ruido = NoiseTexture2D.new()
	ruido.seamless = true
	ruido.noise = FastNoiseLite.new()
	ruido.noise.frequency = 0.02
	tex_luz = _textura_luz()

	var cm := CanvasModulate.new()
	cm.color = Color(0.74, 0.75, 0.90)  # noche fría: la base muerta queda apagada
	add_child(cm)
	_entorno()
	_capa_lejana()
	_capa_media()
	add_child(Dibujo.new(_pintar_suelo))
	_grietas_vortice()
	_niebla(Rect2(0, SUELO - 60, ANCHO, 200), 0.22, Color(0.55, 0.6, 0.72))

	mundo = Node2D.new()
	mundo.y_sort_enabled = true
	add_child(mundo)
	_rocas()
	_zona_recuperada()
	_crear_caelan(Vector2(560, 540))
	_crear_centinela(Vector2(1780, 500))

	_esporas()
	_capa_frontal()
	_niebla(Rect2(0, 600, ANCHO, 160), 0.25, Color(0.5, 0.55, 0.7))
	_interfaz()

	if "--capturar" in OS.get_cmdline_user_args():
		_capturar()


# --- Entorno: glow solo para colores por encima de 1 (lo vivo) ---
func _entorno() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_CANVAS
	env.glow_enabled = true
	env.glow_hdr_threshold = 1.0
	env.glow_intensity = 0.9
	env.glow_bloom = 0.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	for i in 7:
		env.set_glow_level(i, 1.0 if i in [1, 2, 3, 4] else 0.0)
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)


func _textura_luz() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.35, Color(1, 1, 1, 0.45))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	t.width = 256
	t.height = 256
	return t


func luz(padre: Node, pos: Vector2, color: Color, energia: float, escala: float) -> PointLight2D:
	var l := PointLight2D.new()
	l.texture = tex_luz
	l.position = pos
	l.color = color
	l.energy = energia * 1.6
	l.texture_scale = escala * 1.4
	l.height = 40.0  # altura sobre el plano: hace que las normales den volumen
	padre.add_child(l)
	return l


func emisivo(n: CanvasItem, fuerza: float = EMISIVO) -> CanvasItem:
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	n.material = m
	n.modulate = Color(fuerza, fuerza, fuerza)
	return n


# --- Capas de parallax: la profundidad la dan velocidad, tono y contraste ---
func _parallax(escala: float, z: int) -> Parallax2D:
	var p := Parallax2D.new()
	p.scroll_scale = Vector2(escala, 1.0)
	p.z_index = z
	add_child(p)
	return p


func _capa_lejana() -> void:
	var p := _parallax(0.15, -30)
	p.add_child(Dibujo.new(func(c: CanvasItem) -> void:
		for y in range(0, SUELO + 40, P):  # cielo: petróleo arriba, luto cerca del horizonte
			var t := float(y) / (SUELO + 40)
			c.draw_rect(Rect2(-200, y, 2200, P), PETROLEO_M.darkened(0.1).lerp(CIRUELA.darkened(0.15), t * t))
		_cordillera(c, 150, 0.6, LUTO.lightened(0.08), 11)
		_cordillera(c, 205, 1.0, PETROLEO.lerp(LUTO, 0.5), 23)
		# el faro apagado en la cumbre: el objetivo de la campaña, visible desde lejos
		c.draw_rect(Rect2(372, 96, 12, 40), Color("#1c1a24"))
		c.draw_rect(Rect2(368, 88, 20, 8), Color("#1c1a24"))))
	var brasa := emisivo(Dibujo.new(func(c: CanvasItem) -> void:
		c.draw_rect(Rect2(376, 90, 4, 4), AMBAR)), 2.4)
	p.add_child(brasa)
	luz(p, Vector2(378, 92), AMBAR, 0.6, 0.35)


func _cordillera(c: CanvasItem, base: int, rugosidad: float, color: Color, semilla: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = semilla
	var h := 0.0
	for x in range(-200, 2000, P * 2):
		h = clamp(h + r.randf_range(-6, 6) * rugosidad, -60, 40)
		var cumbre := base - 40 + h - (60.0 if absi(x - 378) < 50 and semilla == 23 else 0.0)
		c.draw_rect(Rect2(x, cumbre, P * 2, SUELO + 40 - cumbre), color)


func _capa_media() -> void:
	var p := _parallax(0.5, -20)
	var tono := PETROLEO_M.darkened(0.2)
	p.add_child(Dibujo.new(func(c: CanvasItem) -> void:
		var r := RandomNumberGenerator.new()
		r.seed = 5
		for i in 14:  # árboles muertos y columnas rotas de la ladera
			var x := i * 150 + r.randi_range(-30, 30)
			if i % 3 == 1:
				c.draw_rect(Rect2(x, 170, 24, 140), tono)
				c.draw_rect(Rect2(x - 6, 160, 36, 12), tono)
				c.draw_rect(Rect2(x + 4, 150, 12, 10), tono)
			else:
				var alto := r.randi_range(120, 190)
				c.draw_rect(Rect2(x, SUELO + 10 - alto, 8, alto), tono)
				for b in 4:
					var by := SUELO + 10 - alto + b * 26 + 10
					var lado := -1 if b % 2 == 0 else 1
					c.draw_rect(Rect2(x + (8 if lado > 0 else -28), by, 28, 4), tono)
					c.draw_rect(Rect2(x + (32 if lado > 0 else -32), by - 8, 4, 8), tono)
		c.draw_rect(Rect2(-100, SUELO - 6, 2200, 30), tono)))
	# runas del Vórtice que aún laten en las columnas
	var runas := emisivo(Dibujo.new(func(c: CanvasItem) -> void:
		for i in [1, 4, 7, 10, 13]:
			c.draw_rect(Rect2(i * 150 + 10, 220, 4, 8), VORTICE)), 1.8)
	p.add_child(runas)


func _capa_frontal() -> void:
	var p := _parallax(1.3, 20)
	p.add_child(Dibujo.new(func(c: CanvasItem) -> void:
		var r := RandomNumberGenerator.new()
		r.seed = 9
		var negro := Color("#05080a")
		for x in range(-100, ANCHO * 1.4, 220):  # matas y piedras de primer plano
			var w := r.randi_range(60, 140)
			var h := r.randi_range(30, 70)
			for k in range(0, w, P * 2):
				var hh := h * sin(PI * k / w) + r.randi_range(0, 18)
				c.draw_rect(Rect2(x + k, 720 - hh, P * 2, hh), negro)
		for x in range(0, ANCHO * 1.4, 170):  # raíces colgantes arriba
			var largo := r.randi_range(30, 110)
			for k in range(0, largo, P):
				c.draw_rect(Rect2(x + sin(k * 0.08) * 8, k, P * 2, P), negro)))


# --- Suelo: perspectiva atmosférica (lejos más frío y oscuro) ---
func _pintar_suelo(c: CanvasItem) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 3
	for gx in range(0, ANCHO, P):
		var camino := 520.0 + sin(gx * 0.004) * 60.0
		for gy in range(SUELO - 40, 720, P):
			var t := clampf(float(gy - SUELO) / 420.0, 0.0, 1.0)
			var col := PETROLEO_M.darkened(0.15).lerp(PIZARRA, t)
			if gy < SUELO:  # cornisa de la ladera
				col = PETROLEO.darkened(0.2)
			var vida := clampf((RECUPERADA - gx) / 300.0, 0.0, 1.0)
			col = col.lerp(Color("#2c4a38"), vida * 0.55 * t)
			var d := absf(gy - camino)
			if d < 36:
				col = col.lerp(HUESO.darkened(0.55), (1.0 - d / 36.0) * 0.6)
			if (gx / P + gy / P) % 2 == 0 and r.randf() < 0.35:
				col = col.darkened(0.12)
			c.draw_rect(Rect2(gx, gy, P, P), col)
	# huesos y losas caídas en la zona muerta
	for i in 40:
		var x := r.randf_range(RECUPERADA + 100, ANCHO - 60)
		var y := r.randf_range(SUELO + 20, 700)
		c.draw_rect(Rect2(x, y, P * r.randi_range(2, 5), P), HUESO.darkened(0.25))


func _grietas_vortice() -> void:
	var g := emisivo(Dibujo.new(func(c: CanvasItem) -> void:
		var r := RandomNumberGenerator.new()
		r.seed = 21
		for i in 9:
			var p := Vector2(r.randf_range(RECUPERADA + 150, ANCHO - 100), r.randf_range(SUELO + 40, 680))
			for s in 8:
				c.draw_rect(Rect2(p, Vector2(P, P)), VORTICE.darkened(0.2))
				p += Vector2(P * r.randi_range(-1, 1), P)), 1.6)
	add_child(g)


func _niebla(area: Rect2, densidad: float, tinte: Color) -> void:
	var n := ColorRect.new()
	n.position = area.position
	n.size = area.size
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://niebla.gdshader")
	m.set_shader_parameter("ruido", ruido)
	m.set_shader_parameter("densidad", densidad)
	m.set_shader_parameter("tinte", tinte)
	n.material = m
	add_child(n)


# --- Volumen 2.5D: cara superior clara, frontal oscura, sombra en el suelo ---
func _losa(pos: Vector2, ancho: int, alto: int) -> void:
	var d := Dibujo.new(func(c: CanvasItem) -> void:
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2(P, P))
		var w := ancho
		c.draw_rect(Rect2(-w / 2.0 - 1, -1, w + 3, 3), Color(0, 0, 0, 0.45))
		c.draw_rect(Rect2(-w / 2.0, -alto, w, alto), PIZARRA.darkened(0.35))
		c.draw_rect(Rect2(-w / 2.0, -alto - 3, w, 3), PIZARRA.lightened(0.15))
		c.draw_rect(Rect2(-w / 2.0, -alto - 3, 1, alto + 3), PIZARRA.darkened(0.55))
		c.draw_rect(Rect2(-w / 2.0 + 2, -alto + 1, w / 3.0, 1), Color("#5f7a5a")))  # liquen
	d.position = pos
	mundo.add_child(d)


func _rocas() -> void:
	for datos in [[Vector2(1250, 420), 18, 10], [Vector2(2050, 380), 14, 16], [Vector2(2300, 600), 22, 8],
			[Vector2(1500, 650), 10, 6], [Vector2(320, 400), 16, 12], [Vector2(860, 640), 12, 7]]:
		_losa(datos[0], datos[1], datos[2])


func _zona_recuperada() -> void:
	for i in 70:
		var pos := Vector2(rng.randf_range(40, RECUPERADA), rng.randf_range(SUELO + 30, 700))
		var f := Flor.new(FLORACION if rng.randf() < 0.55 else VORTICE, rng.randi_range(2, 4))
		f.position = pos
		mundo.add_child(emisivo(f, 1.0 + rng.randf() * 1.6))
	for pos in [Vector2(330, 395), Vector2(700, 470), Vector2(860, 632), Vector2(180, 610)]:
		var setas := emisivo(Dibujo.new(func(c: CanvasItem) -> void:
			for k in 5:
				var o := Vector2(k * 7 - 14, -(k % 2) * 4)
				c.draw_rect(Rect2(o + Vector2(0, -6), Vector2(2, 6)), HUESO.darkened(0.3))
				c.draw_rect(Rect2(o + Vector2(-3, -9), Vector2(8, 3)), MUSGO)), 1.4)
		setas.position = pos
		mundo.add_child(setas)
		luz(self, pos + Vector2(0, -10), MUSGO, 0.9, 0.9)
	luz(self, Vector2(500, 520), FLORACION, 0.7, 2.6)
	luz(self, Vector2(150, 420), VORTICE, 0.6, 2.0)


# --- Personajes con mapas de normales ---
func _textura(nombre: String) -> CanvasTexture:
	var t := CanvasTexture.new()
	t.diffuse_texture = load("res://assets/%s.png" % nombre)
	t.normal_texture = load("res://assets/%s_n.png" % nombre)
	return t


func _sombra(padre: Node2D, ancho: float) -> void:
	var s := Dibujo.new(func(c: CanvasItem) -> void:
		for k in 3:
			c.draw_rect(Rect2(-ancho / 2 + k * 6, -4 + k * 2 - 2, ancho - k * 12, 4), Color(0, 0, 0, 0.22)))
	s.show_behind_parent = true
	padre.add_child(s)


func _crear_caelan(pos: Vector2) -> void:
	for d in ["front", "back", "left", "right"]:
		for e in ["idle", "run"]:
			hojas["%s_%s" % [d, e]] = _textura("caelan_%s_%s" % [d, e])
	caelan = Sprite2D.new()
	caelan.texture = hojas["front_idle"]
	caelan.hframes = 4
	caelan.scale = Vector2(4.0 / 3.0, 4.0 / 3.0)  # misma escala que juego/realtime/Caelan.tscn
	caelan.offset = Vector2(0, -27)
	caelan.position = pos
	mundo.add_child(caelan)
	_sombra(caelan, 30)
	luz(caelan, Vector2(10, -30), AMBAR, 1.1, 2.2)  # farol: lo único cálido de la zona muerta
	var cam := Camera2D.new()
	cam.limit_left = 0
	cam.limit_right = ANCHO
	cam.limit_top = 0
	cam.limit_bottom = 720
	caelan.add_child(cam)


func _crear_centinela(pos: Vector2) -> void:
	centinela = Sprite2D.new()
	centinela.texture = _textura("guardia")
	centinela.scale = Vector2(P, P)
	centinela.offset = Vector2(0, -12.5)
	centinela.flip_h = true
	centinela.position = pos
	var m := ShaderMaterial.new()
	m.shader = load("res://disolver.gdshader")
	m.set_shader_parameter("ruido", ruido)
	centinela.material = m
	mundo.add_child(centinela)
	_sombra(centinela, 30)
	centinela_luz = luz(centinela, Vector2(-2, -16), VORTICE, 0.8, 0.25)


func _esporas() -> void:
	var p := GPUParticles2D.new()
	p.amount = 90
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.position = Vector2(ANCHO / 2.0, 500)
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(ANCHO / 2.0, 260, 0)
	m.gravity = Vector3(6, -8, 0)
	m.initial_velocity_min = 2
	m.initial_velocity_max = 10
	m.direction = Vector3(0, -1, 0)
	m.spread = 60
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


# --- La muerte florece ---
func _liberar() -> void:
	liberado = true
	aviso.text = "El centinela vuelve a la tierra… y la tierra florece."
	var pos := centinela.position
	centinela.texture = _textura("flanco")
	var t := create_tween()
	t.tween_property(centinela, "modulate", Color(2.5, 2.5, 2.5), 0.08)
	t.tween_property(centinela, "modulate", Color.WHITE, 0.2)
	t.tween_property(centinela_luz, "energy", 3.0, 0.2)
	t.tween_method(func(v: float) -> void: centinela.material.set_shader_parameter("progreso", v), 0.0, 1.0, 1.4)
	t.parallel().tween_property(centinela_luz, "energy", 0.0, 1.4)
	_almas(pos + Vector2(0, -40))
	await get_tree().create_timer(0.7).timeout
	var musgo := emisivo(Dibujo.new(func(c: CanvasItem) -> void:
		for k in 120:
			var a := k * 2.39996
			var rr := sqrt(k) * 13.0
			c.draw_rect(Rect2(Vector2(cos(a), sin(a) * 0.45) * rr, Vector2(P, P)), Color(MUSGO.darkened(0.25), 0.8))), 1.25)
	musgo.position = pos
	musgo.scale = Vector2.ZERO
	add_child(musgo)
	move_child(musgo, mundo.get_index())  # bajo los personajes, sobre el suelo
	create_tween().tween_property(musgo, "scale", Vector2.ONE, 1.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var calor := luz(self, pos + Vector2(0, -10), FLORACION, 0.0, 3.2)
	var alma := luz(self, pos + Vector2(0, -30), VORTICE, 0.0, 2.0)
	create_tween().tween_property(calor, "energy", 1.1, 2.0)
	create_tween().tween_property(alma, "energy", 0.9, 2.0)
	for i in 34:  # espiral áurea: las flores brotan desde donde cayó
		var a := i * 2.39996
		var rr := 14.0 + sqrt(i) * 24.0
		var f := Flor.new(FLORACION if i % 3 else VORTICE, 2 + i % 3)
		f.position = pos + Vector2(cos(a), sin(a) * 0.45) * rr
		f.scale = Vector2.ZERO
		mundo.add_child(emisivo(f, 1.4 + (i % 4) * 0.4))
		create_tween().tween_property(f, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		await get_tree().create_timer(0.045).timeout


func _almas(pos: Vector2) -> void:
	var p := GPUParticles2D.new()
	p.position = pos
	p.amount = 70
	p.lifetime = 2.2
	p.one_shot = true
	p.explosiveness = 0.85
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 30
	m.direction = Vector3(0, -1, 0)
	m.spread = 50
	m.initial_velocity_min = 40
	m.initial_velocity_max = 140
	m.gravity = Vector3(0, -30, 0)
	m.damping_min = 20
	m.damping_max = 40
	m.scale_min = 3
	m.scale_max = 6
	var g := Gradient.new()
	g.set_color(0, VORTICE_FOCO)
	g.set_color(1, Color(FLORACION, 0))
	g.add_point(0.4, VORTICE)
	var gt := GradientTexture1D.new()
	gt.gradient = g
	m.color_ramp = gt
	p.process_material = m
	add_child(emisivo(p, 2.5))
	p.emitting = true


# --- Control mínimo para recorrer la sala ---
func _interfaz() -> void:
	var capa := CanvasLayer.new()
	add_child(capa)
	aviso = Label.new()
	aviso.position = Vector2(24, 676)
	aviso.add_theme_color_override("font_color", HUESO)
	aviso.add_theme_color_override("font_outline_color", PETROLEO)
	aviso.add_theme_constant_override("outline_size", 6)
	aviso.text = "Muestra 2.5D · Flechas/WASD: moverse · Espacio junto al centinela: liberarlo"
	capa.add_child(aviso)


func _process(delta: float) -> void:
	var v := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	v += Vector2(float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)),
		float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W)))
	v = v.limit_length(1.0)
	caelan.position += v * Vector2(260, 180) * delta  # menos velocidad en profundidad: refuerza la perspectiva
	caelan.position = caelan.position.clamp(Vector2(40, SUELO + 50), Vector2(ANCHO - 40, 700))
	if v != Vector2.ZERO:
		dir_actual = ("right" if v.x > 0 else "left") if absf(v.x) > absf(v.y) else ("front" if v.y > 0 else "back")
	var estado := "run" if v != Vector2.ZERO else "idle"
	caelan.texture = hojas["%s_%s" % [dir_actual, estado]]
	var cuadros := 8 if estado == "run" else 4  # correr: 8 × 40 px; reposo: 4 × 36 px
	caelan.hframes = cuadros
	tiempo_anim += delta * (12.0 if estado == "run" else 4.0)
	caelan.frame = int(tiempo_anim) % cuadros
	if not liberado and Input.is_action_just_pressed("ui_accept") \
			and caelan.position.distance_to(centinela.position) < 200:
		_liberar()


# --- Capturas automáticas: godot --path . -- --capturar ---
func _capturar() -> void:
	set_process(false)
	var shots := ProjectSettings.globalize_path("res://capturas/")
	await _foto(shots + "1-zona-recuperada.png", 1.2)
	caelan.position = Vector2(1560, 560)
	dir_actual = "right"
	caelan.texture = hojas["right_idle"]
	await _foto(shots + "2-antes.png", 0.6)
	_liberar()
	await _foto(shots + "3-disolucion.png", 0.55)
	await _foto(shots + "4-despues.png", 3.4)
	get_tree().quit()


func _foto(ruta: String, espera: float) -> void:
	await get_tree().create_timer(espera).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ruta)
