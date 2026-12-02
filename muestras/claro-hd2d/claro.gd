extends Node3D
## El Claro del Sendero como diorama: escenario 3D con texturas pixel art y personajes 2D.
## De día y agradable; el toque sombrío son los restos de la Gran Guerra, cubiertos de flores,
## y una tumba de la que el Necrovórtice sube como vida, no como amenaza.

const PX := 0.032  # metros por píxel: Caelan (54 px) mide 1,73 m
const LIMITE := Rect2(-9.0, -7.6, 18.0, 15.0)  # zona caminable en X/Z
const TUMBA := Vector3(-4.0, 0, -3.0)
const RELIQUIAS := Vector3(5.5, 0, 2.5)
const VORTICE := Color("#53CFC0")
const ORO := Color("#C7A56B")

var rng := RandomNumberGenerator.new()
var obstaculos: Array = []  # [Vector2 centro, radio]
var caelan: Node3D
var sprite: Sprite3D
var hojas := {}
var dir_actual := "front"
var tiempo_anim := 0.0
var camara: Camera3D
var mats := {}


func _ready() -> void:
	rng.seed = 5
	for t in ["hierba", "roca", "corteza", "hojas", "oxido"]:
		mats[t] = _triplanar(t)
	mats.roca = _triplanar("roca_cara")
	mats.roca.uv1_scale = Vector3(0.25, 0.5, 0.25)  # 128 × 64 px = 4 × 2 m
	_entorno()
	_sol()
	_terreno()
	_cornisas()
	_arboles()
	_tumba()
	_reliquias()
	_vegetacion()
	_polen()
	_crear_caelan(Vector3(0, 0, 4))
	_crear_camara()
	_rotulo()
	if "--capturar" in OS.get_cmdline_user_args():
		_capturar()


# --- Materiales: siempre filtro nearest para que el píxel se vea en 3D ---
func _tex(nombre: String) -> Texture2D:
	return load("res://assets/%s.png" % nombre)


