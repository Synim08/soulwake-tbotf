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
const SALAS_TERRENO := ["entry", "forest", "grove", "crossing", "stones", "river", "edge", "trial", "threshold"]  # todo el bosque
var terreno := {}  # datos de terreno_3d.gd de la sala actual; vacío si la sala usa el suelo anterior
# El terreno solo depende de la sala (zona, semilla y muros), no de lo que pasa en ella: se guarda
# para no regenerarlo (casi 200 ms) cada vez que se rompe un tronco o se abre un mojón.
var terrenos := {}  # "zona|semilla|muros" -> {datos, malla, caminos}
static var ruido_terreno: NoiseTexture2D  # el grano del terreno, igual en todas las salas
var plano_caminos: MeshInstance3D  # los caminos 2D proyectados; se ocultan con el terreno nuevo
## Teatro de papel (D35, en prueba): las salas con terreno nuevo son una maqueta sobre su base.
const PAPEL := Color("#d9cbb0")  # hueso
const CARTON := Color("#8a6a48")
const MESA := -0.45  # altura de la mesa sobre la que descansa la base (m)
var entorno: Environment
var cielo_de_dia: Sky
var atributos: CameraAttributesPractical
var peana_caelan: MeshInstance3D
var peanas := {}  # índice de enemigo -> peana de cartulina
var tinta: MeshInstance3D  # contorno de tinta en pantalla, solo en la maqueta
var sol: DirectionalLight3D
## Cámara que sigue a Caelan, como en la muestra del diorama. Con perspectiva, ver la sala
## entera obliga a alejarla tanto que los personajes quedan diminutos; así se ve ~80 % del ancho.
const CAMARA_DESDE := Vector3(0, 19.0, 16.5)
const LIBRE := Vector2(4.6, 2.0)  # cuánto puede desplazarse el encuadre desde el centro (m)

var arena: Node2D
var camara: Camera3D
const CartelTinta = preload("res://hud/cartel_tinta.gd")
const Sonido = preload("res://realtime/sonido.gd")
const EstadosElementales = preload("res://realtime/estados_elementales.gd")
var musica: Array[AudioStreamPlayer] = []  # base, pulso y combate (tools/musica_bosque.py)
var carga := -1  # madera y mineral que lleva Caelan: si sube, suena el trozo al guardarlo
var pelea := 0.0  # s que quedan de «estamos peleando» desde el último golpe dado o recibido
const PELEA_DURA := 4.0
const CARTEL_CERCA := 110.0  # px de arena: estando así de encima del rótulo se levanta su cartel
var gotas: Array[Dictionary] = []  # marcas pequeñas de los carteles plegados: {en, color}
const BORDE_SALIDA := 130.0  # px de arena: un rótulo así de cerca del borde del terreno es de una salida
const CARTELES_AL_ENTRAR := 2.5  # s que se ven todos al llegar a la sala, para saber qué hay
var sala_t := 0.0
const PELEA_CERCA := 160.0  # px de arena: un enemigo vivo así de cerca ya es pelea
var carteles := {}  # texto -> cartel de tinta (hud/cartel_tinta.gd) de los mensajes sobre la maqueta
var sala: Node3D
var clave_sala := ""
var zona_sala := ""  # la zona de la sala montada: si cambia, se pasa la página (libro desplegable)
var pasando_pagina := false  # la sala vieja se pliega o la nueva se levanta; las reglas esperan
var plegando := false
var caelan: AnimatedSprite3D
var ira_luz: OmniLight3D  # la ira del Berserker: tiñe el suelo a su alrededor...
var ira_chispas: GPUParticles3D  # ...y salta en chispas
var ira_nivel := 0.0
var cuerpos := {}  # índice de enemigo -> Sprite3D
var sombras := {}  # índice de enemigo -> sombra de contacto justo bajo su posición en las reglas
var vivos := {}  # índice de enemigo -> si estaba en pie el cuadro anterior (para ver cuándo cae)
var hielos := {}  # índice de enemigo -> [efecto de hielo, forma 2 cristales / 3 escarcha]
var hojas := {}  # índice de enemigo -> [última posición, segundos hasta soltar otra hoja]
var tonos := {}  # índice de enemigo -> su color sin el destello del golpe
const ALTURA_PUNTERIA := 0.35  # el ratón apunta a la altura del cuerpo, no al suelo (m)
const IMAN_PUNTERIA := 34.0  # píxeles de pantalla: si el ratón está sobre un enemigo, se apunta a él
var disparos: Array[MeshInstance3D] = []
var avisos: Array[MeshInstance3D] = []  # avisos de ataque a tinta (aviso_tinta.gdshader)
var rng := RandomNumberGenerator.new()
var marcas: Node2D  # avisos, salidas y anillos: el mismo dibujo 2D, proyectado sobre el suelo
var vp_suelo: SubViewport  # arte del suelo de la sala (caminos), se pinta una vez por sala
var textos: Node2D  # números de daño, «!», barras de vida: encima del 3D, siguiendo a cada cuerpo
var arma: ImmediateMesh  # la espada, con volumen: el filo barre en el plano del suelo
var estela: ImmediateMesh  # la pincelada que deja el filo (pincelada.gdshader)
var rayos: ImmediateMesh  # descarga y vendaval: cintas a la altura del cuerpo
var salpicando := false  # la salpicadura del charco ya se pintó
var pincel: ShaderMaterial


static func a_3d(p: Vector2, altura := 0.0) -> Vector3:
	return Vector3((p.x - CENTRO.x) * K, altura, (p.y - CENTRO.y) * K)


func _init(arena_2d: Node2D) -> void:
	arena = arena_2d


func _ready() -> void:
	_entorno()
	_camara_y_tinta()
	_seguir(1.0)
	caelan = AnimatedSprite3D.new()
	_como_pixel_art(caelan)
	add_child(caelan)
	var oido := AudioListener3D.new()  # se oye desde Caelan, no desde la cámara (que está a 25 m)
	caelan.add_child(oido)
	oido.make_current.call_deferred()
	Sonido.ambiente(self, "bosque", -24.0)
	musica = Sonido.capas(self, ["bosque-base", "bosque-pulso", "bosque-combate"], -16.0)
	_crear_ira()
	peana_caelan = _peana()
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
	rayos = ImmediateMesh.new()
	var mr := MeshInstance3D.new()
	mr.mesh = rayos
	mr.material_override = m  # el mismo material de la espada: color por vértice, sin luz
	mr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mr)
	estela = ImmediateMesh.new()
	pincel = ShaderMaterial.new()
	pincel.shader = load("res://realtime/pincelada.gdshader")
	var trazo := MeshInstance3D.new()
	trazo.mesh = estela
	trazo.material_override = pincel
	trazo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(trazo)
	marcas = Node2D.new()
	marcas.draw.connect(func() -> void:
		arena.ground_labels.clear()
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
	capa.layer = -1  # encima del 3D, pero debajo de la HUD y los menús
	add_child(capa)
	var rayos_sol := ColorRect.new()  # rayos de sol en pantalla: entran por la esquina, nunca tapan el centro
	rayos_sol.set_anchors_preset(Control.PRESET_FULL_RECT)
	rayos_sol.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rayos_sol.material = ShaderMaterial.new()
	rayos_sol.material.shader = load("res://realtime/rayos_sol.gdshader")
	capa.add_child(rayos_sol)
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
	if sin_luz:  # avisos y anillos, en acuarela
		var marcas_m := ShaderMaterial.new()
		marcas_m.shader = load("res://realtime/marcas_acuarela.gdshader")
		marcas_m.set_shader_parameter("marcas", vp.get_texture())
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


func _camara_y_tinta() -> void:
	camara = Camera3D.new()
	camara.fov = 30.0
	var attr := CameraAttributesPractical.new()
	atributos = attr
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
	tinta = MeshInstance3D.new()
	var cuadro := QuadMesh.new()
	cuadro.size = Vector2(2, 2)
	tinta.mesh = cuadro
	tinta.extra_cull_margin = 16384.0  # el cuadro cubre la pantalla: que nunca se descarte
	var mt := ShaderMaterial.new()
	mt.shader = load("res://realtime/tinta_pantalla.gdshader")
	mt.render_priority = 127  # después del agua y las partículas
	tinta.material_override = mt
	tinta.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tinta.visible = false
	camara.add_child(tinta)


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
	entorno = env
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
	cielo_de_dia = env.sky
	add_child(we)
	sol = DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-55, 200, 0)  # de arriba a la izquierda, como los rayos de sol en pantalla: sombras hacia abajo a la derecha
	sol.light_color = Color("#fff0d6")
	sol.light_energy = 1.45
	sol.shadow_enabled = true
	sol.shadow_bias = 0.08
	sol.shadow_normal_bias = 2.5  # las piezas planas de pie, casi rasantes al sol, se sombreaban a sí mismas y titilaban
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
	var altar: bool = arena.combat.pact.is_empty() if arena.zone == arena.Zones.THRESHOLD else arena._oblivion_here() and arena.Slots.altar_ready(arena.run_progress)
	var clave := "%s|%s|%s|%s|%s|%s|%s|%s" % [arena.zone, arena.layout_seed, solidos, eventos.get("mojon_open", false),
		eventos.get("niche_used", false), arena.grove_trunk_broken, arena.grove_cache_found, altar]
	if clave == clave_sala:
		return
	clave_sala = clave
	if arena.zone != zona_sala and not zona_sala.is_empty() and is_instance_valid(sala) 			and not OS.get_cmdline_user_args().has("--test-mode"):
		_pasar_pagina()
		return
	_montar_sala()


# --- Libro desplegable: al cambiar de sala, la vieja se pliega, el libro se cierra
# por el lomo (libro_cierra.gdshader), se abre por la sala nueva y esta se levanta ---
# Se anima a mano y no con Tween: montar la sala nueva cuesta un cuadro largo, y un Tween saltaría
# ese tiempo de golpe (la sala aparecía ya de pie). Aquí cada cuadro avanza como mucho un paso.
# Piezas y libro se solapan sin taparse: las piezas se tumban con el libro aún abierto, y este
# empieza a cerrarse, despacio, cuando ya van por la mitad; al abrir, las tapas caen primero y las
# piezas se levantan cuando tocan la mesa, durante el rebote.
const PLEGAR := 0.36  # cada pieza tarda en tumbarse (s)
const ESCALONADO_PLEGAR := 0.14  # la ola de piezas, de Caelan hacia fuera
const CERRAR_TRAS := 0.3  # el libro empieza a cerrarse (s)
const CERRAR := 0.5  # y tarda en cerrarse
const ABRIR := 0.6  # el libro se abre por la sala nueva (s); toca la mesa al primer tercio
const LEVANTAR_TRAS := 0.18  # las piezas nuevas se levantan cuando las tapas tocan la mesa (s)
const LEVANTAR := 0.5  # cada pieza tarda en ponerse de pie
const ESCALONADO_LEVANTAR := 0.3
const PASO_MAXIMO := 1.0 / 30.0
var pagina_t := 0.0
var libro: CanvasLayer  # el libro que se cierra y se abre, mientras dura
var libro_vista: SubViewport  # la sala vista por una cámara gemela, sin la HUD
var libro_camara: Camera3D
var libro_material: ShaderMaterial
var pagina_piezas: Array[Dictionary] = []  # {pieza, y0, s0, pie, retraso}


func _pasar_pagina() -> void:
	pasando_pagina = true
	plegando = true
	arena.process_mode = Node.PROCESS_MODE_DISABLED  # las reglas esperan a que la sala esté de pie
	process_mode = Node.PROCESS_MODE_ALWAYS
	for figura in [caelan, peana_caelan] + cuerpos.values() + sombras.values() + peanas.values():
		figura.visible = false
	pagina_t = 0.0
	pagina_piezas = _ola_de_piezas(sala, camara.position - CAMARA_DESDE, ESCALONADO_PLEGAR)
	Sonido.tocar(self, "pagina-pasar", -4.0, 0.03)
	_abrir_libro()


