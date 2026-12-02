extends SceneTree
## Capturas de la estela de la espada como pincelada (D35), ligera y pesada.
## Uso (con ventana, no headless): Godot --path juego --script res://tests/capture_pincelada.gd

const Campaign = preload("res://realtime/campaign.tscn")
const Store = preload("res://realtime/expedition_store.gd")

class ScratchStore extends Store:
	func path() -> String:
		return "user://soulwake_pincelada_capture_%d.json" % OS.get_process_id()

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
	route.zone = route.Zones.FOREST
	route._configure_zone()
	route.combat.invulnerable = 999.0  # solo para la captura
	route.player = Vector2(420, 360)
	await create_timer(1.2).timeout
	for golpe in [["pincel-ligero", false, [0.03, 0.055, 0.08]], ["pincel-pesado", true, [0.16, 0.24, 0.3]]]:
		route.combat.stamina = route.combat.STAMINA_MAX
		route.aim = Vector2(1, -0.35).normalized()
		route._start_attack(golpe[1])
		var ya := 0.0
		for n in 3:
			await _foto(salida + "%s-%d.png" % [golpe[0], n], golpe[2][n] - ya)
			ya = golpe[2][n]
		await create_timer(0.9).timeout
	DirAccess.remove_absolute(ProjectSettings.globalize_path(store.path()))
	quit()


func _foto(ruta: String, espera: float) -> void:
	await create_timer(espera).timeout
	if campaign.route and campaign.route.paused:
		campaign.route._toggle_pause()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ruta)
