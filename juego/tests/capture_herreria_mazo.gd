extends SceneTree
## La pestaña Mazo de la herrería: bloqueada, forjada y con una runa puesta.
## Uso (con ventana, no headless): Godot --path juego --script res://tests/capture_herreria_mazo.gd

const Campaign = preload("res://realtime/campaign.tscn")
const Store = preload("res://realtime/expedition_store.gd")

class ScratchStore extends Store:
	func path() -> String:
		return "user://soulwake_herreria_mazo_capture_%d.json" % OS.get_process_id()

var store := ScratchStore.new()
var campaign


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var seeded := Store.fresh()
	seeded.bank = 30
	seeded.bank_ore = 9
	seeded.bank_essences = {"fire": 12, "water": 0, "wind": 0}
	seeded.forge = true
	seeded.addons = ["water"]
	seeded.weapon_addons = ["water"]
	store.write(seeded)
	campaign = Campaign.instantiate()
	campaign.store = store
	root.add_child(campaign)
	var salida := ProjectSettings.globalize_path("res://../capturas/efectos/")
	await create_timer(1.5).timeout
	campaign._open_forge()
	await create_timer(0.6).timeout
	campaign.set_forge_tab("mace")
	await _secuencia(salida + "herreria-pestana.png", 2)
	await _foto(salida + "herreria-mazo-bloqueado.png")
	campaign._press_unlock_mace()
	await _secuencia(salida + "herreria-forjar-mazo.png", 13)
	campaign._select_addon("fire")
	campaign._press_addon("fire")  # fabrica
	await _secuencia(salida + "herreria-fabricar.png", 2)
	campaign._press_addon("fire")  # pone
	await create_timer(0.8).timeout
	await _foto(salida + "herreria-mazo.png")
	print("capturas en ", salida)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(store.path()))
	quit()


func _foto(ruta: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ruta)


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
