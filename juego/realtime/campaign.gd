extends Control

const Route = preload("res://realtime/exploration.tscn")
const Store = preload("res://realtime/expedition_store.gd")
const Pueblo = preload("res://realtime/pueblo.gd")
const Pueblo3D = preload("res://realtime/pueblo_3d.gd")
const Encuadre = preload("res://realtime/encuadre.gd")
const EstiloTinta = preload("res://hud/estilo_tinta.gd")
const TintaTransicion = preload("res://realtime/tinta_transicion.gd")
const Kits = preload("res://realtime/potion_kit.gd")
const Forge = preload("res://realtime/forge.gd")
const Estilos = preload("res://realtime/estilos.gd")
const EspadaHerreria = preload("res://realtime/espada_herreria.gd")
const Layout = preload("res://realtime/route_layout.gd")
const Upgrade = preload("res://realtime/run_upgrade.gd")
const ForestRoom = preload("res://realtime/forest_room.gd")
const BranchLayout = preload("res://realtime/branch_layout.gd")
const EntryLayout = preload("res://realtime/entry_layout.gd")
const RunProgress = preload("res://realtime/run_progress.gd")
const Slots = preload("res://realtime/run_slots.gd")
const FOREST_LOG := "user://bosque_de_prueba.txt"
const DISPLAY = preload("res://hud/assets/fonts/PixelifySans-Variable.ttf")
const INK := Color("eee4cc")
const GOLD := Color("edca89")
const MUTED := Color("b1beae")

var store: Store
var state: Dictionary = {}
var route
var pueblo: Pueblo  # el pueblo en tiempo real: Caelan, las casas y los carteles
var village: Control
var bank_label: Label
var result_label: Label
var notice_label: Label
var depart_button: Button
var hall_button: Button
var hall_menu: ColorRect
var hall_note: Label
var hall_back: Button
var style_buttons: Dictionary = {}
var forge_tab := "sword"  # pestaña abierta en la herrería: todo el menú trabaja sobre esa arma
var botica_button: Button
var botica_menu: ColorRect
var botica_note: Label
var build_button: Button
var botica_back: Button
var kit_buttons: Dictionary = {}
var forge_button: Button
var forge_menu: ColorRect
var forge_note: Label
var forge_build_button: Button
var temper_button: Button
var forge_back: Button
var addon_buttons: Dictionary = {}
var addon_rows: Dictionary = {}  # id -> {name, status, dot}: las piezas de cada fila del catálogo
var forge_sword: Control
var forge_store: Label
var forge_card_title: Label
var forge_card_text: Label
var forge_selected := "fire"  # el añadido de la ficha
var forge_panel: Panel
var forge_card: Control  # la ficha entera, para darle la vuelta como una carta
var forge_open := false  # el menú sigue a la vista mientras se va, pero ya no bloquea el pueblo
var forge_tween: Tween
var forge_row_x := {}  # id -> posición de reposo de cada fila
var forge_hammer: Tween  # los martillazos en curso
var forge_tabs := {}  # arma -> {button, stroke}: la pestaña activa lleva la pincelada dorada
var unlock_button: Button
var forge_tab_tween: Tween
var forge_sword_rest := Vector2.INF  # dónde descansa el arma; las animaciones la sacan de ahí
var carry_button: Button
var forge_sweeps: Array[ColorRect] = []  # los dos trazos que cruzan la pantalla al abrir y cerrar
var notice := ""
var blocked := false
var returning := false
var slope_test_visible := false
var forest_test_visible := false
## Las Laderas quedan fuera de las expediciones mientras se termina el bosque (D35).
var ascent_in_expeditions := false
var generate_sendero := true
var paired_spitters_enabled := true
var enemy_prototypes_enabled := true
var ice_trial_enabled := true
var weaver_trial_enabled := true
var layout_rng := RandomNumberGenerator.new()
var pueblo_3d: Node3D  # el pueblo como maqueta (D35)
var tinta_en_curso: Node  # la transición de tinta mientras dura
var madera_por_llegar := 0  # la madera traída de la expedición, que vuela al almacén al volver

func _ready() -> void:
	layout_rng.randomize()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_window().title = "Soulwake: The Bloom of the Fallen"
	get_tree().auto_accept_quit = false
	# Scene tests can inject an isolated store. A headless smoke run uses memory.
	if store == null and not OS.get_cmdline_user_args().has("--test-mode"):
		store = Store.new()
	state = store.read() if store != null else {}
	if store != null:
		notice = store.last_error
	if state.is_empty():
		blocked = not notice.is_empty()
		state = Store.fresh()
	slope_test_visible = slope_test_visible or OS.get_cmdline_user_args().has("--test-slope")  # ya no aparece en el editor
	forest_test_visible = forest_test_visible or (OS.has_feature("editor") and not OS.get_cmdline_user_args().has("--test-mode"))
	_build_village()
	_sync_village()
	_mostrar_pueblo_3d(true)

func _mostrar_pueblo_3d(activo: bool) -> void:
	## La maqueta del pueblo existe solo mientras se ve el pueblo: dos entornos 3D a la vez chocarían.
	if OS.get_cmdline_user_args().has("--test-mode"):
		return
	if activo and not is_instance_valid(pueblo_3d):
		pueblo_3d = Pueblo3D.new(pueblo)
		add_child(pueblo_3d)
	elif not activo and is_instance_valid(pueblo_3d):
		pueblo_3d.queue_free()

func _build_village() -> void:
	village = Control.new()
	village.name = "Village"
	add_child(village)
	village.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var skin := Theme.new()
	skin.default_font = DISPLAY  # la letra pixel de la HUD
	skin.default_font_size = 18
	skin.set_color("font_color", "Label", INK)
	skin.set_color("font_color", "Button", INK)
	# paneles y botones son salpicaduras de tinta, como la HUD (hud/estilo_tinta.gd)
	var estados := {"normal": Color.WHITE, "hover": Color(1.5, 1.35, 1.4), "pressed": Color(0.75, 0.75, 0.8), "disabled": Color(0.7, 0.7, 0.7, 0.85)}
	estados["focus"] = Color(1.6, 1.45, 1.5, 0.5)  # el foco aclara la pieza, sin marco
	for tipo in ["Button", "CheckButton"]:  # dentro de un panel: aguada sin filo
		for estado in estados:
			skin.set_stylebox(estado, tipo, EstiloTinta.new(estados[estado], true))
	skin.set_stylebox("panel", "Panel", EstiloTinta.new())
	village.theme = skin

	pueblo = Pueblo.new()
	pueblo.name = "Pueblo"
	pueblo.slope_test_visible = slope_test_visible
	pueblo.forest_test_visible = forest_test_visible
	pueblo.interact.connect(func(target: String):
		if target == "depart":
			_con_tinta(depart)
		elif target == "slope_test":
			_con_tinta(start_slope_test)
		elif target.begins_with("forest_test_"):
			_con_tinta(start_forest_test.bind(int(target.trim_prefix("forest_test_"))))
		elif target == "projects":
			_open_botica()
		elif target == "forge":
			_open_forge()
		elif target == "hall":
			_open_hall())
	village.add_child(pueblo)

	for marco in [Rect2(36, 30, 372, 62), Rect2(816, 32, 300, 38)]:  # el título y el almacén, legibles sobre la maqueta
		var placa := Panel.new()
		placa.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_place(placa, marco)
	var header := _label("Pueblo", 28, GOLD)
	header.add_theme_font_override("font", DISPLAY)
	_place(header, Rect2(48, 30, 340, 36))
	bank_label = _label("", 17, INK)
	bank_label.name = "Bank"
	bank_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_place(bank_label, Rect2(824, 37, 284, 28))
	var instruction := _label("WASD / flechas para caminar · E para interactuar", 13, MUTED)
	_place(instruction, Rect2(48, 66, 360, 20))

	var footer := Panel.new()
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(footer, Rect2(36, 656, 600, 66))
	result_label = _label("", 17, INK)
	_place(result_label, Rect2(48, 660, 576, 24))
	notice_label = _label("", 13, MUTED)
	notice_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_place(notice_label, Rect2(48, 686, 576, 34))
	depart_button = Button.new()
	depart_button.name = "Depart"
	depart_button.pressed.connect(func(): _con_tinta(depart))
	_place(depart_button, Rect2(880, 672, 236, 42))
	botica_button = Button.new()
	botica_button.name = "Apothecary"
	botica_button.text = "Botica de campaña"
	botica_button.pressed.connect(_open_botica)
	_place(botica_button, Rect2(892, 110, 224, 34))
	forge_button = Button.new()
	forge_button.name = "Forge"
	forge_button.text = "Herrería"
	forge_button.pressed.connect(_open_forge)
	_place(forge_button, Rect2(892, 206, 224, 34))  # a la distancia de los otros botones sueltos: las manchas no se pisan
	hall_button = Button.new()
	hall_button.name = "TownHall"
	hall_button.pressed.connect(_open_hall)
	_place(hall_button, Rect2(816, 302, 300, 34))
	for suelto: Control in [botica_button, forge_button, hall_button, depart_button]:  # botones sueltos sobre la maqueta: salpicadura entera
		for estado in estados:
			suelto.add_theme_stylebox_override(estado, EstiloTinta.new(estados[estado]))
	_build_botica_menu()
	_build_forge_menu()
	_build_hall_menu()
	depart_button.grab_focus()