## El libro, encima del 3D y bajo la HUD: lo que ve una cámara gemela de la de la sala.
func _abrir_libro() -> void:
	var principal := get_viewport()
	libro_vista = SubViewport.new()  # comparte el mundo 3D de la vista principal
	libro_vista.size = principal.get_visible_rect().size
	libro_vista.msaa_3d = principal.msaa_3d
	libro_vista.screen_space_aa = principal.screen_space_aa
	libro_vista.use_taa = principal.use_taa
	libro_camara = Camera3D.new()
	libro_camara.fov = camara.fov
	libro_camara.attributes = camara.attributes
	libro_vista.add_child(libro_camara)
	add_child(libro_vista)
	libro = CanvasLayer.new()
	libro.layer = -1
	var pliego := ColorRect.new()
	pliego.size = libro_vista.size
	pliego.mouse_filter = Control.MOUSE_FILTER_IGNORE
	libro_material = ShaderMaterial.new()
	libro_material.shader = preload("res://realtime/libro_cierra.gdshader")
	libro_material.set_shader_parameter("sala", libro_vista.get_texture())
	libro_material.set_shader_parameter("tam", Vector2(libro_vista.size))
	pliego.material = libro_material
	libro.add_child(pliego)
	add_child(libro)
	_mover_libro(0.0)


## 0 abierto, 1 cerrado. La cámara gemela sigue a la de la sala.
func _mover_libro(k: float) -> void:
	libro_camara.global_transform = camara.global_transform
	libro_camara.v_offset = camara.v_offset
	libro_material.set_shader_parameter("angulo", PI * 0.5 * k)


## Cada cuadro mientras se pasa la página.
func _avanzar_pagina(delta: float) -> void:
	pagina_t += minf(delta, PASO_MAXIMO)
	pagina_piezas = pagina_piezas.filter(func(p: Dictionary) -> bool: return is_instance_valid(p.pieza))  # los terrones de un golpe se borran solos a media página
	if plegando:
		for p in pagina_piezas:
			var x := clampf((pagina_t - p.retraso) / PLEGAR, 0.0, 1.0)
			_plegar(1.0 - x * x * (3.0 - 2.0 * x), p.pieza, p.y0, p.s0, p.pie)
		var c := clampf((pagina_t - CERRAR_TRAS) / CERRAR, 0.0, 1.0)
		_mover_libro(c * c)  # arranca despacio, con las piezas aún tumbándose, y se cierra de golpe
		if pagina_t >= maxf(PLEGAR + ESCALONADO_PLEGAR, CERRAR_TRAS + CERRAR):
			Sonido.tocar(self, "pagina-pasar", -6.0, 0.05)  # el libro se cierra
			sala.queue_free()
			sala = null
			plegando = false
			_montar_sala()
			_seguir(1.0)
			caelan.visible = true
			pagina_t = 0.0
			pagina_piezas = _ola_de_piezas(sala, a_3d(arena.player), ESCALONADO_LEVANTAR)
			for p in pagina_piezas:
				_plegar(0.0, p.pieza, p.y0, p.s0, p.pie)
		return
	if is_instance_valid(libro):
		var a := clampf(pagina_t / ABRIR, 0.0, 1.0)
		_mover_libro(absf(cos(a * PI * 1.5)) * (1.0 - a) ** 2)  # las tapas caen y rebotan una vez en la mesa
		if pagina_t >= ABRIR:
			libro.queue_free()
			libro_vista.queue_free()
			libro = null
	for p in pagina_piezas:
		var x := clampf((pagina_t - LEVANTAR_TRAS - p.retraso) / LEVANTAR, 0.0, 1.0) - 1.0
		_plegar(1.0 + 2.1 * x * x * x + 1.1 * x * x, p.pieza, p.y0, p.s0, p.pie)  # sube con un rebote suave
	if pagina_t >= maxf(ABRIR, LEVANTAR_TRAS + LEVANTAR + ESCALONADO_LEVANTAR):
		pasando_pagina = false
		pagina_piezas.clear()
		arena.process_mode = Node.PROCESS_MODE_INHERIT
		process_mode = Node.PROCESS_MODE_INHERIT


## Las piezas de pie de una sala, con su retraso según lo lejos que están de `desde`.
func _ola_de_piezas(de: Node3D, desde: Vector3, escalonado: float) -> Array[Dictionary]:
	var ola: Array[Dictionary] = []
	for pieza in _piezas_de_pie(de):
		var lejos := Vector2(pieza.global_position.x - desde.x, pieza.global_position.z - desde.z).length()
		ola.append({"pieza": pieza, "y0": pieza.position.y, "s0": pieza.scale.y, "pie": _pie(pieza),
			"retraso": escalonado * clampf(lejos / 25.0, 0.0, 1.0)})
	return ola

## Escala la pieza en altura desde su pie: 0 tumbada en el suelo, 1 de pie.
func _plegar(k: float, pieza: Node3D, y0: float, s0: float, pie: float) -> void:
	if not is_instance_valid(pieza):
		return
	pieza.scale.y = maxf(s0 * k, 0.001)
	pieza.position.y = pie + (y0 - pie) * k


## Las piezas de la sala que se levantan: las que tienen altura. El suelo, las manchas y los
## caminos son planos y se quedan como están.
func _piezas_de_pie(de: Node3D) -> Array[Node3D]:
	var piezas: Array[Node3D] = []
	for hijo in de.get_children():
		if hijo is Node3D and not hijo is Light3D:
			var caja := _caja(hijo, hijo.transform)
			if caja.size.y > 0.12 and caja.size.x < 20.0 and caja.size.z < 20.0:  # la base y el terreno no
				piezas.append(hijo)
	return piezas


## Altura del pie de una pieza en el espacio de su padre.
func _pie(pieza: Node3D) -> float:
	return _caja(pieza, pieza.transform).position.y


## Caja de las mallas de un nodo y sus hijos, en el espacio dado por `base`.
func _caja(nodo: Node, base: Transform3D) -> AABB:
	var caja := AABB()
	var vacia := true
	if nodo is VisualInstance3D:
		caja = base * nodo.get_aabb()
		vacia = false
	for hijo in nodo.get_children():
		if hijo is Node3D:
			var otra := _caja(hijo, base * hijo.transform)
			if otra.size != Vector3.ZERO or otra.position != Vector3.ZERO:
				caja = otra if vacia else caja.merge(otra)
				vacia = false
	return caja


func _montar_sala() -> void:
	zona_sala = arena.zone
	sala_t = 0.0  # los carteles de la sala nueva se ven todos un momento
	salpicando = false
	for h in hielos.values():  # el hielo de la sala anterior se queda allí
		if is_instance_valid(h[0]):
			h[0].queue_free()
	hielos.clear()
	hojas.clear()
	var solidos: Array[Rect2] = arena._solid_terrain()
	donde_disparos.clear()  # los escupitajos de la sala anterior no dejan mancha en esta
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
	_ambiente_de_maqueta(_es_maqueta())
	if _es_maqueta():
		_base_de_la_maqueta()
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
		_matas(solidos, func(p: Vector2) -> bool: return Terreno.altura_en(terreno, p) < 0.02, true)
	_memoria_de_la_guerra(_huecos_para_memoria(plan, solidos))
	if _es_maqueta():
		_acentos_de_vida(solidos)
	if arena.zone == arena.Zones.THRESHOLD:
		_altar(arena.ALTAR_POINT, arena.combat.pact.is_empty(), Color("#dfa1d6"))
	elif arena._oblivion_here():
		_altar(arena._oblivion_point(), arena.Slots.altar_ready(arena.run_progress), Color("#9be1c4"))
	if arena.fire_water != Vector2.INF:  # el charco del Claro, en aguada azul
		var charco: ShaderMaterial = _mancha(arena.fire_water, arena.WATER_RADIUS * 2.0 / 0.92, 7.0).material_override
		charco.set_shader_parameter("aguada", Color("#4f8fa6"))
		charco.set_shader_parameter("pigmento", Color("#2c5677"))
	for index in arena.enemies.size():  # donde ya cayó alguien, el jardín sigue ahí
		if arena.combat.defeated.has(index) and arena._enemy_in_zone(index):
			_florecer(arena.enemies[index].position, index, false)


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


func _matas(solidos: Array[Rect2], permitido := Callable(), de_papel := false) -> void:
	for nombre in ["mata", "flor_blanca", "flor_amarilla"]:
		var tex := _tex("mata_bosque" if de_papel and nombre == "mata" else nombre)  # sin margen de papel: a ese tamaño solo sería ruido
		var q := QuadMesh.new()
		q.size = Vector2(tex.get_width(), tex.get_height()) * 0.032
		q.center_offset = Vector3(0, q.size.y / 2, 0)
		var m := StandardMaterial3D.new()
		m.albedo_texture = tex
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		if not de_papel:  # las piezas de papel están de pie y fijas, como en un teatrillo
			m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
			m.billboard_keep_scale = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 1.0
		q.material = m
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = q
		var puestos: Array[Vector3] = []
		for i in roundi((260 if nombre == "mata" else 60) * (0.45 if de_papel else 1.0)):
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
	_musica(_delta)
	var ahora: int = arena.cargo_count() + arena.ore_count()
	if carga >= 0 and ahora > carga:
		Sonido.tocar(self, "madera", -18.0, 0.1)
	carga = ahora
	if pasando_pagina:
		_avanzar_pagina(_delta)
	else:
		_construir_sala()
	if plegando:
		return  # la página se cierra: cámara quieta y figuras fuera
	_caelan()
	_enemigos()
	_disparos()
	_ola()
	_botin()
	_avisos()
	_arma()
	_seguir(1.0 - exp(-_delta * 4.0))
	_impactos(_delta)
	_ataques_elementales()  # después de _arma(): reutiliza su lista de vértices ya volcada
	marcas.queue_redraw()
	textos.queue_redraw()
	_carteles(_delta)


## La música del bosque sube por capas: base siempre, pulso si quedan enemigos en la sala y
## combate mientras se pelea (un golpe dado o recibido, o un enemigo encima) y un rato después.
func _musica(delta: float) -> void:
	if musica.is_empty():
		return
	var enemigos := false
	for index in arena.enemies.size():
		if arena._enemy_available(index):
			enemigos = true
			if arena.player.distance_to(arena.enemies[index].position) < PELEA_CERCA:
				pelea = PELEA_DURA
	pelea = maxf(0.0, pelea - delta)
	var combate := 1.0 if pelea > 0.0 else 0.0
	Sonido.fundir(musica, [1.0, 1.0 if enemigos or combate > 0.0 else 0.0, combate], delta, 0.6 if combate > 0.0 else 2.0)


