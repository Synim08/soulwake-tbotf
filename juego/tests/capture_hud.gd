extends SceneTree
## Capturas de la HUD sobre la maqueta: el Claro en combate, con y sin HUD.
## Uso (con ventana, no headless): Godot --path juego --script res://tests/capture_hud.gd

const Campaign = preload("res://realtime/campaign.tscn")
const Store = preload("res://realtime/expedition_store.gd")

class ScratchStore extends Store:
	func path() -> String:
		return "user://soulwake_hud_capture_%d.json" % OS.get_process_id()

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
	var salida := ProjectSettings.globalize_path("res://../capturas/hud-papel/")
	DirAccess.make_dir_recursive_absolute(salida)
	route.combat.invulnerable = 999.0
	route.player = Vector2(1000, 330)  # junto a la salida de la Entrada: su cartel de tinta
	await _foto(salida + "entrada.png", 2.5)
	route.zone = route.Zones.FOREST
	route._configure_zone()
	route.player = Vector2(420, 360)
	route.combat.invulnerable = 999.0  # solo para la captura: que Caelan no caiga mientras se espera
	route.heavy_hint_time = 30.0  # el consejo del golpe pesado, en su cartel
	await _foto(salida + "combate.png", 2.2)
	route.compact_hud.visible = false
	await _foto(salida + "sin-hud.png", 0.2)
	route.compact_hud.visible = true
	route.compact_hud.set_bag_open(true)
	await _foto(salida + "mochila.png", 0.3)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(store.path()))
	quit()


func _foto(ruta: String, espera: float) -> void:
	await create_timer(espera).timeout
	if campaign.route and campaign.route.paused:  # la ventana pierde el foco y el juego se pausa solo
		campaign.route._toggle_pause()
		await create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ruta)
	print("captura: ", ruta)
