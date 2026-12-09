extends SceneTree
## El mazo en la vista 3D: carga completa y golpe, y el límite con el golpe automático.
## Uso (con ventana, no headless): Godot --path juego --script res://tests/capture_mazo.gd

const Campaign = preload("res://realtime/campaign.tscn")
const Store = preload("res://realtime/expedition_store.gd")

class ScratchStore extends Store:
	func path() -> String:
		return "user://soulwake_mazo_capture_%d.json" % OS.get_process_id()

var store := ScratchStore.new()
var campaign


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var seeded := Store.fresh()
	seeded.forge = true
	seeded.mace = true
	seeded.weapon = "mace"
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
	# Carga completa y soltar.
	route.combat.stamina = route.combat.STAMINA_MAX
	Input.action_press("heavy")
	route.arma._begin_mace_charge()
	create_timer(0.85).timeout.connect(func() -> void: Input.action_release("heavy"))
	await _secuencia(salida + "mazo-carga.png", 4)
	await create_timer(0.6).timeout
	# Sin soltar: tiembla en el límite y el golpe sale solo.
	route.combat.stamina = route.combat.STAMINA_MAX
	Input.action_press("heavy")
	route.arma._begin_mace_charge()
	await create_timer(1.1).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(salida + "mazo-limite-foto.png")
	await _secuencia(salida + "mazo-limite.png", 2)
	Input.action_release("heavy")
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
