extends SceneTree
## La lanza en la vista 3D: tres estocadas encadenadas y el pesado con el salto atrás.
## Uso (con ventana, no headless): Godot --path juego --script res://tests/capture_lanza.gd

const Campaign = preload("res://realtime/campaign.tscn")
const Store = preload("res://realtime/expedition_store.gd")

class ScratchStore extends Store:
	func path() -> String:
		return "user://soulwake_lanza_capture_%d.json" % OS.get_process_id()

var store := ScratchStore.new()
var campaign


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var seeded := Store.fresh()
	seeded.forge = true
	seeded.spear = true
	seeded.weapon = "spear"
	store.write(seeded)
	campaign = Campaign.instantiate()
	campaign.store = store
	root.add_child(campaign)
	campaign.layout_rng.seed = 23047
	campaign.depart()
	var route = campaign.route
	var salida := ProjectSettings.globalize_path("res://../capturas/efectos/")
	route.zone = route.Zones.FOREST
	route._configure_zone()
	route.combat.invulnerable = 999.0  # solo para la captura
	route.player = Vector2(420, 360)
	route.aim = Vector2(1, -0.35).normalized()
	await create_timer(1.2).timeout
	# Tres estocadas: cada pulsación en la ventana final encadena la siguiente.
	route.combat.stamina = route.combat.STAMINA_MAX
	route._start_attack(false)
	for k in 2:
		create_timer(0.17 + 0.25 * k).timeout.connect(func() -> void:
			route.pending_attack = "light"
			route.pending_time = route.INPUT_BUFFER)
	await _secuencia(salida + "lanza-estocadas.png", 2)
	await create_timer(0.6).timeout
	# El pesado: barrido corto y salto atrás.
	route.combat.stamina = route.combat.STAMINA_MAX
	route._start_attack(true)
	await create_timer(0.36).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(salida + "lanza-salto-foto.png")
	await _secuencia(salida + "lanza-pesado.png", 2)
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
			foto.resize(foto.get_width() / 3, foto.get_height() / 3)
			fotos.append(foto)
	var w := fotos[0].get_width()
	var h := fotos[0].get_height()
	var tira := Image.create(w * 5, h * 4, false, fotos[0].get_format())
	for i in fotos.size():
		tira.blit_rect(fotos[i], Rect2i(0, 0, w, h), Vector2i((i % 5) * w, (i / 5) * h))
	tira.save_png(ruta)
