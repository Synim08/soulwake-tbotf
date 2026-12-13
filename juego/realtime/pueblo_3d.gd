extends "res://realtime/vista_3d.gd"
## El pueblo como maqueta (D35), con el mismo estilo que el bosque: terreno, recortables, tinta,
## paleta y faroles. Solo representa: realtime/pueblo.gd lleva el movimiento, las casas y los
## carteles, y aquí se leen cada cuadro.

const CAMARA_PUEBLO := Vector3(0, 25.0, 21.5)

## Lo que la vista heredada espera encontrar en «arena»: aquí solo hace falta el campo caminable.
class Plano extends Node2D:
	const FIELD := Pueblo.FIELD
	const FONT = preload("res://hud/assets/fonts/AtkinsonHyperlegible-Bold.ttf")

const Pueblo = preload("res://realtime/pueblo.gd")

signal obra_terminada  # una casa recién restaurada acabó de levantarse

var mapa: Pueblo
var restaurada := {}  # id de edificio -> si estaba restaurado al construir la maqueta
static var terreno_guardado := {}  # el terreno del pueblo no cambia: se genera una vez (~180 ms)
var piezas_casa := {}  # id de edificio -> sus piezas (paredes, puerta, ventanas, tejado, luz)
var obra: Array[Dictionary] = []  # la casa que se está levantando: {pieza, modo, retraso, ...}
var obra_t := 0.0
const OBRA_DURA := 1.75
# La obra se ve como una pequeña cinemática: la cámara se acerca a la casa, mira cómo se levanta y vuelve.
const ACERCAR := 0.8  # s
const CONTEMPLAR := 0.6  # tras encenderse las luces
const ALEJAR := 0.8
const CINE_DESDE := Vector3(0, 9.6, 8.3)  # la cámara cerca de la casa: el ángulo de CAMARA_PUEBLO, más corta
var camara_pueblo: Transform3D  # dónde estaba la cámara antes de acercarse
var camara_casa: Transform3D
var dof_pueblo := Vector2.ZERO  # (cerca, lejos) del desenfoque del pueblo
var aro: MeshInstance3D  # el objeto con el que puedes interactuar
var mirando := "front"



func _init(mapa_del_pueblo: Pueblo) -> void:
	super(Plano.new())
	mapa = mapa_del_pueblo


func _ready() -> void:
	_entorno()
	_camara_y_tinta()
	camara.look_at_from_position(CAMARA_PUEBLO + Vector3(0, 0, 0.4), Vector3(0, 0, 0.4))
	caelan = AnimatedSprite3D.new()
	_como_pixel_art(caelan)
	caelan.sprite_frames = load("res://realtime/caelan_simple_frames.tres")
	caelan.pixel_size = K * 4.0 / 3.0
	add_child(caelan)
	var oido := AudioListener3D.new()  # se oye desde Caelan, no desde la cámara (que está a 25 m)
	caelan.add_child(oido)
	oido.make_current.call_deferred()
	Sonido.ambiente(self, "bosque", -28.0)  # el pueblo está en el claro: el bosque, más lejos
	Sonido.ambiente(self, "musica-pueblo", -16.0, false)  # tools/musica.py
	peana_caelan = _peana()
	aro = MeshInstance3D.new()
	var disco := TorusMesh.new()
	disco.inner_radius = 0.42
	disco.outer_radius = 0.5
	aro.mesh = disco
	aro.material_override = _material(AMBAR, 2.0)
	aro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(aro)
	var capa := CanvasLayer.new()
	capa.layer = -1  # encima del 3D, pero debajo de la HUD y los menús
	add_child(capa)
	textos = Node2D.new()
	textos.draw.connect(_rotulos)
	capa.add_child(textos)

	_construir_pueblo()


func _edificios() -> Array:
	## Las casas del pueblo y si están restauradas.
	return [
		{"id": "patio", "area": Pueblo.HOUSES.patio, "restaurado": mapa.forge},
		{"id": "botica", "area": Pueblo.HOUSES.botica, "restaurado": mapa.botica},
		{"id": "ayuntamiento", "area": Pueblo.HOUSES.ayuntamiento, "restaurado": true},
	]


