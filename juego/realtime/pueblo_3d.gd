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
		{"id": "patio", "area": Pueblo.HOUSES.patio, "restaurado": false},
		{"id": "botica", "area": Pueblo.HOUSES.botica, "restaurado": mapa.botica},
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


func _casa(area: Rect2, restaurada_: bool) -> Dictionary:
	## Una casa de cartulina: paredes de papel hueso, tejado oscuro y ventanas que se encienden
	## en ámbar cuando el edificio está restaurado. Devuelve sus piezas, para poder levantarla.
	var piezas := {"ventanas": []}
	var fondo := area.size.y * K * 0.8
	var ancho := area.size.x * K * 0.92
	var centro := a_3d(area.get_center() + Vector2(0, area.size.y * 0.1))
	var pared := _papel_material(PAPEL.darkened(0.08) if restaurada_ else Color("#6d6a5e"))
	piezas.paredes = _malla(_caja_mesh(Vector3(ancho, 1.6, fondo)), pared, centro + Vector3(0, 0.8, 0))
	var tejado := PrismMesh.new()
	tejado.size = Vector3(ancho + 0.4, 1.0, fondo + 0.4)
	var teja := _papel_material(Color("#6b3a3a") if restaurada_ else Color("#3e4448"))
	piezas.tejado = _malla(tejado, teja, centro + Vector3(0, 2.1, 0))
	piezas.tejado.rotation_degrees = Vector3(0, 90, 0) if fondo > ancho else Vector3.ZERO
	for lado in [-0.3, 0.3]:
		var ventana := _material(AMBAR, 2.2) if restaurada_ else _papel_material(Color("#2a3535"))
		piezas.ventanas.append(_malla(_caja_mesh(Vector3(0.45, 0.55, 0.04)), ventana, centro + Vector3(ancho * lado, 0.95, fondo / 2.0 + 0.02)))
	piezas.puerta = _malla(_caja_mesh(Vector3(0.5, 0.9, 0.04)), _papel_material(Color("#3a2a28")), centro + Vector3(0, 0.45, fondo / 2.0 + 0.02))
	piezas.centro = centro
	if restaurada_:
		var luz := OmniLight3D.new()
		luz.light_color = AMBAR
		luz.light_energy = 1.2
		luz.omni_range = 3.5
		luz.position = centro + Vector3(0, 1.0, fondo / 2.0 + 0.8)
		sala.add_child(luz)
		piezas.luz = luz
	return piezas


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
		obra.append({"pieza": v, "modo": "encender", "retraso": 1.3, "dura": 0.4, "energia": v.material_override.emission_energy_multiplier})
	if p.has("luz"):
		obra.append({"pieza": p.luz, "modo": "encender", "retraso": 1.3, "dura": 0.4, "energia": p.luz.light_energy})
	for o in obra:
		o.y0 = o.pieza.position.y
		o.s0 = o.pieza.scale.y
		o.pie = 0.0 if o.pieza is Light3D else _pie(o.pieza)
		_obra_paso(o, 0.0)
	_motas(p.centro + Vector3(0, 0.3, 0), 1.2, Color("#8f7556"), 1.2, 0.7)  # polvo al empezar
	obra.append({"pieza": null, "modo": "polvo", "retraso": 1.18, "dura": 0.0, "en": p.centro + Vector3(0, 1.6, 0)})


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
				o.pieza.material_override.emission_energy_multiplier = o.energia * x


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
				_motas(o.en, 1.4, Color("#8f7556"), 1.2, 0.8)  # el tejado encaja: polvo
		elif is_instance_valid(o.pieza):
			_obra_paso(o, x)
	if obra_t >= OBRA_DURA:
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
	aro.visible = not mapa.nearest.is_empty()
	for item in mapa.objects():
		if item.id == mapa.nearest:
			aro.position = a_3d(item.at, 0.03)
	_cartel_cercano(_delta)
	textos.queue_redraw()


## El cartel de tinta (hud/cartel_tinta.gd) sobre el objeto al que te acercas: se levanta con un
## rebote y se pliega al alejarte.
func _cartel_cercano(delta: float) -> void:
	var mensajes := {}
	for item in mapa.objects():
		if item.id == mapa.nearest:
			mensajes["E  " + str(item.name)] = {"pie": camara.unproject_position(a_3d(item.at, 1.6)) + Vector2(0, 8)}
	CartelTinta.sincronizar(carteles, textos.get_parent(), mensajes, delta)


func _rotulos() -> void:
	for item in mapa.objects():
		if not carteles.has("E  " + str(item.name)):  # el cercano lleva su cartel de tinta
			_rotulo(str(item.name), camara.unproject_position(a_3d(item.at, 1.6)), Color("eee1c5"), 15)