## Los mensajes sobre la maqueta (salidas, qué tecla pulsar, pistas) y el consejo del golpe
## pesado van en carteles de tinta, como en el pueblo.
func _carteles(delta: float) -> void:
	var mensajes := {}
	sala_t += delta
	gotas.clear()
	var en_pelea := pelea > 0.0
	for index in arena.enemies.size():
		en_pelea = en_pelea or arena._enemy_available(index)
	# Ningún nombre flota sobre el terreno de juego: lo que tienes al lado sale en un hueco fijo abajo
	# en el centro; las salidas, en el borde del bosque (fuera del terreno); lo demás es una gotita.
	var pantalla := textos.get_viewport_rect().size
	var cercano: Dictionary = {}
	for rotulo in arena.ground_labels:
		var d: float = arena.player.distance_to(rotulo.at)
		if d < CARTEL_CERCA and (cercano.is_empty() or d < arena.player.distance_to(cercano.at)):
			cercano = rotulo
	for rotulo in arena.ground_labels:
		var borde := _al_borde(rotulo.at)
		if rotulo == cercano:
			# otra clave (espacio final, no se ve) para que el cartel del borde se pliegue y este se levante
			mensajes[rotulo.text + " "] = {"pie": Vector2(pantalla.x / 2.0, pantalla.y - 40.0), "color": rotulo.color}
		elif borde != Vector2.INF and (not en_pelea or sala_t < CARTELES_AL_ENTRAR):
			mensajes[rotulo.text] = {"pie": _en_pantalla(borde, 0.0), "color": rotulo.color}
		else:
			gotas.append({"en": _en_pantalla(rotulo.at, 0.0) - Vector2(0, 2), "color": rotulo.color})
	var consejo: String = arena.heavy_hint_text()
	if not consejo.is_empty():
		mensajes[consejo] = {"pie": Vector2(textos.get_viewport_rect().size.x / 2.0, 168), "color": Color("fff1cb"), "tam": 18}
	CartelTinta.sincronizar(carteles, textos.get_parent(), mensajes, delta)
	# si una mancha cae encima de Caelan o de un enemigo, se vuelve casi transparente
	var figuras: Array[Rect2] = [Rect2(_en_pantalla(arena.player, 36.0) - Vector2(40, 70), Vector2(80, 120))]
	for index in arena.enemies.size():
		if arena._enemy_available(index):
			figuras.append(Rect2(_en_pantalla(arena.enemies[index].position, 20.0) - Vector2(45, 50), Vector2(90, 90)))
	for cartel in carteles.values():
		var tapa := false
		for figura in figuras:
			tapa = tapa or cartel.get_global_rect().intersects(figura)
		cartel.modulate.a = move_toward(cartel.modulate.a, 0.22 if tapa else 1.0, delta * 5.0)


## Si el rótulo está junto al borde del terreno (una salida), el punto fuera del terreno donde va
## su cartel: sobre el bosque que lo rodea. Si no, Vector2.INF.
func _al_borde(p: Vector2) -> Vector2:
	var f: Rect2 = arena.FIELD
	var distancias := [p.x - f.position.x, f.end.x - p.x, p.y - f.position.y, f.end.y - p.y]
	var lado: int = distancias.find(distancias.min())
	if distancias[lado] > BORDE_SALIDA:
		return Vector2.INF
	match lado:
		0: return Vector2(f.position.x - 30.0, p.y)
		1: return Vector2(f.end.x + 30.0, p.y)
		2: return Vector2(p.x, f.position.y - 4.0)
		_: return Vector2(p.x, f.end.y + 64.0)  # el cartel crece hacia arriba: abajo hay que bajarlo más


## La gotita de tinta que marca una salida o un objeto cuando su cartel está plegado.
func _dibujar_gotas() -> void:
	for g in gotas:
		textos.draw_circle(g.en, 7.0, Color("d9cbb0"))  # el filo de papel
		textos.draw_circle(g.en, 5.5, Color("2a1c22"))
		textos.draw_circle(g.en + Vector2(-1.5, -1.5), 2.0, g.color)  # el color de lo que marca


func _goteo(desde: Vector2, semilla: int) -> void:
	## Mojado: gotitas de tinta azul que escurren del cuerpo.
	var t := Time.get_ticks_msec() / 1000.0
	for k in 2:
		var fase := fmod(t * 1.2 + k * 0.5 + semilla * 0.37, 1.0)
		var en := desde + Vector2((k * 2 - 1) * 10.0 + sin(semilla + k * 3.0) * 4.0, fase * 24.0)
		textos.draw_circle(en, 3.6, Color(Color("2a1c22"), 1.0 - fase))
		textos.draw_circle(en, 2.1, Color(Color("91d8fa"), 1.0 - fase))


func _zarcillos(pie: Vector2, semilla: int) -> void:
	## Prisa de savia: zarcillos de tinta verde enroscados en las patas, que se mecen.
	var t := Time.get_ticks_msec() / 1000.0
	for k in 3:
		var puntos := PackedVector2Array()
		for j in 9:
			var s := j / 8.0
			puntos.append(pie + Vector2((k - 1) * 13.0 + sin(s * 6.0 + t * 3.0 + k * 2.0 + semilla) * 5.0 * s, 4.0 - s * 24.0))
		var punta := puntos[-1]
		for j in range(1, 7):  # el rizo del final
			puntos.append(punta + Vector2(4.0 - cos(j * 0.9) * 4.0, -sin(j * 0.9) * 4.0) * (1.0 if k != 1 else -1.0))
		textos.draw_polyline(puntos, Color("2a1c22"), 4.5, true)
		textos.draw_polyline(puntos, Color("a0df8e"), 2.0, true)


## Gotas de tinta con el color de cada estado elemental, en fila desde `desde` hacia la derecha.
func _dibujar_estados(estado: Dictionary, desde: Vector2) -> void:
	var colores: Array[Color] = []
	for k in int(estado.get("quemadura", 0)):
		colores.append(Color("ff9b58"))
	if estado.get("mojado", false):
		colores.append(Color("91d8fa"))
	var hielo: float = estado.get("hielo", -1.0)
	if hielo >= 0.0:
		colores.append(Color("e4f9ff") if hielo == 0.0 else Color("8cc6e9"))
	if estado.get("prisa", false):
		colores.append(Color("a0df8e"))
	if estado.get("lento", false):  # Ojo atento 3
		colores.append(Color("b9a3d9"))
	for k in colores.size():
		var en := desde + Vector2(16.0 * k, 0.0)
		textos.draw_circle(en, 7.0, Color("d9cbb0"))
		textos.draw_circle(en, 5.5, Color("2a1c22"))
		textos.draw_circle(en, 3.5, colores[k])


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


## La ira del Berserker (como el Boost de Octopath): el filo lo pone figura_papel.gdshader; aquí, la luz y las chispas.
func _crear_ira() -> void:
	ira_luz = OmniLight3D.new()
	ira_luz.light_color = Color("#ff4a22")
	add_child(ira_luz)
	ira_chispas = GPUParticles3D.new()
	ira_chispas.amount = 36
	ira_chispas.lifetime = 0.7
	ira_chispas.emitting = false
	var q := QuadMesh.new()
	q.size = Vector2(0.075, 0.075)
	var mq := StandardMaterial3D.new()
	mq.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mq.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mq.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA  # sin profundidad: el contorno de tinta no se las come
	mq.albedo_color = Color(2.4, 0.75, 0.2)
	q.material = mq
	ira_chispas.draw_pass_1 = q
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING  # nacen en su contorno y salen por todos los lados
	pm.emission_ring_axis = Vector3(0, 0, 1)
	pm.emission_ring_radius = 0.8
	pm.emission_ring_inner_radius = 0.6
	pm.emission_ring_height = 0.1
	pm.radial_velocity_min = 0.5
	pm.radial_velocity_max = 1.3
	pm.gravity = Vector3.ZERO
	var encoge := Curve.new()
	encoge.add_point(Vector2(0, 1))
	encoge.add_point(Vector2(1, 0))
	var curva := CurveTexture.new()
	curva.curve = encoge
	pm.scale_curve = curva
	ira_chispas.process_material = pm
	add_child(ira_chispas)


func _caelan() -> void:
	var vista: Node2D = arena.caelan_view
	var origen: AnimatedSprite2D = vista.get_node("AnimatedSprite2D")
	caelan.sprite_frames = origen.sprite_frames
	if caelan.animation != origen.animation:
		caelan.animation = origen.animation
	caelan.frame = origen.frame
	caelan.modulate = origen.modulate
	var cuadro := origen.sprite_frames.get_frame_texture(origen.animation, origen.frame)
	var destello := origen.modulate.r > 1.2  # el parpadeo de la invulnerabilidad
	_borde_de_papel(caelan, cuadro.atlas if cuadro is AtlasTexture else cuadro, Color.WHITE if destello else origen.modulate)
	if caelan.material_override is ShaderMaterial:  # en la maqueta, el parpadeo es el negativo de papel
		(caelan.material_override as ShaderMaterial).set_shader_parameter("negativo", 1.0 if destello else 0.0)
	caelan.pixel_size = K * origen.scale.x
	caelan.position = a_3d(arena.player, (CAELAN_CENTRO + arena.leap_height()) * K)
	caelan.rotation = Vector3.ZERO
	peana_caelan.visible = _es_maqueta()
	peana_caelan.position = a_3d(arena.player, 0.015)
	# la ira gastada en Espacio arde hasta que acaba el ataque
	var ira: float = 1.0 if not arena.fury.is_empty() else arena.rage / arena.RAGE_MAX
	ira_nivel = move_toward(ira_nivel, ira if arena.combat.status == "active" else 0.0, get_process_delta_time() * 2.0)
	if caelan.material_override is ShaderMaterial:
		(caelan.material_override as ShaderMaterial).set_shader_parameter("ira", ira_nivel)
	var late := 1.0 + 0.25 * sin(Time.get_ticks_msec() / 110.0) if ira_nivel >= 1.0 else 1.0  # llena, la luz late
	ira_luz.visible = ira_nivel > 0.01
	ira_luz.light_energy = 2.6 * ira_nivel * late
	ira_luz.omni_range = lerpf(1.2, 3.2, ira_nivel)
	ira_luz.position = a_3d(arena.player, 0.7)
	ira_chispas.emitting = ira_nivel > 0.3
	ira_chispas.amount_ratio = ira_nivel * ira_nivel
	ira_chispas.position = caelan.position
	_efectos_de_caelan()


# --- Caelan (D35): daño en tinta roja, caída del recortable y poción en aguada verde ---
var dolor_previo := 0.0
var temblor := 1.0  # segundos desde el último golpe recibido
var bebia := false


func _efectos_de_caelan() -> void:
	var delta := get_process_delta_time()
	if arena.hurt_visual_time > dolor_previo + 0.001:  # acaba de recibir un golpe
		temblor = 0.0
		pelea = PELEA_DURA
		_mancha_pasajera(arena.player, 64.0, Color("#c42b3c"), Color("#6b1020"), 0.12, 0.5, 0.6)
	dolor_previo = arena.hurt_visual_time
	temblor += delta
	if temblor < 0.25:  # el recortable tiembla sobre su peana
		caelan.position.x += sin(temblor * 95.0) * 0.05 * (1.0 - temblor / 0.25)
	var cayendo: bool = arena.is_falling() or (arena.combat.status == "lost" and arena.combat.hp <= 0)
	if cayendo and _es_maqueta():  # se tumba de espaldas sobre su bisagra, como un recortable
		var avance := clampf(arena.fall_visual_time / arena.FALL_VISUAL_DURATION, 0.0, 1.0)
		var giro := deg_to_rad(84.0) * avance * avance
		var alto := CAELAN_CENTRO * K
		caelan.position = a_3d(arena.player) + Vector3(0, cos(giro) * alto, -sin(giro) * alto)
		caelan.rotation.x = -giro
	var bebe: bool = arena.combat.is_drinking()
	if bebe and not bebia:
		var dura: float = arena.combat.drink_duration
		_mancha_pasajera(arena.player, 58.0, Color("#8fd19a"), Color("#2f7a52"), dura, 0.25, 0.5)
		_motas(a_3d(arena.player, 0.5), 1.0, Color("#c8f5b4"), 0.9, 0.0)
	bebia = bebe


