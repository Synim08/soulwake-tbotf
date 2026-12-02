extends Node2D
## El Claro del Sendero con aspecto de diorama, hecho en 2D.
## Cada efecto del diorama 3D tiene aquí su equivalente: sombras proyectadas inclinadas,
## copas a más altura que se desplazan más, sombras moteadas, haces de luz, efecto maqueta
## (arriba es «lejos» y abajo es «cerca») y resplandor HDR solo en el Necrovórtice.

const MAPA := Vector2(768, 640)  # 24 × 20 m a 32 px por metro, como el diorama 3D
const LIMITE := Rect2(30, 134, 708, 486)
const TUMBA := Vector2(256, 224)
const RELIQUIAS := Vector2(560, 404)
const SOMBRA := Vector2(0.7, 0.5)  # inclinación y largo de toda sombra: el sol está arriba a la izquierda
const VORTICE := Color("#53CFC0")
const COPA_F := 1.08  # altura de las copas: se desplazan un 8 % más que el suelo

class Dibujo extends Node2D:
	var pintar: Callable
	func _init(f: Callable) -> void: pintar = f
	func _draw() -> void: pintar.call(self)

var rng := RandomNumberGenerator.new()
var ruido: NoiseTexture2D
var tex_luz: GradientTexture2D
var mundo: Node2D
var sombras: Node2D
var alto: Node2D
var elevados: Array = []  # [nodo, base, f]
var copas: Array = []  # [nodo, radio]
var obstaculos: Array = []  # [centro, radio]
var caelan: Sprite2D
var sombra_caelan: Sprite2D
var hojas := {}
var dir_actual := "front"
var tiempo_anim := 0.0
var camara: Camera2D
var maqueta: ShaderMaterial


func _ready() -> void:
	rng.seed = 9
	ruido = NoiseTexture2D.new()
	ruido.seamless = true
	ruido.noise = FastNoiseLite.new()
	ruido.noise.frequency = 0.03
	tex_luz = _textura_luz()
	_luz_de_dia()
	_suelo()
	_cornisa()
	sombras = Node2D.new()  # sombras de copas: sobre el suelo, bajo todo lo demás
	add_child(sombras)
	mundo = Node2D.new()
	mundo.y_sort_enabled = true
	add_child(mundo)
	alto = Node2D.new()
	alto.z_index = 10
	add_child(alto)
	_arboles()
	_tumba()
	_reliquias()
	_vegetacion()
	_crear_caelan(Vector2(384, 448))
	_haces()
	_polen()
	_postproceso()
	if "--capturar" in OS.get_cmdline_user_args():
		_capturar()


# --- Utilidades ---
func _tex(n: String) -> Texture2D:
	return load("res://assets/%s.png" % n)


func _con_normales(n: String) -> CanvasTexture:
	var t := CanvasTexture.new()
	t.diffuse_texture = _tex(n)
	t.normal_texture = _tex(n + "_n")
	return t


func _sprite(n: String, pos: Vector2, padre: Node, normales := true) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = _con_normales(n) if normales else _tex(n)
	var h := _tex(n).get_height()
	s.offset = Vector2(0, -h / 2.0)  # el origen es el pie: así ordena bien por profundidad
	s.position = pos
	padre.add_child(s)
	return s


func _sin_luz(n: CanvasItem, brillo := 1.0) -> CanvasItem:
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	n.material = m
	n.modulate = Color(brillo, brillo, brillo)
	return n


func sombra_de(s: Sprite2D, alfa := 0.36) -> Sprite2D:
	## Silueta del propio sprite, volteada desde el pie e inclinada: equivale a la sombra del sol en 3D.
	var t: Texture2D = s.texture.diffuse_texture if s.texture is CanvasTexture else s.texture
	var o := Sprite2D.new()
	o.texture = t
	o.hframes = s.hframes
	o.frame = s.frame
	o.flip_v = true
	o.offset = Vector2(0, -s.offset.y)
	o.scale = Vector2(1, SOMBRA.y)
	o.skew = SOMBRA.x
	o.show_behind_parent = true
	_sin_luz(o)
	o.modulate = Color(0.02, 0.07, 0.04, alfa)
	s.add_child(o)
	return o


