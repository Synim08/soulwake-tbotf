extends SceneTree
## Capturas de la vista diorama 3D (D34) frente a la 2D en el Claro del Sendero.
## Uso (con ventana, no headless): Godot --path juego --script res://tests/capture_vista_3d.gd

const Campaign = preload("res://realtime/campaign.tscn")
const Store = preload("res://realtime/expedition_store.gd")

class ScratchStore extends Store:
	func path() -> String:
		return "user://soulwake_vista_3d_capture_%d.json" % OS.get_process_id()

var store := ScratchStore.new()
var campaign


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	campaign = Campaign.instantiate()
	campaign.store = store
	root.add_child(campaign)
	campaign.layout_rng.seed = 23047
	campaign.depart_button.pressed.emit()
	var route = campaign.route
	var salida := ProjectSettings.globalize_path("res://../capturas/vista-3d/")
	DirAccess.make_dir_recursive_absolute(salida)
	route.player = Vector2(80, 520)  # esquina inferior izquierda: comprobar que entra en cuadro
	await _foto(salida + "1-entrada-3d.png", 1.5)
	# el ratón apunta al suelo 3D: ida y vuelta entre arena y pantalla
	for punto in [Vector2(300, 250), Vector2(900, 480), route.player]:
		var vuelta: Vector2 = route.vista.ground_point(route.vista.camara.unproject_position(route.vista.a_3d(punto)))
		assert(vuelta.distance_to(punto) < 1.0, "ground_point no invierte la proyección: %s -> %s" % [punto, vuelta])
	print("ratón sobre el suelo 3D: ida y vuelta correcta")
	route.zone = route.Zones.FOREST  # como en las pruebas: entrar directamente en el Claro
	route._configure_zone()
	route.player = Vector2(420, 360)
	route.combat.invulnerable = 999.0  # solo para la captura: que Caelan no caiga mientras se espera
	await _foto(salida + "2-claro-3d.png", 2.2)
	await _foto(salida + "3-claro-3d-combate.png", 1.6)
	# golpes: el arma y la estela con volumen, en plena barrida
	for golpe in [["5-ligero-3d.png", false, 0.16], ["6-pesado-3d.png", true, 0.34]]:
		route.combat.stamina = route.combat.STAMINA_MAX
		route.aim = Vector2(1, -0.35).normalized()
		route._start_attack(golpe[1])
		await _foto(salida + golpe[0], golpe[2])
		await create_timer(0.8).timeout
	route.set_vista_3d(false)
	await _foto(salida + "4-claro-2d.png", 0.3)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(store.path()))
	quit()


func _foto(ruta: String, espera: float) -> void:
	await create_timer(espera).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ruta)
	print("captura: ", ruta)