func _mancha_pasajera(en: Vector2, diametro: float, aguada: Color, pigmento: Color, crece: float, dura: float, seca: float) -> void:
	## Una mancha que se abre, se queda un momento y se seca encogiéndose.
	var mancha := _mancha(en, diametro, randf_range(0.0, 50.0))
	var m: ShaderMaterial = mancha.material_override
	m.set_shader_parameter("aguada", aguada)
	m.set_shader_parameter("pigmento", pigmento)
	m.set_shader_parameter("progreso", 0.0)
	var t := mancha.create_tween()
	var pintar := func(v: float) -> void: m.set_shader_parameter("progreso", v)
	t.tween_method(pintar, 0.0, 1.0, crece).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_interval(dura)
	t.tween_method(pintar, 1.0, 0.0, seca).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.tween_callback(mancha.queue_free)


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
			peanas[index] = _peana()
		var cuerpo: Sprite3D = cuerpos[index]
		if vivos.get(index, false) and not vivo and arena.combat.defeated.has(index) and arena._enemy_in_zone(index):
			_caer(cuerpo, index)
		vivos[index] = vivo
		cuerpo.visible = vivo
		sombras[index].visible = vivo
		var es_slime: bool = _tipo_dibujado(index).is_empty() and not arena._is_stone_sentinel(index)
		peanas[index].visible = vivo and _es_maqueta() and not es_slime  # al slime la peana le daba pie de seta
		var enemigo: Dictionary = arena.enemies[index]
		var estado := EstadosElementales.de_enemigo(arena, index)
		_hielo_de(index, enemigo.position, estado.hielo)
		if not vivo:
			continue
		_hojas_de(index, enemigo.position, estado.prisa)
		_colocar_sombra(sombras[index], index, enemigo)
		peanas[index].position = a_3d(enemigo.position, 0.015)
		peanas[index].scale = Vector3.ONE * (2.4 if arena.zone == arena.Zones.RIDGE else 1.15)
		var tipo := _tipo_dibujado(index)
		if arena._is_stone_sentinel(index):
			_centinela(cuerpo, enemigo)
		elif not tipo.is_empty():
			_cuerpo_dibujado(cuerpo, index, enemigo, tipo)
		else:
			_slime(cuerpo, index, enemigo)
		var golpeado := float(enemigo.get("hit_flash", 0.0)) > 0.0
		if not golpeado:
			tonos[index] = cuerpo.modulate  # el tono base, sin el tinte del estado: así no se queda pegado
			cuerpo.modulate *= _tinte_elemental(estado)
		if golpeado and tonos.has(index):
			cuerpo.modulate = tonos[index]  # en la maqueta, el destello es el negativo de papel
		_borde_de_papel(cuerpo, cuerpo.texture, cuerpo.modulate)
		if cuerpo.material_override is ShaderMaterial:
			(cuerpo.material_override as ShaderMaterial).set_shader_parameter("negativo", 1.0 if golpeado else 0.0)
		elif golpeado:
			cuerpo.modulate = Color(2.2, 2.2, 2.2)  # fuera de la maqueta, el destello blanco de siempre


func _hielo_de(index: int, posicion: Vector2, hielo: float) -> void:
	## Congelado: cristales de tinta que brotan del suelo y se rompen en esquirlas al acabar.
	## Ralentizado: un corro de escarcha bajo sus pies.
	var forma := 2 if hielo == 0.0 else (3 if hielo > 0.0 else 0)
	var actual: Array = hielos.get(index, [])
	if not actual.is_empty() and int(actual[1]) != forma:
		var viejo: MeshInstance3D = actual[0]
		if is_instance_valid(viejo):
			if int(actual[1]) == 2:
				_confeti(viejo.position, Vector2.UP, true, Color("e4f9ff"))
			viejo.queue_free()
		hielos.erase(index)
		actual = []
	if forma == 0:
		return
	if actual.is_empty():
		var nodo := _efecto("efecto_tinta", 2, Vector3.ZERO, Vector2(1.6, 1.2), Color("a9dcf5"), 0.22, true) if forma == 2 else _efecto("mancha_suelo", 3, Vector3.ZERO, Vector2.ONE * 1.5, Color("6fb4e0"), 0.3, true)
		hielos[index] = [nodo, forma]
		actual = hielos[index]
	(actual[0] as MeshInstance3D).position = a_3d(posicion, 0.5 if forma == 2 else 0.03)


func _hojas_de(index: int, posicion: Vector2, prisa: bool) -> void:
	## Con prisa de savia, suelta hojitas de papel verde mientras se mueve.
	var antes: Array = hojas.get(index, [posicion, 0.0])
	var espera: float = antes[1] - get_process_delta_time()
	if prisa and posicion.distance_to(antes[0]) > 0.5 and espera <= 0.0:
		_confeti(a_3d(posicion, 0.3), Vector2.UP, false, Color("a0df8e"))
		espera = 0.3
	hojas[index] = [posicion, espera]


func _tinte_elemental(estado: Dictionary) -> Color:
	var hielo: float = estado.hielo
	if hielo == 0.0:
		return Color("e4f9ff") * 1.3  # congelado: escarcha clara
	if hielo > 0.0:
		return Color("8cc6e9")
	if estado.mojado:
		return Color(0.8, 0.9, 1.05)
	return Color.WHITE


# --- Muerte que florece (D35): el recortable cae, el suelo se tiñe y brota vida ---
const VORTICE := Color("#53CFC0")