func _construir_pueblo() -> void:
	if is_instance_valid(sala):
		sala.queue_free()
	sala = Node3D.new()
	add_child(sala)
	rng.seed = 2026
	var casas: Array[Rect2] = []
	for e in _edificios():
		casas.append(e.area)
		restaurada[e.id] = e.restaurado
	var puertas: Array[Vector2] = [Vector2(32, 416)]
	for item in mapa.objects():
		if item.kind == "exit":
			puertas.append(item.at)
	if terreno_guardado.is_empty():
		var datos := Terreno.construir(arena.FIELD, [], casas, puertas, 2026)
		terreno_guardado = {"datos": datos, "malla": Terreno.malla(datos, K, CENTRO), "caminos": ImageTexture.create_from_image(datos.caminos)}
	terreno = _montar_terreno(terreno_guardado)
	plano_caminos = MeshInstance3D.new()  # la vista heredada lo oculta; el pueblo no lo usa
	_ambiente_de_maqueta(true)
	# la cámara del pueblo está más lejos que la del bosque: la franja nítida se aleja con ella
	atributos.dof_blur_far_distance = 40.0
	atributos.dof_blur_near_distance = 27.0
	atributos.dof_blur_amount = 0.07
	_base_de_la_maqueta()
	_bosque_del_terreno()
	_matas(casas, func(p: Vector2) -> bool: return Terreno.altura_en(terreno, p) < 0.02, true)
	for e in _edificios():
		piezas_casa[e.id] = _casa(e.area, e.restaurado)
	for item in mapa.objects():
		_cartel(item.at, item.kind == "exit")
	_acentos_de_vida(casas)


# Medidas de los recortables de casa, en píxeles de su textura (tools/casas.py)
const FACHADA_PX := Vector2(172, 72)
const VENTANAS_PX: Array[Vector2] = [Vector2(36, 31), Vector2(136, 31)]  # centros
const PUERTA_PX := Vector2(86, 52)  # centro
const MARGEN_PX := 2  # el papel que deja la tijera alrededor


func _casa(area: Rect2, restaurada_: bool) -> Dictionary:
	## Una casa de teatro de papel: fachada y tejado recortados en cartulina, de pie uno delante
	## del otro, con la puerta y la luz de las ventanas cuando está restaurada. La ruina es gris,
	## tiene las ventanas tapiadas y el tejado roto. Devuelve sus piezas, para poder levantarla.
	var piezas := {"ventanas": []}
	var fondo := area.size.y * K * 0.8
	var ps := area.size.x * K * 0.92 / FACHADA_PX.x  # tamaño del píxel: la fachada, del ancho de la casa
	var centro := a_3d(area.get_center() + Vector2(0, area.size.y * 0.1))
	var frente := centro + Vector3(0, 0, fondo / 2.0 - 0.4)
	var estado := "viva" if restaurada_ else "ruina"
	var alto := (FACHADA_PX.y + 2 * MARGEN_PX) * ps
	piezas.paredes = _carton("casa_fachada_%s_papel" % estado, ps, frente + Vector3(0, alto / 2.0, 0))
	piezas.tejado = _carton("casa_tejado_%s_papel" % estado, ps, Vector3.ZERO)
	var alto_tejado: float = piezas.tejado.texture.get_height() * ps
	piezas.tejado.position = frente + Vector3(0, alto - 6.0 * ps + alto_tejado / 2.0, -0.12)  # asoma tras la fachada
	piezas.centro = centro
	if not restaurada_:
		return piezas
	var en_fachada := func(px: Vector2, z: float) -> Vector3:  # píxel de la fachada -> punto 3D
		return frente + Vector3((px.x - FACHADA_PX.x / 2.0) * ps, alto - (MARGEN_PX + px.y) * ps, z)
	piezas.puerta = _carton("casa_puerta_papel", ps, en_fachada.call(PUERTA_PX, 0.03))
	var luz_ventana := _material(AMBAR, 2.2)
	for v in VENTANAS_PX:  # los cuatro cristales de cada ventana, encendidos (la cruz queda en sombra)
		var ventana := Node3D.new()
		ventana.position = en_fachada.call(v, 0.02)
		for cristal in [Vector2(-4.5, -4.5), Vector2(4.5, -4.5), Vector2(-4.5, 4.5), Vector2(4.5, 4.5)]:
			var quad := QuadMesh.new()
			quad.size = Vector2(7, 8) * ps
			var mi := MeshInstance3D.new()
			mi.mesh = quad
			mi.material_override = luz_ventana  # compartido: al encender la obra sube su brillo
			mi.position = Vector3(cristal.x, -cristal.y, 0) * ps
			ventana.add_child(mi)
		ventana.set_meta("material", luz_ventana)
		sala.add_child(ventana)
		piezas.ventanas.append(ventana)
	var luz := OmniLight3D.new()
	luz.light_color = AMBAR
	luz.light_energy = 1.2
	luz.omni_range = 3.5
	luz.position = frente + Vector3(0, 1.0, 0.8)
	sala.add_child(luz)
	piezas.luz = luz
	return piezas


