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
const Layout = preload("res://realtime/route_layout.gd")
const Upgrade = preload("res://realtime/run_upgrade.gd")
const ForestRoom = preload("res://realtime/forest_room.gd")
const BranchLayout = preload("res://realtime/branch_layout.gd")
const EntryLayout = preload("res://realtime/entry_layout.gd")
const RunProgress = preload("res://realtime/run_progress.gd")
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
var counter_toggle: CheckButton
var guardian_toggle: CheckButton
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
var notice := ""
var blocked := false
var returning := false
var slope_test_visible := false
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
	for tipo in ["Button", "CheckButton"]:  # dentro de un panel: aguada sin filo de papel
		for estado in estados:
			skin.set_stylebox(estado, tipo, EstiloTinta.new(estados[estado], true))
	skin.set_stylebox("panel", "Panel", EstiloTinta.new())
	village.theme = skin

	pueblo = Pueblo.new()
	pueblo.name = "Pueblo"
	pueblo.slope_test_visible = slope_test_visible
	pueblo.interact.connect(func(target: String):
		if target == "depart":
			_con_tinta(depart)
		elif target == "slope_test":
			_con_tinta(start_slope_test)
		elif target == "projects":
			_open_botica()
		elif target == "forge":
			_open_forge())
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
	counter_toggle = CheckButton.new()
	counter_toggle.name = "CounterStyle"
	counter_toggle.text = "Contraataque · prueba"
	counter_toggle.tooltip_text = "Reemplaza el bloqueo por un parry e incluye mejoras de contraataque."
	_place(counter_toggle, Rect2(880, 570, 236, 32))  # separado del botón: dos manchas pegadas se pisan
	guardian_toggle = CheckButton.new()
	guardian_toggle.name = "GuardianStyle"
	guardian_toggle.text = "Guardián · prueba"
	guardian_toggle.tooltip_text = "El bloqueo para todo el daño en todas direcciones, pero cada golpe parado cuesta estamina."
	_place(guardian_toggle, Rect2(880, 474, 236, 32))  # más arriba: las manchas de tinta no se tocan
	# Sin ninguno de los dos, el Guerrero base; son excluyentes.
	counter_toggle.toggled.connect(func(on: bool) -> void: if on: guardian_toggle.button_pressed = false)
	guardian_toggle.toggled.connect(func(on: bool) -> void: if on: counter_toggle.button_pressed = false)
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
	for suelto: Control in [botica_button, forge_button, counter_toggle, guardian_toggle, depart_button]:  # botones sueltos sobre la maqueta: salpicadura entera
		for estado in estados:
			suelto.add_theme_stylebox_override(estado, EstiloTinta.new(estados[estado]))
	_build_botica_menu()
	_build_forge_menu()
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

func _build_forge_menu() -> void:
	forge_menu = ColorRect.new()
	forge_menu.color = botica_menu.color
	village.add_child(forge_menu)
	forge_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := Panel.new()
	forge_menu.add_child(panel)
	Encuadre.anclar(panel, Rect2(316, 96, 520, 576))
	var title := _label("Herrería", 34, GOLD)
	title.add_theme_font_override("font", DISPLAY)
	_place_botica(panel, title, Rect2(32, 24, 456, 42))
	forge_note = _label("", 17, MUTED)
	forge_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_place_botica(panel, forge_note, Rect2(32, 78, 456, 55))
	forge_build_button = Button.new()
	forge_build_button.text = "Reconstruir · %d madera" % Forge.FORGE_COST
	forge_build_button.pressed.connect(rebuild_forge)
	_place_botica(panel, forge_build_button, Rect2(32, 146, 456, 44))
	temper_button = Button.new()
	temper_button.pressed.connect(temper_forge)
	_place_botica(panel, temper_button, Rect2(32, 146, 456, 44))  # ocupa el sitio de la obra, que ya no hace falta
	var index := 0
	for id: String in Forge.ADDONS:
		var button := Button.new()
		button.pressed.connect(_press_addon.bind(id))
		_place_botica(panel, button, Rect2(32, 200 + index * 50, 456, 44))
		addon_buttons[id] = button
		index += 1
	forge_back = Button.new()
	forge_back.text = "Volver al pueblo"
	forge_back.pressed.connect(_close_forge)
	_place_botica(panel, forge_back, Rect2(32, 510, 456, 44))
	forge_menu.hide()

func _open_forge() -> void:
	if is_instance_valid(route):
		return
	forge_menu.show()
	preload("res://realtime/sonido.gd").tocar(self, "pagina-abrir", -6.0)
	pueblo.enabled = false
	_sync_village()
	var button: Button = addon_buttons.values()[0] if state.forge else forge_build_button
	(forge_back if button.disabled else button).grab_focus()

func _close_forge() -> void:
	forge_menu.hide()
	pueblo.enabled = true
	_sync_village()
	forge_button.grab_focus()

func _menu_open() -> bool:
	return botica_menu.visible or (is_instance_valid(forge_menu) and forge_menu.visible)

func _temper_cost() -> int:
	return Forge.TEMPER_COSTS[int(state.slots) - 1] if int(state.slots) < Forge.MAX_SLOTS else 0

## Templar abre el siguiente hueco; no sube ningún número.
func temper_forge() -> bool:
	if not _can_prepare() or not state.forge or int(state.slots) >= Forge.MAX_SLOTS or int(state.get("bank_ore", 0)) < _temper_cost():
		return false
	var candidate := state.duplicate(true)
	candidate.bank_ore -= _temper_cost()
	candidate.slots += 1
	var saved := _commit(candidate)
	if saved:
		notice = ""
	_sync_village()
	return saved

