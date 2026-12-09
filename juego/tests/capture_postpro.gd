extends SceneTree
## Capturas para comparar el postprocesado del diorama (prueba/postpro-diorama).
## Uso (con ventana, no headless): Godot --path juego --script res://tests/capture_postpro.gd -- <etiqueta>

const Campaign = preload("res://realtime/campaign.tscn")
const Store = preload("res://realtime/expedition_store.gd")

class ScratchStore extends Store:
	func path() -> String:
		return "user://soulwake_postpro_capture_%d.json" % OS.get_process_id()

var store := ScratchStore.new()
var campaign


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var etiqueta: String = args[0] if args.size() > 0 else "prueba"
	campaign = Campaign.instantiate()
	campaign.store = store
	root.add_child(campaign)
	campaign.layout_rng.seed = 23047
	campaign.depart()
	var route = campaign.route
	var salida := ProjectSettings.globalize_path("res://../capturas/postpro/")
	DirAccess.make_dir_recursive_absolute(salida)
	route.combat.invulnerable = 999.0
	for sala in [["claro", route.Zones.FOREST], ["arboleda", route.Zones.GROVE], ["ribera", route.Zones.RIVER]]:
		route.zone = sala[1]
		route._configure_zone()
		route.player = Vector2(420, 360)
		for i in route.enemies.size():
			if route._enemy_in_zone(i):
				route.combat.defeated.append(i)
		await _foto(salida + "%s-%s.png" % [etiqueta, sala[0]], 2.5)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(store.path()))
	quit()


func _foto(ruta: String, espera: float) -> void:
	await create_timer(espera).timeout
	if campaign.route and campaign.route.paused:
		campaign.route._toggle_pause()
		await create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ruta)
	print("captura: ", ruta)
