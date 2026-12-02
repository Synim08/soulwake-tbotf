extends SceneTree
## Secuencia de la tinta que inunda (realtime/tinta_transicion.gd): del pueblo a la expedición y
## de vuelta. Uso (con ventana, no headless): Godot --path juego --script res://tests/capture_tinta.gd

const Campaign = preload("res://realtime/campaign.tscn")
const Store = preload("res://realtime/expedition_store.gd")

class ScratchStore extends Store:
	func path() -> String:
		return "user://soulwake_tinta_capture_%d.json" % OS.get_process_id()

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
	campaign.depart_button.pressed.emit()
	await _secuencia(salida + "tinta-salida.png")
	await create_timer(1.0).timeout
	campaign._con_tinta(campaign._return_to_village)
	await _secuencia(salida + "tinta-vuelta.png")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(store.path()))
	quit()


## Una foto cada 4 cuadros dibujados (no por tiempo: así se ve si la animación salta pasos en el
## cuadro largo en que se monta la escena nueva), en una tira de 6 × 4. Anota los cuadros largos.
func _secuencia(ruta: String) -> void:
	var fotos: Array[Image] = []
	var largos := []
	var antes := Time.get_ticks_usec()
	for cuadro in 96:
		await RenderingServer.frame_post_draw
		var ahora := Time.get_ticks_usec()
		if ahora - antes > 40000:
			largos.append("#%d=%dms" % [cuadro, (ahora - antes) / 1000])
		antes = ahora
		if cuadro % 4 == 0:
			var foto := root.get_texture().get_image()
			foto.resize(foto.get_width() / 4, foto.get_height() / 4)
			fotos.append(foto)
	var w := fotos[0].get_width()
	var h := fotos[0].get_height()
	var tira := Image.create(w * 6, h * 4, false, fotos[0].get_format())
	for i in fotos.size():
		tira.blit_rect(fotos[i], Rect2i(0, 0, w, h), Vector2i((i % 6) * w, (i / 6) * h))
	tira.save_png(ruta)
	print("captura: ", ruta, "  cuadros largos: ", largos)
