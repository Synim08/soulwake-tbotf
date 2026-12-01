extends Node3D
## Vista diorama 3D del combate (D34, en prueba). Solo representa: las reglas siguen en arena.gd,
## en 2D y en píxeles. Cada cuadro lee el estado de la arena y lo coloca sobre un suelo 3D.

const K := 1.73 / 72.0  # metros por píxel de arena: Caelan mide 72 px y 1,73 m
const CENTRO := Vector2(576, 328)  # centro de FIELD en arena.gd
const ALTO_ROCA := 0.9
const CAELAN_CENTRO := 32.33  # el cuadro de Caelan está centrado 32,33 px por encima del pie
const D := "res://realtime/assets/diorama/"
const Terreno = preload("res://realtime/terreno_3d.gd")
## Salas con el terreno nuevo (montículo de bosque y senderos calculados), en prueba antes de extenderlo.
const SALAS_TERRENO := ["crossing", "edge"]
var terreno := {}  # datos de terreno_3d.gd de la sala actual; vacío si la sala usa el suelo anterior
var plano_caminos: MeshInstance3D  # los caminos 2D proyectados; se ocultan con el terreno nuevo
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
var sombras := {}  # índice de enemigo -> sombra de contacto justo bajo su posición en las reglas
const ALTURA_PUNTERIA := 0.35  # el ratón apunta a la altura del cuerpo, no al suelo (m)
const IMAN_PUNTERIA := 34.0  # píxeles de pantalla: si el ratón está sobre un enemigo, se apunta a él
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
	plano_caminos = _plano_de_arena(vp_suelo, 0.005, false)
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


func _plano_de_arena(vp: SubViewport, altura: float, sin_luz: bool) -> MeshInstance3D:
	## Un plano que cubre la arena exactamente: cada píxel 2D cae sobre su punto del suelo 3D.
	var plano := PlaneMesh.new()
	plano.size = Vector2(1152, 768) * K
	var m: Material
	if sin_luz:
		var marcas_m := StandardMaterial3D.new()
		marcas_m.albedo_texture = vp.get_texture()
		marcas_m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		marcas_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		marcas_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m = marcas_m
	else:  # el suelo: solo los caminos, con la misma paleta en todas las salas
		var camino := ShaderMaterial.new()
		camino.shader = load("res://realtime/camino_3d.gdshader")
		camino.set_shader_parameter("suelo_2d", vp.get_texture())
		m = camino
	var mi := MeshInstance3D.new()
	mi.mesh = plano
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = a_3d(Vector2(576, 384), altura)
	add_child(mi)
	return mi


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


# --- Sala: se reconstruye al cambiar de zona, de obstáculos o de estado de sus objetos ---
func _plan_sendero() -> Dictionary:
	if arena.zone in arena.Zones.SENDERO_ROOMS and arena._has_procedural_layout():
		return arena._forest_plan()
	return {}


func _construir_sala() -> void:
	var solidos: Array[Rect2] = arena._solid_terrain()
	var eventos: Dictionary = arena.sendero_events
	var clave := "%s|%s|%s|%s|%s|%s|%s" % [arena.zone, arena.layout_seed, solidos, eventos.get("mojon_open", false),
		eventos.get("niche_used", false), arena.grove_trunk_broken, arena.grove_cache_found]
	if clave == clave_sala:
		return
	clave_sala = clave
	vp_suelo.render_target_update_mode = SubViewport.UPDATE_ONCE  # caminos de la sala nueva
	vp_suelo.get_child(0).queue_redraw()
	if is_instance_valid(sala):
		sala.queue_free()
	sala = Node3D.new()
	add_child(sala)
	rng.seed = hash("%s|%s" % [arena.zone, arena.layout_seed])  # la decoración no cambia al abrir un mojón
	var plan := _plan_sendero()
	terreno = _terreno(plan, solidos) if arena.zone in SALAS_TERRENO else {}
	plano_caminos.visible = terreno.is_empty()
	if terreno.is_empty():
		var suelo := PlaneMesh.new()
		suelo.size = Vector2(70, 50)
		_malla(suelo, _triplanar("hierba", Vector3.ONE * 0.5), Vector3.ZERO)
	var hechos: Array[Rect2] = []
	if not plan.is_empty():
		hechos = _sala_del_sendero(plan)
	elif arena.zone == arena.Zones.RIVER and not arena.branch_layout.is_empty():
		hechos = _ribera(arena.branch_layout.river)
	var tronco: Rect2 = arena._trunk_bounds() if arena._trunk_present() else Rect2()
	for r in solidos:
		if r in hechos:
			continue
		if r == tronco:
			_tronco_caido(r)  # el tronco que se rompe en la Entrada
		elif plan.is_empty():  # fuera de las salas con plano, los obstáculos son bancos de roca
			if arena.zone == arena.Zones.TRIAL:
				_sillares(r)
			else:
				_rocas(r)
		elif minf(r.size.x, r.size.y) > 60.0:
			_masa_de_bosque(r)  # las masas grandes son bosque, no piedra
		else:
			_rocas(r)
	if terreno.is_empty():
		_bosque_alrededor()
		_matas(solidos)
	else:
		_bosque_del_terreno()
		_matas(solidos, func(p: Vector2) -> bool: return Terreno.altura_en(terreno, p) < 0.02)
	_memoria_de_la_guerra(_huecos_para_memoria(plan, solidos))


