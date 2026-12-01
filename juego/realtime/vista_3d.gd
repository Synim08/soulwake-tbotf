extends Node3D
## Vista diorama 3D del combate (D34, en prueba). Solo representa: las reglas siguen en arena.gd,
## en 2D y en píxeles. Cada cuadro lee el estado de la arena y lo coloca sobre un suelo 3D.

const K := 1.73 / 72.0  # metros por píxel de arena: Caelan mide 72 px y 1,73 m
const CENTRO := Vector2(576, 328)  # centro de FIELD en arena.gd
const ALTO_ROCA := 0.9
const CAELAN_CENTRO := 32.33  # el cuadro de Caelan está centrado 32,33 px por encima del pie
const D := "res://realtime/assets/diorama/"
## Cámara que sigue a Caelan, como en la muestra del diorama. Con perspectiva, ver la sala
## entera obliga a alejarla tanto que los personajes quedan diminutos; así se ve ~80 % del ancho.
const CAMARA_DESDE := Vector3(0, 19.0, 16.5)
const LIBRE := Vector2(4.6, 2.0)  # cuánto puede desplazarse el encuadre desde el centro (m)

var arena: Node2D
var camara: Camera3D
var sala: Node3D
var clave_sala := ""
var caelan: AnimatedSprite3D
var cuerpos := {}  # índice de enemigo -> Sprite3D
var disparos: Array[MeshInstance3D] = []
var rng := RandomNumberGenerator.new()
var marcas: Node2D  # avisos, salidas y anillos: el mismo dibujo 2D, proyectado sobre el suelo
var vp_suelo: SubViewport  # arte del suelo de la sala (caminos), se pinta una vez por sala
var textos: Node2D  # números de daño, «!», barras de vida: encima del 3D, siguiendo a cada cuerpo
var arma: ImmediateMesh  # espada y estela, con volumen: el filo barre en el plano del suelo


static func a_3d(p: Vector2, altura := 0.0) -> Vector3:
	return Vector3((p.x - CENTRO.x) * K, altura, (p.y - CENTRO.y) * K)


func _init(arena_2d: Node2D) -> void:
	arena = arena_2d


func _ready() -> void:
	_entorno()
	camara = Camera3D.new()
	camara.fov = 30.0
	var attr := CameraAttributesPractical.new()
	attr.dof_blur_far_enabled = true
	attr.dof_blur_far_distance = 30.0
	attr.dof_blur_far_transition = 8.0
	attr.dof_blur_near_enabled = true
	attr.dof_blur_near_distance = 21.0
	attr.dof_blur_near_transition = 3.0
	attr.dof_blur_amount = 0.06
	camara.attributes = attr
	add_child(camara)
	camara.make_current()
	_seguir(1.0)
	caelan = AnimatedSprite3D.new()
	_como_pixel_art(caelan)
	add_child(caelan)
	arma = ImmediateMesh.new()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.mesh = arma
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	marcas = Node2D.new()
	marcas.draw.connect(func() -> void:
		arena.lienzo = marcas
		arena._draw_ground_marks_back()
		arena._draw_ground_marks_front()
		arena.lienzo = arena)
	_plano_de_arena(_subvista(marcas, SubViewport.UPDATE_ALWAYS), 0.04, true)
	var suelo := Node2D.new()
	suelo.draw.connect(func() -> void: arena._draw_route_ground_on(suelo))
	vp_suelo = _subvista(suelo, SubViewport.UPDATE_ONCE)
	_plano_de_arena(vp_suelo, 0.005, false)
	var capa := CanvasLayer.new()
	add_child(capa)
	textos = Node2D.new()
	textos.draw.connect(_dibujar_textos)
	capa.add_child(textos)


func _subvista(lienzo: Node2D, modo: SubViewport.UpdateMode) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = Vector2i(1152, 768)  # el área de la arena, en sus mismos píxeles
	vp.transparent_bg = true
	vp.render_target_update_mode = modo
	lienzo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	vp.add_child(lienzo)
	add_child(vp)
	return vp


