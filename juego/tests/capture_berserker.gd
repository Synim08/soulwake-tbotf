extends SceneTree
## Los tres ataques de Espacio del Berserker en la vista 3D, cada uno en una tira de 5 × 4, y las puntas de la lanza al arrancarlas.
## Uso (con ventana, no headless): Godot --path juego -s res://tests/capture_berserker.gd

const Campaign = preload("res://realtime/campaign.tscn")
const Store = preload("res://realtime/expedition_store.gd")

class ScratchStore extends Store:
	func path() -> String:
		return "user://soulwake_berserker_capture_%d.json" % OS.get_process_id()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var campaign = Campaign.instantiate()
	campaign.store = ScratchStore.new()
	root.add_child(campaign)
	campaign.select_style("berserker")
	campaign.layout_rng.seed = 23047
	campaign.depart()
	var route = campaign.route
	var salida := ProjectSettings.globalize_path("res://../capturas/efectos/")
	await create_timer(0.5).timeout
	route.pad_aim = true  # sin mando, el apuntado se queda quieto: no sigue al ratón de verdad
	for id: String in ["sword", "mace", "spear"]:
		route.weapon = id
		route.player = Vector2(420, 420)
		route.aim = Vector2.RIGHT
		for index in 2:
			route.enemies[index].hp = 100
			route._stun_enemy(index, 9.0)  # quietos, para ver el ataque
			route.enemies[index].position = route.player + [Vector2(70, 0), Vector2(-60, 15)][index] if id == "sword" else route.player + Vector2(70 + 60 * index, 8 * index)
		await create_timer(0.8).timeout
		route.rage = route.RAGE_MAX
		route._queue_attack("fury")
		await _secuencia(salida + "berserker-%s.png" % id, 3)
		if id == "spear":  # las puntas que han dejado, y el pesado que las arranca
			while not route.fury.is_empty():
				await process_frame
			await create_timer(0.5).timeout
			root.get_texture().get_image().save_png(salida + "berserker-puntas.png")
			route.combat.stamina = route.combat.STAMINA_MAX
			route._start_attack(true)
			await _secuencia(salida + "berserker-arrancar.png", 2)
		await create_timer(0.6).timeout
	DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.store.path()))
	quit()

## 20 fotos, una cada `paso` cuadros dibujados, en una tira de 5 × 4.
func _secuencia(ruta: String, paso: int) -> void:
	var fotos: Array[Image] = []
	for cuadro in 20 * paso:
		await RenderingServer.frame_post_draw
		if cuadro % paso == 0:
			var foto := root.get_texture().get_image()
			foto = foto.get_region(Rect2i(foto.get_width() / 4, foto.get_height() / 5, foto.get_width() / 2, foto.get_height() / 2))
			foto.resize(foto.get_width() / 2, foto.get_height() / 2)
			fotos.append(foto)
	var w := fotos[0].get_width()
	var h := fotos[0].get_height()
	var tira := Image.create(w * 5, h * 4, false, fotos[0].get_format())
	for i in fotos.size():
		tira.blit_rect(fotos[i], Rect2i(0, 0, w, h), Vector2i((i % 5) * w, (i / 5) * h))
	tira.save_png(ruta)
