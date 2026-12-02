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

var mapa: Pueblo
var restaurada := {}  # id de edificio -> si estaba restaurado al construir la maqueta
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
	var datos := Terreno.construir(arena.FIELD, [], casas, puertas, 2026)
	terreno = _montar_terreno({"datos": datos, "malla": Terreno.malla(datos, K, CENTRO), "caminos": ImageTexture.create_from_image(datos.caminos)})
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
		_casa(e.area, e.restaurado)
	for item in mapa.objects():
		_cartel(item.at, item.kind == "exit")
	_acentos_de_vida(casas)


func _casa(area: Rect2, restaurada_: bool) -> void:
	## Una casa de cartulina: paredes de papel hueso, tejado oscuro y ventanas que se encienden
	## en ámbar cuando el edificio está restaurado.
	var fondo := area.size.y * K * 0.8
	var ancho := area.size.x * K * 0.92
	var centro := a_3d(area.get_center() + Vector2(0, area.size.y * 0.1))
	var pared := _papel_material(PAPEL.darkened(0.08) if restaurada_ else Color("#6d6a5e"))
	_malla(_caja_mesh(Vector3(ancho, 1.6, fondo)), pared, centro + Vector3(0, 0.8, 0))
	var tejado := PrismMesh.new()
	tejado.size = Vector3(ancho + 0.4, 1.0, fondo + 0.4)
	var teja := _papel_material(Color("#6b3a3a") if restaurada_ else Color("#3e4448"))
	_malla(tejado, teja, centro + Vector3(0, 2.1, 0)).rotation_degrees = Vector3(0, 90, 0) if fondo > ancho else Vector3.ZERO
	for lado in [-0.3, 0.3]:
		var ventana := _material(AMBAR, 2.2) if restaurada_ else _papel_material(Color("#2a3535"))
		_malla(_caja_mesh(Vector3(0.45, 0.55, 0.04)), ventana, centro + Vector3(ancho * lado, 0.95, fondo / 2.0 + 0.02))
	_malla(_caja_mesh(Vector3(0.5, 0.9, 0.04)), _papel_material(Color("#3a2a28")), centro + Vector3(0, 0.45, fondo / 2.0 + 0.02))
	if restaurada_:
		var luz := OmniLight3D.new()
		luz.light_color = AMBAR
		luz.light_energy = 1.2
		luz.omni_range = 3.5
		luz.position = centro + Vector3(0, 1.0, fondo / 2.0 + 0.8)
		sala.add_child(luz)


func _cartel(p: Vector2, salida: bool) -> void:
	_malla(_caja_mesh(Vector3(0.08, 0.9, 0.08)), _papel_material(Color("#3a2a28")), a_3d(p, 0.45))
	_malla(_caja_mesh(Vector3(0.8, 0.42, 0.06)), _papel_material(PAPEL), a_3d(p, 0.95))
	if salida:
		_farol(p + Vector2(34, -4))


# --- Cada cuadro: Caelan, el objeto cercano y si cambió el pueblo ---
func _process(_delta: float) -> void:
	if not is_instance_valid(mapa):
		return
	var cambiado := false
	for e in _edificios():
		cambiado = cambiado or restaurada.get(e.id) != e.restaurado
	if cambiado:
		_construir_pueblo()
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
	textos.queue_redraw()


func _rotulos() -> void:
	for item in mapa.objects():
		var cerca: bool = item.id == mapa.nearest
		var texto := ("E · " if cerca else "") + str(item.name)
		_rotulo(texto, camara.unproject_position(a_3d(item.at, 1.6)), AMBAR if cerca else Color("eee1c5"), 15)
