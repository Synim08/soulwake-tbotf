extends SceneTree
## Capturas del pulso de maná, el botín y los escupitajos (D35).
## Uso (con ventana, no headless): Godot --path juego --script res://tests/capture_pulso.gd

const Campaign = preload("res://realtime/campaign.tscn")
const Store = preload("res://realtime/expedition_store.gd")

class ScratchStore extends Store:
	func path() -> String:
		return "user://soulwake_pulso_capture_%d.json" % OS.get_process_id()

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
	route.combat.invulnerable = 999.0  # solo para la captura
	await create_timer(1.0).timeout
	route.combat.mana = route.combat.MANA_MAX
	route.aim = Vector2(1, -0.2).normalized()
	route._start_pulse()
	for n in 6:
		await _foto(salida + "pulso-%d.png" % n, 0.06)
	# botín: derrotar un enemigo deja su ficha
	for i in route.enemies.size():
		if route._enemy_available(i):
			route.enemies[i].hp = 1
			route.player = route.enemies[i].position - Vector2(56, 0)
			route.attack_direction = Vector2.RIGHT
			route.attack_heavy = false
			route._resolve_attack()
			route.player += Vector2(-120, 40)
			break
	await _foto(salida + "botin-0.png", 0.6)
	await _foto(salida + "botin-1.png", 0.4)
	# escupitajos: el escupidor dispara hacia Caelan
	for n in 8:
		await _foto(salida + "escupitajo-%d.png" % n, 0.25)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(store.path()))
	quit()


func _foto(ruta: String, espera: float) -> void:
	await create_timer(espera).timeout
	if campaign.route and campaign.route.paused:
		campaign.route._toggle_pause()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ruta)
