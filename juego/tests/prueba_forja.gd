extends Node
## Banco de pruebas de la forja de armas nuevas: abre la herrería en la pestaña Mazo, sin forjar.
## Abre tests/prueba_forja.tscn y pulsa F6. Teclas:
##   F  forja el mazo (lo mismo que el botón Forjar)
##   R  reinicia: el mazo vuelve a estar sin forjar, listo para repetir
##   T  cámara lenta (×0,25) sí/no

const Campaign = preload("res://realtime/campaign.tscn")
const Store = preload("res://realtime/expedition_store.gd")

class ScratchStore extends Store:
	func path() -> String:
		return "user://soulwake_prueba_forja.json"  # no toca el guardado real

var store := ScratchStore.new()
var campaign: Node


func _ready() -> void:
	_reset()


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_F:
			campaign._press_unlock_mace()
		KEY_R:
			_reset()
		KEY_T:
			Engine.time_scale = 1.0 if Engine.time_scale < 1.0 else 0.25


func _reset() -> void:
	var seeded := Store.fresh()
	seeded.bank = 30
	seeded.bank_ore = 99
	seeded.bank_essences = {"fire": 99, "water": 99, "wind": 99}
	seeded.forge = true
	store.write(seeded)
	if is_instance_valid(campaign):
		campaign.queue_free()
		await get_tree().process_frame
	campaign = Campaign.instantiate()
	campaign.store = store
	add_child(campaign)
	await get_tree().create_timer(1.0, true, false, true).timeout
	campaign._open_forge()
	await get_tree().create_timer(0.5, true, false, true).timeout
	campaign.set_forge_tab("mace")


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	DirAccess.remove_absolute(ProjectSettings.globalize_path(store.path()))
