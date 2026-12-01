extends SceneTree
const Campaign = preload("res://realtime/campaign.tscn")
const Store = preload("res://realtime/expedition_store.gd")
class ScratchStore extends Store:
	func path() -> String:
		return "user://soulwake_foto_pueblo_%d.json" % OS.get_process_id()
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var c = Campaign.instantiate()
	c.store = ScratchStore.new()
	root.add_child(c)
	await create_timer(2.0).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../capturas/vista-3d/pueblo.png"))
	quit()