func _sala_del_sendero(plan: Dictionary) -> Array[Rect2]:
	## Las salas del Sendero se construyen desde su plano: bosque, coberturas, mojones de paso
	## y los objetos de sus eventos. Devuelve los obstáculos que ya tienen cuerpo 3D.
	var hechos: Array[Rect2] = []
	var coberturas: Array[Rect2] = []
	for c: Array in plan.covers:
		coberturas.append(Rect2(c[0], c[1], c[2], c[3]))
	for w: Array in plan.walls:
		var r := Rect2(w[0], w[1], w[2], w[3])
		if r in coberturas:
			continue
		if not terreno.is_empty():
			hechos.append(r)
			continue
		_masa_de_bosque(r)
		hechos.append(r)
	for r in coberturas:
		if r.size.x >= r.size.y * 2.2 and arena.zone != arena.Zones.STONES:
			_tronco_caido(r)
		elif arena.zone == arena.Zones.GROVE:
			_tocon(r)
		else:
			_rocas(r, arena.zone == arena.Zones.STONES)
		hechos.append(r)
	_mojones_de_paso(Vector2(120, 390), Color("#a78a66"))
	var bifurca: bool = arena._forest_next_zone().is_empty()
	_mojones_de_paso(Vector2(plan.river[0], plan.river[1]), Color("#77b9a8") if bifurca else Color("#cfa576"))
	if bifurca:
		_mojones_de_paso(Vector2(plan.edge[0], plan.edge[1]), Color("#cfa576"))
	var eventos: Dictionary = arena.sendero_events
	if not eventos.is_empty():
		if arena.zone == arena.Zones.FOREST:
			_campamento(arena.SenderoEvents.CAMP)
			_isla_de_raices(Vector2(556, 322))
		elif arena.zone == arena.Zones.STONES:
			_mojon_y_nicho(arena.SenderoEvents.MOJON, arena.SenderoEvents.NICHE, eventos.get("mojon_open", false), eventos.get("niche_used", false))
	if arena._has_grove_shortcut():
		var atajo: Rect2 = arena._trunk_bounds()
		if not arena.grove_trunk_broken:
			_tronco_caido(atajo)
		hechos.append(atajo)
		_alijo(arena.ForestRoom.grove_cache(plan), arena.grove_cache_found)
	return hechos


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
	var filas := maxi(1, roundi(r.size.y / 80.0))
	var columnas := maxi(1, roundi(r.size.x / 80.0))
	for fila in filas:
		for columna in columnas:
			var p := r.position + Vector2((columna + 0.5) * r.size.x / columnas, (fila + 0.5) * r.size.y / filas)
			p += Vector2(rng.randf_range(-12, 12), rng.randf_range(-12, 12))
			if delante:
				_copas(p, 0.35, 1, 0.6)
			else:
				_arbol(p)


func _arbol(p: Vector2, suelo := 0.0) -> void:
	var tronco := CylinderMesh.new()
	tronco.top_radius = 0.2
	tronco.bottom_radius = 0.32
	tronco.height = 3.0
	tronco.radial_segments = 7
	_malla(tronco, _triplanar("corteza", Vector3.ONE * 0.5), a_3d(p, suelo + 1.5))
	_copas(p, suelo + 3.0, 3, 1.0)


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


func _matas(solidos: Array[Rect2], permitido := Callable()) -> void:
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
			if permitido.is_valid() and not permitido.call(p):
				continue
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
	## Punto de la arena (en sus píxeles 2D) al que apunta el ratón. Si está sobre el cuerpo de un
	## enemigo, se apunta a ese enemigo; si no, al punto a la altura de un cuerpo bajo el cursor.
	var mejor := IMAN_PUNTERIA
	var objetivo := Vector2.INF
	for index in arena.enemies.size():
		if not arena._enemy_available(index) or not cuerpos.has(index):
			continue
		var en := camara.unproject_position(cuerpos[index].global_position)
		if en.distance_to(pantalla) < mejor:
			mejor = en.distance_to(pantalla)
			objetivo = arena.enemies[index].position
	if objetivo != Vector2.INF:
		return objetivo
	return plane_point(pantalla, ALTURA_PUNTERIA)