func elevar(n: Node2D, base: Vector2, f: float) -> Node2D:
	n.position = base
	elevados.append([n, base, f])
	return n


func _textura_luz() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	return t


func _en_camino(p: Vector2) -> bool:
	var cx := 384.0 + sin(p.y / 640.0 * 3.0) * 92.16 - (640.0 - p.y) / 640.0 * 92.16
	return absf(p.x - cx) < 46.0


# --- Luz de día ---
func _luz_de_dia() -> void:
	var cm := CanvasModulate.new()
	cm.color = Color(0.97, 0.97, 0.97)
	add_child(cm)
	var sol := DirectionalLight2D.new()
	sol.color = Color("#fff0d6")
	sol.energy = 0.45
	sol.height = 0.55
	sol.rotation = Vector2(0.6, 0.8).angle() - PI / 2  # viaja hacia abajo a la derecha
	add_child(sol)
	var env := Environment.new()
	env.background_mode = Environment.BG_CANVAS
	env.glow_enabled = true
	env.glow_hdr_threshold = 1.0
	env.glow_intensity = 0.7
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)


# --- Suelo y cornisa de la ladera ---
func _suelo() -> void:
	var fondo := Sprite2D.new()  # hierba más allá del claro
	fondo.texture = _tex("hierba")
	fondo.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	fondo.region_enabled = true
	fondo.region_rect = Rect2(0, 0, 1200, 1100)
	fondo.position = MAPA / 2
	add_child(fondo)
	var s := Sprite2D.new()
	s.texture = _tex("suelo")
	s.centered = false
	add_child(s)
	var sol := ColorRect.new()  # manchas de sol que se filtran entre las copas
	sol.position = Vector2(-100, 0)
	sol.size = MAPA + Vector2(200, 0)
	sol.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://manchas_sol.gdshader")
	m.set_shader_parameter("ruido", ruido)
	sol.material = m
	add_child(sol)


func _cornisa() -> void:
	# dos escalones de la ladera que sube a la montaña; el de atrás, más alto y más soleado
	for escalon in [[-40.0, 40.0, 1.12], [70.0, 48.0, 1.0]]:
		_escalon(escalon[0], escalon[1], escalon[2])


func _escalon(labio: float, alto_cara: float, luz: float) -> void:
	var meseta := Sprite2D.new()
	meseta.texture = _tex("hierba")
	meseta.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	meseta.region_enabled = true
	meseta.region_rect = Rect2(0, 0, 1100, 400)
	meseta.centered = false
	meseta.position = Vector2(-160, labio - 400)
	meseta.modulate = Color(luz, luz, luz * 0.97)
	add_child(meseta)
	var cara := Sprite2D.new()
	cara.texture = _con_normales_repetible("roca_cara")
	cara.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	cara.region_enabled = true
	cara.region_rect = Rect2(0, 0, 1100, alto_cara)
	cara.centered = false
	cara.position = Vector2(-160, labio)
	add_child(cara)
	add_child(Dibujo.new(func(c: CanvasItem) -> void:
		var pie := labio + alto_cara
		for y in 14:  # oclusión al pie de la roca
			c.draw_rect(Rect2(-160, pie + y, 1100, 1), Color(0.03, 0.06, 0.04, 0.38 * (1.0 - y / 14.0)))
		var q := RandomNumberGenerator.new()
		q.seed = int(labio)
		for x in range(-160, 940, 2):  # labio de césped que cuelga sobre la roca
			var cuelga := q.randi_range(2, 9)
			c.draw_rect(Rect2(x, labio, 2, cuelga), Color("#4f8a45"))
			c.draw_rect(Rect2(x, labio + cuelga, 2, 1), Color("#2d5530"))
		for x in range(-160, 940, 2):  # borde iluminado del escalón
			c.draw_rect(Rect2(x, labio - 2, 2, 1), Color("#9ccf74"))))


func _con_normales_repetible(n: String) -> CanvasTexture:
	var t := CanvasTexture.new()
	t.diffuse_texture = _tex(n)
	t.normal_texture = _tex(n + "_n")
	t.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	return t


