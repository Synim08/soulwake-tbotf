extends SceneTree
## Capturas de los impactos (D35): borrón de tinta, confeti de papel y negativo de papel.
## Uso (con ventana, no headless): Godot --path juego --script res://tests/capture_impactos.gd

const Campaign = preload("res://realtime/campaign.tscn")
const Store = preload("res://realtime/expedition_store.gd")

class ScratchStore extends Store:
	func path() -> String:
		return "user://soulwake_impactos_capture_%d.json" % OS.get_process_id()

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
	var index := -1
	for i in route.enemies.size():
		if route._enemy_available(i):
			index = i
			break
	var objetivo: Vector2 = route.enemies[index].position
	route.player = objetivo - Vector2(56, 0)
	await create_timer(1.2).timeout
	for golpe in [["impacto-ligero", false], ["impacto-pesado", true]]:
		route.enemies[index].hp = 999
		route.enemies[index].position = objetivo
		route.player = objetivo - Vector2(56, 0)
		route.attack_direction = Vector2.RIGHT
		route.attack_heavy = golpe[1]
		route._resolve_attack()
		for n in 3:
			await _foto(salida + "%s-%d.png" % [golpe[0], n], 0.05)
		await create_timer(1.0).timeout
	DirAccess.remove_absolute(ProjectSettings.globalize_path(store.path()))
	quit()


func _foto(ruta: String, espera: float) -> void:
	await create_timer(espera).timeout
	if campaign.route and campaign.route.paused:
		campaign.route._toggle_pause()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ruta)