func _caer(cuerpo: Sprite3D, index: int) -> void:
	## El recortable cae de espaldas sobre su bisagra, queda plano y se hunde en la mancha.
	var en: Vector2 = arena.enemies[index].position
	var bisagra := Node3D.new()
	var alto := cuerpo.texture.get_height() * cuerpo.pixel_size * cuerpo.scale.y
	var suelo := _suelo_en(en)
	bisagra.position = a_3d(en, maxf(suelo, cuerpo.position.y - alto / 2.0))  # si muere en el aire, cae desde allí
	sala.add_child(bisagra)
	var figura := cuerpo.duplicate() as Sprite3D
	figura.visible = true
	figura.position = Vector3(0, cuerpo.position.y - bisagra.position.y, 0)
	if figura.material_override:
		figura.material_override = figura.material_override.duplicate()
	bisagra.add_child(figura)
	var tono: Color = tonos.get(index, Color.WHITE)
	var pintar := func(c: Color) -> void:
		figura.modulate = c
		if figura.material_override is ShaderMaterial:
			(figura.material_override as ShaderMaterial).set_shader_parameter("tinte", c)
	var t := bisagra.create_tween()
	t.tween_method(pintar, Color(2.2, 2.2, 2.2), tono, 0.18)
	t.parallel().tween_property(bisagra, "rotation_degrees:x", -86.0, 0.34).set_delay(0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(bisagra, "rotation_degrees:z", randf_range(-14.0, 14.0), 0.34).set_delay(0.06)
	t.parallel().tween_property(bisagra, "position:y", suelo, 0.34).set_delay(0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_interval(0.22)
	t.tween_property(bisagra, "scale", Vector3(0.05, 1.0, 0.05), 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.tween_callback(bisagra.queue_free)
	_florecer(en, index, true)


func _mancha(en: Vector2, diametro_px: float, semilla: float) -> MeshInstance3D:
	## Una mancha de acuarela tendida sobre el suelo (mancha_acuarela.gdshader).
	var plano := PlaneMesh.new()
	plano.size = Vector2.ONE * diametro_px * K
	var m := ShaderMaterial.new()
	m.shader = load("res://realtime/mancha_acuarela.gdshader")
	m.set_shader_parameter("semilla", semilla)
	var mancha := _malla(plano, m, a_3d(en, _suelo_en(en) + 0.012))
	mancha.rotation.y = fmod(semilla, TAU)
	mancha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mancha


func _suelo_en(p: Vector2) -> float:
	return 0.0 if terreno.is_empty() else Terreno.altura_en(terreno, p)


func _florecer(en: Vector2, index: int, animado: bool) -> void:
	## Mancha de acuarela, motas del Vórtice que suben y flores que brotan donde cayó.
	var azar := RandomNumberGenerator.new()
	azar.seed = hash("%s|%s|%d" % [arena.zone, arena.layout_seed, index])  # el mismo jardín al volver
	var grande := 1.5 if arena.campaign_route and index == arena.BOSS_INDEX else 1.0
	var mancha := _mancha(en, 80.0 * grande, azar.randf_range(0.0, 50.0))
	var m: ShaderMaterial = mancha.material_override
	m.set_shader_parameter("progreso", 0.0 if animado else 1.0)
	var luz := OmniLight3D.new()
	luz.light_color = VORTICE
	luz.light_energy = 0.45
	luz.omni_range = 1.4 * grande
	luz.position = a_3d(en, _suelo_en(en) + 0.4)
	sala.add_child(luz)
	var flores: Array[Sprite3D] = []
	for k in azar.randi_range(5, 7) + (3 if grande > 1.0 else 0):
		var giro := azar.randf_range(0.0, TAU)
		var lejos := azar.randf_range(4.0, 30.0) * grande
		var flor: String = ["flor_vortice_jardin", "flor_magenta_jardin", "flor_lila_jardin", "flor_vortice_jardin"][k % 4]
		var s := _sprite_suelto(flor, en + Vector2(cos(giro), sin(giro) * 0.6) * lejos)
		s.modulate = Color(1.9, 1.9, 1.9) if flor == "flor_vortice_jardin" else Color(1.25, 1.25, 1.25)
		s.position.y += _suelo_en(en)
		flores.append(s)
	if not animado:
		return
	Sonido.tocar(self, "florecer", -22.0, 0.08)
	var t := mancha.create_tween()
	t.tween_method(func(v: float) -> void: m.set_shader_parameter("progreso", v), 0.0, 1.0, 0.9).set_delay(0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var destello := luz.create_tween()
	luz.light_energy = 0.0
	destello.tween_property(luz, "light_energy", 1.3, 0.35).set_delay(0.4)
	destello.tween_property(luz, "light_energy", 0.45, 1.2)
	for k in flores.size():
		var s := flores[k]
		var alto := s.position.y
		s.scale = Vector3(1.0, 0.0, 1.0)
		s.position.y = _suelo_en(en)
		var brote := s.create_tween()  # cada flor se despliega desde el suelo, una tras otra
		brote.tween_interval(0.75 + k * 0.09)
		brote.tween_property(s, "scale:y", 1.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		brote.parallel().tween_property(s, "position:y", alto, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_motas(a_3d(en, _suelo_en(en) + 0.2), grande)


func _motas(en: Vector3, grande: float, color := VORTICE, vida := 1.9, explosion := 0.55) -> void:
	## Una sola bocanada de motas (turquesa del Vórtice si no se dice otra cosa) que sube y se apaga.
	var p := GPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = explosion
	p.amount = int(22 * grande)
	p.lifetime = vida
	p.position = en
	var q := QuadMesh.new()
	q.size = Vector2(0.07, 0.07)
	var mq := StandardMaterial3D.new()
	mq.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mq.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mq.vertex_color_use_as_albedo = true
	mq.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mq.albedo_color = Color(color.r * 1.6, color.g * 1.6, color.b * 1.6)
	q.material = mq
	p.draw_pass_1 = q
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.35 * grande
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 35
	pm.initial_velocity_min = 0.6
	pm.initial_velocity_max = 1.3
	pm.gravity = Vector3(0, -0.15, 0)
	pm.damping_min = 0.4
	pm.damping_max = 0.8
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	p.process_material = pm
	p.finished.connect(p.queue_free)
	sala.add_child(p)
	p.restart()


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


func _ficha(forma: int, color: Color, tam: float) -> MeshInstance3D:
	var m := ShaderMaterial.new()
	m.shader = load("res://realtime/ficha_papel.gdshader")
	m.set_shader_parameter("forma", forma)
	m.set_shader_parameter("color", color)
	var q := QuadMesh.new()
	q.size = Vector2.ONE * tam
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


var donde_disparos: Array[Vector2] = []  # dónde estaban los escupitajos el cuadro anterior


func _disparos() -> void:
	## Gotas de papel recortado; al caer o chocar dejan una mancha verde que se seca.
	while disparos.size() < arena.projectiles.size():
		disparos.append(_ficha(0, Color("77c493"), 0.3))
	var ahora: Array[Vector2] = []
	for i in disparos.size():
		disparos[i].visible = i < arena.projectiles.size()
		if disparos[i].visible:
			var en: Vector2 = arena.projectiles[i].position
			disparos[i].position = a_3d(en, 0.5)
			ahora.append(en)
	for antes in donde_disparos:
		if ahora.all(func(p: Vector2) -> bool: return p.distance_to(antes) > 40.0):
			_mancha_pasajera(antes, 34.0, Color("#77c493"), Color("#2f6a4a"), 0.1, 0.6, 0.5)
	donde_disparos = ahora


# --- Pulso de maná y botín (D35) ---
var ola: MeshInstance3D
var pulso_previo := 0.0
var ola_t := 9.0  # segundos desde que empezó el último pulso; las ondas duran algo más que la regla
var ola_origen := Vector2.ZERO
var ola_rumbo := Vector2.RIGHT
var ola_alcance := 120.0
var ola_mitad := PI / 3.0  # medio abanico; el pesado del mazo abre el círculo entero
const OLA_DURA := 0.8  # las grietas se quedan un momento después del golpe
const TIERRA := Color("#735438")
var terrones: Array[Dictionary] = []  # trozos de cartulina-tierra que empuja el frente: {pieza, radio, hecho}
var fichas: Array[MeshInstance3D] = []
var ascuas: Array[MeshInstance3D] = []  # Botín de guerra


var rugido: Array[MeshInstance3D] = []  # Rugido: el pulso sale como arcos de sonido, no como grietas


## Devuelve true si el pulso de este momento es un rugido y ya lo ha pintado.
func _rugido() -> bool:
	if rugido.is_empty():
		var arco := SurfaceTool.new()
		arco.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for k in 25:
			var angulo := lerpf(-PI / 3.0, PI / 3.0, k / 24.0)
			var punta := Vector3(cos(angulo), 0.0, sin(angulo))
			arco.add_vertex(punta * (1.0 - 0.14 * cos(angulo * 1.5)))
			arco.add_vertex(punta)
		var malla := arco.commit()
		for n in 3:
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			var pieza := MeshInstance3D.new()
			pieza.mesh = malla
			pieza.material_override = m
			pieza.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			pieza.visible = false
			add_child(pieza)
			rugido.append(pieza)
	if arena.pulse_time > pulso_previo + 0.001:
		rugiendo = arena._level_upgrade(arena.Upgrade.ROAR)
		if rugiendo:
			ola_t = 0.0
			ola_origen = arena._pulse_origin()
			ola_rumbo = Vector2(arena.pulse_direction).normalized()
	if rugiendo:
		ola_t += get_process_delta_time()
		pulso_previo = arena.pulse_time
	for n in rugido.size():
		var t := (ola_t - n * 0.09) / 0.4
		rugido[n].visible = rugiendo and t > 0.0 and t < 1.0
		if rugido[n].visible:
			rugido[n].position = a_3d(ola_origen, _suelo_en(ola_origen) + 1.0)
			rugido[n].rotation.y = -ola_rumbo.angle()
			rugido[n].scale = Vector3.ONE * lerpf(20.0, arena.PULSE_REACH, t) * K
			(rugido[n].material_override as StandardMaterial3D).albedo_color = Color(Color("#ff7a3d") if n != 1 else Color("#d9cbb0"), 1.0 - t * t)
	return rugiendo


var rugiendo := false


func _ola() -> void:
	if _rugido() and arena.mace_wave.is_empty():
		if is_instance_valid(ola):
			ola.visible = false
		return
	if not is_instance_valid(ola):
		var m := ShaderMaterial.new()
		m.shader = load("res://realtime/grietas_tierra.gdshader")
		ola = MeshInstance3D.new()
		ola.mesh = PlaneMesh.new()
		ola.material_override = m
		ola.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ola)
	var mazazo: bool = not arena.mace_wave.is_empty() and not arena.mace_wave.has("vista")
	if mazazo or arena.pulse_time > pulso_previo + 0.001:  # empieza un pulso o un mazazo: la tierra se abre
		ola_t = 0.0
		if mazazo:
			arena.mace_wave["vista"] = true
			ola_origen = arena.mace_wave.position
			ola_rumbo = Vector2(arena.aim).normalized()
			ola_alcance = float(arena.mace_wave.radius)
			ola_mitad = PI
		else:
			ola_origen = arena._pulse_origin()
			ola_rumbo = Vector2(arena.pulse_direction).normalized()
			ola_alcance = arena.pulse_reach()
			ola_mitad = PI / 3.0
		(ola.material_override as ShaderMaterial).set_shader_parameter("semilla", randf_range(0.0, 100.0))
		_sembrar_terrones()
	pulso_previo = arena.pulse_time
	ola_t += get_process_delta_time()
	var temblor: bool = ola_mitad >= PI and not arena.tremor.is_empty()  # Temblor: las grietas del mazo se quedan
	var dura: float = arena.tremor.total if temblor else OLA_DURA
	ola.visible = ola_t < dura
	if not ola.visible:
		_asentar()
		for t in terrones:
			if is_instance_valid(t.pieza):
				t.pieza.queue_free()
		terrones.clear()
		return
	var avance := minf(1.0, ola_t / float(arena.PULSE_DURATION))
	var alcance := ola_alcance
	var origen := ola_origen
	(ola.mesh as PlaneMesh).size = Vector2.ONE * alcance * 2.0 * K
	ola.position = a_3d(origen, _suelo_en(origen) + 0.025)
	var m: ShaderMaterial = ola.material_override
	m.set_shader_parameter("alcance", alcance)
	m.set_shader_parameter("frente", lerpf(23.0, alcance, avance))
	m.set_shader_parameter("rumbo", ola_rumbo)
	m.set_shader_parameter("mitad", ola_mitad)
	m.set_shader_parameter("grietas", 5 if ola_mitad < PI else 9)
	m.set_shader_parameter("alfa", 1.0 - smoothstep(dura - 0.5 if temblor else float(arena.PULSE_DURATION), dura, ola_t))  # se seca después de golpear
	# el fondo de las grietas: tierra oscura; barro azulado con la mejora de agua; brasa con la de fuego
	var elemento: Color = arena.pulse_color() if ola_mitad < PI else Color.BLACK  # el mazo no lleva el elemento del pulso
	var fondo := Color("#2a1c22")
	if elemento == Color("91d8fa"):
		fondo = Color("#24465a")
	elif elemento == Color("ff9b58"):
		fondo = Color("#e2652a")
	m.set_shader_parameter("fondo", fondo)
	m.set_shader_parameter("tierra", TIERRA)
	var frente := lerpf(23.0, alcance, avance) + maxf(0.0, ola_t - float(arena.PULSE_DURATION)) * 300.0
	_levantar(origen, ola_rumbo, frente, ola_mitad)
	for t in terrones:  # cada trozo asoma cuando pasa el frente y se vuelve a hundir
		if not is_instance_valid(t.pieza):
			continue
		var golpe := exp(-pow((float(t.radio) - frente) / 20.0, 2.0))
		var pieza: Node3D = t.pieza
		pieza.position.y = float(t.suelo) - 0.16 + 0.4 * golpe
		pieza.rotation.x = float(t.giro) * golpe
		if golpe > 0.6 and not t.hecho:
			t.hecho = true
			_motas(pieza.position + Vector3(0, 0.1, 0), 0.35, Color("#8f7556"), 0.7, 0.9)  # polvo


func _sembrar_terrones() -> void:
	## Tres filas de trozos de tierra en el abanico del pulso, escondidos bajo el suelo.
	for t in terrones:
		if is_instance_valid(t.pieza):
			t.pieza.queue_free()
	terrones.clear()
	var alcance := ola_alcance
	var material := _papel_material(TIERRA)
	var corto := alcance < 50.0  # la lanza: un solo corro de trozos pequeños, que no tape a Caelan
	var tam := 0.45 if corto else 1.0
	for fila in ([2] if corto else [0, 1, 2]):
		var radio: float = alcance * (0.38 + 0.27 * fila)
		var cuantos: int = (4 + fila) * (1 if ola_mitad < PI else 2)
		for k in cuantos:
			var angulo := lerpf(-ola_mitad, ola_mitad, (k + 0.5) / cuantos) + randf_range(-0.12, 0.12)
			var en := ola_origen + ola_rumbo.rotated(angulo) * radio
			if arena._path_blocked(ola_origen, en):
				continue
			var trozo := _malla(_caja_mesh(Vector3(randf_range(0.28, 0.44), 0.22, randf_range(0.2, 0.32)) * tam), material, a_3d(en, -0.2))
			trozo.rotation.y = randf_range(0.0, TAU)
			terrones.append({"pieza": trozo, "radio": radio, "suelo": _suelo_en(en), "giro": randf_range(-0.6, 0.6), "hecho": false})


var levantados := {}  # pieza -> su altura en reposo, mientras el pulso la levanta


func _levantar(origen: Vector2, rumbo: Vector2, frente: float, mitad: float) -> void:
	## La onda de tierra levanta lo que pisa: las piezas pequeñas y los enemigos saltan al pasar
	## el frente y vuelven a caer.
	var piezas: Array[Node3D] = []
	for n in sala.get_children():
		if n is Sprite3D and (n as Sprite3D).texture and (n as Sprite3D).texture.get_height() * (n as Sprite3D).pixel_size < 1.0:
			piezas.append(n)
	for index in cuerpos:
		if arena._enemy_available(index):
			piezas.append(cuerpos[index])
	for pieza in piezas:
		if not levantados.has(pieza):
			levantados[pieza] = pieza.position.y
		var en := Vector2(pieza.position.x, pieza.position.z) / K + CENTRO
		var hacia := en - origen
		var dentro := absf(rumbo.angle_to(hacia)) < mitad * 1.1
		var golpe := exp(-pow((hacia.length() - frente) / 22.0, 2.0)) if dentro else 0.0
		var base: float = levantados[pieza] if not cuerpos.values().has(pieza) else pieza.position.y  # los cuerpos se recolocan cada cuadro
		pieza.position.y = base + 0.22 * golpe
		pieza.rotation.x = -0.5 * golpe  # el papel aletea hacia atrás


func _asentar() -> void:
	for pieza in levantados:
		if is_instance_valid(pieza):
			if not cuerpos.values().has(pieza):
				pieza.position.y = levantados[pieza]
			pieza.rotation.x = 0.0
	levantados.clear()


func _botin() -> void:
	while ascuas.size() < arena.war_embers.size():
		ascuas.append(_ficha(1, Color("ff7a3d"), 0.3))
	for i in ascuas.size():
		ascuas[i].visible = i < arena.war_embers.size()
		if ascuas[i].visible:
			ascuas[i].position = a_3d(arena.war_embers[i].position, 0.25)
	## La experiencia que suelta cada enemigo: fichas de papel en rombo que flotan y giran.
	var aqui: Array[Vector2] = []
	if not arena.run_progress.is_empty():
		for drop: Array in arena.run_progress.drops:
			if drop[3] == arena.zone:
				aqui.append(Vector2(float(drop[1]), float(drop[2])))
	while fichas.size() < aqui.size():
		fichas.append(_ficha(1, Color("a6efc4"), 0.34))
	var reloj := Time.get_ticks_msec() / 1000.0
	for i in fichas.size():
		fichas[i].visible = i < aqui.size()
		if fichas[i].visible:
			var fase := float(i) * 1.7
			fichas[i].position = a_3d(aqui[i], 0.35 + 0.06 * sin(reloj * 2.6 + fase))
			fichas[i].scale.x = maxf(0.15, absf(cos(reloj * 1.8 + fase)))  # gira como un papel colgado


# --- Impactos (D35): borrón de tinta, confeti de papel y golpe de mesa ---
var golpe_mesa := 1.0  # segundos desde el último golpe pesado; la maqueta bota un instante


func _impactos(delta: float) -> void:
	for chispa in arena.impact_sparks:
		if chispa.has("vista"):
			continue
		chispa["vista"] = true  # marca de la vista: cada golpe se pinta una sola vez
		var pesado: bool = arena.attack_heavy or chispa.get("crash", false)  # Choque suena y bota como un pesado
		var en := a_3d(chispa.position, 0.45)
		pelea = PELEA_DURA
		if chispa.get("tip", false):  # Punta certera: borrón grande y recortes, todo en hueso
			_borron(en, true, Color("d9cbb0"))
			_confeti(en, arena.attack_direction, true, Color("d9cbb0"))
		else:
			_borron(en, pesado)
			_confeti(en, arena.attack_direction, pesado)
		Sonido.tocar(self, "pincelada-pesada" if pesado else "pincelada-ligera", -4.0)
		if pesado and _es_maqueta():
			golpe_mesa = 0.0
	golpe_mesa += delta
	# la mesa cede y rebota: el encuadre baja y vuelve (v_offset no toca el seguimiento)
	camara.v_offset = 0.09 * exp(-golpe_mesa * 14.0) * cos(golpe_mesa * 48.0) if golpe_mesa < 0.35 else 0.0
	# Sacudida de los golpes del mazo: se apaga sola en su tiempo.
	var sacudida: float = arena.shake_pixels * arena.shake_time / arena.shake_total * K if arena.shake_time > 0.0 else 0.0
	camara.h_offset = randf_range(-sacudida, sacudida)
	camara.v_offset += randf_range(-sacudida, sacudida)


# --- Ataques elementales: la explosión de quemadura, la descarga, el vendaval y la salpicadura ---
func _ataques_elementales() -> void:
	for estallido in arena.fire_blasts:
		if estallido.has("vista"):
			continue
		estallido["vista"] = true  # cada explosión se pinta una sola vez
		var en := a_3d(estallido.position, 0.45)
		_llama(a_3d(estallido.position, 0.0), arena.FIRE_BLAST_RADIUS * 2.0 * K)
		_confeti(en, Vector2.UP, true, Color("ff9b58"))
	if arena.splash_time > 0.0 and not salpicando and arena.fire_water != Vector2.INF:
		var tam: float = arena.SPLASH_RADIUS * 2.0 * K
		_efecto("efecto_tinta", 0, a_3d(arena.fire_water, tam * 0.275), Vector2.ONE * tam, Color("5bb8ec"), 0.6)  # la corona nace a ras de suelo
		_efecto("mancha_suelo", 1, a_3d(arena.fire_water, 0.04), Vector2.ONE * tam * 0.6, Color("5bb8ec"), 1.4)
	salpicando = arena.splash_time > 0.0
	if not arena.guard_wave.is_empty() and not arena.guard_wave.has("vista"):  # Onda de guardia: un borrón de tinta que se abre
		arena.guard_wave["vista"] = true
		_borron(a_3d(arena.guard_wave.position, 0.2), true, arena.guard_wave.get("color", Color("2a1c22")), arena.guard_wave.radius * 2.0 * K)
	rayos.clear_surfaces()
	vertices_arma.clear()
	var trazos: Array = arena.arma.strokes_3d(self)  # [desde, hasta, ancho_px, color]: primero todo el contorno de tinta, luego el color encima
	for arco in arena.lightning_arcs:  # rayo quebrado: grueso al salir, afilado al llegar
		var desde: Vector2 = arco.from
		var hasta: Vector2 = arco.to
		if not arco.has("vista"):
			arco["vista"] = true
			_borron(a_3d(hasta, 0.45), false)  # fogonazo de papel que deja una estrella de tinta
		var lado := (hasta - desde).normalized().orthogonal() * 10.0
		var puntos := [desde, desde.lerp(hasta, 0.22) + lado, desde.lerp(hasta, 0.42) - lado * 0.6,
			desde.lerp(hasta, 0.62) + lado * 0.8, desde.lerp(hasta, 0.82) - lado * 0.5, hasta]
		var color := Color(0.55, 0.85, 1.0, float(arco.time) / arena.ELEMENT_FLASH_TIME)
		for k in 5:
			trazos.append([a_3d(puntos[k], 0.45), a_3d(puntos[k + 1], 0.45), lerpf(10.0, 2.0, k / 4.0), color])
	if not arena.gale_flash.is_empty():  # un arco que se abre delante de Caelan
		var vida: float = float(arena.gale_flash.time) / arena.ELEMENT_FLASH_TIME
		var radio := lerpf(24.0, float(arena.gale_flash.get("reach", arena.GALE_REACH)), 1.0 - vida)
		var abre := 2.0 if arena.gale_flash.get("wide", false) else 1.0
		var centro: Vector2 = arena.gale_flash.position
		var angulo := float(arena.gale_flash.angle)
		var color := Color(0.87, 0.98, 0.92, vida)
		if not arena.gale_flash.has("vista"):
			arena.gale_flash["vista"] = true
			_confeti(a_3d(centro + Vector2.from_angle(angulo) * 40.0, 0.45), Vector2.from_angle(angulo), false, Color("d9cbb0"))  # recortes que vuelan
		for j in 3:  # trazos de viento de grabado: un arco que acaba enroscándose
			var r := radio * (0.62 + 0.19 * j)
			var puntos: Array[Vector2] = []
			for k in 11:
				puntos.append(centro + Vector2.from_angle(lerpf(angulo + (-0.75 + 0.18 * j) * abre, angulo + (0.4 + 0.12 * j) * abre, k / 10.0)) * r)
			var fin := puntos[-1]
			var giro := fin + (centro - fin).normalized() * 11.0
			var inicio := (fin - giro).angle()
			for k in range(1, 9):
				puntos.append(giro + Vector2.from_angle(inicio + 0.75 * k) * 11.0 * (1.0 - k / 10.0))
			for k in puntos.size() - 1:
				var ancho := (1.5 + 5.0 * sin(PI * (k + 0.5) / (puntos.size() - 1))) * (1.0 - 0.2 * j)  # pincelada: fina en las puntas
				trazos.append([a_3d(puntos[k], 0.45), a_3d(puntos[k + 1], 0.45), ancho, color])
	if arena.guarding and arena.guardian_style:  # Guardián: un aro de tinta alrededor, porque para en todas direcciones
		var radio := 30.0 * minf(1.0, arena.guard_visual_time / arena.GUARD_RAISE_TIME)
		for k in 20:
			var desde: Vector2 = arena.player + Vector2.from_angle(TAU * k / 20.0) * Vector2(radio, radio * 0.8)
			var hasta: Vector2 = arena.player + Vector2.from_angle(TAU * (k + 1) / 20.0) * Vector2(radio, radio * 0.8)
			trazos.append([a_3d(desde, 0.08), a_3d(hasta, 0.08), 3.0 + 1.5 * sin(k * 1.7), Color("d9cbb0").srgb_to_linear()])
	for t in trazos:
		_cinta(t[0], t[1], t[2] + 5.0, Color(Color("281820").srgb_to_linear(), t[3].a))  # los colores de vértice van en lineal
	for t in trazos:
		_cinta(t[0], t[1], t[2], t[3])
	if vertices_arma.is_empty():
		return
	rayos.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in vertices_arma:
		rayos.surface_set_color(v[1])
		rayos.surface_add_vertex(v[0])
	rayos.surface_end()


func _borron(en: Vector3, pesado: bool, color := Color("2a1c22"), tam := 0.0) -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://realtime/borron_tinta.gdshader")
	m.set_shader_parameter("semilla", randf_range(0.0, 40.0))
	m.set_shader_parameter("rayos", 9.0 if pesado else 7.0)
	m.set_shader_parameter("tinta", color)
	var q := QuadMesh.new()
	q.size = Vector2.ONE * (tam if tam > 0.0 else (1.25 if pesado else 0.85))
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = en
	add_child(mi)
	var t := mi.create_tween()
	t.tween_method(func(v: float) -> void: m.set_shader_parameter("vida", v), 0.0, 1.0, 0.3 if pesado else 0.22)
	t.tween_callback(mi.queue_free)


func _efecto(shader: String, forma: int, en: Vector3, tam: Vector2, color: Color, duracion: float, persistente := false) -> MeshInstance3D:
	## Un efecto de tinta de `shader` (efecto_tinta mira a la cámara; mancha_suelo va tumbada en el suelo).
	## Su `vida` va de 0 a 1 en `duracion`; si no es persistente, desaparece al acabar.
	var m := ShaderMaterial.new()
	m.shader = load("res://realtime/%s.gdshader" % shader)
	m.set_shader_parameter("forma", forma)
	m.set_shader_parameter("semilla", randf_range(0.0, 40.0))
	m.set_shader_parameter("color", color)
	var mi := MeshInstance3D.new()
	if shader == "mancha_suelo":
		var plano := PlaneMesh.new()
		plano.size = tam
		mi.mesh = plano
	else:
		var q := QuadMesh.new()
		q.size = tam
		mi.mesh = q
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = en
	add_child(mi)
	var t := mi.create_tween()
	t.tween_method(func(v: float) -> void: m.set_shader_parameter("vida", v), 0.0, 1.0, duracion)
	if not persistente:
		t.tween_callback(mi.queue_free)
	return mi


func _llama(pie: Vector3, ancho: float) -> void:
	## Una llama de tinta que brota del suelo en `pie`, de `ancho` en metros.
	var m := ShaderMaterial.new()
	m.shader = load("res://realtime/llama_tinta.gdshader")
	m.set_shader_parameter("semilla", randf_range(0.0, 40.0))
	var q := QuadMesh.new()
	q.size = Vector2(ancho, ancho * 1.3)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pie + Vector3(0.0, ancho * 0.55, 0.0)  # la base del bulbo queda a ras de suelo
	add_child(mi)
	var t := mi.create_tween()
	t.tween_method(func(v: float) -> void: m.set_shader_parameter("vida", v), 0.0, 1.0, 0.55)
	t.tween_callback(mi.queue_free)


func _confeti(en: Vector3, direccion: Vector2, pesado: bool, tono := Color.TRANSPARENT) -> void:
	## Recortes de papel y algún pétalo que saltan del golpe y caen girando.
	var p := GPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = 10 if pesado else 6
	p.lifetime = 0.75
	p.position = en
	var q := QuadMesh.new()
	q.size = Vector2(0.16, 0.11)
	var mq := StandardMaterial3D.new()
	mq.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mq.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mq.vertex_color_use_as_albedo = true
	mq.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material = mq
	p.draw_pass_1 = q
	var pm := ParticleProcessMaterial.new()
	var hacia := a_3d(direccion * 100.0 + CENTRO) - a_3d(CENTRO)
	pm.direction = (hacia.normalized() + Vector3.UP * 1.2).normalized()
	pm.spread = 55
	pm.initial_velocity_min = 2.2
	pm.initial_velocity_max = 3.6 if pesado else 3.0
	pm.gravity = Vector3(0, -9.0, 0)
	pm.damping_min = 1.5
	pm.damping_max = 3.0
	pm.angle_min = -180
	pm.angle_max = 180
	pm.angular_velocity_min = -720
	pm.angular_velocity_max = 720
	pm.scale_min = 0.8
	pm.scale_max = 1.5
	var colores := Gradient.new()  # hueso, con algún pétalo magenta y turquesa
	colores.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	colores.set_color(0, PAPEL)
	colores.set_offset(1, 0.7)
	colores.set_color(1, MAGENTA if tono.a == 0.0 else tono)
	colores.add_point(0.88, VORTICE if tono.a == 0.0 else tono)  # con tono: ascuas o gotas del elemento
	var gt := GradientTexture1D.new()
	gt.gradient = colores
	pm.color_initial_ramp = gt
	p.process_material = pm
	p.finished.connect(p.queue_free)
	add_child(p)
	p.restart()


# --- Avisos de ataque a tinta (D35) ---
func _lista_de_avisos() -> Array[Dictionary]:
	## Las zonas de golpe que arena.gd anuncia: forma, cuánto falta y si ya no se puede esquivar.
	var lista: Array[Dictionary] = []
	for index in arena.enemies.size():
		if not arena._enemy_available(index):
			continue
		var e: Dictionary = arena.enemies[index]
		var fase := String(e.phase)
		if fase in ["tell", "air"]:
			var aviso: Dictionary = arena.landing_warning(index)
			lista.append({"forma": 0, "a": e.target, "radio": arena._landing_radius(index), "progreso": aviso.progress, "fijado": aviso.locked})
		elif fase in ["dash_tell", "dash"] and Vector2(e.from) != Vector2(e.target):
			lista.append({"forma": 1, "a": e.from, "b": e.target, "radio": arena.BOSS_DASH_RADIUS,
				"progreso": 1.0 - float(e.time) / arena.BOSS_DASH_TELL if fase == "dash_tell" else 1.0, "fijado": fase == "dash"})
		elif fase in ["ram_tell", "ram_charge"] and arena.zone == arena.Zones.RIDGE and not Vector2(e.position).is_equal_approx(e.target):
			lista.append({"forma": 1, "a": e.position, "b": e.target, "radio": arena.RAM_RADIUS,
				"progreso": 1.0 - float(e.time) / arena.RAM_TELL if fase == "ram_tell" else 1.0, "fijado": fase == "ram_charge"})
		elif fase in ["ram_dust", "ram_rocks"] and arena.zone == arena.Zones.RIDGE:
			for centro: Vector2 in e.ram_fall_centers:
				lista.append({"forma": 0, "a": centro, "radio": arena.RAM_FALL_RADIUS,
					"progreso": 1.0 - float(e.time) / arena.RAM_DUST_TIME if fase == "ram_dust" else 1.0, "fijado": fase == "ram_rocks"})
		elif fase == "stone_tell":
			var avance := 1.0 - clampf(float(e.time) / arena.STONE_TELL, 0.0, 1.0)
			lista.append({"forma": 2, "a": e.position, "b": Vector2(e.facing).normalized(), "radio": arena.STONE_STRIKE_RANGE,
				"mitad": arena.STONE_STRIKE_HALF_ANGLE, "progreso": avance, "fijado": avance > 0.75})
	return lista


func _avisos() -> void:
	var lista := _lista_de_avisos()
	while avisos.size() < lista.size():
		var m := ShaderMaterial.new()
		m.shader = load("res://realtime/aviso_tinta.gdshader")
		m.set_shader_parameter("semilla", avisos.size() * 7.3)
		var mi := MeshInstance3D.new()
		mi.mesh = PlaneMesh.new()
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		avisos.append(mi)
	for i in avisos.size():
		avisos[i].visible = i < lista.size()
		if i >= lista.size():
			continue
		var av := lista[i]
		var a: Vector2 = av.a
		var radio := float(av.radio)
		var caja := Rect2(a, Vector2.ZERO).grow(radio)
		if av.forma == 1:
			caja = caja.merge(Rect2(Vector2(av.b), Vector2.ZERO).grow(radio))
		caja = caja.grow(8.0)  # sitio para el trazo y el pulso de la mano
		var centro := caja.get_center()
		(avisos[i].mesh as PlaneMesh).size = caja.size * K
		avisos[i].position = a_3d(centro, _suelo_en(centro) + 0.03)
		var m: ShaderMaterial = avisos[i].material_override
		m.set_shader_parameter("tam", caja.size)
		m.set_shader_parameter("forma", int(av.forma))
		m.set_shader_parameter("a", a - centro)
		m.set_shader_parameter("b", Vector2(av.b) - centro if av.forma == 1 else Vector2(av.get("b", Vector2.RIGHT)))
		m.set_shader_parameter("radio", radio)
		m.set_shader_parameter("mitad", float(av.get("mitad", 0.8)))
		m.set_shader_parameter("progreso", clampf(float(av.progreso), 0.0, 1.0))
		m.set_shader_parameter("fijado", 1.0 if av.fijado else 0.0)


# --- Textos sobre los cuerpos ---
func _en_pantalla(suelo: Vector2, alto_px: float) -> Vector2:
	return camara.unproject_position(a_3d(suelo, alto_px * K))


func _rotulo(texto: String, en: Vector2, color: Color, tam := 15) -> void:
	var ancho := 220.0
	en.x = clampf(en.x, ancho / 2.0, textos.get_viewport_rect().size.x - ancho / 2.0)  # que no se corte en el borde
	textos.draw_string_outline(arena.FONT, en - Vector2(ancho / 2.0, 0), texto, HORIZONTAL_ALIGNMENT_CENTER, ancho, tam, 4, Color("17221d"))
	textos.draw_string(arena.FONT, en - Vector2(ancho / 2.0, 0), texto, HORIZONTAL_ALIGNMENT_CENTER, ancho, tam, color)


func _dibujar_textos() -> void:
	_dibujar_gotas()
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
			_: vida_max = float(enemigo.spec.hp) if (piedra or enemigo.get("alert", false)) and enemigo.has("spec") else 0.0
		if vida_max > 0.0:
			var barra := Rect2(_en_pantalla(enemigo.position, cima) + Vector2(-22, -4), Vector2(44, 5))
			textos.draw_rect(barra.grow(1), Color("282421"))
			textos.draw_rect(Rect2(barra.position, Vector2(barra.size.x * float(enemigo.hp) / vida_max, barra.size.y)), Color("e7b27b"))
		var titulo := "Centinela de pizarra" if piedra else ""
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
		var estado := EstadosElementales.de_enemigo(arena, index)
		_dibujar_estados(estado, _en_pantalla(enemigo.position, cima) + Vector2(32, -2))  # a la derecha de la barra
		if estado.mojado:
			_goteo(_en_pantalla(enemigo.position, cima * 0.45), index)
		if estado.prisa:
			_zarcillos(_en_pantalla(enemigo.position, 0.0), index)
		if arena._shows_heavy_interrupt(index):  # la misma grieta del 2D, sobre la cabeza
			arena.lienzo = textos
			arena._draw_interrupt_crack(_en_pantalla(enemigo.position, cima + 24.0) + Vector2(0, 71), arena._heavy_interrupt_strength(index))
			arena.lienzo = arena
	var cabeza := _en_pantalla(arena.player, 84.0)
	_dibujar_estados(EstadosElementales.de_caelan(arena), cabeza + Vector2(26, -6))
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
	return a_3d(arena.player) + Vector3(grip.x * K, (arena.leap_height() - grip.y) * K, 0.06)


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
	estela.clear_surfaces()
	var vista: Node2D = arena.caelan_view
	var atacando: bool = arena.combat.status == "active" and arena.attack_time > 0.0 and arena.combat.guard_break <= 0.0
	if float(vista.sword_length) <= 0.0 and not atacando:
		return
	vertices_arma.clear()
	if float(vista.sword_length) > 0.0:
		arena.arma.draw_3d(self, _mano(vista.sword_grip), vista.sword_direction, vista)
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
	## La misma ventana y las mismas muestras que la estela 2D, pero como una pincelada de pincel
	## seco que barre el filo en horizontal, a la altura de la mano.
	var paso: int = arena.arma.swing_step()
	var transcurrido: float = arena.swing_elapsed()
	var rumbo: float = arena.attack_direction.angle()
	var ventana: Dictionary = arena.arma.sword_trail_window(paso, transcurrido)
	var opacidad := float(ventana.alpha)
	var inicio := float(ventana.start)
	var cabeza := float(ventana.end)
	if opacidad <= 0.001 or cabeza - inicio < 0.004:
		return
	pincel.set_shader_parameter("pesado", 1.0 if arena.attack_heavy else 0.0)
	var ancho := float(ventana.thick) * (2.8 if arena.attack_heavy else 2.2)
	var segmentos: int = arena.arma.TRAIL_SEGMENTS
	estela.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in segmentos + 1:
		var f := float(i) / float(segmentos)
		var muestra: Dictionary = arena.arma.sword_sample(paso, rumbo, lerpf(inicio, cabeza, f))
		var mano := _mano(muestra.grip)
		var largo := float(muestra.length)
		var hacia: Vector2 = muestra.direction
		estela.surface_set_color(Color(1, 1, 1, opacidad * arena._light_ease(f)))
		estela.surface_set_uv(Vector2(f, 0.0))
		estela.surface_add_vertex(mano + _en_suelo(hacia, largo - ancho))
		estela.surface_set_uv(Vector2(f, 1.0))
		estela.surface_add_vertex(mano + _en_suelo(hacia, largo + ancho * 0.3))  # el último 20 %: gotas
	estela.surface_end()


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
	if _es_maqueta():
		_rocas_de_papel(r)
		return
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
	if _es_maqueta():  # un farol ámbar en cada salida: calor en la penumbra y ayuda a encontrarla
		_farol(p + Vector2(32, -6))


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
	Sonido.en_bucle(sala, "fogata", brasa.position, -10.0)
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


func _altar(p: Vector2, activo: bool, brillo: Color) -> void:
	## Una losa sobre su pie, con una muesca que brilla mientras el altar se pueda usar.
	var roca := _triplanar("roca_cara", Vector3(0.25, 0.5, 0.25))
	_malla(_caja_mesh(Vector3(0.7, 0.62, 0.45)), roca, a_3d(p, 0.31))
	_malla(_caja_mesh(Vector3(1.0, 0.16, 0.65)), roca, a_3d(p, 0.7))
	_malla(_caja_mesh(Vector3(0.16, 0.3, 0.02)), _material(brillo if activo else Color("#53555d"), 2.5 if activo else 0.0), a_3d(p + Vector2(0, 10), 0.34))
	if activo:
		var luz := OmniLight3D.new()
		luz.light_color = brillo
		luz.light_energy = 1.2
		luz.omni_range = 2.5
		luz.position = a_3d(p + Vector2(0, 20), 0.9)
		sala.add_child(luz)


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
	if libres.size() > 1 and (_es_maqueta() or rng.randf() < 0.7):  # en la maqueta, siempre un brillo del Vórtice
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
	## Orden de elección del antiguo dibujo 2D (centinela, carnero, vigía, prototipo, tejedora, slime).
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
	elif arena.zone != arena.Zones.ENTRY:  # la Entrada sale por su propia puerta
		puertas.append(arena.Zones.NEXT_GATE)
		if arena.zone in [arena.Zones.EDGE, arena.Zones.RIVER] and arena.trial_enabled:
			puertas.append(arena._ruins_gate())
	if arena.zone == arena.Zones.ENTRY:
		puertas.append(arena._entry_gate())
	if arena.zone in [arena.Zones.ENTRY, arena.Zones.THRESHOLD]:  # las salas con extracción la marcan en el suelo
		puertas.append(arena._exit_position())
	if arena.zone == arena.Zones.THRESHOLD and arena.ascent_enabled and arena.ascent_gate_open:
		puertas.append(arena.Zones.ASCENT_GATE)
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
	var clave := "%s|%s|%s" % [arena.zone, arena.layout_seed, muros]
	if not terrenos.has(clave):
		var datos := Terreno.construir(arena.FIELD, muros, obstaculos, _puertas(plan), hash(clave))
		terrenos[clave] = {"datos": datos, "malla": Terreno.malla(datos, K, CENTRO), "caminos": ImageTexture.create_from_image(datos.caminos)}
	return _montar_terreno(terrenos[clave])


func _montar_terreno(guardado: Dictionary) -> Dictionary:
	var datos: Dictionary = guardado.datos
	var mi := MeshInstance3D.new()
	mi.mesh = guardado.malla
	var m := ShaderMaterial.new()
	m.shader = load("res://realtime/terreno_3d.gdshader")
	m.set_shader_parameter("hierba", _tex("hierba"))
	m.set_shader_parameter("caminos", guardado.caminos)
	if ruido_terreno == null:  # se genera una vez: generarlo en cada sala costaba un cuadro de ~70 ms
		ruido_terreno = NoiseTexture2D.new()
		ruido_terreno.seamless = true
		ruido_terreno.noise = FastNoiseLite.new()
	m.set_shader_parameter("ruido", ruido_terreno)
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
				_recortable("arbol_%d_papel" % rng.randi_range(0, 2), p, suelo, rng.randf_range(0.9, 1.15))
			elif d >= 1 and d <= 3 and rng.randf() < (0.7 if delante else 0.35):
				_recortable("copa_%d_papel" % rng.randi_range(0, 2), p, suelo, 0.5)  # sotobosque en el borde


func _tapa_suelo(p: Vector2) -> bool:
	var abierto: PackedByteArray = terreno.abierto
	for paso in range(1, 14):
		var c := Terreno.celda(p - Vector2(0, paso * Terreno.CELDA))
		if c.y >= 0 and c.x >= 0 and c.x < Terreno.COLUMNAS and abierto[c.y * Terreno.COLUMNAS + c.x] == 1:
			return true
	return false


# --- Teatro de papel ---
func _es_maqueta() -> bool:
	return not terreno.is_empty()


func _ambiente_de_maqueta(activo: bool) -> void:
	## Una maqueta en un taller en penumbra, iluminada por un foco cálido: fondo oscuro, sombras
	## profundas y color intenso donde da la luz (oscuro pero vibrante, como pide el estilo).
	entorno.background_mode = Environment.BG_COLOR if activo else Environment.BG_SKY
	entorno.background_color = Color("#1b1613")
	entorno.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR if activo else Environment.AMBIENT_SOURCE_SKY
	entorno.ambient_light_color = Color("#8d9bbd")  # la penumbra del taller, fría: las sombras tiran a azul
	entorno.ambient_light_energy = 0.42 if activo else 0.62
	entorno.tonemap_exposure = 1.0
	entorno.volumetric_fog_enabled = not activo
	entorno.adjustment_saturation = 1.05
	entorno.adjustment_contrast = 1.07  # el tono lo da la paleta, no el ajuste de imagen
	entorno.glow_intensity = 0.8 if activo else 0.5
	sol.light_color = Color("#ffe2b8") if activo else Color("#fff0d6")  # la luz, cálida
	sol.light_energy = 1.45
	tinta.visible = activo
	# diorama (prueba/postpro-diorama): tilt-shift estrecho alrededor de Caelan (cámara a ~25 m)
	atributos.dof_blur_near_distance = 22.5
	atributos.dof_blur_far_distance = 27.0
	atributos.dof_blur_far_transition = 4.0
	atributos.dof_blur_amount = 0.16 if activo else 0.1
	RenderingServer.camera_attributes_set_dof_blur_bokeh_shape(RenderingServer.DOF_BOKEH_CIRCLE)  # el hexágono se notaba en las luciérnagas
	entorno.glow_hdr_threshold = 0.9  # solo brilla lo que tiene luz propia: vórtice, brasas, luciérnagas
	entorno.glow_bloom = 0.04
	entorno.adjustment_color_correction = _etalonaje()


static var _grado: GradientTexture1D

static func _etalonaje() -> GradientTexture1D:
	## Curva por canal: sombras hacia el turquesa, luces hacia el oro.
	if _grado == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
		g.colors = PackedColorArray([Color(0.0, 0.035, 0.06), Color(0.51, 0.5, 0.47), Color(1.0, 0.97, 0.87)])
		_grado = GradientTexture1D.new()
		_grado.gradient = g
	return _grado


func _papel_material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 1.0
	return m


func _recortable(nombre: String, pie: Vector2, suelo := 0.0, escala := 1.0, con_grosor := true) -> Sprite3D:
	## Una pieza de cartulina de pie: la ilustración delante, el grosor del cartón detrás
	## (asoma por arriba al mirar desde la cámara) y una pestaña que la sostiene.
	var s := Sprite3D.new()
	s.texture = _tex(nombre)
	s.pixel_size = 0.032 * escala
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS  # sin mipmaps, lo lejano titila al moverse
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.shaded = true
	s.double_sided = true
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var alto := s.texture.get_height() * s.pixel_size
	# Cada pieza a una profundidad algo distinta: las de la misma fila quedaban en el mismo plano y,
	# al solaparse, parpadeaban al mover la cámara (se peleaban por la profundidad).
	s.position = a_3d(pie, suelo + alto / 2.0) + Vector3(rng.randf_range(-0.05, 0.05), 0, rng.randf_range(-0.14, 0.14))
	sala.add_child(s)
	if con_grosor:
		var grosor := s.duplicate() as Sprite3D
		grosor.modulate = CARTON
		grosor.position += Vector3(0, 0.018, -0.06)
		grosor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sala.add_child(grosor)
	if not con_grosor:  # las piezas bajas (rocas) se apoyan solas: sin grosor ni pestaña
		return s
	var pestana := _caja_mesh(Vector3(0.05, alto * 0.35, 0.3 * escala))
	_malla(pestana, _papel_material(CARTON), a_3d(pie, suelo + alto * 0.17) + Vector3(0, 0, -0.18 * escala)).rotation_degrees = Vector3(-20, 0, 0)
	return s


func _rocas_de_papel(r: Rect2) -> void:
	## Una roca por obstáculo, del tamaño de su rectángulo; solo los muy alargados llevan varias en fila.
	## (Dos rocas una detrás de otra se leían como una sola pieza con dos capas.)
	var largo := maxf(r.size.x, r.size.y)
	var ancho := minf(r.size.x, r.size.y)
	var cuantas := 1 if largo < ancho * 1.8 else roundi(largo / ancho)
	for k in cuantas:
		var f := (k + 0.5) / cuantas
		var p := r.position + (Vector2(r.size.x * f, r.size.y * 0.8) if r.size.x >= r.size.y else Vector2(r.size.x * 0.5, r.size.y * f))
		var escala := clampf((largo / cuantas if r.size.x >= r.size.y else r.size.x) / 46.0, 0.7, 2.2)
		_recortable("roca_%d_papel" % rng.randi_range(0, 2), p, 0.0, escala, false).modulate = Color(0.62, 0.62, 0.66)  # el sol de frente la aclaraba

func _peana() -> MeshInstance3D:
	## La base de cartulina sobre la que está de pie cada figura.
	var disco := CylinderMesh.new()
	disco.top_radius = 0.2
	disco.bottom_radius = 0.21
	disco.height = 0.03
	disco.radial_segments = 18
	var mi := MeshInstance3D.new()
	mi.mesh = disco
	mi.material_override = _papel_material(Color("#b59a74"))
	mi.visible = false
	add_child(mi)
	return mi


func _base_de_la_maqueta() -> void:
	## El canto de la plancha (capas de cartón) hasta la mesa, y la mesa de madera debajo.
	var canto := MeshInstance3D.new()
	canto.mesh = Terreno.canto(terreno, K, CENTRO, MESA)
	var m := StandardMaterial3D.new()
	m.albedo_texture = _tex("canto")
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.texture_repeat = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	canto.material_override = m
	sala.add_child(canto)
	var mesa := PlaneMesh.new()
	mesa.size = Vector2(120, 90)
	_malla(mesa, _papel_material(Color("#3a2a1f")), Vector3(0, MESA, 0))


func _borde_de_papel(s: SpriteBase3D, textura: Texture2D, tinte: Color) -> void:
	## En la maqueta, cada figura lleva el margen de cartulina de un recortable (figura_papel.gdshader).
	## El destello del golpe va como tinte del material, porque el material propio ignora «modulate».
	if not _es_maqueta():
		s.material_override = null
		return
	if not s.material_override is ShaderMaterial:
		var m := ShaderMaterial.new()
		m.shader = load("res://realtime/figura_papel.gdshader")
		s.material_override = m
	var m: ShaderMaterial = s.material_override
	m.set_shader_parameter("textura", textura)
	m.set_shader_parameter("tinte", tinte)


# --- Acentos de vida (D35): lo único vibrante sobre la base fría del bosque ---
const AMBAR := Color("#F2A541")
const MAGENTA := Color("#E0559A")


func _acentos_de_vida(solidos: Array[Rect2]) -> void:
	_macizos_de_flores(solidos)
	_luciernagas()


func _macizos_de_flores(solidos: Array[Rect2]) -> void:
	## Macizos junto al borde del bosque (donde el llano toca el montículo), lejos del camino.
	var abierto: PackedByteArray = terreno.abierto
	var caminos: Image = terreno.caminos
	var bordes: Array[Vector2] = []
	for y in range(1, Terreno.FILAS - 1):
		for x in range(1, Terreno.COLUMNAS - 1):
			if abierto[y * Terreno.COLUMNAS + x] == 0:
				continue
			var junto := abierto[(y - 1) * Terreno.COLUMNAS + x] == 0 or abierto[(y + 1) * Terreno.COLUMNAS + x] == 0 				or abierto[y * Terreno.COLUMNAS + x - 1] == 0 or abierto[y * Terreno.COLUMNAS + x + 1] == 0
			var p := Terreno.centro(Vector2i(x, y))
			if not junto or not arena.FIELD.has_point(p) or solidos.any(func(r: Rect2) -> bool: return r.grow(20).has_point(p)):
				continue
			var cp := Vector2i(p / Terreno.CAMINO_ESCALA)
			if cp.x < caminos.get_width() and cp.y < caminos.get_height() and caminos.get_pixel(cp.x, cp.y).r > 0.1:
				continue
			bordes.append(p)
	bordes.shuffle()
	var puestos: Array[Vector2] = []
	for p in bordes:
		if puestos.size() >= 7:
			break
		if puestos.all(func(q: Vector2) -> bool: return q.distance_to(p) > 160):
			puestos.append(p)
	for i in puestos.size():
		var flor: String = ["flor_magenta_papel", "flor_magenta_papel", "flor_lila_papel", "flor_vortice_papel"][i % 4]
		for k in rng.randi_range(6, 10):
			var en: Vector2 = puestos[i] + Vector2(rng.randf_range(-26, 26), rng.randf_range(-12, 12))
			var s := _sprite_suelto(flor, en)
			s.modulate = Color(1.9, 1.9, 1.9) if flor == "flor_vortice_papel" else Color(1.25, 1.25, 1.25)  # el Vórtice brilla
		if flor == "flor_magenta_papel":
			var luz := OmniLight3D.new()
			luz.light_color = MAGENTA
			luz.light_energy = 0.5
			luz.omni_range = 1.6
			luz.position = a_3d(puestos[i], 0.4)
			sala.add_child(luz)


func _farol(p: Vector2) -> void:
	var palo := CylinderMesh.new()
	palo.top_radius = 0.025
	palo.bottom_radius = 0.03
	palo.height = 0.9
	_malla(palo, _material(Color("#3a2a28")), a_3d(p, 0.45))
	_malla(_caja_mesh(Vector3(0.16, 0.18, 0.16)), _material(AMBAR, 3.0), a_3d(p, 0.95))
	var luz := OmniLight3D.new()
	luz.light_color = AMBAR
	luz.light_energy = 1.4
	luz.omni_range = 3.0
	luz.shadow_enabled = false
	luz.position = a_3d(p + Vector2(0, 6), 1.0)
	sala.add_child(luz)
	Sonido.en_bucle(sala, "fogata", luz.position, -20.0, 6.0)  # un farol: la fogata, bajita


func _luciernagas() -> void:
	## Puntos ámbar que flotan despacio sobre el bosque del montículo, sin tapar el suelo jugable.
	var p := GPUParticles3D.new()
	p.amount = 40
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.visibility_aabb = AABB(Vector3(-40, -2, -30), Vector3(80, 10, 60))
	var q := QuadMesh.new()
	q.size = Vector2(0.06, 0.06)
	var mq := StandardMaterial3D.new()
	mq.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mq.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mq.vertex_color_use_as_albedo = true
	mq.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mq.albedo_color = Color(AMBAR.r * 3.0, AMBAR.g * 3.0, AMBAR.b * 3.0)
	q.material = mq
	p.draw_pass_1 = q
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(15, 0.8, 1.2)
	pm.gravity = Vector3(0.02, 0.03, 0)
	pm.initial_velocity_min = 0.05
	pm.initial_velocity_max = 0.2
	pm.spread = 180
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.5, Color(1, 1, 1, 1))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	p.process_material = pm
	for borde in [arena.FIELD.position.y - 40.0, arena.FIELD.end.y + 30.0]:  # sobre el bosque de atrás y el de delante
		var copia := p.duplicate() as GPUParticles3D
		copia.position = a_3d(Vector2(576, borde), 1.6)
		sala.add_child(copia)
