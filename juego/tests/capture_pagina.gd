extends SceneTree
## Secuencia del libro desplegable (vista_3d._pasar_pagina): de la Entrada a la sala siguiente.
## Uso (con ventana, no headless): Godot --path juego --script res://tests/capture_pagina.gd

const Campaign = preload("res://realtime/campaign.tscn")
const Store = preload("res://realtime/expedition_store.gd")

class ScratchStore extends Store:
	func path() -> String:
		return "user://soulwake_pagina_capture_%d.json" % OS.get_process_id()

var store := ScratchStore.new()
var campaign


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	campaign = Campaign.instantiate()
	campaign.store = store
	root.add_child(campaign)
	campaign.layout_rng.seed = 23047
	var salida := ProjectSettings.globalize_path("res://../capturas/efectos/")
	campaign.depart()  # sin la tinta: la captura necesita la ruta ya
	await create_timer(2.5).timeout  # que pase la tinta de la salida
	var route = campaign.route
	route.combat.invulnerable = 999.0
	route.zone = route.Zones.FOREST
	route._configure_zone()
	route.player = Vector2(420, 360)
	await _secuencia(salida + "pagina.png")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(store.path()))
	quit()


## Una foto cada seis cuadros dibujados (no por tiempo: así se ve si la animación se salta pasos
## cuando montar la sala nueva alarga un cuadro), en una tira de 5 × 5.
func _secuencia(ruta: String) -> void:
	var fotos: Array[Image] = []
	for cuadro in 150:
		await RenderingServer.frame_post_draw
		if cuadro % 6 == 0:
			var foto := root.get_texture().get_image()
			foto.resize(foto.get_width() / 4, foto.get_height() / 4)
			fotos.append(foto)
	var w := fotos[0].get_width()
	var h := fotos[0].get_height()
	var tira := Image.create(w * 5, h * 5, false, fotos[0].get_format())
	for i in fotos.size():
		tira.blit_rect(fotos[i], Rect2i(0, 0, w, h), Vector2i((i % 5) * w, (i / 5) * h))
	tira.save_png(ruta)
	print("captura: ", ruta)
