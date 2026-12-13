extends SceneTree
## Guardián en la vista 3D: el aro de tinta mientras bloquea, y el ayuntamiento con él elegido.
## Uso (con ventana): Godot --path juego -s tests/capture_guardian.gd

const Campaign = preload("res://realtime/campaign.tscn")
const Store = preload("res://realtime/expedition_store.gd")

class ScratchStore extends Store:
	func path() -> String:
		return "user://soulwake_guardian_capture_%d.json" % OS.get_process_id()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var campaign = Campaign.instantiate()
	campaign.store = ScratchStore.new()
	root.add_child(campaign)
	var salida := ProjectSettings.globalize_path("res://../capturas/efectos/")
	campaign.select_style("guardian")
	await create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(salida + "guardian-pueblo.png")
	campaign._open_hall()
	await create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(salida + "ayuntamiento-menu.png")
	campaign._close_hall()
	campaign.layout_rng.seed = 23047
	campaign.depart()
	var route = campaign.route
	route.combat.invulnerable = 999.0
	await create_timer(3.0).timeout
	route.set_physics_process(false)
	route.player = Vector2(470, 360)
	for k in 10:
		route.guarding = true
		route.guard_visual_time = route.GUARD_RAISE_TIME
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(salida + "guardian-aro.png")
	route.guarding = false
	route.guardian_style = false
	route.berserker_style = true
	for ira in [15.0, 45.0, 75.0, 100.0]:
		route.rage = ira
		route._sync()
		await create_timer(0.7).timeout  # la luz crece hasta su nivel
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(salida + "berserker-ira-%d.png" % int(ira))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(campaign.store.path()))
	quit()
