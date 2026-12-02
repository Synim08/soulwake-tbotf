extends SceneTree
## Carteles de la sala despejada: las salidas al borde del bosque y lo cercano en el hueco de abajo.
## Uso (con ventana): Godot --path juego -s tests/capture_carteles.gd

const Campaign = preload("res://realtime/campaign.tscn")
const Store = preload("res://realtime/expedition_store.gd")

class ScratchStore extends Store:
	func path() -> String:
		return "user://soulwake_carteles_capture_%d.json" % OS.get_process_id()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var campaign = Campaign.instantiate()
	campaign.store = ScratchStore.new()
	root.add_child(campaign)
	campaign.layout_rng.seed = 23047
	campaign.depart()
	var route = campaign.route
	var salida := ProjectSettings.globalize_path("res://../capturas/efectos/")
	route.combat.invulnerable = 999.0
	route.ascent_practice = true  # sólo la captura: que la bifurcación pinte sus rótulos sin elegir mejora
	for i in route.enemies.size():
		if route._enemy_in_zone(i):
			route.combat.defeated.append(i)
	route.player = Vector2(640, 470)
	await create_timer(4.0).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(salida + "carteles-borde.png")
	await RenderingServer.frame_post_draw
	print("rótulos: ", route.ground_labels.map(func(r): return [r.text, r.at]))
	var cerca: Vector2 = route.ground_labels[0].at if not route.ground_labels.is_empty() else Vector2(900, 330)
	route.player = cerca + Vector2(0, 30)
	await create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(salida + "carteles-cerca.png")
	print("rótulos: ", route.ground_labels.map(func(r): return [r.text, r.at]))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.store.path()))
	quit()
