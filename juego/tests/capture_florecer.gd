extends SceneTree
## Capturas de la muerte que florece (D35) en el Claro: el golpe, la caída, la mancha y el jardín.
## Uso (con ventana, no headless): Godot --path juego --script res://tests/capture_florecer.gd

const Campaign = preload("res://realtime/campaign.tscn")
const Store = preload("res://realtime/expedition_store.gd")

class ScratchStore extends Store:
	func path() -> String:
		return "user://soulwake_florecer_capture_%d.json" % OS.get_process_id()

var store := ScratchStore.new()
var campaign


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	campaign = Campaign.instantiate()
	campaign.store = store
	root.add_child(campaign)
	campaign.layout_rng.seed = 23047
	campaign.depart()  # sin la tinta: la captura necesita la ruta ya
	var route = campaign.route
	var salida := ProjectSettings.globalize_path("res://../capturas/efectos/")
	DirAccess.make_dir_recursive_absolute(salida)
	route.zone = route.Zones.FOREST
	route._configure_zone()
	route.combat.invulnerable = 999.0  # solo para la captura
	var index := -1
	for i in route.enemies.size():
		if route._enemy_available(i):
			index = i
			break
	assert(index >= 0, "No hay enemigos en el Claro")
	var objetivo: Vector2 = route.enemies[index].position
	route.player = objetivo - Vector2(56, 0)
	await create_timer(1.5).timeout
	route.enemies[index].hp = 1
	route.player = objetivo - Vector2(56, 0)
	route.enemies[index].position = objetivo
	route.attack_direction = Vector2.RIGHT
	route.attack_heavy = false
	route._resolve_attack()
	assert(route.combat.defeated.has(index), "El golpe no derrotó al enemigo")
	route.player = objetivo - Vector2(150, -20)  # apartar a Caelan para ver la caída
	var ya := 0.0
	for foto in [["1-caida.png", 0.16], ["2-plano.png", 0.45], ["3-mancha.png", 0.9], ["4-brote.png", 1.4], ["5-jardin.png", 2.6]]:
		await _foto(salida + foto[0], foto[1] - ya)
		ya = foto[1]
	# al volver a la sala, el jardín sigue en el mismo sitio
	route.zone = route.Zones.CROSSING
	route._configure_zone()
	await create_timer(0.5).timeout
	route.zone = route.Zones.FOREST
	route._configure_zone()
	route.player = objetivo - Vector2(56, 0)
	await _foto(salida + "6-al-volver.png", 1.2)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(store.path()))
	quit()


func _foto(ruta: String, espera: float) -> void:
	await create_timer(espera).timeout
	if campaign.route and campaign.route.paused:  # la ventana pierde el foco y el juego se pausa solo
		campaign.route._toggle_pause()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ruta)
	print("captura: ", ruta)