func _carton(nombre: String, ps: float, pos: Vector3) -> Sprite3D:
	## Una pieza de cartulina de pie con su grosor detrás; el grosor es hija, así se levanta con ella.
	var s := Sprite3D.new()
	s.texture = _tex(nombre)
	s.pixel_size = ps
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.shaded = true
	s.double_sided = true
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var grosor := s.duplicate() as Sprite3D
	grosor.modulate = CARTON
	grosor.position = Vector3(0, 0.018, -0.06)
	grosor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.add_child(grosor)
	s.position = pos
	sala.add_child(s)
	return s


# --- Una casa recién restaurada se levanta pieza a pieza, como un desplegable ---
func _estrenar(id: String) -> void:
	var p: Dictionary = piezas_casa[id]
	obra.clear()
	obra_t = 0.0
	obra.append({"pieza": p.paredes, "modo": "subir", "retraso": 0.0, "dura": 0.65})
	obra.append({"pieza": p.puerta, "modo": "subir", "retraso": 0.5, "dura": 0.3})
	for i in p.ventanas.size():
		obra.append({"pieza": p.ventanas[i], "modo": "subir", "retraso": 0.58 + 0.08 * i, "dura": 0.3})
	obra.append({"pieza": p.tejado, "modo": "caer", "retraso": 0.8, "dura": 0.45})
	for v in p.ventanas:  # al final se encienden las ventanas y la luz de la puerta
		obra.append({"pieza": v, "modo": "encender", "retraso": 1.3, "dura": 0.4, "energia": v.get_meta("material").emission_energy_multiplier})
	if p.has("luz"):
		obra.append({"pieza": p.luz, "modo": "encender", "retraso": 1.3, "dura": 0.4, "energia": p.luz.light_energy})
	for o in obra:
		o.y0 = o.pieza.position.y
		o.s0 = o.pieza.scale.y
		o.pie = 0.0 if o.pieza is Light3D else _pie(o.pieza)
		_obra_paso(o, 0.0)
	obra.append({"pieza": null, "modo": "polvo", "retraso": 0.0, "dura": 0.0, "en": p.centro + Vector3(0, 0.3, 0), "tam": 1.2})  # al empezar
	obra.append({"pieza": null, "modo": "polvo", "retraso": 1.18, "dura": 0.0, "en": p.centro + Vector3(0, 1.6, 0), "tam": 1.4})  # el tejado encaja
	for o in obra:  # la obra empieza cuando la cámara ya está cerca
		o.retraso += ACERCAR
	camara_pueblo = camara.global_transform
	var mira: Vector3 = p.centro + Vector3(0, 1.3, 0)
	camara_casa = Transform3D.IDENTITY.translated(mira + CINE_DESDE).looking_at(mira)
	dof_pueblo = Vector2(atributos.dof_blur_near_distance, atributos.dof_blur_far_distance)


func _obra_paso(o: Dictionary, x: float) -> void:
	match o.modo:
		"subir":  # crece desde su pie con un rebote suave
			var y := x - 1.0
			_plegar(1.0 + 2.1 * y * y * y + 1.1 * y * y if x > 0.0 else 0.0, o.pieza, o.y0, o.s0, o.pie)
		"caer":  # el tejado cae desde arriba y rebota al encajar
			o.pieza.visible = x > 0.0
			o.pieza.position.y = o.y0 + 3.0 * (1.0 - _rebote(x))
		"encender":
			if o.pieza is Light3D:
				o.pieza.light_energy = o.energia * x
			else:
				o.pieza.get_meta("material").emission_energy_multiplier = o.energia * x


static func _rebote(x: float) -> float:
	## Cae acelerando y da dos botes pequeños al llegar.
	if x < 0.6:
		return (x / 0.6) * (x / 0.6)
	if x < 0.85:
		var b := (x - 0.725) / 0.125
		return 1.0 - 0.12 * (1.0 - b * b)
	var c := (x - 0.925) / 0.075
	return 1.0 - 0.03 * (1.0 - c * c)


