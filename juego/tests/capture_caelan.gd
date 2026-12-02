extends SceneTree
## Capturas de los efectos de Caelan (D35): daño, poción y caída.
## Uso (con ventana, no headless): Godot --path juego --script res://tests/capture_caelan.gd

const Campaign = preload("res://realtime/campaign.tscn")
const Store = preload("res://realtime/expedition_store.gd")

class ScratchStore extends Store:
	func path() -> String:
		return "user://soulwake_caelan_capture_%d.json" % OS.get_process_id()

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
	route.player = Vector2(420, 360)
	for i in route.enemies.size():  # que nadie moleste durante la captura
		if route._enemy_in_zone(i):
			route.combat.defeated.append(i)
	await create_timer(1.2).timeout
	route._apply_enemy_hit(route.player + Vector2(30, 0), Vector2.RIGHT, 6, 0.0)
	for n in 3:
		await _foto(salida + "caelan-dano-%d.png" % n, 0.08 if n == 0 else 0.25)
	await create_timer(1.0).timeout
	route.combat.drink()
	for n in 3:
		await _foto(salida + "caelan-pocion-%d.png" % n, 0.15)
	await create_timer(1.2).timeout
	route.combat.invulnerable = 0.0
	route._apply_enemy_hit(route.player + Vector2(30, 0), Vector2.RIGHT, 999, 0.0)
	for n in 3:
		await _foto(salida + "caelan-caida-%d.png" % n, 0.15)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(store.path()))
	quit()


func _foto(ruta: String, espera: float) -> void:
	await create_timer(espera).timeout
	if campaign.route and campaign.route.paused:
		campaign.route._toggle_pause()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ruta)
