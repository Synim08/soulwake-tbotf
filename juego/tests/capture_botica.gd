extends SceneTree
## La botica se levanta pieza a pieza al reconstruirla (pueblo_3d._estrenar), y el menú vuelve.
## Uso (con ventana, no headless): Godot --path juego --script res://tests/capture_botica.gd

const Campaign = preload("res://realtime/campaign.tscn")
const Store = preload("res://realtime/expedition_store.gd")

class ScratchStore extends Store:
	func path() -> String:
		return "user://soulwake_botica_capture_%d.json" % OS.get_process_id()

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
	await create_timer(1.5).timeout
	campaign.state.bank = 5
	campaign._sync_village()
	campaign._open_botica()
	await create_timer(0.3).timeout
	print("reconstruida: ", campaign.rebuild_botica())
	await _secuencia(salida + "botica.png")
	await create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(salida + "botica-menu.png")
	print("menú de vuelta: ", campaign.botica_menu.visible)
	# el cartel de tinta al acercarse a la botica, y al pasar a la salida
	campaign._close_botica()
	campaign.pueblo.at = Vector2(800, 330)
	campaign.pueblo.refresh()
	await create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(salida + "pueblo-cartel.png")
	# volver con madera: los trozos saltan al almacén
	campaign.state.bank = int(campaign.state.bank) + 7
	campaign.state.last_result = {"outcome": "extracted", "wood": 7}
	campaign._con_tinta(campaign._return_to_village)
	await create_timer(1.6).timeout
	await _secuencia(salida + "madera.png")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(store.path()))
	quit()


## Una foto cada tres cuadros dibujados (no por tiempo: así se ve si la animación se salta pasos
## cuando montar la sala nueva alarga un cuadro), en una tira de 5 × 4.
func _secuencia(ruta: String) -> void:
	var fotos: Array[Image] = []
	for cuadro in 240:
		await RenderingServer.frame_post_draw
		if cuadro % 12 == 0:
			var foto := root.get_texture().get_image()
			foto.resize(foto.get_width() / 4, foto.get_height() / 4)
			fotos.append(foto)
	var w := fotos[0].get_width()
	var h := fotos[0].get_height()
	var tira := Image.create(w * 5, h * 4, false, fotos[0].get_format())
	for i in fotos.size():
		tira.blit_rect(fotos[i], Rect2i(0, 0, w, h), Vector2i((i % 5) * w, (i / 5) * h))
	tira.save_png(ruta)
	print("captura: ", ruta)