func _build_botica_menu() -> void:
	botica_menu = ColorRect.new()
	botica_menu.color = Color(0.06, 0.05, 0.045, 0.76)
	village.add_child(botica_menu)
	botica_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := Panel.new()
	botica_menu.add_child(panel)
	Encuadre.anclar(panel, Rect2(316, 202, 520, 364))
	var title := _label("Botica de campaña", 34, GOLD)
	title.add_theme_font_override("font", DISPLAY)
	_place_botica(panel, title, Rect2(32, 24, 456, 42))
	botica_note = _label("", 17, MUTED)
	botica_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_place_botica(panel, botica_note, Rect2(32, 78, 456, 55))
	build_button = Button.new()
	build_button.text = "Reconstruir · %d madera" % Kits.BOTICA_COST
	build_button.pressed.connect(rebuild_botica)
	_place_botica(panel, build_button, Rect2(32, 150, 456, 48))
	var index := 0
	for kit: String in Kits.KITS:
		var button := Button.new()
		button.pressed.connect(select_kit.bind(kit))
		_place_botica(panel, button, Rect2(32, 150 + index * 57, 456, 48))
		kit_buttons[kit] = button
		index += 1
	botica_back = Button.new()
	botica_back.text = "Volver al pueblo"
	botica_back.pressed.connect(_close_botica)
	_place_botica(panel, botica_back, Rect2(32, 285, 456, 44))
	botica_menu.hide()

func _build_hall_menu() -> void:
	hall_menu = ColorRect.new()
	hall_menu.color = botica_menu.color
	village.add_child(hall_menu)
	hall_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := Panel.new()
	hall_menu.add_child(panel)
	Encuadre.anclar(panel, Rect2(226, 139, 700, 490))
	var title := _label("Ayuntamiento", 34, GOLD)
	title.add_theme_font_override("font", DISPLAY)
	_place_botica(panel, title, Rect2(32, 24, 636, 42))
	hall_note = _label("", 17, MUTED)
	hall_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_place_botica(panel, hall_note, Rect2(32, 74, 636, 48))
	var index := 0
	for id: String in Estilos.STYLES:
		var button := Button.new()
		button.pressed.connect(select_style.bind(id))
		_place_botica(panel, button, Rect2(32, 132 + index * 70, 236, 48))
		style_buttons[id] = button
		var text := _label("", 16, INK)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_place_botica(panel, text, Rect2(288, 128 + index * 70, 380, 56))
		text.text = Estilos.STYLES[id].text  # con el ancho ya puesto: si no, la etiqueta crece hacia abajo
		index += 1
	hall_back = Button.new()
	hall_back.text = "Volver al pueblo"
	hall_back.pressed.connect(_close_hall)
	_place_botica(panel, hall_back, Rect2(32, 420, 636, 44))
	hall_menu.hide()

func _build_forge_menu() -> void:
	forge_menu = ColorRect.new()
	forge_menu.color = botica_menu.color
	village.add_child(forge_menu)
	forge_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := Panel.new()
	forge_panel = panel
	forge_menu.add_child(panel)
	Encuadre.anclar(panel, Rect2(76, 64, 1000, 640))
	# izquierda: la espada y lo que lleva; derecha: el catálogo y la ficha del añadido elegido
	var title := _label("Herrería", 34, GOLD)
	title.add_theme_font_override("font", DISPLAY)
	_place_botica(panel, title, Rect2(32, 22, 360, 42))
	for k in Forge.WEAPONS.size():
		var weapon: String = Forge.WEAPONS[k]
		var tab := Button.new()
		tab.name = "ForgeTab" + weapon.capitalize()
		tab.text = Forge.NAMES[weapon]
		for estado in ["normal", "disabled", "hover", "focus", "pressed"]:
			tab.add_theme_stylebox_override(estado, StyleBoxEmpty.new())
		tab.pressed.connect(set_forge_tab.bind(weapon))
		_place_botica(panel, tab, Rect2(34 + k * 128, 62, 120, 32))
		var stroke := _brush(Color(GOLD, 0.3))
		_place_botica(tab, stroke, Rect2(-6, 2, 132, 30))
		tab.move_child(stroke, 0)
		forge_tabs[weapon] = {"button": tab, "stroke": stroke.material}
	forge_sword = EspadaHerreria.new()
	forge_sword.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place_botica(panel, forge_sword, Rect2(24, 96, 360, 330))
	forge_build_button = Button.new()
	forge_build_button.text = "Reconstruir · %d madera" % Forge.FORGE_COST
	forge_build_button.pressed.connect(rebuild_forge)
	_place_botica(panel, forge_build_button, Rect2(40, 450, 320, 44))
	temper_button = Button.new()
	temper_button.pressed.connect(_press_temper)
	_place_botica(panel, temper_button, Rect2(40, 450, 320, 44))  # ocupa el sitio de la obra, que ya no hace falta
	unlock_button = Button.new()
	unlock_button.name = "ForgeUnlock"
	unlock_button.pressed.connect(_press_unlock)
	_place_botica(panel, unlock_button, Rect2(40, 450, 320, 44))
	carry_button = Button.new()
	carry_button.name = "ForgeCarry"
	carry_button.pressed.connect(func() -> void: choose_weapon(forge_tab))
	_place_botica(panel, carry_button, Rect2(40, 500, 320, 40))
	forge_store = _label("", 16, MUTED)
	forge_store.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_place_botica(panel, forge_store, Rect2(34, 552, 350, 70))
	forge_note = _label("", 16, MUTED)
	forge_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_place_botica(panel, forge_note, Rect2(424, 26, 544, 50))
	var row_press := StyleBoxFlat.new()
	row_press.bg_color = Color(0.93, 0.89, 0.8, 0.16)
	var index := 0
	for id: String in Forge.ADDONS:
		var button := Button.new()  # una fila: el punto del color, el nombre y, a la derecha, el estado o el precio
		for estado in ["normal", "disabled", "hover", "focus"]:  # la fila elegida la marca su pincelada
			button.add_theme_stylebox_override(estado, StyleBoxEmpty.new())
		button.add_theme_stylebox_override("pressed", row_press)
		button.pressed.connect(_press_addon.bind(id))
		button.focus_entered.connect(_select_addon.bind(id))
		button.mouse_entered.connect(_select_addon.bind(id))
		_place_botica(panel, button, Rect2(420, 84 + index * 50, 548, 44))
		var stroke := _brush(Color(GOLD, 0.3))
		_place_botica(button, stroke, Rect2(-10, 0, 568, 44))
		stroke.material.set_shader_parameter("hasta", 0.0)
		var dot := ColorRect.new()
		dot.color = Forge.ADDON_COLORS[id]
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_place_botica(button, dot, Rect2(14, 16, 12, 12))
		var name_label := _label(Forge.ADDONS[id], 20, INK)
		_place_botica(button, name_label, Rect2(38, 8, 200, 28))
		var status := _label("", 17, MUTED)
		status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_place_botica(button, status, Rect2(220, 10, 314, 26))
		addon_buttons[id] = button
		addon_rows[id] = {"name": name_label, "status": status, "dot": dot, "stroke": stroke.material}
		index += 1
	var rule := ColorRect.new()
	rule.color = Color(0.85, 0.8, 0.69, 0.3)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place_botica(panel, rule, Rect2(424, 392, 544, 2))
	forge_card = Control.new()
	forge_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place_botica(panel, forge_card, Rect2(424, 400, 544, 160))
	forge_card.pivot_offset = forge_card.size / 2.0
	forge_card_title = _label("", 24, GOLD)
	forge_card_title.add_theme_font_override("font", DISPLAY)
	_place_botica(forge_card, forge_card_title, Rect2(0, 6, 544, 34))
	forge_card_text = _label("", 17, INK)
	forge_card_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_place_botica(forge_card, forge_card_text, Rect2(0, 44, 544, 110))
	forge_back = Button.new()
	forge_back.text = "Volver al pueblo"
	forge_back.pressed.connect(_close_forge)
	_place_botica(panel, forge_back, Rect2(720, 572, 248, 44))
	for sweep in [[Color("d9cbb0"), Rect2(-224, 244, 1600, 280)], [GOLD, Rect2(-224, 470, 1600, 70)]]:
		var stroke := _brush(sweep[0])
		forge_menu.add_child(stroke)
		Encuadre.anclar(stroke, sweep[1])
		stroke.material.set_shader_parameter("hasta", 0.0)
		forge_sweeps.append(stroke)
	forge_menu.hide()

## Una pincelada de pincel seco (trazo_menu.gdshader); se pinta y se borra con `hasta` y `desde`.
func _brush(color: Color) -> ColorRect:
	var stroke := ColorRect.new()
	stroke.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	material.shader = preload("res://realtime/trazo_menu.gdshader")
	material.set_shader_parameter("tinta", color)
	material.set_shader_parameter("semilla", randf() * 50.0)
	stroke.material = material
	return stroke