func _triplanar(nombre: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = _tex(nombre)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.5  # 64 px cada 2 m = 32 px/m, igual que los sprites
	m.roughness = 1.0
	return m


func _malla(mesh: Mesh, mat: Material, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	add_child(mi)
	return mi


func _caja(tam: Vector3, mat: Material, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = tam
	return _malla(b, mat, pos, rot)


# --- Luz de día: sol cálido, cielo suave, bruma ligera ---
func _entorno() -> void:
	var cielo := ProceduralSkyMaterial.new()
	cielo.sky_top_color = Color("#6fa8dc")
	cielo.sky_horizon_color = Color("#d6e6e4")
	cielo.ground_bottom_color = Color("#3e5236")
	cielo.ground_horizon_color = Color("#a9bfa0")
	var sky := Sky.new()
	sky.sky_material = cielo
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.ssao_radius = 1.2
	env.ssao_intensity = 1.6
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.06
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.014
	env.volumetric_fog_albedo = Color("#f2efe2")
	env.volumetric_fog_anisotropy = 0.55
	env.volumetric_fog_length = 48.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.05
	env.adjustment_contrast = 1.07
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)


func _sol() -> void:
	var s := DirectionalLight3D.new()
	s.rotation_degrees = Vector3(-52, 28, 0)
	s.light_color = Color("#fff0d6")
	s.light_energy = 1.45
	s.shadow_enabled = true
	s.shadow_blur = 1.5
	s.directional_shadow_max_distance = 45.0
	s.light_volumetric_fog_energy = 1.2
	add_child(s)


# --- Terreno ---
func _terreno() -> void:
	var fondo := PlaneMesh.new()
	fondo.size = Vector2(80, 80)
	_malla(fondo, mats.hierba, Vector3(0, -0.01, 0))
	var p := PlaneMesh.new()
	p.size = Vector2(24, 20)
	var m := StandardMaterial3D.new()
	m.albedo_texture = _tex("suelo")
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.roughness = 1.0
	_malla(p, m, Vector3.ZERO)


func _cornisas() -> void:
	# la ladera que sube hacia la montaña: escalones de roca con césped encima
	for i in 9:
		var x := -16.0 + i * 4.0
		var alto := 1.6 + rng.randf() * 1.2
		var fondo := 9.0 + rng.randf() * 0.8
		var giro := Vector3(0, rng.randf_range(-12, 12), 0)
		_caja(Vector3(4.6, alto, 4.0), mats.roca, Vector3(x, alto / 2, -fondo - 2.0), giro)
		_caja(Vector3(4.9, 0.3, 4.4), mats.hierba, Vector3(x, alto + 0.12, -fondo - 2.0), giro)
		_caja(Vector3(1.0, 0.7, 0.9) * rng.randf_range(0.6, 1.2), mats.roca,
			Vector3(x + rng.randf_range(-1.5, 1.5), 0.3, -fondo + 0.4), Vector3(rng.randf() * 20, rng.randf() * 90, 0))
	for lado in [-1, 1]:
		for k in 4:
			var alto := 0.8 + rng.randf() * 0.8
			_caja(Vector3(3.0, alto, 3.6), mats.roca, Vector3(lado * 13.5, alto / 2, -6.0 + k * 3.6))
			_caja(Vector3(3.1, 0.2, 3.7), mats.hierba, Vector3(lado * 13.5, alto + 0.1, -6.0 + k * 3.6))


func _arbol(base: Vector3, escala: float) -> void:
	var t := CylinderMesh.new()
	t.top_radius = 0.22 * escala
	t.bottom_radius = 0.36 * escala
	t.height = 3.2 * escala
	t.radial_segments = 7
	_malla(t, mats.corteza, base + Vector3(0, t.height / 2, 0))
	for k in 3:  # copa de varias láminas pixel art a distinta altura y fondo: volumen y sombra moteada
		var o := Vector3(rng.randf_range(-0.8, 0.8), 3.1 + k * 0.55, rng.randf_range(-0.6, 0.6) - k * 0.3) * escala
		_sprite3d("copa_%d" % rng.randi_range(0, 2), base + o, escala).modulate = Color(0.78, 0.82, 0.78)  # el sol directo las quemaba
	obstaculos.append([Vector2(base.x, base.z), 0.5 * escala])


func _arboles() -> void:
	for i in 8:
		_arbol(Vector3(-13.0 + i * 3.6 + rng.randf(), 2.4, -12.5 - rng.randf()), 1.2)
	for lado in [-1, 1]:
		for k in 4:
			_arbol(Vector3(lado * (10.6 + rng.randf() * 1.2), 0, -5.5 + k * 3.8), 1.0 + rng.randf() * 0.25)
	_arbol(Vector3(-8.2, 0, -6.8), 0.9)
	_arbol(Vector3(8.6, 0, -6.2), 0.95)


# --- La tumba: memorial de piedras apiladas; el Vórtice sube de ella como vida ---
func _tumba() -> void:
	_caja(Vector3(1.3, 0.5, 0.9), mats.roca, TUMBA + Vector3(0, 0.25, 0), Vector3(0, 8, 0))
	_caja(Vector3(0.95, 0.45, 0.65), mats.roca, TUMBA + Vector3(0.05, 0.72, 0), Vector3(0, -6, 2))
	_caja(Vector3(0.6, 0.4, 0.45), mats.roca, TUMBA + Vector3(-0.04, 1.14, 0.02), Vector3(0, 15, -3))
	var runa := StandardMaterial3D.new()
	runa.albedo_color = VORTICE
	runa.emission_enabled = true
	runa.emission = VORTICE
	runa.emission_energy_multiplier = 3.0
	_caja(Vector3(0.16, 0.22, 0.02), runa, TUMBA + Vector3(0.05, 0.74, 0.34), Vector3(0, -6, 0))
	var l := OmniLight3D.new()
	l.light_color = VORTICE
	l.light_energy = 1.4
	l.omni_range = 3.5
	l.position = TUMBA + Vector3(0, 1.0, 0.6)
	add_child(l)
	var p := _particulas(36, 4.5, VORTICE, 4.0, 0.07)
	p.position = TUMBA + Vector3(0, 0.4, 0)
	var m: ParticleProcessMaterial = p.process_material
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 0.7
	m.direction = Vector3(0, 1, 0)
	m.spread = 15
	m.initial_velocity_min = 0.25
	m.initial_velocity_max = 0.6
	m.gravity = Vector3(0, 0.05, 0)
	obstaculos.append([Vector2(TUMBA.x, TUMBA.z), 0.8])


func _particulas(cuantas: int, vida: float, color: Color, brillo: float, tam: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = cuantas
	p.lifetime = vida
	p.preprocess = vida
	var q := QuadMesh.new()
	q.size = Vector2(tam, tam)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(color.r * brillo, color.g * brillo, color.b * brillo)
	q.material = mat
	p.draw_pass_1 = q
	var m := ParticleProcessMaterial.new()
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.3, Color(1, 1, 1, 1))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	m.color_ramp = gt
	p.process_material = m
	add_child(p)
	return p


# --- Restos de la Gran Guerra: óxido y ceniza, con flores creciendo encima ---
func _reliquias() -> void:
	# los mismos sprites que la versión 2D: los objetos pequeños leen mejor como pixel art que como cajas
	for d in [["estandarte", Vector3(-0.8, 0, -0.95)], ["espada_a", Vector3(-0.3, 0, -0.2)],
			["espada_b", Vector3(0.8, 0, 0.25)], ["casco", Vector3(0.45, 0, 0.8)]]:
		_sprite3d(d[0], RELIQUIAS + d[1], 1.0, true)
	obstaculos.append([Vector2(RELIQUIAS.x, RELIQUIAS.z), 1.0])


func _sprite3d(nombre: String, pie: Vector3, escala := 1.0, apoyado := false) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = _tex(nombre)
	s.pixel_size = PX * escala
	s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.shaded = true
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	s.position = pie + (Vector3(0, s.texture.get_height() * s.pixel_size / 2.0, 0) if apoyado else Vector3.ZERO)
	add_child(s)
	return s


# --- Hierba y flores: billboards en MultiMesh, como los sprites de los personajes ---
func _en_camino(x: float, z: float) -> bool:
	var y := (z + 10.0) * 32.0
	var cx := 768 * 0.5 + sin(y / 640.0 * 3.0) * 768 * 0.12 - (640.0 - y) / 640.0 * 768 * 0.12
	return absf(x * 32.0 + 384.0 - cx) < 46.0


func _billboards(nombre: String, cuantos: int, dentro: Callable) -> void:
	var tex := _tex(nombre)
	var q := QuadMesh.new()
	q.size = Vector2(tex.get_width(), tex.get_height()) * PX
	q.center_offset = Vector3(0, q.size.y / 2, 0)
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	m.billboard_keep_scale = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	if nombre == "flor_vortice":
		m.emission_enabled = true
		m.emission = VORTICE
		m.emission_energy_multiplier = 1.2
	q.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = q
	var puestos: Array[Vector3] = []
	var intentos := 0
	while puestos.size() < cuantos and intentos < cuantos * 40:
		intentos += 1
		var p := Vector3(rng.randf_range(-11.5, 11.5), 0, rng.randf_range(-9.5, 9.5))
		if dentro.call(p) and not _en_camino(p.x, p.z):
			puestos.append(p)
	mm.instance_count = puestos.size()
	for i in puestos.size():
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * rng.randf_range(0.8, 1.2)), puestos[i]))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	add_child(mi)