# --- Árboles: tronco en el mundo, copa elevada, sombra moteada en el suelo ---
func _arbol(base: Vector2, variante: int) -> void:
	var tronco := _sprite("tronco", base, mundo)
	sombra_de(tronco, 0.3)
	obstaculos.append([base, 12.0])
	var nombre := "copa_%d" % variante
	var t := _tex(nombre)
	var sombra := Sprite2D.new()
	sombra.texture = t
	sombra.position = base + Vector2(30, 6)
	sombra.scale = Vector2(1.05, 0.62)
	var m := ShaderMaterial.new()
	m.shader = load("res://sombra_copa.gdshader")
	m.set_shader_parameter("ruido", ruido)
	sombra.material = m
	sombras.add_child(sombra)
	var oclusion := Sprite2D.new()  # suelo más oscuro junto al tronco
	oclusion.texture = tex_luz
	oclusion.position = base + Vector2(4, 0)
	oclusion.scale = Vector2(0.32, 0.14)
	oclusion.modulate = Color(0.02, 0.06, 0.03, 0.45)
	sombras.add_child(oclusion)
	var copa := Sprite2D.new()
	copa.texture = _con_normales(nombre)
	alto.add_child(elevar(copa, base + Vector2(0, -56 - t.get_height() * 0.32), COPA_F))
	copas.append([copa, t.get_width() * 0.42])


func _arboles() -> void:
	var v := 0
	for x in [-40, 90, 300, 420, 560, 700, 820]:
		_arbol(Vector2(x + rng.randf_range(-20, 20), -62), v % 3)
		v += 1
	for x in [20, 150, 610, 750]:
		_arbol(Vector2(x + rng.randf_range(-12, 12), 62), v % 3)
		v += 1
	for y in [200, 320, 440, 560]:
		_arbol(Vector2(14 + rng.randf_range(-6, 6), y), v % 3)
		_arbol(Vector2(754 + rng.randf_range(-6, 6), y + 40), (v + 1) % 3)
		v += 1
	_arbol(Vector2(80, 655), 2)
	_arbol(Vector2(700, 660), 0)


# --- La tumba: el Vórtice sube de ella como vida ---
func _tumba() -> void:
	var t := _sprite("tumba", TUMBA, mundo)
	sombra_de(t)
	var runa := _sin_luz(Dibujo.new(func(c: CanvasItem) -> void:
		c.draw_rect(Rect2(-1, -24, 2, 5), VORTICE)
		c.draw_rect(Rect2(-3, -23, 6, 1), VORTICE)), 3.0)
	t.add_child(runa)
	var l := PointLight2D.new()
	l.texture = tex_luz
	l.color = VORTICE
	l.energy = 0.9
	l.texture_scale = 0.5
	l.position = Vector2(0, -26)
	l.height = 30
	t.add_child(l)
	var p := _particulas(30, 4.5, VORTICE, 2.6)
	p.position = TUMBA + Vector2(0, -22)
	var m: ParticleProcessMaterial = p.process_material
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 16
	m.direction = Vector3(0, -1, 0)
	m.spread = 15
	m.initial_velocity_min = 8
	m.initial_velocity_max = 18
	m.gravity = Vector3(0, -2, 0)
	obstaculos.append([TUMBA + Vector2(0, -6), 24.0])


func _particulas(cuantas: int, vida: float, color: Color, brillo: float) -> GPUParticles2D:
	var p := GPUParticles2D.new()
	p.amount = cuantas
	p.lifetime = vida
	p.preprocess = vida
	p.z_index = 12
	var m := ParticleProcessMaterial.new()
	var g := Gradient.new()
	g.set_color(0, Color(color, 0))
	g.set_color(1, Color(color, 0))
	g.add_point(0.3, color)
	var gt := GradientTexture1D.new()
	gt.gradient = g
	m.color_ramp = gt
	m.scale_min = 1
	m.scale_max = 2
	p.process_material = m
	add_child(_sin_luz(p, brillo))
	return p


# --- Restos de la Gran Guerra ---
func _reliquias() -> void:
	for d in [["estandarte", Vector2(-26, -30)], ["espada_a", Vector2(-10, -6)], ["espada_b", Vector2(26, 8)], ["casco", Vector2(14, 26)]]:
		sombra_de(_sprite(d[0], RELIQUIAS + d[1], mundo))
	obstaculos.append([RELIQUIAS, 32.0])