## Los trazos grandes cruzan en diagonal: se pintan en un golpe y se borran por detrás.
func _sweep(t: Tween, reverse: bool) -> void:
	for k in forge_sweeps.size():
		var stroke := forge_sweeps[k]
		stroke.pivot_offset = stroke.size / 2.0
		stroke.rotation = -0.32 if k == 0 else -0.26
		stroke.scale.x = -1.0 if reverse else 1.0
		var material: ShaderMaterial = stroke.material
		material.set_shader_parameter("desde", 0.0)
		material.set_shader_parameter("hasta", 0.0)
		var delay := 0.05 * k
		t.tween_property(material, "shader_parameter/hasta", 1.0, 0.16).set_delay(delay).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
		t.tween_property(material, "shader_parameter/desde", 1.0, 0.2).set_delay(delay + 0.14).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN)

## La pincelada dorada pasa de la fila de antes a la elegida.
func _mark_row(old: String, id: String, delay := 0.0) -> void:
	var t := create_tween().set_parallel(true)
	if addon_rows.has(old) and old != id:
		t.tween_property(addon_rows[old].stroke, "shader_parameter/desde", 1.0, 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	var material: ShaderMaterial = addon_rows[id].stroke
	material.set_shader_parameter("desde", 0.0)
	material.set_shader_parameter("hasta", 0.0)
	t.tween_property(material, "shader_parameter/hasta", 1.0, 0.16).set_delay(delay).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)

func _open_forge() -> void:
	if is_instance_valid(route):
		return
	forge_menu.show()
	forge_open = true
	preload("res://realtime/sonido.gd").tocar(self, "pagina-abrir", -6.0)
	pueblo.enabled = false
	_sync_village()
	_animate_forge_in()
	var button: Button = addon_buttons.values()[0] if state.forge else forge_build_button
	(forge_back if button.disabled else button).grab_focus()

