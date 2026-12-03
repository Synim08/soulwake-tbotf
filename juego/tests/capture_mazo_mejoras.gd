extends SceneTree
## Remolino y Temblor del mazo en la vista 3D: el arrastre y las grietas que se quedan.
## Uso (con ventana, no headless): Godot --path juego --script res://tests/capture_mazo_mejoras.gd

const Campaign = preload("res://realtime/campaign.tscn")
const Store = preload("res://realtime/expedition_store.gd")

class ScratchStore extends Store:
	func path() -> String:
		return "user://soulwake_mazo_mejoras_capture_%d.json" % OS.get_process_id()

var store := ScratchStore.new()
var campaign


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var seeded := Store.fresh()
	seeded.forge = true
	seeded.mace = true
	seeded.weapon = "mace"
	store.write(seeded)
	campaign = Campaign.instantiate()
	campaign.store = store
	root.add_child(campaign)
	campaign.layout_rng.seed = 23047
	campaign.depart()
	var route = campaign.route
	var salida := ProjectSettings.globalize_path("res://../capturas/efectos/")
	route.zone = route.Zones.FOREST
	route._configure_zone()
	route.combat.invulnerable = 999.0  # solo para la captura
	route.player = Vector2(420, 360)
	route.aim = Vector2(1, -0.35).normalized()
	route.run_progress.choices = [route.Upgrade.TREMOR, route.Upgrade.WHIRL]
	await create_timer(1.2).timeout
	for index in route.enemies.size():  # un corro en el borde del área, para ver el remolino
		route.enemies[index].position = route.player + Vector2.RIGHT.rotated(TAU * index / route.enemies.size()) * 100.0
	route.combat.stamina = route.combat.STAMINA_MAX
	Input.action_press("heavy")
	route.arma._begin_mace_charge()
	await create_timer(0.85).timeout
	Input.action_release("heavy")
	for foto in [["mazo-remolino.png", 0.35], ["mazo-temblor-1s.png", 1.0], ["mazo-temblor-2s.png", 1.2]]:
		await create_timer(foto[1]).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(salida + foto[0])
	print("capturas en ", salida)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(store.path()))
	quit()

