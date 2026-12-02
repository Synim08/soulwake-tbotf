extends SceneTree
## Capturas de los avisos de suelo en acuarela (D35) y de los rótulos de suelo en la vista 3D.
## Uso (con ventana, no headless): Godot --path juego --script res://tests/capture_avisos.gd

const Campaign = preload("res://realtime/campaign.tscn")
const Store = preload("res://realtime/expedition_store.gd")

class ScratchStore extends Store:
	func path() -> String:
		return "user://soulwake_avisos_capture_%d.json" % OS.get_process_id()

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
	for i in route.enemies.size():  # acercarse al primer slime para que salte
		if route._enemy_available(i):
			route.player = route.enemies[i].position + Vector2(-90, 10)
			break
	for n in 14:
		await _foto(salida + "aviso-%02d.png" % n, 0.12)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(store.path()))
	quit()


func _foto(ruta: String, espera: float) -> void:
	await create_timer(espera).timeout
	if campaign.route and campaign.route.paused:  # la ventana pierde el foco y el juego se pausa solo
		campaign.route._toggle_pause()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ruta)
	print("captura: ", ruta)