func plane_point(pantalla: Vector2, altura: float) -> Vector2:
	var origen := camara.project_ray_origin(pantalla)
	var rayo := camara.project_ray_normal(pantalla)
	if absf(rayo.y) < 0.0001:
		return arena.player
	var punto := origen + rayo * ((altura - origen.y) / rayo.y)
	return Vector2(punto.x / K + CENTRO.x, punto.z / K + CENTRO.y)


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
			# Sin sombra del sol: con el sol inclinado, la de un slime en el aire caía hasta
			# un metro al lado de su posición real y engañaba al calcular el golpe.
			s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(s)
			cuerpos[index] = s
			sombras[index] = _sombra_de_contacto()
		var cuerpo: Sprite3D = cuerpos[index]
		cuerpo.visible = vivo
		sombras[index].visible = vivo
		var enemigo: Dictionary = arena.enemies[index]
		if not vivo:
			continue
		_colocar_sombra(sombras[index], index, enemigo)
		var tipo := _tipo_dibujado(index)
		if arena._is_stone_sentinel(index):
			_centinela(cuerpo, enemigo)
		elif not tipo.is_empty():
			_cuerpo_dibujado(cuerpo, index, enemigo, tipo)
		else:
			_slime(cuerpo, index, enemigo)


func _sombra_de_contacto() -> MeshInstance3D:
	var disco := CylinderMesh.new()
	disco.top_radius = 0.5
	disco.bottom_radius = 0.5
	disco.height = 0.01
	disco.radial_segments = 20
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.03, 0.08, 0.06, 0.45)
	var mi := MeshInstance3D.new()
	mi.mesh = disco
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _colocar_sombra(sombra: MeshInstance3D, index: int, enemigo: Dictionary) -> void:
	## Como en 2D: justo bajo la posición de las reglas, y más pequeña cuanto más alto salta.
	var ancho := 41.0
	var alto := 0.0
	var tipo := _tipo_dibujado(index)
	if arena._is_stone_sentinel(index):
		ancho = 70.0
	elif not tipo.is_empty():
		ancho = 110.0 if tipo == "ram" else 40.0
	else:
		var pose: Dictionary = arena._slime_visual_pose(enemigo)
		ancho = float(pose.width)
		alto = float(pose.elevation)
	var encoge := 1.0 - 0.24 * clampf(alto / 43.0, 0.0, 1.0)
	var radio := ancho * 0.55 * K * encoge
	sombra.scale = Vector3(radio / 0.5, 1.0, radio / 0.5 * 0.8)
	sombra.position = a_3d(enemigo.position, 0.02)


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
		var tipo := _tipo_dibujado(index)
		var cima: float = 110.0 if piedra else (ALTURA_DIBUJO.get(tipo, 0.0) if not tipo.is_empty() else 40.0 + float(arena._slime_visual_pose(enemigo).elevation))
		var vida_max := 0.0
		match tipo:  # como en 2D: estos enemigos siempre muestran su barra
			"ram": vida_max = arena.Zones.RAM_HP
			"watch": vida_max = arena.Zones.LOOKOUT_WATCH_HP
			"prototype", "weaver": vida_max = float(enemigo.spec.hp)
			_: vida_max = float(enemigo.spec.hp) if enemigo.get("alert", false) and enemigo.has("spec") else 0.0
		if vida_max > 0.0:
			var barra := Rect2(_en_pantalla(enemigo.position, cima) + Vector2(-22, -4), Vector2(44, 5))
			textos.draw_rect(barra.grow(1), Color("282421"))
			textos.draw_rect(Rect2(barra.position, Vector2(barra.size.x * float(enemigo.hp) / vida_max, barra.size.y)), Color("e7b27b"))
		var titulo := ""
		if tipo == "ram":
			titulo = "Carnero · aturdido" if enemigo.phase == "ram_stagger" else "Carnero del risco"
		elif tipo == "watch":
			titulo = "Vigía · en recuperación" if enemigo.phase == "recover" else "Vigía del risco"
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


var vertices_arma: Array = []  # [posición, color]; la superficie solo se crea si hay algo que dibujar


func _cuadrilatero(a0: Vector3, a1: Vector3, b0: Vector3, b1: Vector3, ca: Color, cb: Color) -> void:
	vertices_arma.append_array([[a0, ca], [a1, ca], [b0, cb], [a1, ca], [b1, cb], [b0, cb]])


func _arma() -> void:
	arma.clear_surfaces()
	var vista: Node2D = arena.caelan_view
	var atacando: bool = arena.combat.status == "active" and arena.attack_time > 0.0 and arena.combat.guard_break <= 0.0
	if float(vista.sword_length) <= 0.0 and not atacando:
		return
	vertices_arma.clear()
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
	if vertices_arma.is_empty():
		return
	arma.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in vertices_arma:
		arma.surface_set_color(v[1])
		arma.surface_add_vertex(v[0])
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