# --- Hierba y flores ordenadas por profundidad con los personajes ---
func _vegetacion() -> void:
	_sembrar("mata", 320, func(p: Vector2) -> bool: return p.distance_to(RELIQUIAS) > 70)
	_sembrar("flor_blanca", 90, func(p: Vector2) -> bool: return p.distance_to(RELIQUIAS) > 70)
	_sembrar("flor_amarilla", 70, func(p: Vector2) -> bool: return p.distance_to(RELIQUIAS) > 70)
	_sembrar("flor_lila", 45, func(p: Vector2) -> bool: return p.distance_to(RELIQUIAS) < 95)  # nacen junto a los caídos
	_sembrar("flor_vortice", 22, func(p: Vector2) -> bool:
		return p.distance_to(TUMBA) < 64 and p.distance_to(TUMBA) > 28, 1.15)


func _sembrar(nombre: String, cuantas: int, dentro: Callable, brillo := 0.0) -> void:
	var tex := _tex(nombre)
	var hechas := 0
	var intentos := 0
	while hechas < cuantas and intentos < cuantas * 40:
		intentos += 1
		var p := Vector2(rng.randf_range(8, MAPA.x - 8), rng.randf_range(142, MAPA.y - 4))
		if not dentro.call(p) or _en_camino(p) or p.distance_to(TUMBA) < 26:
			continue
		var s := Sprite2D.new()
		s.texture = tex
		s.offset = Vector2(0, -tex.get_height() / 2.0)
		s.position = p.round()
		s.flip_h = rng.randf() < 0.5
		if brillo > 0.0:
			_sin_luz(s, brillo)
		mundo.add_child(s)
		hechas += 1


# --- Caelan ---
func _crear_caelan(pos: Vector2) -> void:
	for d in ["front", "back", "left", "right"]:
		for e in ["idle", "run"]:
			hojas["%s_%s" % [d, e]] = _con_normales("caelan_%s_%s" % [d, e])
	caelan = Sprite2D.new()
	caelan.texture = hojas["front_idle"]
	caelan.hframes = 4
	caelan.offset = Vector2(0, -27)
	caelan.position = pos
	mundo.add_child(caelan)
	sombra_caelan = sombra_de(caelan)
	camara = Camera2D.new()
	camara.limit_left = 0
	camara.limit_right = int(MAPA.x)
	camara.limit_top = -220
	camara.offset = Vector2(0, -45)  # como la cámara inclinada: se ve más fondo que primer plano
	camara.limit_bottom = int(MAPA.y)
	camara.position_smoothing_enabled = true
	camara.position_smoothing_speed = 6.0
	caelan.add_child(camara)


# --- Haces de luz entre las copas y polen ---
func _haces() -> void:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.5, Color(1, 1, 1, 1))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 32
	t.height = 32
	var aditivo := CanvasItemMaterial.new()
	aditivo.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	aditivo.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	for i in 5:
		var h := Sprite2D.new()
		h.texture = t
		h.material = aditivo
		h.scale = Vector2(rng.randf_range(1.4, 2.6), 10.0)
		h.rotation = -0.55
		h.modulate = Color(1.0, 0.9, 0.65, 0.26)
		h.z_index = 20
		add_child(elevar(h, Vector2(60 + i * 170 + rng.randf_range(-30, 30), 230 + rng.randf_range(-50, 80)), 1.15))
		var tw := create_tween().set_loops()
		tw.tween_property(h, "modulate:a", 0.12, rng.randf_range(2.5, 4.0)).set_trans(Tween.TRANS_SINE)
		tw.tween_property(h, "modulate:a", 0.28, rng.randf_range(2.5, 4.0)).set_trans(Tween.TRANS_SINE)


func _polen() -> void:
	var p := _particulas(120, 9.0, Color("#fff3c8"), 1.5)
	p.position = MAPA / 2
	p.visibility_rect = Rect2(-MAPA, MAPA * 2)
	var m: ParticleProcessMaterial = p.process_material
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(MAPA.x / 2, MAPA.y / 2, 0)
	m.gravity = Vector3(2, 1, 0)
	m.initial_velocity_min = 1
	m.initial_velocity_max = 5
	m.spread = 180
	m.scale_max = 1