func _select_addon(id: String) -> void:
	if id == forge_selected:
		return
	_mark_row(forge_selected, id)
	forge_selected = id
	# la ficha se da la vuelta como una carta y cambia de cara a mitad del giro
	var giro := create_tween()
	giro.tween_property(forge_card, "scale:x", 0.0, 0.07).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	giro.tween_callback(_sync_forge_card)
	giro.tween_property(forge_card, "scale:x", 1.0, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## Coreografía de la herrería (piloto de menús animados): todo entra escalonado, en diagonal y
## con un pequeño rebote; nada dura más de 0,4 s para que el menú no haga esperar.
func _animate_forge_in() -> void:
	if is_instance_valid(forge_tween):
		forge_tween.kill()
	forge_menu.modulate.a = 1.0
	forge_panel.pivot_offset = forge_panel.size / 2.0
	forge_panel.scale = Vector2(0.5, 0.5)
	forge_panel.rotation = -0.22
	forge_panel.modulate.a = 0.0
	forge_menu.color.a = 0.0
	if forge_sword_rest == Vector2.INF:
		forge_sword_rest = forge_sword.position
	var sword_rest: Vector2 = forge_sword_rest
	forge_sword.modulate.a = 0.0
	for id: String in addon_buttons:
		addon_buttons[id].modulate.a = 0.0
	# el primer cuadro con el menú tarda (se generan las manchas de tinta): sin esperarlo, el salto se come la entrada
	await get_tree().process_frame
	if not forge_open:
		return
	var t := create_tween().set_parallel(true)
	forge_tween = t
	_sweep(t, false)
	for id: String in addon_rows:
		addon_rows[id].stroke.set_shader_parameter("hasta", 0.0)
	_mark_row("", forge_selected, 0.5)
	t.tween_property(forge_menu, "color:a", botica_menu.color.a, 0.22)
	t.tween_property(forge_panel, "modulate:a", 1.0, 0.14)
	t.tween_property(forge_panel, "scale", Vector2.ONE, 0.42).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	t.tween_property(forge_panel, "rotation", 0.0, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# la espada se clava en diagonal desde abajo a la izquierda
	forge_sword.pivot_offset = forge_sword.size / 2.0
	forge_sword.position = sword_rest + Vector2(-240, 300)
	forge_sword.rotation = -1.3
	forge_sword.modulate.a = 0.0
	t.tween_property(forge_sword, "position", sword_rest, 0.32).set_delay(0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(forge_sword, "rotation", 0.0, 0.32).set_delay(0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(forge_sword, "modulate:a", 1.0, 0.12).set_delay(0.1)
	# los huecos caen sobre la hoja uno tras otro
	for i in Forge.MAX_SLOTS:
		forge_sword.set_pop(0.0, i)
		t.tween_method(forge_sword.set_pop.bind(i), 0.0, 1.0, 0.4).set_delay(0.32 + 0.09 * i).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	# las filas entran como tiras de papel desde la derecha
	var index := 0
	for id: String in addon_buttons:
		var row: Button = addon_buttons[id]
		if not forge_row_x.has(id):
			forge_row_x[id] = row.position.x
		row.position.x = forge_row_x[id] + (260 if index % 2 == 0 else 360)  # pares e impares a distinto ritmo
		row.modulate.a = 0.0
		var delay := 0.12 + 0.045 * index
		t.tween_property(row, "position:x", forge_row_x[id], 0.3).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(row, "modulate:a", 1.0, 0.16).set_delay(delay)
		index += 1
	forge_card.scale = Vector2(0.2, 0)
	t.tween_property(forge_card, "scale", Vector2.ONE, 0.36).set_delay(0.42).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

func _animate_forge_out() -> void:
	if is_instance_valid(forge_tween):
		forge_tween.kill()
	var t := create_tween().set_parallel(true)
	forge_tween = t
	_sweep(t, true)
	t.tween_property(forge_panel, "scale", Vector2(0.55, 0.55), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.tween_property(forge_panel, "rotation", 0.25, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.tween_property(forge_menu, "modulate:a", 0.0, 0.2).set_delay(0.1)
	t.chain().tween_callback(func() -> void:
		forge_menu.hide()
		forge_menu.modulate.a = 1.0)

## El hueco que cambia salta y suelta un anillo de tinta.
func _pop_slot(i: int) -> void:
	if i < 0 or i >= Forge.MAX_SLOTS:
		return
	var t := create_tween().set_parallel(true)
	t.tween_method(forge_sword.set_pop.bind(i), 1.9, 1.0, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	t.tween_method(forge_sword.set_flash.bind(i), 1.0, 0.0, 0.75)

## Templar: tres martillazos sobre el hueco cerrado; el candado aguanta hasta el último, que lo abre.
func _press_temper() -> void:
	var before: int = int(state[_f("slots")])
	if not temper_forge():
		return
	_stop_hammer()
	forge_sword.slots = before
	_hammer(before, 3, true)

## Martillazos sobre el hueco `i`, el último fuerte si `temple`. No bloquean el menú.
func _hammer(i: int, blows := 1, temple := false) -> void:
	_stop_hammer()
	var t := create_tween()
	forge_hammer = t
	for k in blows:
		var last := k == blows - 1
		t.tween_method(forge_sword.set_hammer.bind(i), 0.0, EspadaHerreria.HIT, 0.19 if last else 0.11)
		t.tween_callback(_strike.bind(i, last, temple and last))
		t.tween_method(forge_sword.set_hammer.bind(i), EspadaHerreria.HIT, 1.0, 0.16 if last else 0.07)

## Si llega otra orden a mitad de un martillazo, se corta y la espada queda como debe.
func _stop_hammer() -> void:
	if is_instance_valid(forge_hammer) and forge_hammer.is_running():
		forge_hammer.kill()
	forge_sword.covered = -1
	forge_sword.slots = int(state[_f("slots")])
	forge_sword.reveal = 1.0  # una forja cortada deja el mazo pintado
	forge_sword.hammer_at = Vector2.INF
	forge_sword.set_hammer(1.0, -1)

func _strike(i: int, last: bool, heavy: bool) -> void:
	preload("res://realtime/sonido.gd").tocar(self, "martillo-temple" if heavy else "martillo-ligero", -4.0 if heavy else -7.0)
	create_tween().tween_method(forge_sword.set_sparks, 1.0, 0.0, 0.32 if heavy else 0.22)
	forge_sword.pivot_offset = forge_sword.size / 2.0
	forge_sword.rotation = 0.07 if heavy else 0.035  # la espada da un respingo
	create_tween().tween_property(forge_sword, "rotation", 0.0, 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	if not last:
		create_tween().tween_method(forge_sword.set_pop.bind(i), 1.3, 1.0, 0.12)
		return
	forge_sword.covered = -1
	forge_sword.slots = int(state[_f("slots")])
	_pop_slot(i)
	if not heavy:
		return
	var rest: Vector2 = forge_panel.position
	var t := create_tween()
	for k in 10:
		var amount := 26.0 * (1.0 - k / 10.0)
		t.tween_property(forge_panel, "position", rest + Vector2(amount if k % 2 == 0 else -amount, amount * 0.5), 0.028)
	t.tween_property(forge_panel, "position", rest, 0.04)
	var punch := create_tween()  # el golpe aplasta el panel y lo suelta
	punch.tween_property(forge_panel, "scale", Vector2(1.06, 0.94), 0.05)
	punch.tween_property(forge_panel, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

func _sync_forge_card() -> void:
	var id := forge_selected
	forge_card_title.text = Forge.ADDONS[id]
	var hint := ""
	if not state[_f("addons")].has(id):
		if Forge.ELEMENTS.has(id):
			hint = "Fabricar: %d esencias de %s." % [Forge.ADDON_COST, {"fire": "fuego", "water": "agua", "wind": "viento"}[id]]
		else:
			hint = "Fabricar: %d madera y %d mineral." % [Forge.STAT_WOOD_COST, Forge.STAT_ORE_COST]
	elif state[_f("weapon_addons")].has(id):
		hint = "Puesto en %s. Púlsalo para quitarlo." % Forge.ARTICLED[forge_tab]
	elif state[_f("weapon_addons")].size() >= int(state[_f("slots")]):
		hint = "Los huecos están llenos: quita otro añadido o templa %s." % Forge.ARTICLED[forge_tab]
	else:
		hint = "Púlsalo para ponerlo en un hueco libre."
	forge_card_text.text = Forge.description(forge_tab, id) + "\n" + hint

func _f(field: String) -> String:
	return Forge.key(forge_tab, field)

## La pestaña abierta se puede usar: hay herrería y su arma ya está forjada.
func _forge_ready() -> bool:
	return state.forge and Forge.owned(state, forge_tab)

func set_forge_tab(weapon: String) -> void:
	if not Forge.WEAPONS.has(weapon) or weapon == forge_tab:
		return
	_stop_hammer()
	var old := forge_tab
	forge_tab = weapon
	forge_sword.eject = 1.0
	if forge_open and forge_sword_rest != Vector2.INF:
		_animate_tab(old)
		return
	_sync_village()

## Cambio de arma: la que estaba sale volando arriba a la derecha y la nueva se clava como al
## abrir; la pincelada pasa de pestaña, las filas vuelven a entrar y la ficha se da la vuelta.
func _animate_tab(old: String) -> void:
	if is_instance_valid(forge_tab_tween):
		forge_tab_tween.kill()
	forge_sword.pivot_offset = forge_sword.size / 2.0
	var t := create_tween()
	forge_tab_tween = t
	var tabs := create_tween().set_parallel(true)
	tabs.tween_property(forge_tabs[old].stroke, "shader_parameter/desde", 1.0, 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	var stroke: ShaderMaterial = forge_tabs[forge_tab].stroke
	stroke.set_shader_parameter("desde", 0.0)
	stroke.set_shader_parameter("hasta", 0.0)
	tabs.tween_property(stroke, "shader_parameter/hasta", 1.0, 0.16).set_delay(0.06).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	preload("res://realtime/sonido.gd").tocar(self, "pincelada-ligera", -10.0, 0.1)
	t.set_parallel(true)
	t.tween_property(forge_sword, "position", forge_sword_rest + Vector2(220, -260), 0.14).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN)
	t.tween_property(forge_sword, "rotation", 0.9, 0.14).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN)
	t.tween_property(forge_sword, "modulate:a", 0.0, 0.14).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN)
	t.set_parallel(false)
	t.tween_callback(_enter_tab_weapon)

func _enter_tab_weapon() -> void:
	_sync_village()
	_sync_forge_card()
	var t := create_tween().set_parallel(true)
	forge_tab_tween = t
	forge_sword.position = forge_sword_rest + Vector2(-240, 300)
	forge_sword.rotation = -1.3
	t.tween_property(forge_sword, "position", forge_sword_rest, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(forge_sword, "rotation", 0.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(forge_sword, "modulate:a", 1.0, 0.1)
	for i in Forge.MAX_SLOTS:  # los huecos caen sobre la nueva arma uno tras otro
		forge_sword.set_pop(0.0, i)
		t.tween_method(forge_sword.set_pop.bind(i), 0.0, 1.0, 0.4).set_delay(0.22 + 0.08 * i).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	var index := 0
	for id: String in addon_buttons:  # las filas vuelven a entrar, más cortas que al abrir
		var row: Button = addon_buttons[id]
		if not forge_row_x.has(id):
			forge_row_x[id] = row.position.x
		row.position.x = forge_row_x[id] + (120 if index % 2 == 0 else 180)
		row.modulate.a = 0.0
		var delay := 0.04 + 0.035 * index
		t.tween_property(row, "position:x", forge_row_x[id], 0.24).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(row, "modulate:a", 1.0, 0.12).set_delay(delay)
		index += 1
	forge_card.scale = Vector2(0.0, 1.0)  # la ficha se da la vuelta como una carta
	t.tween_property(forge_card, "scale:x", 1.0, 0.16).set_delay(0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## Forjar el mazo, el momento de estrenar arma: la silueta tiembla, la brocha la pinta despacio del
## pomo a la punta y el martillo la golpea cinco veces, cada vez más fuerte; el último golpe
## salpica el doble, sacude el panel y cruzan las pinceladas grandes. Luego caen los huecos.
const FORGE_WAIT := 0.45  # la silueta tiembla antes del primer trazo
const FORGE_PAINT := 3.2
const FORGE_BLOWS := [0.14, 0.34, 0.54, 0.74, 0.96]  # dónde cae cada golpe, sobre el eje del mazo

func _press_unlock() -> void:
	if not unlock_weapon(forge_tab):
		return
	_stop_hammer()
	forge_sword.reveal = 0.0
	forge_sword.pivot_offset = forge_sword.size / 2.0
	var t := create_tween().set_parallel(true)
	forge_hammer = t
	for k in 6:  # temblor de la silueta, como si la fragua la calentara
		t.tween_property(forge_sword, "rotation", 0.03 * (1 if k % 2 == 0 else -1), 0.07).set_delay(0.075 * k)
	t.tween_property(forge_sword, "rotation", 0.0, 0.06).set_delay(FORGE_WAIT - 0.05)
	t.tween_callback(func() -> void: preload("res://realtime/sonido.gd").tocar(self, "martillo-ligero", -14.0, 0.1))
	t.tween_method(forge_sword.set_reveal, 0.0, 1.0, FORGE_PAINT).set_delay(FORGE_WAIT).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for k in 3:  # la brocha se oye a lo largo del trazo
		t.tween_callback(func() -> void: preload("res://realtime/sonido.gd").tocar(self, "pincelada-pesada", -9.0, 0.08)).set_delay(FORGE_WAIT + FORGE_PAINT * 0.3 * k)
	for k in FORGE_BLOWS.size():
		var f: float = FORGE_BLOWS[k]
		# el golpe cae justo detrás de la brocha (el trazo va en seno: se busca cuándo pasa por f)
		var hit_at: float = FORGE_WAIT + FORGE_PAINT * acos(1.0 - 2.0 * minf(f + 0.04, 1.0)) / PI
		var wind := 0.19 + 0.05 * k  # cuanto más fuerte, más se echa atrás
		var lift := maxf(0.0, hit_at - wind)  # todo en el mismo tween: cortar la forja corta los golpes
		t.tween_callback(func() -> void: forge_sword.hammer_at = forge_sword.axis_point(f)).set_delay(lift)
		t.tween_method(forge_sword.set_hammer.bind(-1), 0.0, EspadaHerreria.HIT, wind).set_delay(lift)
		t.tween_callback(_forge_blow.bind(f, k, k == FORGE_BLOWS.size() - 1)).set_delay(hit_at)
		t.tween_method(forge_sword.set_hammer.bind(-1), EspadaHerreria.HIT, 1.0, 0.18).set_delay(hit_at + 0.001)
	t.chain().tween_callback(func() -> void:
		forge_sword.hammer_at = Vector2.INF
		forge_sword.set_hammer(1.0, -1)
		for i in Forge.MAX_SLOTS:
			forge_sword.set_pop(0.0, i)
			create_tween().tween_method(forge_sword.set_pop.bind(i), 0.0, 1.0, 0.55).set_delay(0.2 + 0.18 * i).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
			create_tween().tween_callback(func() -> void: preload("res://realtime/sonido.gd").tocar(self, "gota-de-tinta", -8.0, 0.1)).set_delay(0.2 + 0.18 * i))

func _forge_blow(f: float, k: int, last: bool) -> void:
	var power := float(k + 1) / FORGE_BLOWS.size()  # crescendo: cada golpe pesa más
	var at: Vector2 = forge_sword.axis_point(f)
	forge_sword.splat(at)
	if last:
		forge_sword.splat(at + Vector2(18, -10))
	preload("res://realtime/sonido.gd").tocar(self, "martillo-temple" if k >= 3 else "martillo-ligero", lerpf(-10.0, -2.0, power))
	create_tween().tween_method(forge_sword.set_sparks, 1.0, 0.0, lerpf(0.2, 0.45, power))
	forge_sword.pivot_offset = forge_sword.size / 2.0
	forge_sword.rotation = lerpf(0.025, 0.1, power)
	create_tween().tween_property(forge_sword, "rotation", 0.0, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	if not last:
		return
	var rest: Vector2 = forge_panel.position
	var shake := create_tween()
	for n in 12:  # el golpe final sacude el panel como el temple, un poco más
		var amount := 30.0 * (1.0 - n / 12.0)
		shake.tween_property(forge_panel, "position", rest + Vector2(amount if n % 2 == 0 else -amount, amount * 0.5), 0.028)
	shake.tween_property(forge_panel, "position", rest, 0.04)
	var punch := create_tween()
	punch.tween_property(forge_panel, "scale", Vector2(1.08, 0.92), 0.05)
	punch.tween_property(forge_panel, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	var sweep := create_tween().set_parallel(true)  # y las dos pinceladas grandes cruzan la pantalla
	_sweep(sweep, false)

func unlock_mace() -> bool:
	return unlock_weapon("mace")

## Forja un arma que no sea la espada, una sola vez, por su mineral.
func unlock_weapon(weapon: String) -> bool:
	if not _can_prepare() or not state.forge or not Forge.WEAPONS.has(weapon) or Forge.owned(state, weapon) or int(state.get("bank_ore", 0)) < Forge.UNLOCK_COST:
		return false
	var candidate := state.duplicate(true)
	candidate.bank_ore -= Forge.UNLOCK_COST
	candidate[weapon] = true
	var saved := _commit(candidate)
	if saved:
		notice = ""
	_sync_village()
	return saved

## Elige el arma de la próxima expedición; la que está en curso conserva la suya.
func choose_weapon(weapon: String) -> bool:
	if not _can_prepare() or not Forge.WEAPONS.has(weapon) or not Forge.owned(state, weapon):
		return false
	var candidate := state.duplicate(true)
	candidate.weapon = weapon
	var saved := _commit(candidate)
	_sync_village()
	return saved

func _close_forge() -> void:
	forge_open = false
	_animate_forge_out()
	pueblo.enabled = true
	_sync_village()
	forge_button.grab_focus()

func _menu_open() -> bool:
	return botica_menu.visible or forge_open or hall_menu.visible

func _temper_cost() -> int:
	return Forge.TEMPER_COSTS[int(state[_f("slots")]) - 1] if int(state[_f("slots")]) < Forge.MAX_SLOTS else 0

## Templar abre el siguiente hueco; no sube ningún número.
func temper_forge() -> bool:
	if not _can_prepare() or not _forge_ready() or int(state[_f("slots")]) >= Forge.MAX_SLOTS or int(state.get("bank_ore", 0)) < _temper_cost():
		return false
	var candidate := state.duplicate(true)
	candidate.bank_ore -= _temper_cost()
	candidate[_f("slots")] = int(candidate[_f("slots")]) + 1
	var saved := _commit(candidate)
	if saved:
		notice = ""
	_sync_village()
	return saved

## El mismo botón fabrica el añadido y, ya fabricado, lo pone o lo quita.
func _press_addon(id: String) -> void:
	var before: Array = state[_f("weapon_addons")].duplicate()
	if state[_f("addons")].has(id):
		equip_addon(id)
	elif craft_addon(id):
		_animate_craft(id)
	if state[_f("weapon_addons")].size() > before.size():
		var i: int = state[_f("weapon_addons")].size() - 1
		_hammer(i)
		forge_sword.covered = i  # la runa aparece con el golpe
	elif state[_f("weapon_addons")].size() < before.size():
		_stop_hammer()
		var gone: String = before.filter(func(x: String) -> bool: return not state[_f("weapon_addons")].has(x))[0]
		forge_sword.eject_id = gone
		forge_sword.eject_slot = before.find(gone)
		create_tween().tween_method(forge_sword.set_eject, 0.0, 1.0, 0.45)
		preload("res://realtime/sonido.gd").tocar(self, "gota-de-tinta", -9.0, 0.1)
		for i in range(forge_sword.eject_slot, state[_f("weapon_addons")].size()):  # los de detrás bajan un hueco, sin anillo
			create_tween().tween_method(forge_sword.set_pop.bind(i), 0.6, 1.0, 0.25).set_delay(0.05 * i).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## Fabricar: dos martillazos sobre la fila, una pincelada del color de la runa que la cruza y se
## seca, y el punto de color salta como una runa recién templada. La ficha se da la vuelta.
func _animate_craft(id: String) -> void:
	var row: Button = addon_buttons[id]
	var parts: Dictionary = addon_rows[id]
	var ink := _brush(Forge.ADDON_COLORS[id])
	ink.modulate.a = 0.55
	row.add_child(ink)
	row.move_child(ink, 0)
	ink.position = Vector2(-14, 4)
	ink.size = Vector2(row.size.x + 28, row.size.y - 8)
	var mat: ShaderMaterial = ink.material
	mat.set_shader_parameter("desde", 0.0)  # los parámetros sin poner no existen para el tween
	mat.set_shader_parameter("hasta", 0.0)
	var t := create_tween().set_parallel(true)
	t.tween_property(mat, "shader_parameter/hasta", 1.0, 0.18).set_delay(0.1).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	t.tween_property(mat, "shader_parameter/desde", 1.0, 0.3).set_delay(0.55).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN)
	t.chain().tween_callback(ink.queue_free)
	var rest_x: float = forge_row_x.get(id, row.position.x)
	var knocks := create_tween()
	for k in 2:  # dos golpes: la fila se hunde un poco y rebota
		knocks.tween_callback(func() -> void: preload("res://realtime/sonido.gd").tocar(self, "martillo-temple" if k == 1 else "martillo-ligero", -6.0 if k == 1 else -8.0))
		knocks.tween_property(row, "position:x", rest_x + 10.0, 0.04)
		knocks.tween_property(row, "position:x", rest_x, 0.18 if k == 1 else 0.1).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	var dot: ColorRect = parts.dot
	dot.pivot_offset = dot.size / 2.0
	dot.scale = Vector2.ZERO
	dot.rotation = -1.6
	var pop := create_tween().set_parallel(true)
	pop.tween_property(dot, "scale", Vector2.ONE, 0.45).set_delay(0.22).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	pop.tween_property(dot, "rotation", 0.0, 0.35).set_delay(0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var flip := create_tween()
	flip.tween_property(forge_card, "scale:x", 0.0, 0.07).set_delay(0.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	flip.tween_callback(_sync_forge_card)
	flip.tween_property(forge_card, "scale:x", 1.0, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func rebuild_forge() -> bool:
	if not _can_prepare() or state.forge or int(state.bank) < Forge.FORGE_COST:
		return false
	var candidate := state.duplicate(true)
	candidate.bank -= Forge.FORGE_COST
	candidate.forge = true
	var saved := _commit(candidate)
	if saved:
		notice = ""
	if saved and forge_menu.visible and is_instance_valid(pueblo_3d):
		forge_menu.hide()
		forge_open = false
		_play_obra(_open_forge)
		return saved
	_sync_village()
	return saved

func _can_afford_addon(id: String) -> bool:
	if Forge.ELEMENTS.has(id):
		return int(state.get("bank_essences", {}).get(id, 0)) >= Forge.ADDON_COST
	return int(state.bank) >= Forge.STAT_WOOD_COST and int(state.get("bank_ore", 0)) >= Forge.STAT_ORE_COST

func craft_addon(id: String) -> bool:
	if not _can_prepare() or not _forge_ready() or not Forge.ADDONS.has(id) or state[_f("addons")].has(id) or not _can_afford_addon(id):
		return false
	var candidate := state.duplicate(true)
	if Forge.ELEMENTS.has(id):
		candidate.bank_essences[id] -= Forge.ADDON_COST
	else:
		candidate.bank -= Forge.STAT_WOOD_COST
		candidate.bank_ore -= Forge.STAT_ORE_COST
	candidate[_f("addons")].append(id)
	var saved := _commit(candidate)
	if saved:
		notice = ""
	_sync_village()
	return saved

## Pone el añadido si queda hueco, o lo quita si ya está puesto.
func equip_addon(id: String) -> bool:
	if not _can_prepare() or not _forge_ready() or not state[_f("addons")].has(id):
		return false
	var worn: bool = state[_f("weapon_addons")].has(id)
	if not worn and state[_f("weapon_addons")].size() >= int(state[_f("slots")]):
		return false
	var candidate := state.duplicate(true)
	if worn:
		candidate[_f("weapon_addons")].erase(id)
	else:
		candidate[_f("weapon_addons")].append(id)
	var saved := _commit(candidate)
	if saved:
		notice = ""
	_sync_village()
	return saved

func _place_botica(parent: Control, item: Control, rect: Rect2) -> void:
	parent.add_child(item)
	item.position = rect.position
	item.size = rect.size

func _open_botica() -> void:
	if is_instance_valid(route):
		return
	botica_menu.show()
	preload("res://realtime/sonido.gd").tocar(self, "pagina-abrir", -6.0)
	pueblo.enabled = false
	_sync_village()
	var button: Button = kit_buttons[state.potion_kit] if state.botica else build_button
	var focused := botica_back if button.disabled else button
	focused.grab_focus()

func _close_botica() -> void:
	botica_menu.hide()
	pueblo.enabled = true
	_sync_village()
	botica_button.grab_focus()

func _open_hall() -> void:
	if is_instance_valid(route):
		return
	hall_menu.show()
	preload("res://realtime/sonido.gd").tocar(self, "pagina-abrir", -6.0)
	pueblo.enabled = false
	_sync_village()
	var button: Button = style_buttons[state.style]
	(hall_back if button.disabled else button).grab_focus()

func _close_hall() -> void:
	hall_menu.hide()
	pueblo.enabled = true
	_sync_village()
	hall_button.grab_focus()

func select_style(id: String) -> bool:
	if not _can_prepare() or not Estilos.STYLES.has(id):
		return false
	var candidate := state.duplicate(true)
	candidate.style = id
	var saved := _commit(candidate)
	if saved:
		notice = ""
	_sync_village()
	return saved

func _unhandled_input(event: InputEvent) -> void:
	if is_instance_valid(botica_menu) and botica_menu.visible and event.is_action_pressed("ui_cancel"):
		_close_botica()
		get_viewport().set_input_as_handled()
	elif is_instance_valid(hall_menu) and hall_menu.visible and event.is_action_pressed("ui_cancel"):
		_close_hall()
		get_viewport().set_input_as_handled()
	elif forge_open and event.is_action_pressed("ui_cancel"):
		_close_forge()
		get_viewport().set_input_as_handled()

func _can_prepare() -> bool:
	return not blocked and state.active_run.is_empty() and not is_instance_valid(route)

func rebuild_botica() -> bool:
	if not _can_prepare() or state.botica or int(state.bank) < Kits.BOTICA_COST:
		return false
	var candidate := state.duplicate(true)
	candidate.bank -= Kits.BOTICA_COST
	candidate.botica = true
	var saved := _commit(candidate)
	if saved:
		notice = ""
	if saved and botica_menu.visible and is_instance_valid(pueblo_3d):
		# que se vea la botica levantarse: menú y HUD se apartan mientras la cámara se acerca a la
		# casa, y al acabar vuelven con las pociones
		botica_menu.hide()
		_play_obra(_open_botica)
		return saved
	_sync_village()
	if saved and botica_menu.visible:
		kit_buttons[state.potion_kit].grab_focus()
	return saved

## Que se vea la casa levantarse: menú y HUD se apartan mientras la cámara se acerca y, al acabar, vuelve el menú.
func _play_obra(reabrir: Callable) -> void:
	_sync_village()
	pueblo.enabled = false
	var fuera := create_tween()
	fuera.tween_property(village, "modulate:a", 0.0, 0.25)
	pueblo_3d.obra_terminada.connect(func():
		var dentro := create_tween()
		dentro.tween_property(village, "modulate:a", 1.0, 0.25)
		reabrir.call(), CONNECT_ONE_SHOT)

func select_kit(kit: String) -> bool:
	if not _can_prepare() or not state.botica or not Kits.KITS.has(kit):
		return false
	var candidate := state.duplicate(true)
	candidate.potion_kit = kit
	var saved := _commit(candidate)
	if saved:
		notice = ""
	_sync_village()
	return saved

func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

func _place(control: Control, rect: Rect2) -> void:
	village.add_child(control)
	Encuadre.anclar(control, rect)  # pegada a su lado de la pantalla, sea cual sea la proporción

func _sync_village() -> void:
	bank_label.text = "Almacén · %d madera" % int(state.bank)
	var ore_bank: int = state.get("bank_ore", 0)
	if ore_bank > 0:
		bank_label.text += " · %d mineral" % ore_bank
	var banked_essences: Dictionary = state.get("bank_essences", {})
	for key in Store.ESSENCES:
		if int(banked_essences.get(key, 0)) > 0:
			bank_label.text += " · %d esencia de %s" % [int(banked_essences[key]), {"fire": "fuego", "water": "agua", "wind": "viento"}[key]]
	var result: Dictionary = state.last_result
	if result.is_empty():
		result_label.text = "Sendero del bosque"
	else:
		var kept := int(result.wood)
		match result.outcome:
			"retired": result_label.text = "Extracción · %d madera asegurada" % kept
			"won": result_label.text = "Victoria · %d madera asegurada" % kept
			"lost": result_label.text = "Caída · %d madera perdida" % kept
		if result.get("ore", 0) > 0:
			result_label.text += " · %d mineral" % int(result.ore)
	var active: bool = not state.active_run.is_empty()
	notice_label.text = notice if not notice.is_empty() else ("Tu expedición sigue activa." if active else "Recoge madera y decide si la extraes o sigues hacia el guardián.")
	depart_button.text = "Continuar expedición" if active else "Iniciar expedición"
	depart_button.disabled = blocked or _menu_open()
	hall_button.text = "Ayuntamiento · " + Estilos.STYLES[state.style].name
	if active:
		hall_note.text = "Puedes cambiar de especialización cuando termine tu expedición activa."
	elif not notice.is_empty():
		hall_note.text = notice
	else:
		hall_note.text = "Elige la especialización del Guerrero para la próxima expedición."
	for id: String in style_buttons:
		style_buttons[id].text = Estilos.STYLES[id].name + (" · elegida" if state.style == id else "")
		style_buttons[id].disabled = not _can_prepare()
	pueblo.botica = state.botica
	pueblo.forge = state.forge
	var chosen: String = state.get("weapon", "sword")
	forge_button.text = " · ".join(["Herrería", Forge.NAMES[chosen]] + state[Forge.key(chosen, "weapon_addons")].map(func(id: String) -> String: return Forge.ADDONS[id]))
	forge_build_button.visible = not state.forge
	forge_build_button.disabled = not _can_prepare() or int(state.bank) < Forge.FORGE_COST
	temper_button.visible = _forge_ready()
	var locked: bool = not Forge.owned(state, forge_tab)
	unlock_button.visible = state.forge and locked
	unlock_button.text = "Forjar %s · %d mineral" % [Forge.ARTICLED[forge_tab], Forge.UNLOCK_COST]
	unlock_button.disabled = not _can_prepare() or int(state.get("bank_ore", 0)) < Forge.UNLOCK_COST
	var carried: bool = state.get("weapon", "sword") == forge_tab
	carry_button.visible = _forge_ready()
	carry_button.text = "La llevas" if carried else "Llevar en la expedición"
	carry_button.disabled = carried or not _can_prepare()
	for weapon: String in forge_tabs:
		forge_tabs[weapon].button.visible = state.forge
		forge_tabs[weapon].stroke.set_shader_parameter("desde", 0.0)
		forge_tabs[weapon].stroke.set_shader_parameter("hasta", 1.0 if weapon == forge_tab else 0.0)
	temper_button.text = "Templar · %d mineral" % _temper_cost() if int(state[_f("slots")]) < Forge.MAX_SLOTS else "Temple completo"
	temper_button.disabled = not _can_prepare() or int(state[_f("slots")]) >= Forge.MAX_SLOTS or int(state.get("bank_ore", 0)) < _temper_cost()
	var full: bool = state[_f("weapon_addons")].size() >= int(state[_f("slots")])
	if active:
		forge_note.text = "Puedes cambiar los añadidos cuando termine tu expedición activa."
	elif not notice.is_empty():
		forge_note.text = notice
	elif state.forge and locked:
		forge_note.text = "Forja %s para fabricarle runas y salir de expedición con %s." % [Forge.ARTICLED[forge_tab], Forge.ARTICLED[forge_tab]]
	elif _forge_ready():
		forge_note.text = "Huecos · %d de %d ocupados. Ponerlos y quitarlos no cuesta nada." % [state[_f("weapon_addons")].size(), int(state[_f("slots")])]
	else:
		forge_note.text = "Almacén · %d / %d madera. Reconstruye la herrería para forjar añadidos." % [state.bank, Forge.FORGE_COST]
	for id: String in addon_buttons:
		var button: Button = addon_buttons[id]
		var row: Dictionary = addon_rows[id]
		button.visible = _forge_ready()
		var worn: bool = state[_f("weapon_addons")].has(id)
		if state[_f("addons")].has(id):
			row.status.text = "puesto" if worn else "poner"
			row.status.add_theme_color_override("font_color", GOLD if worn else INK)
			button.disabled = not _can_prepare() or (not worn and full)
		else:
			row.status.text = "%d / %d esencias" % [int(banked_essences.get(id, 0)), Forge.ADDON_COST] if Forge.ELEMENTS.has(id) else "%d madera · %d mineral" % [Forge.STAT_WOOD_COST, Forge.STAT_ORE_COST]
			row.status.add_theme_color_override("font_color", MUTED)
			button.disabled = not _can_prepare() or not _can_afford_addon(id)
		row.name.modulate.a = 0.5 if button.disabled else 1.0
		row.dot.modulate.a = 0.5 if button.disabled else 1.0
	forge_sword.visible = state.forge
	forge_sword.weapon = forge_tab
	forge_sword.locked = locked
	forge_sword.slots = int(state[_f("slots")])
	forge_sword.worn = state[_f("weapon_addons")]
	forge_sword.queue_redraw()
	var stock := "Almacén · %d madera · %d mineral\nEsencias ·" % [int(state.bank), int(state.get("bank_ore", 0))]
	for key in Store.ESSENCES:
		stock += " %d %s" % [int(banked_essences.get(key, 0)), {"fire": "fuego", "water": "agua", "wind": "viento"}[key]]
	forge_store.text = stock
	forge_card_title.visible = _forge_ready()
	forge_card_text.visible = _forge_ready()
	_sync_forge_card()
	pueblo.refresh()
	botica_button.text = "Botica · " + Kits.KITS[state.potion_kit].name if state.botica else "Botica de campaña"
	build_button.visible = not state.botica
	build_button.disabled = not _can_prepare() or int(state.bank) < Kits.BOTICA_COST
	if active:
		botica_note.text = "Puedes preparar el kit cuando termine tu expedición activa."
	elif not notice.is_empty():
		botica_note.text = notice
	elif state.botica:
		botica_note.text = "Elige tu kit para la próxima expedición. La curación se calcula sobre tu vida máxima."
	else:
		botica_note.text = "Almacén · %d / %d madera. Reconstruye la botica para elegir tus pociones." % [state.bank, Kits.BOTICA_COST]
	for kit: String in kit_buttons:
		var definition: Dictionary = Kits.KITS[kit]
		var button: Button = kit_buttons[kit]
		button.visible = state.botica
		button.disabled = not _can_prepare()
		button.text = "%s · %d × %d %%%s" % [definition.name, definition.charges, definition.heal_percent, " · elegida" if state.potion_kit == kit else ""]

func _next_layout_seed() -> int:
	if OS.is_debug_build():
		for argument in OS.get_cmdline_user_args():
			if argument.begins_with("--sendero-seed="):
				var value := argument.trim_prefix("--sendero-seed=")
				if value.is_valid_int() and int(value) >= 0 and int(value) <= Store.MAX_LAYOUT_SEED:
					return int(value)
	return layout_rng.randi_range(0, Store.MAX_LAYOUT_SEED)

func depart() -> void:
	if blocked or is_instance_valid(route) or _menu_open():
		return
	var next = Route.instantiate()
	next.campaign_route = true
	if state.active_run.is_empty():
		next.combat.prepare_kit(state.potion_kit)
		next.weapon = state.get("weapon", "sword")
		next.weapon_addons = state[Forge.key(next.weapon, "weapon_addons")].duplicate()  # las runas son de cada arma
		next.layout_seed = _next_layout_seed()
		if int(state.narrow_streak) >= Store.MAX_NARROW_STREAK:
			next.layout_seed &= ~Layout.LINDE_MASK
		else:
			next.mixed_linde = (int(next.layout_seed) & Layout.MIXED_MASK) == Layout.MIXED_MASK
		next.upgrade_offer = Upgrade.offer_for_seed(next.layout_seed)
		if generate_sendero:
			_generate_sendero(next)
			if weaver_trial_enabled and not state.get("weaver_trial_used", false):
				next.sendero_events.weaver_trial = true
			var slots: bool = state.style in [Estilos.GUARDIAN, Estilos.COUNTER, Estilos.BERSERKER]  # el Guerrero base, sin especialización, no tiene rangos
			next.run_progress = Slots.fresh(RunProgress.VERSION, 1) if slots else RunProgress.fresh()
			if ice_trial_enabled and not slots and not state.get("ice_trial_used", false):
				next.run_progress.ice_trial = true
			next.counter_style = state.style == Estilos.COUNTER
			next.guardian_style = state.style == Estilos.GUARDIAN
			next.berserker_style = state.style == Estilos.BERSERKER
		next.zone = next.Zones.ENTRY
		next.spitter_enabled = true
		next.trial_enabled = true
		next.ascent_enabled = true
		next.lookout_watch = true
		next.ridge_ram = true
	else:
		next.layout_seed = int(state.active_run.get("layout_seed", -1))
		next.zone = state.active_run.get("zone", "")
		next.mixed_linde = state.active_run.get("mixed_linde", false)
		next.trial_enabled = state.active_run.get("trial_enabled", false)
		next.ascent_enabled = state.active_run.get("ascent_enabled", false)
		next.lookout_watch = state.active_run.get("lookout_watch", false)
		next.ridge_ram = state.active_run.get("ridge_ram", false)
		next.forest_room = state.active_run.get("forest_room", {})
		next.forest_crossing = state.active_run.get("forest_crossing", {})
		next.sendero_rooms = state.active_run.get("sendero_rooms", {})
		next.branch_layout = state.active_run.get("branch_layout", {})
		next.entry_layout = state.active_run.get("entry_layout", {})
		next.sendero_events = state.active_run.get("sendero_events", {})
		next.run_progress = state.active_run.get("run_progress", {})
		next.counter_style = state.active_run.get("counter_style", false)
		next.guardian_style = state.active_run.get("guardian_style", false)
		next.berserker_style = state.active_run.get("berserker_style", false)
		next.weapon = state.active_run.get("weapon", "sword")
		next.weapon_addons = Forge.run_addons(state.active_run).duplicate()
	add_child(next)
	if state.active_run.is_empty():
		var candidate := state.duplicate(true)
		candidate.active_run = next.snapshot_run()
		if next.sendero_events.get("weaver_trial", false):
			candidate.weaver_trial_used = true
		if next.run_progress.get("ice_trial", false):
			candidate.ice_trial_used = true
		if not next.entry_layout.is_empty():
			candidate["last_entry_route"] = int(next.entry_layout.route)
		var narrow: bool = next._linde_is_narrow()
		candidate.narrow_streak = int(state.narrow_streak) + 1 if narrow else 0
		if not _commit(candidate):
			remove_child(next)
			next.queue_free()
			_sync_village()
			return
	else:
		next.restore_run(state.active_run)
	_open_route(next)
	notice = ""

func _generate_sendero(next: Node2D) -> void:
	next.forest_room = ForestRoom.generate_sendero_terrain(next.layout_seed, false)
	if enemy_prototypes_enabled:
		next.forest_crossing = ForestRoom.generate_crossing_duo(next.layout_seed)
	else:
		next.forest_crossing = ForestRoom.generate(next.layout_seed, true)
	next.sendero_rooms = {
		next.Zones.GROVE: ForestRoom.generate_grove(int(next.layout_seed)),
		next.Zones.STONES: ForestRoom.generate_sendero_terrain(next.layout_seed, true),
	}
	next.branch_layout = BranchLayout.generate(next.layout_seed, not next.mixed_linde and int(state.narrow_streak) < Store.MAX_NARROW_STREAK)
	next.entry_layout = EntryLayout.generate(next.layout_seed, int(state.get("last_entry_route", -1)))
	next.sendero_events = {"v": 1}
	if paired_spitters_enabled:
		next.sendero_events.paired_spitters = true
	if enemy_prototypes_enabled:
		next.sendero_events.enemy_prototypes = true

## Bosque de prueba: el Sendero repetido como si fueran pisos nuevos. No guarda partida ni da materiales.
func start_forest_test(floor_number: int) -> void:
	if not forest_test_visible or is_instance_valid(route) or _menu_open():
		return
	_open_forest_floor(Slots.fresh(RunProgress.VERSION, floor_number).merged({"test": true}))

func _open_forest_floor(progress: Dictionary, before: Node2D = null) -> void:
	var next = Route.instantiate()
	next.campaign_route = true
	next.ascent_practice = true
	next.counter_style = state.style == Estilos.COUNTER
	next.berserker_style = state.style == Estilos.BERSERKER
	next.guardian_style = not next.counter_style and not next.berserker_style  # sin especialización, se prueba el Guardián
	next.combat.prepare_kit(state.potion_kit)
	next.weapon = state.get("weapon", "sword")
	next.weapon_addons = state[Forge.key(next.weapon, "weapon_addons")].duplicate()
	next.layout_seed = _next_layout_seed()
	next.mixed_linde = (int(next.layout_seed) & Layout.MIXED_MASK) == Layout.MIXED_MASK
	next.upgrade_offer = Upgrade.offer_for_seed(next.layout_seed)
	_generate_sendero(next)
	next.run_progress = progress
	next.zone = next.Zones.ENTRY
	next.spitter_enabled = true
	next.trial_enabled = true
	add_child(next)
	if before != null:
		next.carry_from(before)
	next._refresh_vitals()
	next.combat.message = "Piso %d de prueba · la campaña queda en pausa." % progress.floor
	next._sync()
	_open_route(next)

## Apunta lo que dio de sí el piso y abre el siguiente.
func _next_forest_floor() -> void:
	var before: Node2D = route
	_log_forest_floor(before)
	remove_child(before)
	returning = false
	_open_forest_floor(Slots.next_floor(before.run_progress), before)
	before.queue_free()

func _log_forest_floor(finished: Node2D) -> void:
	if OS.get_cmdline_user_args().has("--test-mode"):
		return
	var progress: Dictionary = finished.run_progress
	var names := PackedStringArray()
	for id: String in progress.choices:
		names.append("%s %d" % [Upgrade.display_name(id), progress.ranks[id]])
	var file := FileAccess.open(FOREST_LOG, FileAccess.READ_WRITE if FileAccess.file_exists(FOREST_LOG) else FileAccess.WRITE)
	if file == null:
		return
	file.seek_end()
	file.store_line("%s · piso %d · %s · %s · %d s · %d de vida perdida · %s" % [Time.get_datetime_string_from_system(), progress.floor,
		finished.route_outcome, finished.weapon, roundi(finished.floor_time), finished.floor_damage, ", ".join(names)])

func start_slope_test() -> void:
	if not slope_test_visible or is_instance_valid(route) or _menu_open():
		return
	var next = Route.instantiate()
	next.campaign_route = true
	next.ascent_enabled = true
	next.lookout_watch = true
	next.ridge_ram = true
	next.ascent_practice = true
	next.zone = next.Zones.SLOPE
	next.layout_seed = 0
	next.combat.prepare_kit(state.potion_kit)
	add_child(next)
	next.combat.message = "Prueba de las Laderas · la campaña queda en pausa."
	next._sync()
	_open_route(next)

func _open_route(next: Node2D) -> void:
	route = next
	route.ascent_gate_open = ascent_in_expeditions or route.ascent_practice
	route.route_changed.connect(_on_route_changed)
	route.heavy_hint_seen = state.get("heavy_hint_seen", false)
	route.heavy_hint_requested.connect(_show_heavy_hint)
	pueblo.enabled = false
	village.hide()
	_mostrar_pueblo_3d(false)

func _show_heavy_hint() -> void:
	if state.get("heavy_hint_seen", false):
		return
	var candidate := state.duplicate(true)
	candidate.heavy_hint_seen = true
	if _commit(candidate):
		route.heavy_hint_seen = true
		route.heavy_hint_time = route.HEAVY_HINT_DURATION

func _commit(candidate: Dictionary) -> bool:
	if candidate == state:
		return true
	if store != null and not store.write(candidate):
		notice = store.last_error
		return false
	state = candidate
	return true

func _on_route_changed() -> void:
	if not is_instance_valid(route) or returning:
		return
	var outcome: String = route.route_outcome
	if route.ascent_practice:
		if outcome == "won" and route.run_progress.has("ranks") and int(route.run_progress.floor) < Slots.MAX_FLOOR:
			returning = true
			_con_tinta.call_deferred(_next_forest_floor)
		elif not outcome.is_empty():
			if route.run_progress.has("ranks"):
				_log_forest_floor(route)
			_schedule_return()
		return
	var candidate := state.duplicate(true)
	if outcome.is_empty():
		candidate.active_run = route.snapshot_run()
	else:
		var wood: int = route.cargo_count()
		var ore: int = route.ore_count()
		if outcome != "lost":
			wood = mini(wood, Store.MAX_BANK - int(candidate.bank))
			candidate.bank = int(candidate.bank) + wood
			var banked_ore: int = candidate.get("bank_ore", 0)
			ore = mini(ore, Store.MAX_BANK - banked_ore)
			if ore > 0:
				candidate["bank_ore"] = banked_ore + ore
			var carried: Dictionary = route.essence_counts()
			var banked_essences: Dictionary = candidate.get("bank_essences", {}).duplicate()
			for key in carried:
				if carried[key] > 0:
					banked_essences[key] = mini(int(banked_essences.get(key, 0)) + carried[key], Store.MAX_BANK)
			if not banked_essences.is_empty():
				candidate["bank_essences"] = banked_essences
		candidate.last_result = {"outcome": outcome, "wood": wood}
		if ore > 0:
			candidate.last_result["ore"] = ore
		candidate.active_run = {}
	if not _commit(candidate):
		route.save_error = notice
		route._sync()
		return
	notice = ""
	if not route.save_error.is_empty():
		route.save_error = ""
		route._sync()
	if not outcome.is_empty():
		_schedule_return()

func _schedule_return() -> void:
	returning = true
	if route.is_falling():
		get_tree().create_timer(route.FALL_VISUAL_DURATION).timeout.connect(_con_tinta.bind(_return_to_village))
	else:
		_con_tinta.call_deferred(_return_to_village)

func _return_to_village() -> void:
	var resultado: Dictionary = state.get("last_result", {})
	madera_por_llegar = int(resultado.get("wood", 0)) if resultado.get("outcome", "") != "lost" else 0
	if is_instance_valid(route):
		remove_child(route)
		route.queue_free()
	route = null
	returning = false
	village.show()
	_mostrar_pueblo_3d(true)
	pueblo.enabled = true
	pueblo.refresh()
	_sync_village()
	depart_button.grab_focus()

## Cambio entre el pueblo y la expedición con tinta que inunda (tinta_transicion.gd): la gota cae
## sobre Caelan y cubre la pantalla, debajo se hace el cambio (montar la expedición cuesta casi un
## segundo, que así no se ve) y la tinta se seca sobre la escena nueva. Mientras se seca, la ruta
## espera quieta. En las pruebas el cambio es inmediato.
func _con_tinta(cambio: Callable) -> void:
	if OS.get_cmdline_user_args().has("--test-mode"):
		cambio.call()
		return
	if is_instance_valid(tinta_en_curso):
		return  # ya hay un cambio en marcha (p. ej., dos pulsaciones de «Iniciar expedición»)
	var tinta := TintaTransicion.new()
	tinta.origen = _caelan_en_pantalla()
	tinta_en_curso = tinta
	add_child(tinta)
	pueblo.enabled = false
	tinta.cubierta.connect(func():
		cambio.call()
		if is_instance_valid(route):
			route.process_mode = Node.PROCESS_MODE_DISABLED
			if is_instance_valid(route.vista):  # la maqueta sí se monta: la sala se construye en su _process
				route.vista.process_mode = Node.PROCESS_MODE_ALWAYS
		else:
			pueblo.enabled = false)
	tinta.terminada.connect(func():
		if is_instance_valid(route):
			route.process_mode = Node.PROCESS_MODE_INHERIT
			if is_instance_valid(route.vista):
				route.vista.process_mode = Node.PROCESS_MODE_INHERIT
		else:
			pueblo.enabled = not _menu_open()
			if madera_por_llegar > 0:
				_madera_al_almacen(madera_por_llegar)
				madera_por_llegar = 0)

## Al volver con madera, los trozos saltan de Caelan al almacén y el contador sube uno a uno.
func _madera_al_almacen(cantidad: int) -> void:
	var capa := CanvasLayer.new()
	capa.layer = 10
	add_child(capa)
	var desde := _caelan_en_pantalla()
	var hasta := bank_label.get_global_rect()
	hasta = Rect2(hasta.end.x - 60.0, hasta.position.y, 40.0, hasta.size.y)  # sobre la cifra
	var final := int(state.bank)
	var trozos := mini(cantidad, 12)  # con mucha madera, cada trozo vale por varios
	var contados := 0
	bank_label.text = "Almacén · %d madera" % (final - cantidad)
	bank_label.pivot_offset = bank_label.size / 2.0
	var vuelo := create_tween().set_parallel()
	for i in trozos:
		var trozo := Panel.new()
		var estilo := StyleBoxFlat.new()
		estilo.bg_color = Color("a8743f")  # madera, con contorno de tinta y filo de papel como los recortables
		estilo.border_color = Color("281820")
		estilo.set_border_width_all(2)
		estilo.shadow_color = Color("d9cbb0")
		estilo.shadow_size = 2
		trozo.add_theme_stylebox_override("panel", estilo)
		trozo.size = Vector2(26, 13)
		trozo.pivot_offset = trozo.size / 2.0
		trozo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		trozo.visible = false
		capa.add_child(trozo)
		var llegada := hasta.get_center() + Vector2(randf_range(-10, 10), randf_range(-4, 4))
		var cima := (desde + llegada) / 2.0 + Vector2(randf_range(-60, 60), -180.0)  # sube en arco
		var giro := randf_range(-2.5, 2.5) * TAU
		var suma := ceili(float(cantidad - contados) / (trozos - i))  # lo que aporta este trozo
		contados += suma
		var hasta_ahora := contados
		vuelo.tween_callback(trozo.show).set_delay(0.09 * i)
		vuelo.tween_method(func(k: float):
			trozo.position = desde.lerp(cima, k).lerp(cima.lerp(llegada, k), k) - trozo.pivot_offset
			trozo.rotation = giro * k
			trozo.scale = Vector2.ONE * lerpf(1.3, 0.8, k), 0.0, 1.0, 0.55) 			.set_delay(0.09 * i).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		vuelo.tween_callback(func():
			trozo.queue_free()
			preload("res://realtime/sonido.gd").tocar(self, "madera", -20.0, 0.12)
			bank_label.text = "Almacén · %d madera" % (final - cantidad + hasta_ahora)
			var pulso := create_tween()
			pulso.tween_property(bank_label, "scale", Vector2.ONE * 1.12, 0.06)
			pulso.tween_property(bank_label, "scale", Vector2.ONE, 0.12)).set_delay(0.09 * i + 0.55)
	vuelo.chain().tween_callback(capa.queue_free)

## Dónde está Caelan en la pantalla ahora mismo: en la maqueta de la ruta o en la del pueblo.
func _caelan_en_pantalla() -> Vector2:
	if is_instance_valid(route) and is_instance_valid(route.vista):
		return route.vista.camara.unproject_position(route.vista.a_3d(route.player, 0.5))
	if is_instance_valid(route):
		return route.player
	if is_instance_valid(pueblo_3d):
		return pueblo_3d.camara.unproject_position(pueblo_3d.a_3d(pueblo.at, 0.5))
	return get_viewport().get_visible_rect().size / 2.0

func _notification(what: int) -> void:
	if state.is_empty():
		return
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_on_route_changed()
		if not is_instance_valid(route) or route.save_error.is_empty():
			get_tree().quit()
	elif what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		_on_route_changed()