func _plano_de_arena(vp: SubViewport, altura: float, sin_luz: bool) -> void:
	## Un plano que cubre la arena exactamente: cada píxel 2D cae sobre su punto del suelo 3D.
	var plano := PlaneMesh.new()
	plano.size = Vector2(1152, 768) * K
	var m := StandardMaterial3D.new()
	m.albedo_texture = vp.get_texture()
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if sin_luz else BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.roughness = 1.0
	if sin_luz:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mi := MeshInstance3D.new()
	mi.mesh = plano
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = a_3d(Vector2(576, 384), altura)
	add_child(mi)


func _tex(nombre: String) -> Texture2D:
	return load(D + nombre + ".png")


func _como_pixel_art(s: SpriteBase3D) -> void:
	s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.shaded = true
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func _entorno() -> void:
	var cielo := ProceduralSkyMaterial.new()
	cielo.sky_top_color = Color("#6fa8dc")
	cielo.sky_horizon_color = Color("#d6e6e4")
	cielo.ground_bottom_color = Color("#3e5236")
	var sky := Sky.new()
	sky.sky_material = cielo
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.006
	env.volumetric_fog_albedo = Color("#f2efe2")
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.05
	env.adjustment_contrast = 1.07
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-55, 28, 0)
	sol.light_color = Color("#fff0d6")
	sol.light_energy = 1.45
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 60.0
	add_child(sol)


# --- Sala: se reconstruye al cambiar de zona o de obstáculos ---
func _construir_sala() -> void:
	var solidos: Array[Rect2] = arena._solid_terrain()
	var clave := "%s|%s|%s" % [arena.zone, arena.layout_seed, solidos]
	if clave == clave_sala:
		return
	clave_sala = clave
	vp_suelo.render_target_update_mode = SubViewport.UPDATE_ONCE  # caminos de la sala nueva
	vp_suelo.get_child(0).queue_redraw()
	if is_instance_valid(sala):
		sala.queue_free()
	sala = Node3D.new()
	add_child(sala)
	rng.seed = hash(clave)
	var hierba := _triplanar("hierba", Vector3.ONE * 0.5)
	var roca := _triplanar("roca_cara", Vector3(0.25, 0.5, 0.25))
	var suelo := PlaneMesh.new()
	suelo.size = Vector2(70, 50)
	_malla(suelo, hierba, Vector3.ZERO)
	for r in solidos:
		if minf(r.size.x, r.size.y) > 60.0:
			_masa_de_bosque(r)  # las masas grandes del Sendero son bosque, no piedra
		else:  # los obstáculos pequeños, rocas 3D del mismo tamaño que en las reglas
			var caja := BoxMesh.new()
			caja.size = Vector3(r.size.x * K, ALTO_ROCA, r.size.y * K)
			_malla(caja, roca, a_3d(r.get_center(), ALTO_ROCA / 2.0))
	_bosque_alrededor()
	_matas(solidos)


func _triplanar(nombre: String, escala: Vector3) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = _tex(nombre)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.uv1_triplanar = true
	m.uv1_scale = escala
	m.roughness = 1.0
	return m