# --- Efecto maqueta ---
func _postproceso() -> void:
	var capa := CanvasLayer.new()
	capa.layer = 5
	add_child(capa)
	var r := ColorRect.new()
	r.size = Vector2(640, 360)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	maqueta = ShaderMaterial.new()
	maqueta.shader = load("res://maqueta.gdshader")
	r.material = maqueta
	capa.add_child(r)
	var ui := CanvasLayer.new()
	ui.layer = 10
	add_child(ui)
	var l := Label.new()
	l.position = Vector2(10, 340)
	l.add_theme_font_size_override("font_size", 9)
	l.add_theme_color_override("font_color", Color("#EEE7D0"))
	l.add_theme_color_override("font_outline_color", Color("#10242B"))
	l.add_theme_constant_override("outline_size", 3)
	l.text = "Muestra del Claro en 2D · Flechas/WASD en ocho direcciones"
	ui.add_child(l)


# --- Movimiento libre y actualización por cuadro ---
func _libre(p: Vector2) -> bool:
	return LIMITE.has_point(p) and not obstaculos.any(func(o: Array) -> bool: return p.distance_to(o[0]) < o[1])


func _process(delta: float) -> void:
	var v := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	v += Vector2(float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)),
		float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W)))
	v = v.limit_length(1.0)
	var destino := caelan.position + v * 130.0 * delta
	if _libre(destino):
		caelan.position = destino
	if v != Vector2.ZERO:
		dir_actual = ("right" if v.x > 0 else "left") if absf(v.x) > absf(v.y) else ("front" if v.y > 0 else "back")
	_animar("run" if v != Vector2.ZERO else "idle", delta)
	_actualizar(delta)


func _animar(estado: String, delta: float) -> void:
	caelan.texture = hojas["%s_%s" % [dir_actual, estado]]
	var cuadros := 8 if estado == "run" else 4  # correr: 8 × 40 px; reposo: 4 × 36 px
	caelan.hframes = cuadros
	tiempo_anim += delta * (12.0 if estado == "run" else 4.0)
	caelan.frame = int(tiempo_anim) % cuadros
	sombra_caelan.texture = caelan.texture.diffuse_texture
	sombra_caelan.hframes = cuadros
	sombra_caelan.frame = caelan.frame


func _actualizar(delta: float) -> void:
	var c := camara.get_screen_center_position()
	for e in elevados:
		e[0].position = e[1] + (e[1] - c) * (e[2] - 1.0)
	var pie := caelan.position + Vector2(0, -24)
	for k in copas:  # la copa se aclara si Caelan está debajo
		var copa: Sprite2D = k[0]
		copa.self_modulate.a = move_toward(copa.self_modulate.a, 0.3 if pie.distance_to(copa.position) < k[1] else 1.0, delta * 4.0)
	# la franja nítida sigue a Caelan
	var y := (caelan.get_global_transform_with_canvas().origin.y - 20.0) / 360.0
	maqueta.set_shader_parameter("foco", clampf(y, 0.3, 0.8))


# --- Capturas comparables con el diorama 3D: Godot --path . -- --capturar ---
func _capturar() -> void:
	set_process(false)
	var ruta := ProjectSettings.globalize_path("res://capturas/")
	DirAccess.make_dir_recursive_absolute(ruta)
	for paso in [["1-claro.png", Vector2(384, 448), "front", "idle"],
			["2-tumba.png", Vector2(301, 269), "left", "idle"],
			["3-reliquias.png", Vector2(499, 442), "right", "idle"],
			["4-camino.png", Vector2(346, 352), "back", "run"]]:
		caelan.position = paso[1]
		dir_actual = paso[2]
		tiempo_anim = 3.0
		_animar(paso[3], 0.0)
		camara.reset_smoothing()
		await get_tree().process_frame
		_actualizar(10.0)
		await get_tree().create_timer(1.0).timeout
		_actualizar(10.0)  # con _process parado, el foco se recalcula ya con la cámara asentada
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.resize(1280, 720, Image.INTERPOLATE_NEAREST)
		img.save_png(ruta + paso[0])
	get_tree().quit()
