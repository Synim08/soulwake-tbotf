extends SceneTree
## Estados y ataques elementales en la vista 3D: gotas de estado, tintes y efectos con volumen.
## Uso (con ventana): Godot --path juego -s tests/capture_elementos.gd

const Campaign = preload("res://realtime/campaign.tscn")
const Store = preload("res://realtime/expedition_store.gd")

class ScratchStore extends Store:
	func path() -> String:
		return "user://soulwake_elementos_capture_%d.json" % OS.get_process_id()


func _initialize() -> void:
	call_deferred("_run")


func _estados(route, a: int, b: int) -> void:
	## Se reponen cada cuadro: la arena los va gastando.
	route.burns[a] = {"stacks": 3, "tick": 0.5, "time": 3.0}
	route.wet_enemies[a] = 4.0
	route.chilled_enemies[b] = {"time": 1.0, "lock": 3.0, "rate": 0.0}
	route.sap_haste[b] = 2.0
	route.player_wet_time = 3.0


func _run() -> void:
	var campaign = Campaign.instantiate()
	campaign.store = ScratchStore.new()
	root.add_child(campaign)
	campaign.layout_rng.seed = 23047
	campaign.depart()
	var route = campaign.route
	var salida := ProjectSettings.globalize_path("res://../capturas/efectos/")
	route.combat.invulnerable = 999.0
	var vivos: Array[int] = []
	for i in route.enemies.size():
		if route._enemy_in_zone(i) and route._enemy_available(i):
			vivos.append(i)
	print("enemigos en sala: ", vivos)
	var a: int = vivos[0]
	var b: int = vivos[1] if vivos.size() > 1 else vivos[0]
	await create_timer(3.0).timeout
	route.set_physics_process(false)  # la escena quieta: que nadie se mueva ni gaste los estados
	route.player = Vector2(470, 360)
	route.enemies[a].position = Vector2(640, 330)
	route.enemies[b].position = Vector2(820, 380)
	for k in 20:
		_estados(route, a, b)
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(salida + "elementos-estados.png")
	# ataques: explosión sobre a, descarga de a a b y vendaval delante de Caelan
	route.fire_blasts.append({"position": route.enemies[a].position, "time": 0.28})
	route.lightning_arcs.append({"from": route.enemies[a].position, "to": route.enemies[b].position, "time": 0.24})
	route.gale_flash = {"position": route.player, "angle": 0.0, "time": 0.24}
	route.fire_water = Vector2(560, 450)  # la salpicadura de un charco
	route.splash_time = 0.3
	for k in 2:
		_estados(route, a, b)
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(salida + "elementos-ataques.png")
	for t in [0.12, 0.3]:  # la llama de tinta crecida y ya apagándose
		await create_timer(t - (0.0 if t == 0.12 else 0.12)).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(salida + "elementos-llama-%d.png" % int(t * 100))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.store.path()))
	quit()