func _vegetacion() -> void:
	var lejos_ceniza := func(p: Vector3) -> bool: return p.distance_to(RELIQUIAS) > 2.2
	_billboards("mata", 420, lejos_ceniza)
	_billboards("flor_blanca", 90, lejos_ceniza)
	_billboards("flor_amarilla", 70, lejos_ceniza)
	_billboards("flor_lila", 50, func(p: Vector3) -> bool: return p.distance_to(RELIQUIAS) < 3.2)  # nacen junto a los caídos
	_billboards("flor_vortice", 26, func(p: Vector3) -> bool: return p.distance_to(TUMBA) < 2.2 and p.distance_to(TUMBA) > 0.8)


func _polen() -> void:
	var p := _particulas(160, 8.0, Color("#fff3c8"), 1.6, 0.04)
	p.position = Vector3(0, 1.5, 0)
	p.visibility_aabb = AABB(Vector3(-14, -3, -12), Vector3(28, 8, 24))
	var m: ParticleProcessMaterial = p.process_material
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(11, 1.4, 9)
	m.gravity = Vector3(0.05, 0.02, 0.03)
	m.initial_velocity_min = 0.02
	m.initial_velocity_max = 0.12
	m.spread = 180


# --- Caelan: sprite 2D que mira a la cámara y proyecta sombra real ---
func _crear_caelan(pos: Vector3) -> void:
	for d in ["front", "back", "left", "right"]:
		for e in ["idle", "run"]:
			hojas["%s_%s" % [d, e]] = _tex("caelan_%s_%s" % [d, e])
	caelan = Node3D.new()
	caelan.position = pos
	add_child(caelan)
	sprite = Sprite3D.new()
	sprite.texture = hojas["front_idle"]
	sprite.hframes = 4
	sprite.pixel_size = PX
	sprite.position.y = 54 * PX / 2.0
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.shaded = true
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	caelan.add_child(sprite)