func _malla(mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	sala.add_child(mi)
	return mi


func _masa_de_bosque(r: Rect2) -> void:
	## Árboles dentro del obstáculo. Los que quedan delante de la sala (abajo en pantalla)
	## son matorral bajo para no tapar el combate.
	var delante := r.get_center().y > CENTRO.y + 60.0
	var oscuro := StandardMaterial3D.new()
	oscuro.albedo_color = Color("#2d4a2c")
	oscuro.roughness = 1.0
	var base := PlaneMesh.new()  # sotobosque más oscuro bajo los árboles
	base.size = Vector2(r.size.x, r.size.y) * K
	_malla(base, oscuro, a_3d(r.get_center(), 0.01))
	var paso := 80.0
	var y := r.position.y + paso * 0.5
	while y < r.end.y:
		var x := r.position.x + paso * 0.5 + rng.randf_range(-15, 15)
		while x < r.end.x:
			var p := Vector2(x, y + rng.randf_range(-15, 15))
			if delante:
				_copas(p, 0.35, 1, 0.6)
			else:
				_arbol(p)
			x += paso
		y += paso


func _arbol(p: Vector2) -> void:
	var tronco := CylinderMesh.new()
	tronco.top_radius = 0.2
	tronco.bottom_radius = 0.32
	tronco.height = 3.0
	tronco.radial_segments = 7
	_malla(tronco, _triplanar("corteza", Vector3.ONE * 0.5), a_3d(p, 1.5))
	_copas(p, 3.0, 3, 1.0)


func _copas(p: Vector2, altura: float, cuantas: int, escala: float) -> void:
	for k in cuantas:
		var copa := Sprite3D.new()
		copa.texture = _tex("copa_%d" % rng.randi_range(0, 2))
		copa.pixel_size = 0.032 * escala
		copa.modulate = Color(0.78, 0.82, 0.78)
		_como_pixel_art(copa)
		copa.position = a_3d(p, altura + k * 0.5) + Vector3(rng.randf_range(-0.7, 0.7), 0, -k * 0.3)
		sala.add_child(copa)


func _bosque_alrededor() -> void:
	# árboles fuera de FIELD (arriba, izquierda y derecha): enmarcan sin tapar el combate
	var puestos: Array[Vector2] = []
	for x in range(-40, 1200, 95):
		puestos.append(Vector2(x + rng.randf_range(-25, 25), rng.randf_range(20, 60)))
	for y in range(130, 600, 110):
		puestos.append(Vector2(rng.randf_range(-10, 30), y))
		puestos.append(Vector2(rng.randf_range(1122, 1160), y))
	for p in puestos:
		_arbol(p)


func _matas(solidos: Array[Rect2]) -> void:
	for nombre in ["mata", "flor_blanca", "flor_amarilla"]:
		var tex := _tex(nombre)
		var q := QuadMesh.new()
		q.size = Vector2(tex.get_width(), tex.get_height()) * 0.032
		q.center_offset = Vector3(0, q.size.y / 2, 0)
		var m := StandardMaterial3D.new()
		m.albedo_texture = tex
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		m.billboard_keep_scale = true
		m.roughness = 1.0
		q.material = m
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = q
		var puestos: Array[Vector3] = []
		for i in (260 if nombre == "mata" else 60):
			var p := Vector2(rng.randf_range(20, 1130), rng.randf_range(70, 600))
			if not solidos.any(func(r: Rect2) -> bool: return r.grow(8).has_point(p)):
				puestos.append(a_3d(p))
		mm.instance_count = puestos.size()
		for i in puestos.size():
			mm.set_instance_transform(i, Transform3D(Basis(), puestos[i]))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		sala.add_child(mi)


# --- Cada cuadro: copiar el estado de la arena ---
func _process(_delta: float) -> void:
	if not is_instance_valid(arena):
		return
	_construir_sala()
	_caelan()
	_enemigos()
	_disparos()
	_arma()
	_seguir(1.0 - exp(-_delta * 4.0))
	marcas.queue_redraw()
	textos.queue_redraw()


func _seguir(peso: float) -> void:
	var p := a_3d(arena.player) if is_instance_valid(arena) else Vector3.ZERO
	var objetivo := Vector3(clampf(p.x, -LIBRE.x, LIBRE.x), 0, clampf(p.z, -LIBRE.y, LIBRE.y) + 0.6)
	var actual := camara.position - CAMARA_DESDE
	camara.look_at_from_position(actual.lerp(objetivo, peso) + CAMARA_DESDE, actual.lerp(objetivo, peso))


func ground_point(pantalla: Vector2) -> Vector2:
	## Punto de la arena (en sus píxeles 2D) bajo una posición de pantalla.
	var origen := camara.project_ray_origin(pantalla)
	var rayo := camara.project_ray_normal(pantalla)
	if absf(rayo.y) < 0.0001:
		return arena.player
	var suelo := origen + rayo * (-origen.y / rayo.y)
	return Vector2(suelo.x / K + CENTRO.x, suelo.z / K + CENTRO.y)


func _caelan() -> void:
	var vista: Node2D = arena.caelan_view
	var origen: AnimatedSprite2D = vista.get_node("AnimatedSprite2D")
	caelan.sprite_frames = origen.sprite_frames
	if caelan.animation != origen.animation:
		caelan.animation = origen.animation
	caelan.frame = origen.frame
	caelan.modulate = origen.modulate
	caelan.pixel_size = K * origen.scale.x
	caelan.position = a_3d(arena.player, CAELAN_CENTRO * K)


func _enemigos() -> void:
	for index in arena.enemies.size():
		var vivo: bool = arena._enemy_available(index)
		if not cuerpos.has(index):
			var s := Sprite3D.new()
			_como_pixel_art(s)
			add_child(s)
			cuerpos[index] = s
		var cuerpo: Sprite3D = cuerpos[index]
		cuerpo.visible = vivo
		var enemigo: Dictionary = arena.enemies[index]
		if not vivo:
			continue
		if arena._is_stone_sentinel(index):
			_centinela(cuerpo, enemigo)
		else:
			_slime(cuerpo, index, enemigo)


func _slime(s: Sprite3D, index: int, enemigo: Dictionary) -> void:
	## Usa la misma pose que el dibujo 2D: aplastamiento, estiramiento y altura del salto.
	var pose: Dictionary = arena._slime_visual_pose(enemigo)
	var jefe: bool = arena.campaign_route and index == arena.BOSS_INDEX
	var escala := 1.24 if jefe else 1.0
	s.texture = _tex("slime")
	s.pixel_size = K
	s.scale = Vector3(float(pose.width) / 48.0 * escala, float(pose.height) / 32.0 * escala, 1.0)
	var alto := float(pose.height) * escala
	s.position = a_3d(enemigo.position, (float(pose.elevation) + alto / 2.0) * K)
	var tono: Color = Color("558d76") if arena._is_spitter(index) else enemigo.spec.color
	s.modulate = Color(2.2, 2.2, 2.2) if float(enemigo.hit_flash) > 0.0 else tono.lightened(0.15) * Color(1.3, 1.3, 1.3)  # el sombreado 3D lo oscurecía


func _centinela(s: Sprite3D, enemigo: Dictionary) -> void:
	var tex: Texture2D = arena.STONE_GUARD
	match String(enemigo.phase):
		"stone_tell": tex = arena.STONE_LIFT
		"stone_hit": tex = arena.STONE_IMPACT
		"stone_recover": tex = arena.STONE_OPEN
	s.texture = tex
	s.pixel_size = K * 4.0  # el dibujo 2D lo amplía ×4
	s.scale = Vector3.ONE
	s.position = a_3d(enemigo.position, tex.get_height() * 2.0 * K)
	s.modulate = Color(2.2, 2.2, 2.2) if float(enemigo.get("hit_flash", 0.0)) > 0.0 else Color.WHITE


func _disparos() -> void:
	while disparos.size() < arena.projectiles.size():
		var mi := MeshInstance3D.new()
		var esfera := SphereMesh.new()
		esfera.radius = 0.12
		esfera.height = 0.24
		mi.mesh = esfera
		var m := StandardMaterial3D.new()
		m.albedo_color = Color("77c493")
		m.emission_enabled = true
		m.emission = Color("77c493")
		m.emission_energy_multiplier = 2.0
		mi.material_override = m
		add_child(mi)
		disparos.append(mi)
	for i in disparos.size():
		disparos[i].visible = i < arena.projectiles.size()
		if disparos[i].visible:
			disparos[i].position = a_3d(arena.projectiles[i].position, 0.5)


# --- Textos sobre los cuerpos ---
func _en_pantalla(suelo: Vector2, alto_px: float) -> Vector2:
	return camara.unproject_position(a_3d(suelo, alto_px * K))


func _rotulo(texto: String, en: Vector2, color: Color, tam := 15) -> void:
	var ancho := 220.0
	en.x = clampf(en.x, ancho / 2.0, 1152.0 - ancho / 2.0)  # que no se corte en el borde
	textos.draw_string_outline(arena.FONT, en - Vector2(ancho / 2.0, 0), texto, HORIZONTAL_ALIGNMENT_CENTER, ancho, tam, 4, Color("17221d"))
	textos.draw_string(arena.FONT, en - Vector2(ancho / 2.0, 0), texto, HORIZONTAL_ALIGNMENT_CENTER, ancho, tam, color)


func _dibujar_textos() -> void:
	for index in arena.enemies.size():
		if not arena._enemy_available(index):
			continue
		var enemigo: Dictionary = arena.enemies[index]
		var piedra: bool = arena._is_stone_sentinel(index)
		var cima := 110.0 if piedra else 40.0 + float(arena._slime_visual_pose(enemigo).elevation)
		if enemigo.get("alert", false) and enemigo.has("spec"):
			var barra := Rect2(_en_pantalla(enemigo.position, cima) + Vector2(-22, -4), Vector2(44, 5))
			textos.draw_rect(barra.grow(1), Color("282421"))
			textos.draw_rect(Rect2(barra.position, Vector2(barra.size.x * float(enemigo.hp) / float(enemigo.spec.hp), barra.size.y)), Color("e7b27b"))
		var titulo := ""
		if arena._is_spitter(index):
			titulo = "Slime escupidor"
		elif arena.campaign_route and index == arena.BOSS_INDEX and not piedra:
			titulo = "Slime guardián"
		if enemigo.spec.has("elemental_resistances"):
			titulo = "Res. fuego %d%%  ·  %s" % [arena._elemental_resistance(index, arena.ELEMENT_FIRE), titulo]
		if not titulo.is_empty():
			_rotulo(titulo, _en_pantalla(enemigo.position, cima) + Vector2(0, -10), Color("ffc49b"), 13)
		if arena.exploration and enemigo.phase == "alert":
			_rotulo("!", _en_pantalla(enemigo.position, cima + 30.0), Color("ffc49b"), 19)
		if arena._shows_heavy_interrupt(index):  # la misma grieta del 2D, sobre la cabeza
			arena.lienzo = textos
			arena._draw_interrupt_crack(_en_pantalla(enemigo.position, cima + 24.0) + Vector2(0, 71), arena._heavy_interrupt_strength(index))
			arena.lienzo = arena
	var cabeza := _en_pantalla(arena.player, 84.0)
	if arena.parry_flash > 0.0:
		_rotulo("¡PARRY!", cabeza, Color(1.0, 0.88, 0.60, clampf(arena.parry_flash / 0.20, 0.0, 1.0)), 17)
	elif arena.combat.guard_break > 0.0:
		_rotulo("Sin guardia", cabeza, Color("ffc582"), 14)
	for item in arena.floating_text:  # salen 36 px por encima del golpe y suben
		var color: Color = item.color
		color.a = minf(1.0, float(item.time) * 3.0)
		var p: Vector2 = item.position + Vector2(8, 36)
		_rotulo(str(item.amount), _en_pantalla(p, 36.0 + 40.0 * (0.75 - float(item.time))), color, 20)


# --- Espada y estela ---
func _mano(grip: Vector2) -> Vector3:
	## La mano está sobre el sprite de Caelan (que mira a la cámara: plano XY), un poco por delante.
	return a_3d(arena.player) + Vector3(grip.x * K, -grip.y * K, 0.06)


func _en_suelo(direccion: Vector2, largo_px: float) -> Vector3:
	return Vector3(direccion.x, 0, direccion.y) * largo_px * K


func _cinta(a: Vector3, b: Vector3, ancho_px: float, color: Color) -> void:
	## Segmento con grosor que siempre mira a la cámara.
	var lado := (b - a).cross(-camara.global_transform.basis.z).normalized() * ancho_px * K * 0.5
	_cuadrilatero(a - lado, a + lado, b - lado, b + lado, color, color)


func _cuadrilatero(a0: Vector3, a1: Vector3, b0: Vector3, b1: Vector3, ca: Color, cb: Color) -> void:
	for v in [[a0, ca], [a1, ca], [b0, cb], [a1, ca], [b1, cb], [b0, cb]]:
		arma.surface_set_color(v[1])
		arma.surface_add_vertex(v[0])


func _arma() -> void:
	arma.clear_surfaces()
	var vista: Node2D = arena.caelan_view
	var atacando: bool = arena.combat.status == "active" and arena.attack_time > 0.0 and arena.combat.guard_break <= 0.0
	if float(vista.sword_length) <= 0.0 and not atacando:
		return
	arma.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	if float(vista.sword_length) > 0.0:
		var mano := _mano(vista.sword_grip)
		var dir: Vector2 = vista.sword_direction
		var cruz := mano + _en_suelo(dir, 4.0)
		var punta := mano + _en_suelo(dir, float(vista.sword_length))
		_cinta(cruz, punta, 6.0 if vista.sword_heavy else 5.0, Color("554435"))
		_cinta(cruz + _en_suelo(dir, 2.0), punta, 3.0, Color("efe1b1") * Color(1.4, 1.4, 1.4))
		var travesano := _en_suelo(dir.orthogonal(), 4.0)
		_cinta(cruz - travesano, cruz + travesano, 2.5, Color("ad853f"))
		_cinta(mano, cruz, 2.5, Color("43302a"))
	if atacando:
		_estela()
	arma.surface_end()


func _estela() -> void:
	## La misma ventana y las mismas muestras que la estela 2D, pero como una superficie
	## que barre el filo en horizontal, a la altura de la mano.
	var paso: int = 0 if arena.attack_heavy else maxi(1, arena.light_combo_step)
	var transcurrido: float = arena.attack_duration - arena.attack_time
	var rumbo: float = arena.attack_direction.angle()
	var ventana: Dictionary = arena.sword_trail_window(paso, transcurrido)
	var opacidad := float(ventana.alpha)
	var inicio := float(ventana.start)
	var cabeza := float(ventana.end)
	if opacidad <= 0.001 or cabeza - inicio < 0.004:
		return
	var segmentos: int = arena.TRAIL_SEGMENTS
	var anterior := []
	for i in segmentos + 1:
		var f := float(i) / float(segmentos)
		var muestra: Dictionary = arena.sword_sample(paso, rumbo, lerpf(inicio, cabeza, f))
		var mano := _mano(muestra.grip)
		var largo := float(muestra.length)
		var fuera := mano + _en_suelo(muestra.direction, largo)
		var dentro := mano + _en_suelo(muestra.direction, largo - float(ventana.thick) * 2.2)
		var intensidad: float = opacidad * arena._light_ease(f)
		var calido := Color(1.6, 1.15, 0.6, 0.8 * intensidad) if paso == 0 else Color(1.6, 1.28, 0.78, 0.75 * intensidad)
		var brillo := Color(1.8, 1.75, 1.4, 0.75 * intensidad)
		var borde := mano + _en_suelo(muestra.direction, largo - 3.0)
		if not anterior.is_empty():
			_cuadrilatero(anterior[0], anterior[1], dentro, fuera, anterior[2], calido)
			_cinta(anterior[3], borde, maxf(1.2, float(ventana.thick) * 0.35 * f), brillo)
		anterior = [dentro, fuera, calido, borde]
