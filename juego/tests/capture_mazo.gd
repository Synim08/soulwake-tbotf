extends SceneTree
## El mazo a dos manos en la vista 3D: mazazo, barrido y pesado cargado, a la derecha y de frente, en tiras de 5 × 4.
## Uso (con ventana, no headless): Godot --path juego -s res://tests/capture_mazo.gd

const Campaign = preload("res://realtime/campaign.tscn")
const Store = preload("res://realtime/expedition_store.gd")

class ScratchStore extends Store:
	func path() -> String:
		return "user://soulwake_mazo_capture_%d.json" % OS.get_process_id()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var campaign = Campaign.instantiate()
	campaign.store = ScratchStore.new()
	root.add_child(campaign)
	campaign.select_style("guardian")
	campaign.layout_rng.seed = 23047
	campaign.depart()
	var route = campaign.route
	var salida := ProjectSettings.globalize_path("res://../capturas/efectos/")
	await create_timer(0.5).timeout
	route.pad_aim = true
	route.weapon = "mace"
	for lado: Vector2 in [Vector2.RIGHT, Vector2.DOWN]:
		var nombre := "derecha" if lado == Vector2.RIGHT else "frente"
		route.player = Vector2(420, 380)
		route.aim = lado
		for index in route.enemies.size():
			route.enemies[index].hp = 300
			route._stun_enemy(index, 60.0)
			route.enemies[index].position = route.player + lado * 75.0 if index == 0 else Vector2(80 + 40 * index, 80)
		route.combat.hp = route.combat.max_hp()
		await create_timer(0.6).timeout
		route.combat.stamina = route.combat.STAMINA_MAX
		route._start_attack(false)
		await _secuencia(salida + "mazo-mazazo-%s.png" % nombre, 3)
		route.combat.stamina = route.combat.STAMINA_MAX
		route._start_attack(false, true)
		await _secuencia(salida + "mazo-barrido-%s.png" % nombre, 3)
		route.combat.stamina = route.combat.STAMINA_MAX
		route.attack_charge = 1.0
		route._start_attack(true, false, false, true)
		await _secuencia(salida + "mazo-pesado-%s.png" % nombre, 3)
		await create_timer(0.4).timeout
	DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.store.path()))
	quit()

## 20 fotos, una cada `paso` cuadros dibujados, en una tira de 5 × 4.
func _secuencia(ruta: String, paso: int) -> void:
	var fotos: Array[Image] = []
	for cuadro in 20 * paso:
		await RenderingServer.frame_post_draw
		if cuadro % paso == 0:
			var foto := root.get_texture().get_image()
			foto = foto.get_region(Rect2i(foto.get_width() * 3 / 8, foto.get_height() * 3 / 10, foto.get_width() / 4, foto.get_height() / 3))
			fotos.append(foto)
	var w := fotos[0].get_width()
	var h := fotos[0].get_height()
	var tira := Image.create(w * 5, h * 4, false, fotos[0].get_format())
	for i in fotos.size():
		tira.blit_rect(fotos[i], Rect2i(0, 0, w, h), Vector2i((i % 5) * w, (i / 5) * h))
	tira.save_png(ruta)
