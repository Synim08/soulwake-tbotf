extends SceneTree
## El menú de la herrería y su coreografía: entrada, poner un añadido y templar.
## Uso (con ventana, no headless): Godot --path juego --script res://tests/capture_herreria.gd

const Campaign = preload("res://realtime/campaign.tscn")
const Store = preload("res://realtime/expedition_store.gd")

class ScratchStore extends Store:
	func path() -> String:
		return "user://soulwake_herreria_capture_%d.json" % OS.get_process_id()

var store := ScratchStore.new()
var campaign


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var seeded := Store.fresh()
	seeded.bank = 30
	seeded.bank_ore = 9
	seeded.bank_essences = {"fire": 4, "water": 12, "wind": 0}
	seeded.forge = true
	seeded.slots = 2
	seeded.addons = ["water", "edge", "wind"]
	seeded.weapon_addons = ["water", "edge"]
	store.write(seeded)
	campaign = Campaign.instantiate()
	campaign.store = store
	root.add_child(campaign)
	var salida := ProjectSettings.globalize_path("res://../capturas/efectos/")
	await create_timer(1.5).timeout
	campaign._open_forge()
	await _secuencia(salida + "herreria-entrada.png", 3)
	await create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(salida + "herreria-menu.png")
	campaign._press_temper()
	await _secuencia(salida + "herreria-templar.png", 2)
	campaign._select_addon("wind")
	campaign._press_addon("wind")
	await _secuencia(salida + "herreria-runa.png", 1)
	await create_timer(0.3).timeout
	campaign._press_addon("water")
	await _secuencia(salida + "herreria-quitar.png", 1)
	campaign._close_forge()
	await _secuencia(salida + "herreria-salida.png", 1)
	print("capturas en ", salida)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(store.path()))
	quit()


## 20 fotos, una cada `paso` cuadros dibujados, en una tira de 5 × 4.
func _secuencia(ruta: String, paso: int) -> void:
	var fotos: Array[Image] = []
	for cuadro in 20 * paso:
		await RenderingServer.frame_post_draw
		if cuadro % paso == 0:
			var foto := root.get_texture().get_image()
			foto.resize(foto.get_width() / 4, foto.get_height() / 4)
			fotos.append(foto)
	var w := fotos[0].get_width()
	var h := fotos[0].get_height()
	var tira := Image.create(w * 5, h * 4, false, fotos[0].get_format())
	for i in fotos.size():
		tira.blit_rect(fotos[i], Rect2i(0, 0, w, h), Vector2i((i % 5) * w, (i / 5) * h))
	tira.save_png(ruta)