## El mismo botón fabrica el añadido y, ya fabricado, lo pone o lo quita.
func _press_addon(id: String) -> void:
	if state.addons.has(id):
		equip_addon(id)
	else:
		craft_addon(id)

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
		_play_obra(_open_forge)
		return saved
	_sync_village()
	return saved

func _can_afford_addon(id: String) -> bool:
	if Forge.ELEMENTS.has(id):
		return int(state.get("bank_essences", {}).get(id, 0)) >= Forge.ADDON_COST
	return int(state.bank) >= Forge.STAT_WOOD_COST and int(state.get("bank_ore", 0)) >= Forge.STAT_ORE_COST

func craft_addon(id: String) -> bool:
	if not _can_prepare() or not state.forge or not Forge.ADDONS.has(id) or state.addons.has(id) or not _can_afford_addon(id):
		return false
	var candidate := state.duplicate(true)
	if Forge.ELEMENTS.has(id):
		candidate.bank_essences[id] -= Forge.ADDON_COST
	else:
		candidate.bank -= Forge.STAT_WOOD_COST
		candidate.bank_ore -= Forge.STAT_ORE_COST
	candidate.addons.append(id)
	var saved := _commit(candidate)
	if saved:
		notice = ""
	_sync_village()
	return saved

## Pone el añadido si queda hueco, o lo quita si ya está puesto.
func equip_addon(id: String) -> bool:
	if not _can_prepare() or not state.addons.has(id):
		return false
	var worn: bool = state.weapon_addons.has(id)
	if not worn and state.weapon_addons.size() >= int(state.slots):
		return false
	var candidate := state.duplicate(true)
	if worn:
		candidate.weapon_addons.erase(id)
	else:
		candidate.weapon_addons.append(id)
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

func _unhandled_input(event: InputEvent) -> void:
	if is_instance_valid(botica_menu) and botica_menu.visible and event.is_action_pressed("ui_cancel"):
		_close_botica()
		get_viewport().set_input_as_handled()
	elif is_instance_valid(forge_menu) and forge_menu.visible and event.is_action_pressed("ui_cancel"):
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
	counter_toggle.visible = generate_sendero and not active
	counter_toggle.disabled = blocked or _menu_open()
	guardian_toggle.visible = counter_toggle.visible
	guardian_toggle.disabled = counter_toggle.disabled
	pueblo.botica = state.botica
	pueblo.forge = state.forge
	forge_button.text = " · ".join(["Herrería"] + state.weapon_addons.map(func(id: String) -> String: return Forge.ADDONS[id]))
	forge_build_button.visible = not state.forge
	forge_build_button.disabled = not _can_prepare() or int(state.bank) < Forge.FORGE_COST
	temper_button.visible = state.forge
	temper_button.text = "Templar · %d mineral · hueco %d de %d" % [_temper_cost(), int(state.slots) + 1, Forge.MAX_SLOTS] if int(state.slots) < Forge.MAX_SLOTS else "Temple completo · %d huecos" % Forge.MAX_SLOTS
	temper_button.disabled = not _can_prepare() or int(state.slots) >= Forge.MAX_SLOTS or int(state.get("bank_ore", 0)) < _temper_cost()
	var full: bool = state.weapon_addons.size() >= int(state.slots)
	if active:
		forge_note.text = "Puedes cambiar los añadidos cuando termine tu expedición activa."
	elif not notice.is_empty():
		forge_note.text = notice
	elif state.forge:
		forge_note.text = "Huecos · %d de %d ocupados. Ponerlos y quitarlos no cuesta nada; templar con mineral abre más." % [state.weapon_addons.size(), int(state.slots)]
	else:
		forge_note.text = "Almacén · %d / %d madera. Reconstruye la herrería para forjar añadidos." % [state.bank, Forge.FORGE_COST]
	for id: String in addon_buttons:
		var button: Button = addon_buttons[id]
		button.visible = state.forge
		var worn: bool = state.weapon_addons.has(id)
		if state.addons.has(id):
			button.text = "%s · %s" % [Forge.ADDONS[id], "puesto · quitar" if worn else "poner"]
			button.disabled = not _can_prepare() or (not worn and full)
		else:
			var price := "%d / %d esencias" % [int(banked_essences.get(id, 0)), Forge.ADDON_COST] if Forge.ELEMENTS.has(id) else "%d madera · %d mineral" % [Forge.STAT_WOOD_COST, Forge.STAT_ORE_COST]
			button.text = "%s · fabricar · %s" % [Forge.ADDONS[id], price]
			button.disabled = not _can_prepare() or not _can_afford_addon(id)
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
		next.weapon_addons = state.weapon_addons.duplicate()
		next.layout_seed = _next_layout_seed()
		if int(state.narrow_streak) >= Store.MAX_NARROW_STREAK:
			next.layout_seed &= ~Layout.LINDE_MASK
		else:
			next.mixed_linde = (int(next.layout_seed) & Layout.MIXED_MASK) == Layout.MIXED_MASK
		next.upgrade_offer = Upgrade.offer_for_seed(next.layout_seed)
		if generate_sendero:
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
			if weaver_trial_enabled and not state.get("weaver_trial_used", false):
				next.sendero_events.weaver_trial = true
			next.run_progress = RunProgress.fresh()
			if ice_trial_enabled and not state.get("ice_trial_used", false):
				next.run_progress.ice_trial = true
			next.counter_style = counter_toggle.button_pressed
			next.guardian_style = guardian_toggle.button_pressed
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
		if not outcome.is_empty():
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