# --- Objetos del Sendero ---
func _material(color: Color, emision := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 1.0
	if emision > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emision
	return m


func _caja_mesh(tam: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = tam
	return b


func _rocas(r: Rect2, runa := false) -> void:
	## Varias piedras bajas que llenan el rectángulo de la regla.
	var roca := _triplanar("roca_cara", Vector3(0.25, 0.5, 0.25))
	var largo := maxf(r.size.x, r.size.y)
	var ancho := minf(r.size.x, r.size.y)
	var cuantas := maxi(1, roundi(largo / maxf(ancho, 34.0)))  # piedras repartidas a lo largo de la cobertura
	for k in cuantas:
		var f := (k + 0.5) / cuantas
		var p := r.position + (Vector2(r.size.x * f, r.size.y * 0.5) if r.size.x >= r.size.y else Vector2(r.size.x * 0.5, r.size.y * f))
		var lado := clampf(maxf(ancho, largo / cuantas) * K * rng.randf_range(0.95, 1.15), 0.4, 1.6)
		var piedra := SphereMesh.new()
		piedra.radius = lado * 0.6
		piedra.height = lado * 0.95
		piedra.radial_segments = 7
		piedra.rings = 3
		_malla(piedra, roca, a_3d(p, lado * 0.3)).rotation_degrees = Vector3(0, rng.randf() * 360.0, 0)
	if runa:  # los Mojones: piedras marcadas con el Vórtice
		_malla(_caja_mesh(Vector3(0.08, 0.04, 0.3)), _material(Color("#91c2a7"), 1.5), a_3d(r.get_center(), 0.62))
		_malla(_caja_mesh(Vector3(0.3, 0.04, 0.08)), _material(Color("#699a82"), 1.5), a_3d(r.get_center(), 0.62))


func _tronco_caido(r: Rect2) -> void:
	var t := CylinderMesh.new()
	var horizontal := r.size.x >= r.size.y
	var radio := minf(r.size.x, r.size.y) * K * 0.5
	t.top_radius = radio
	t.bottom_radius = radio * 1.08
	t.height = maxf(r.size.x, r.size.y) * K
	t.radial_segments = 9
	var tronco := _malla(t, _triplanar("corteza", Vector3.ONE * 0.5), a_3d(r.get_center(), radio * 0.85))
	tronco.rotation_degrees = Vector3(0, 0, 90) if horizontal else Vector3(90, 0, 0)
	for k in 3:  # brotes sobre el tronco: la vida que crece en lo caído
		var brote := Sprite3D.new()
		brote.texture = _tex("mata")
		brote.pixel_size = 0.032
		_como_pixel_art(brote)
		var f := (k + 0.5) / 3.0
		var en := r.position + (Vector2(r.size.x * f, r.size.y * 0.5) if horizontal else Vector2(r.size.x * 0.5, r.size.y * f))
		brote.position = a_3d(en, radio * 1.7 + 0.2)
		sala.add_child(brote)


func _tocon(r: Rect2) -> void:
	var t := CylinderMesh.new()
	t.top_radius = minf(r.size.x, r.size.y) * K * 0.45
	t.bottom_radius = t.top_radius * 1.25
	t.height = 0.55
	t.radial_segments = 9
	_malla(t, _triplanar("corteza", Vector3.ONE * 0.5), a_3d(r.get_center(), 0.27))
	var corte := CylinderMesh.new()
	corte.top_radius = t.top_radius * 0.9
	corte.bottom_radius = corte.top_radius
	corte.height = 0.02
	_malla(corte, _material(Color("#927253")), a_3d(r.get_center(), 0.56))


func _mojones_de_paso(p: Vector2, acento: Color) -> void:
	## Las dos piedras que marcan una salida, con su color en una banda que brilla un poco.
	for lado in [-32.0, 32.0]:
		var en := p + Vector2(lado, 0)
		_malla(_caja_mesh(Vector3(0.24, 0.5, 0.2)), _triplanar("roca_cara", Vector3(0.25, 0.5, 0.25)), a_3d(en, 0.25))
		_malla(_caja_mesh(Vector3(0.26, 0.07, 0.22)), _material(acento, 0.6), a_3d(en, 0.36))


func _campamento(p: Vector2) -> void:
	var tienda := PrismMesh.new()
	tienda.size = Vector3(1.25, 0.85, 1.0)
	_malla(tienda, _material(Color("#846749")), a_3d(p + Vector2(-3, -6), 0.42))
	var entrada := PrismMesh.new()
	entrada.size = Vector3(0.5, 0.5, 0.02)
	_malla(entrada, _material(Color("#312e2b")), a_3d(p + Vector2(0, 14), 0.25))
	_malla(_caja_mesh(Vector3(0.32, 0.26, 0.28)), _material(Color("#76563a")), a_3d(p + Vector2(28, 4), 0.13))
	var brasa := OmniLight3D.new()  # restos de una hoguera, todavía tibios
	brasa.light_color = Color("#ffb35a")
	brasa.light_energy = 0.8
	brasa.omni_range = 2.0
	brasa.position = a_3d(p + Vector2(40, 34), 0.2)
	sala.add_child(brasa)
	_malla(_caja_mesh(Vector3(0.2, 0.05, 0.2)), _material(Color("#ff8a3a"), 2.0), a_3d(p + Vector2(40, 34), 0.03))


func _isla_de_raices(base: Vector2) -> void:
	var corteza := _triplanar("corteza", Vector3.ONE * 0.5)
	for raiz: Vector2 in [Vector2(-58, 31), Vector2(58, -11), Vector2(26, 44)]:
		var r := CylinderMesh.new()
		r.top_radius = 0.07
		r.bottom_radius = 0.18
		r.height = raiz.length() * K
		r.radial_segments = 6
		var mi := _malla(r, corteza, a_3d(base + raiz * 0.5, 0.1))
		# el cilindro va en Y: se tumba y se orienta hacia la punta de la raíz
		mi.basis = Basis(Vector3.UP, -raiz.angle()) * Basis(Vector3.FORWARD, PI / 2.0)
	var t := CylinderMesh.new()
	t.top_radius = 0.35
	t.bottom_radius = 0.48
	t.height = 0.6
	t.radial_segments = 8
	_malla(t, corteza, a_3d(base, 0.3))


func _mojon_y_nicho(runa: Vector2, nicho: Vector2, abierto: bool, usado: bool) -> void:
	var roca := _triplanar("roca_cara", Vector3(0.25, 0.5, 0.25))
	var brillo := Color("#9be1c4") if abierto else Color("#548d7e")
	_malla(_caja_mesh(Vector3(0.62, 0.9, 0.42)), roca, a_3d(runa, 0.45))
	_malla(_caja_mesh(Vector3(0.1, 0.34, 0.02)), _material(brillo, 2.5 if abierto else 0.5), a_3d(runa + Vector2(0, 9), 0.55))
	_malla(_caja_mesh(Vector3(0.3, 0.1, 0.02)), _material(brillo, 2.5 if abierto else 0.5), a_3d(runa + Vector2(0, 9), 0.6))
	_malla(_caja_mesh(Vector3(0.72, 0.6, 0.5)), roca, a_3d(nicho, 0.3))
	_malla(_caja_mesh(Vector3(0.46, 0.34, 0.04)), _material(Color("#1d332d") if abierto else Color("#53645d")), a_3d(nicho + Vector2(0, 11), 0.3))
	if abierto:
		var luz := OmniLight3D.new()
		luz.light_color = brillo
		luz.light_energy = 1.2
		luz.omni_range = 2.5
		luz.position = a_3d(runa + Vector2(0, 20), 0.8)
		sala.add_child(luz)
		if not usado:
			_malla(_caja_mesh(Vector3(0.18, 0.18, 0.18)), _material(brillo, 3.0), a_3d(nicho + Vector2(0, 11), 0.3))


func _alijo(p: Vector2, recogido: bool) -> void:
	_malla(_caja_mesh(Vector3(0.7, 0.45, 0.55)), _material(Color("#65503c")), a_3d(p, 0.22))
	if not recogido:
		_malla(_caja_mesh(Vector3(0.72, 0.08, 0.57)), _material(Color("#927253")), a_3d(p, 0.48))
		_malla(_caja_mesh(Vector3(0.14, 0.18, 0.02)), _material(Color("#c4a16a"), 0.6), a_3d(p + Vector2(0, 12), 0.3))


# --- La memoria de la Gran Guerra: restos oxidados y tumbas de las que sube el Vórtice ---
func _huecos_para_memoria(plan: Dictionary, solidos: Array[Rect2]) -> Array[Vector2]:
	## Sitios para decoración sin colisión: junto al borde del bosque, lejos de obstáculos
	## y salidas, para no confundirse con algo que bloquee el paso.
	var prohibido: Array[Vector2] = [arena.Zones.ARRIVAL, arena.Zones.NEXT_GATE, arena.SenderoEvents.CAMP, Vector2(556, 322)]
	var candidatos: Array[Vector2] = []
	if plan.is_empty():  # salas sin plano: a lo largo del borde superior del campo
		for x in range(160, 1000, 120):
			candidatos.append(Vector2(x + rng.randf_range(-30, 30), 104))
	else:
		prohibido.append_array([Vector2(plan.river[0], plan.river[1]), Vector2(plan.edge[0], plan.edge[1])])
		for f: Array in plan.floors:
			var r := Rect2(f[0], f[1], f[2], f[3])
			if r.size.x >= 90 and r.size.y >= 70:
				candidatos.append(r.position + Vector2(rng.randf_range(30, r.size.x - 30), 12))
	return candidatos.filter(func(p: Vector2) -> bool:
		return not solidos.any(func(s: Rect2) -> bool: return s.grow(26).has_point(p)) 			and not prohibido.any(func(q: Vector2) -> bool: return q.distance_to(p) < 110))


func _memoria_de_la_guerra(libres: Array[Vector2]) -> void:
	## Restos oxidados y, a menudo, una tumba de la que sube el Vórtice (D35).
	if libres.is_empty():
		return
	var a := rng.randi_range(0, libres.size() - 1)
	_restos(libres[a])
	if libres.size() > 1 and rng.randf() < 0.7:
		_tumba(libres[(a + rng.randi_range(1, libres.size() - 1)) % libres.size()])


func _sprite_suelto(nombre: String, en: Vector2, alto := -1.0) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = _tex(nombre)
	s.pixel_size = 0.032
	_como_pixel_art(s)
	s.position = a_3d(en, s.texture.get_height() * 0.016 if alto < 0.0 else alto)
	sala.add_child(s)
	return s


func _restos(p: Vector2) -> void:
	var ceniza := CylinderMesh.new()
	ceniza.top_radius = 0.75
	ceniza.bottom_radius = 0.75
	ceniza.height = 0.01
	var m := _material(Color(0.25, 0.24, 0.23, 0.7))
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_malla(ceniza, m, a_3d(p, 0.012))
	for d in [["estandarte", Vector2(-20, -14)], ["espada_a", Vector2(-4, 2)], ["espada_b", Vector2(16, 6)], ["casco", Vector2(8, 18)]]:
		_sprite_suelto(d[0], p + d[1])
	for k in 8:  # solo flores lila crecen junto a los caídos
		var a := rng.randf() * TAU
		_sprite_suelto("flor_lila", p + Vector2(cos(a), sin(a) * 0.7) * rng.randf_range(26, 44))


func _tumba(p: Vector2) -> void:
	var roca := _triplanar("roca_cara", Vector3(0.25, 0.5, 0.25))
	for k in 3:
		var tam := Vector3(0.9 - k * 0.22, 0.32, 0.6 - k * 0.15)
		_malla(_caja_mesh(tam), roca, a_3d(p, 0.16 + k * 0.3)).rotation_degrees = Vector3(0, rng.randf_range(-10, 10), 0)
	_malla(_caja_mesh(Vector3(0.1, 0.16, 0.02)), _material(Color("#53CFC0"), 3.0), a_3d(p + Vector2(0, 12), 0.5))
	var luz := OmniLight3D.new()
	luz.light_color = Color("#53CFC0")
	luz.light_energy = 1.0
	luz.omni_range = 2.8
	luz.position = a_3d(p + Vector2(0, 24), 0.8)
	sala.add_child(luz)
	var p3 := GPUParticles3D.new()  # el Vórtice sube de la tumba como vida, no como amenaza
	p3.amount = 24
	p3.lifetime = 4.0
	p3.preprocess = 4.0
	p3.position = a_3d(p, 0.5)
	var q := QuadMesh.new()
	q.size = Vector2(0.06, 0.06)
	var mq := StandardMaterial3D.new()
	mq.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mq.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mq.vertex_color_use_as_albedo = true
	mq.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mq.albedo_color = Color(1.6, 3.2, 3.0)
	q.material = mq
	p3.draw_pass_1 = q
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.5
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 15
	pm.initial_velocity_min = 0.25
	pm.initial_velocity_max = 0.55
	pm.gravity = Vector3(0, 0.05, 0)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.3, Color(1, 1, 1, 1))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	p3.process_material = pm
	sala.add_child(p3)
	for k in 6:
		var a := TAU * k / 6.0
		_sprite_suelto("flor_vortice", p + Vector2(cos(a), sin(a) * 0.7) * 34.0)


# --- Ribera, Ruinas ---
func _ribera(parametros: Array) -> Array[Rect2]:
	## Los muros de la Ribera son el cauce: agua, no roca. El paso cambia según la variante.
	var cauce: Array[Rect2] = arena.BranchLayout.river_walls(parametros)
	var agua := StandardMaterial3D.new()
	agua.albedo_color = Color(0.22, 0.5, 0.55, 0.8)
	agua.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	agua.roughness = 0.08
	agua.metallic_specular = 0.9
	for r in cauce:
		var plano := PlaneMesh.new()
		plano.size = Vector2(r.size.x, r.size.y) * K
		_malla(plano, agua, a_3d(r.get_center(), 0.03))
		for lado in [r.position.x, r.end.x]:  # piedras de la orilla
			for k in maxi(1, roundi(r.size.y / 40.0)):
				var y := r.position.y + (k + 0.5) * r.size.y / maxi(1, roundi(r.size.y / 40.0))
				var piedra := SphereMesh.new()
				piedra.radius = 0.14
				piedra.height = 0.16
				piedra.radial_segments = 6
				piedra.rings = 3
				_malla(piedra, _triplanar("roca_cara", Vector3(0.25, 0.5, 0.25)), a_3d(Vector2(lado + rng.randf_range(-4, 4), y), 0.04))
	var paso: Rect2 = arena.BranchLayout.river_gap(parametros)
	match int(parametros[0]):
		0:  # puente de tablas
			var madera := _material(Color("#94724e"))
			for k in roundi(paso.grow(8).size.y / 14.0):
				var y := paso.grow(8).position.y + 7 + k * 14
				_malla(_caja_mesh(Vector3((paso.size.x + 20) * K, 0.07, 0.28)), madera, a_3d(Vector2(paso.get_center().x, y), 0.12))
			for lado in [paso.position.x - 10, paso.end.x + 10]:
				_malla(_caja_mesh(Vector3(0.06, 0.08, paso.grow(8).size.y * K)), _material(Color("#4d3d2c")), a_3d(Vector2(lado, paso.get_center().y), 0.22))
		1:  # vado: piedras planas para cruzar
			for k in 4:
				var p := Vector2(paso.get_center().x + rng.randf_range(-10, 10), paso.position.y + (k + 0.5) * paso.size.y / 4.0)
				var losa := CylinderMesh.new()
				losa.top_radius = 0.26
				losa.bottom_radius = 0.3
				losa.height = 0.1
				losa.radial_segments = 7
				_malla(losa, _triplanar("roca_cara", Vector3(0.25, 0.5, 0.25)), a_3d(p, 0.06))
	_fuente(arena.BranchLayout.spring(parametros))
	return cauce


func _fuente(p: Vector2) -> void:
	## La fuente que cura: un brote del Vórtice vital, con su luz.
	var pila := CylinderMesh.new()
	pila.top_radius = 0.48
	pila.bottom_radius = 0.55
	pila.height = 0.3
	pila.radial_segments = 10
	_malla(pila, _triplanar("roca_cara", Vector3(0.25, 0.5, 0.25)), a_3d(p, 0.15))
	var agua := CylinderMesh.new()
	agua.top_radius = 0.38
	agua.bottom_radius = 0.38
	agua.height = 0.02
	_malla(agua, _material(Color("#81bbad"), 0.45), a_3d(p, 0.31))
	var luz := OmniLight3D.new()
	luz.light_color = Color("#81bbad")
	luz.light_energy = 0.9
	luz.omni_range = 2.4
	luz.position = a_3d(p, 0.8)
	sala.add_child(luz)


func _sillares(r: Rect2) -> void:
	## Ruinas del sendero: bloques tallados derrumbados, de alturas distintas.
	var roca := _triplanar("roca_cara", Vector3(0.25, 0.5, 0.25))
	var columnas := maxi(1, roundi(r.size.x / 34.0))
	var filas := maxi(1, roundi(r.size.y / 34.0))
	for c in columnas:
		for f in filas:
			var alto := rng.randf_range(0.35, 1.1)
			var en := r.position + Vector2((c + 0.5) * r.size.x / columnas, (f + 0.5) * r.size.y / filas)
			var tam := Vector3(r.size.x / columnas * K * 0.95, alto, r.size.y / filas * K * 0.95)
			_malla(_caja_mesh(tam), roca, a_3d(en, alto / 2.0)).rotation_degrees = Vector3(0, rng.randf_range(-6, 6), 0)


# --- Enemigos con dibujo propio: su mismo dibujo 2D, pintado en la textura de un sprite ---
const LIENZO_CUERPO := Vector2i(256, 192)
const PIE_EN_LIENZO := Vector2(128, 160)  # dónde caen los pies dentro de esa textura
## Los cuerpos vistos desde arriba (escarabajo, tejedora) se levantan para que no queden medio enterrados.
const LEVANTE := {"prototype": 15.0, "weaver": 14.0}
const ALTURA_DIBUJO := {"ram": 80.0, "watch": 58.0, "prototype": 62.0, "weaver": 36.0}
var dibujos := {}  # índice de enemigo -> Node2D que lo pinta dentro de su SubViewport


func _tipo_dibujado(index: int) -> String:
	## Mismo orden de elección que _draw() en arena.gd.
	if arena._is_stone_sentinel(index):
		return ""
	if arena.zone == arena.Zones.RIDGE:
		return "ram"
	if arena._is_lookout_watch(index):
		return "watch"
	var spec: Dictionary = arena.enemies[index].spec
	if spec.has("prototype"):
		return "prototype"
	if spec.get("weaver", false):
		return "weaver"
	return ""


func _cuerpo_dibujado(s: Sprite3D, index: int, enemigo: Dictionary, tipo: String) -> void:
	if not dibujos.has(index):
		var nodo := Node2D.new()
		nodo.draw.connect(func() -> void:
			var actual: Dictionary = arena.enemies[index]
			arena.lienzo = nodo
			match _tipo_dibujado(index):
				"ram": arena._draw_ram(actual)
				"watch": arena._draw_lookout_watch(actual)
				"prototype": arena._draw_enemy_prototype(actual)
				"weaver": arena._draw_weaver(actual)
			arena.lienzo = arena)
		var vp := SubViewport.new()
		vp.size = LIENZO_CUERPO
		vp.transparent_bg = true
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		nodo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		vp.add_child(nodo)
		add_child(vp)
		dibujos[index] = nodo
	var nodo: Node2D = dibujos[index]
	s.texture = (nodo.get_parent() as SubViewport).get_texture()
	nodo.position = PIE_EN_LIENZO - Vector2(0, LEVANTE.get(tipo, 0.0)) - Vector2(enemigo.position)
	nodo.queue_redraw()
	s.pixel_size = K
	s.scale = Vector3.ONE
	s.position = a_3d(enemigo.position, (PIE_EN_LIENZO.y - LIENZO_CUERPO.y / 2.0) * K)
	s.modulate = Color(2.2, 2.2, 2.2) if float(enemigo.get("hit_flash", 0.0)) > 0.0 else Color.WHITE


# --- Terreno nuevo: igual para todas las salas ---
func _puertas(plan: Dictionary) -> Array[Vector2]:
	## La llegada primero; después, cada salida que la sala muestra.
	var puertas: Array[Vector2] = [arena.Zones.ARRIVAL]
	if not plan.is_empty():
		puertas.append(Vector2(plan.river[0], plan.river[1]))
		if arena._forest_next_zone().is_empty():
			puertas.append(Vector2(plan.edge[0], plan.edge[1]))
	else:
		puertas.append(arena.Zones.NEXT_GATE)
		if arena.zone == arena.Zones.EDGE and arena.trial_enabled:
			puertas.append(arena._ruins_gate())
	return puertas


func _terreno(plan: Dictionary, solidos: Array[Rect2]) -> Dictionary:
	var muros: Array[Rect2] = []
	var obstaculos: Array[Rect2] = []
	var coberturas: Array = plan.get("covers", [])
	for r in solidos:
		var es_muro := false
		for w: Array in plan.get("walls", []):
			if Rect2(w[0], w[1], w[2], w[3]) == r and not coberturas.has(w):
				es_muro = true
		if es_muro:
			muros.append(r)
		else:
			obstaculos.append(r)
	var datos := Terreno.construir(arena.FIELD, muros, obstaculos, _puertas(plan), hash(clave_sala))
	var mi := MeshInstance3D.new()
	mi.mesh = Terreno.malla(datos, K, CENTRO)
	var m := ShaderMaterial.new()
	m.shader = load("res://realtime/terreno_3d.gdshader")
	m.set_shader_parameter("hierba", _tex("hierba"))
	m.set_shader_parameter("caminos", ImageTexture.create_from_image(datos.caminos))
	var ruido := NoiseTexture2D.new()
	ruido.seamless = true
	ruido.noise = FastNoiseLite.new()
	m.set_shader_parameter("ruido", ruido)
	m.set_shader_parameter("k", K)
	m.set_shader_parameter("centro", CENTRO)
	mi.material_override = m
	sala.add_child(mi)
	return datos


func _bosque_del_terreno() -> void:
	## Árboles sobre el montículo, más densos cuanto más lejos del suelo llano; matorral bajo en el
	## borde de delante para no tapar el combate.
	var distancia: PackedInt32Array = terreno.distancia
	for y in range(0, Terreno.FILAS, 3):
		for x in range(0, Terreno.COLUMNAS, 3):
			var c := Vector2i(x + rng.randi_range(0, 2), y + rng.randi_range(0, 2))
			if c.x >= Terreno.COLUMNAS or c.y >= Terreno.FILAS:
				continue
			var d: int = distancia[c.y * Terreno.COLUMNAS + c.x]
			var p := Terreno.centro(c)
			var suelo := Terreno.altura_en(terreno, p)
			# un árbol alto taparía el suelo llano que queda detrás (más arriba en pantalla): ahí solo matorral
			var delante: bool = p.y > arena.FIELD.end.y - 20.0 or _tapa_suelo(p)
			if d >= 3 and d <= 9 and not delante and rng.randf() < 0.55:
				_arbol(p, suelo)
			elif d >= 1 and d <= 3 and rng.randf() < (0.7 if delante else 0.35):
				_copas(p, suelo + 0.3, 1, 0.55)  # sotobosque en el borde


func _tapa_suelo(p: Vector2) -> bool:
	var abierto: PackedByteArray = terreno.abierto
	for paso in range(1, 14):
		var c := Terreno.celda(p - Vector2(0, paso * Terreno.CELDA))
		if c.y >= 0 and c.x >= 0 and c.x < Terreno.COLUMNAS and abierto[c.y * Terreno.COLUMNAS + c.x] == 1:
			return true
	return false
