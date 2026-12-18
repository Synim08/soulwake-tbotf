extends SceneTree
## Bosque de prueba: los carteles del pueblo y el menú de mejoras con huecos libres y llenos.
## Uso (con ventana, no headless): Godot --path juego --script res://tests/capture_huecos.gd

const Campaign = preload("res://realtime/campaign.tscn")
const Store = preload("res://realtime/expedition_store.gd")

class ScratchStore extends Store:
	func path() -> String:
		return "user://soulwake_huecos_capture_%d.json" % OS.get_process_id()

var salida := ProjectSettings.globalize_path("res://../capturas/efectos/")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var campaign = Campaign.instantiate()
	campaign.store = ScratchStore.new()
	campaign.forest_test_visible = true
	root.add_child(campaign)
	campaign.pueblo.at = Vector2(690, 610)
	await _foto("huecos-carteles")
	campaign.layout_rng.seed = 5
	campaign.start_forest_test(4)
	await _foto("huecos-nuevas")
	var arena = campaign.route
	while arena.run_progress.choices.size() < 5:
		arena.choose_upgrade(arena._current_upgrade_offer()[0])
	await _foto("huecos-rangos")
	arena.run_progress.ranks[arena._current_upgrade_offer()[0]] = 2
	arena._sync()
	arena.reroll_offer()
	await _foto("huecos-cambiadas")
	while arena.upgrade_pending():
		arena.choose_upgrade(arena._current_upgrade_offer()[0])
	arena.player = arena.OBLIVION_POINT + Vector2(34, 10)
	await _foto("huecos-juego")
	arena.run_progress.choices = [arena.Upgrade.TIDE_WALL, arena.Upgrade.GUARD_WAVE, arena.Upgrade.FROST_SHIELD, arena.Upgrade.GUARD_EMBERS, arena.Upgrade.EMBER_PULSE, arena.Upgrade.BARK, arena.Upgrade.LIGHT_EDGE, arena.Upgrade.QUICK_STEP]
	arena.run_progress.ranks = {}
	for id: String in arena.run_progress.choices:
		arena.run_progress.ranks[id] = 3
	arena._open_altar()
	await _foto("huecos-altar")
	arena.pick_forgotten(arena.Upgrade.TIDE_WALL)
	await _foto("huecos-olvidar")
	# el altar de la campaña, en el Mirador
	campaign.remove_child(arena)
	arena.queue_free()
	campaign.route = null
	campaign.state.style = "guardian"
	campaign.depart()
	arena = campaign.route
	arena.run_progress = arena.Slots.next_floor(arena.run_progress)
	arena.run_progress.merge({"level": 4, "choices": [arena.Upgrade.BARK], "ranks": {arena.Upgrade.BARK: 3}}, true)
	arena.run_upgrade = arena.Upgrade.IMPULSE
	for index in [0, 1, arena._lookout_watch_index()]:
		arena.combat.mark_defeated(index, arena.enemies.size(), false)
	arena.combat.defeated.append_array(range(arena._sendero_first_enemy(), arena._sendero_first_enemy() + 7))
	arena.zone = arena.Zones.LOOKOUT
	arena._configure_zone()
	arena.quiet_time = arena.COMBAT_END_DELAY
	arena.player = arena.Zones.LOOKOUT_ALTAR + Vector2(34, 10)
	arena._sync()
	await _foto("huecos-mirador")
	quit()


func _foto(nombre: String) -> void:
	await create_timer(1.2).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(salida + nombre + ".png")