func _crear_camara() -> void:
	camara = Camera3D.new()
	camara.fov = 38.0
	var attr := CameraAttributesPractical.new()
	attr.dof_blur_far_enabled = true
	attr.dof_blur_far_distance = 17.5
	attr.dof_blur_far_transition = 6.0
	attr.dof_blur_near_enabled = true
	attr.dof_blur_near_distance = 13.0
	attr.dof_blur_near_transition = 3.0
	attr.dof_blur_amount = 0.12
	camara.attributes = attr
	add_child(camara)
	_seguir(1.0)


func _seguir(peso: float) -> void:
	var objetivo := Vector3(caelan.position.x * 0.85, 0, caelan.position.z * 0.9)  # el claro queda encuadrado
	var deseada := objetivo + Vector3(0, 9.5, 12.5)
	camara.position = camara.position.lerp(deseada, peso)
	camara.look_at(camara.position - Vector3(0, 9.5, 12.5) + Vector3(0, 0.8, 0))


func _rotulo() -> void:
	var capa := CanvasLayer.new()
	add_child(capa)
	var l := Label.new()
	l.position = Vector2(24, 680)
	l.add_theme_color_override("font_color", Color("#EEE7D0"))
	l.add_theme_color_override("font_outline_color", Color("#10242B"))
	l.add_theme_constant_override("outline_size", 6)
	l.text = "Muestra diorama · Flechas/WASD en ocho direcciones"
	capa.add_child(l)


func _libre(p: Vector3) -> bool:
	if not LIMITE.has_point(Vector2(p.x, p.z)):
		return false
	return not obstaculos.any(func(o: Array) -> bool: return Vector2(p.x, p.z).distance_to(o[0]) < o[1] + 0.3)


func _process(delta: float) -> void:
	var v := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	v += Vector2(float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)),
		float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W)))
	v = v.limit_length(1.0)
	var destino := caelan.position + Vector3(v.x, 0, v.y) * 4.2 * delta
	if _libre(destino):
		caelan.position = destino
	if v != Vector2.ZERO:
		dir_actual = ("right" if v.x > 0 else "left") if absf(v.x) > absf(v.y) else ("front" if v.y > 0 else "back")
	_animar("run" if v != Vector2.ZERO else "idle", delta)
	_seguir(1.0 - exp(-delta * 5.0))


func _animar(estado: String, delta: float) -> void:
	sprite.texture = hojas["%s_%s" % [dir_actual, estado]]
	var cuadros := 8 if estado == "run" else 4  # correr: 8 × 40 px; reposo: 4 × 36 px
	sprite.hframes = cuadros
	tiempo_anim += delta * (12.0 if estado == "run" else 4.0)
	sprite.frame = int(tiempo_anim) % cuadros


# --- Capturas: Godot --path . -- --capturar ---
func _capturar() -> void:
	set_process(false)
	var ruta := ProjectSettings.globalize_path("res://capturas/")
	DirAccess.make_dir_recursive_absolute(ruta)
	for paso in [["1-claro.png", Vector3(0, 0, 4), "front", "idle"],
			["2-tumba.png", Vector3(-2.6, 0, -1.6), "left", "idle"],
			["3-reliquias.png", Vector3(3.6, 0, 3.8), "right", "idle"],
			["4-camino.png", Vector3(-1.2, 0, 1.0), "back", "run"]]:
		caelan.position = paso[1]
		dir_actual = paso[2]
		tiempo_anim = 3.0
		_animar(paso[3], 0.0)
		_seguir(1.0)
		await get_tree().create_timer(1.8).timeout  # la niebla volumétrica se asienta en varios cuadros
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(ruta + paso[0])
	get_tree().quit()
