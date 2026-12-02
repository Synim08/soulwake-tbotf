extends SceneTree
const Campaign = preload("res://realtime/campaign.tscn")
const Store = preload("res://realtime/expedition_store.gd")
class ScratchStore extends Store:
	func path() -> String:
		return "user://soulwake_foto_menus_%d.json" % OS.get_process_id()
var c
func _initialize() -> void:
	call_deferred("_run")
func _foto(n: String, t: float) -> void:
	await create_timer(t).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../capturas/vista-3d/" + n))
func _run() -> void:
	c = Campaign.instantiate()
	c.store = ScratchStore.new()
	root.add_child(c)
	await create_timer(1.0).timeout
	c._open_botica()
	await _foto("menu-botica.png", 0.6)
	c._close_botica()
	c.depart()  # sin la tinta: la captura necesita la ruta ya
	var r = c.route
	r.combat.invulnerable = 999.0
	await create_timer(1.5).timeout
	r._toggle_pause()
	await _foto("menu-pausa.png", 0.6)
	r._toggle_pause()
	r.upgrade_offer = r.Upgrade.LEGACY_OFFER
	for i in r._sendero_first_enemy():
		pass
	r.spring_open = true
	r._sync()
	await _foto("menu-fuente.png", 0.6)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(c.store.path()))
	quit()