func _avanzar_obra(delta: float) -> void:
	obra_t += minf(delta, 1.0 / 30.0)  # como la página: un cuadro largo no salta pasos
	for o in obra:
		var x := clampf((obra_t - o.retraso) / maxf(o.dura, 0.001), 0.0, 1.0)
		if o.modo == "polvo":
			if x >= 1.0 and not o.get("hecho", false):
				o.hecho = true
				_motas(o.en, o.tam, Color("#8f7556"), 1.2, 0.8)
		elif is_instance_valid(o.pieza):
			_obra_paso(o, x)
	var total := ACERCAR + OBRA_DURA + CONTEMPLAR + ALEJAR
	var cerca := smoothstep(0.0, ACERCAR, obra_t) * (1.0 - smoothstep(total - ALEJAR, total, obra_t))
	camara.global_transform = camara_pueblo.interpolate_with(camara_casa, cerca)
	var dist := CINE_DESDE.length() / CAMARA_PUEBLO.length()  # el foco sigue a la casa al acercarse
	atributos.dof_blur_near_distance = dof_pueblo.x * lerpf(1.0, dist, cerca)
	atributos.dof_blur_far_distance = dof_pueblo.y * lerpf(1.0, dist, cerca)
	if obra_t >= total:
		obra.clear()
		obra_terminada.emit()


func _cartel(p: Vector2, salida: bool) -> void:
	_malla(_caja_mesh(Vector3(0.08, 0.9, 0.08)), _papel_material(Color("#3a2a28")), a_3d(p, 0.45))
	_malla(_caja_mesh(Vector3(0.8, 0.42, 0.06)), _papel_material(PAPEL), a_3d(p, 0.95))
	if salida:
		_farol(p + Vector2(34, -4))


# --- Cada cuadro: Caelan, el objeto cercano y si cambió el pueblo ---
func _process(_delta: float) -> void:
	if not is_instance_valid(mapa):
		return
	var estrenada := ""
	var cambiado := false
	for e in _edificios():
		if restaurada.get(e.id) != e.restaurado:
			cambiado = true
			if e.restaurado:
				estrenada = e.id
	if cambiado:
		_construir_pueblo()
		if not estrenada.is_empty():
			_estrenar(estrenada)
	if not obra.is_empty():
		_avanzar_obra(_delta)
	var dir := mapa.facing
	mirando = ("right" if dir.x > 0 else "left") if absf(dir.x) > absf(dir.y) else ("front" if dir.y > 0 else "back")
	var animacion := ("run_" if mapa.moving else "idle_") + mirando
	if caelan.animation != animacion:
		caelan.play(animacion)
	caelan.position = a_3d(mapa.at, CAELAN_CENTRO * K)
	_borde_de_papel(caelan, caelan.sprite_frames.get_frame_texture(caelan.animation, caelan.frame).atlas, Color.WHITE)
	peana_caelan.visible = true
	peana_caelan.position = a_3d(mapa.at, 0.015)
	aro.visible = not mapa.nearest.is_empty() and obra.is_empty()
	for item in mapa.objects():
		if item.id == mapa.nearest:
			aro.position = a_3d(item.at, 0.03)
	_cartel_cercano(_delta)
	textos.queue_redraw()


## El cartel de tinta (hud/cartel_tinta.gd) del objeto al que te acercas, siempre en el mismo hueco
## de abajo: entre el panel del sendero y «Iniciar expedición», sin tapar la maqueta.
func _cartel_cercano(delta: float) -> void:
	var mensajes := {}
	var pantalla := textos.get_viewport_rect().size
	# shortcut: copia los bordes del pie (636) y del botón de salir (272 desde la derecha) de campaign.gd; si se mueven, cambiar aquí
	var hueco := Vector2((636.0 + pantalla.x - 272.0) / 2.0, pantalla.y - 50.0)
	for item in mapa.objects():
		if item.id == mapa.nearest and obra.is_empty():  # durante la obra, nada tapa la casa
			mensajes["E  " + str(item.name)] = {"pie": hueco}
	CartelTinta.sincronizar(carteles, textos.get_parent(), mensajes, delta)


## La salida lleva su nombre (ya está en el borde, no estorba); lo demás, una gotita de tinta.
func _rotulos() -> void:
	gotas.clear()
	if not obra.is_empty():
		return
	for item in mapa.objects():
		if carteles.has("E  " + str(item.name)):  # el cercano ya sale abajo
			continue
		var en := camara.unproject_position(a_3d(item.at, 1.6))
		if item.kind == "exit":
			_rotulo(str(item.name), en, Color("eee1c5"), 15)
		else:
			gotas.append({"en": en, "color": Color("eee1c5")})
	_dibujar_gotas()
