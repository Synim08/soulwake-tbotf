extends Control

const Route = preload("res://realtime/exploration.tscn")
const Store = preload("res://realtime/expedition_store.gd")
const Pueblo = preload("res://realtime/pueblo.gd")
const Pueblo3D = preload("res://realtime/pueblo_3d.gd")
const PANEL_HUD = preload("res://hud/assets/panel.svg")
const Kits = preload("res://realtime/potion_kit.gd")
const Layout = preload("res://realtime/route_layout.gd")
const Upgrade = preload("res://realtime/run_upgrade.gd")
const ForestRoom = preload("res://realtime/forest_room.gd")
const BranchLayout = preload("res://realtime/branch_layout.gd")
const EntryLayout = preload("res://realtime/entry_layout.gd")
const RunProgress = preload("res://realtime/run_progress.gd")
const BODY = preload("res://hud/assets/fonts/AtkinsonHyperlegible-Regular.ttf")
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
var botica_button: Button
var botica_menu: ColorRect
var botica_note: Label
var build_button: Button
var botica_back: Button
var kit_buttons: Dictionary = {}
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
	skin.default_font = BODY
	skin.default_font_size = 18
	skin.set_color("font_color", "Label", INK)
	skin.set_color("font_color", "Button", INK)
	skin.set_stylebox("normal", "Button", _surface("253c32", "aa8e62"))
	skin.set_stylebox("hover", "Button", _surface("365244", "edca89"))
	skin.set_stylebox("pressed", "Button", _surface("182d26", "edca89"))
	skin.set_stylebox("disabled", "Button", _surface("202c26", "596354"))
	village.theme = skin

	pueblo = Pueblo.new()
	pueblo.name = "Pueblo"
	pueblo.slope_test_visible = slope_test_visible
	pueblo.interact.connect(func(target: String):
		if target == "depart":
			depart()
		elif target == "slope_test":
			start_slope_test()
		elif target == "projects":
			_open_botica())
	village.add_child(pueblo)

	for marco in [Rect2(28, 22, 520, 92), Rect2(612, 24, 512, 58)]:  # el título y el almacén, legibles sobre la maqueta
		var placa := Panel.new()
		placa.mouse_filter = Control.MOUSE_FILTER_IGNORE
		placa.add_theme_stylebox_override("panel", _surface("182a23", "655a44"))
		_place(placa, marco)
	var header := _label("Pueblo", 36, GOLD)
	header.add_theme_font_override("font", DISPLAY)
	_place(header, Rect2(44, 33, 520, 48))
	bank_label = _label("", 21, INK)
	bank_label.name = "Bank"
	bank_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_place(bank_label, Rect2(630, 35, 470, 36))
	var instruction := _label("WASD / flechas para caminar · E para interactuar", 16, MUTED)
	_place(instruction, Rect2(44, 76, 820, 26))

	var footer := Panel.new()
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.add_theme_stylebox_override("panel", _surface("182a23", "655a44"))
	_place(footer, Rect2(38, 623, 1076, 108))
	result_label = _label("", 21, INK)
	_place(result_label, Rect2(62, 637, 700, 29))
	notice_label = _label("", 17, MUTED)
	notice_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_place(notice_label, Rect2(62, 670, 690, 49))
	depart_button = Button.new()
	depart_button.name = "Depart"
	depart_button.pressed.connect(depart)
	_place(depart_button, Rect2(805, 653, 281, 48))
	counter_toggle = CheckButton.new()
	counter_toggle.name = "CounterStyle"
	counter_toggle.text = "Contraataque · prueba"
	counter_toggle.tooltip_text = "Reemplaza el bloqueo por un parry e incluye mejoras de contraataque."
	_place(counter_toggle, Rect2(805, 580, 281, 38))
	botica_button = Button.new()
	botica_button.name = "Apothecary"
	botica_button.text = "Botica de campaña"
	botica_button.pressed.connect(_open_botica)
	_place(botica_button, Rect2(852, 92, 272, 44))
	_build_botica_menu()
	depart_button.grab_focus()

func _build_botica_menu() -> void:
	botica_menu = ColorRect.new()
	botica_menu.color = Color(0.06, 0.05, 0.045, 0.76)
	village.add_child(botica_menu)
	botica_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", _surface("182a23", "aa8e62"))
	botica_menu.add_child(panel)
	panel.position = Vector2(316, 202)
	panel.size = Vector2(520, 364)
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

func _place_botica(parent: Control, item: Control, rect: Rect2) -> void:
	parent.add_child(item)
	item.position = rect.position
	item.size = rect.size

func _open_botica() -> void:
	if is_instance_valid(route):
		return
	botica_menu.show()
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
	_sync_village()
	if saved and botica_menu.visible:
		kit_buttons[state.potion_kit].grab_focus()
	return saved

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

func _surface(fill: String, border: String) -> StyleBoxTexture:
	## El marco de la HUD del juego (hud/assets/panel.svg); el borde indica el estado del botón.
	var surface := StyleBoxTexture.new()
	surface.texture = PANEL_HUD
	surface.texture_margin_left = 16
	surface.texture_margin_right = 16
	surface.texture_margin_top = 16
	surface.texture_margin_bottom = 16
	surface.content_margin_left = 14
	surface.content_margin_right = 14
	surface.modulate_color = Color(border).lerp(Color.WHITE, 0.55)
	return surface

func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

func _place(control: Control, rect: Rect2) -> void:
	village.add_child(control)
	control.position = rect.position
	control.size = rect.size

func _sync_village() -> void:
	bank_label.text = "Almacén · %d madera" % int(state.bank)
	var ore_bank: int = state.get("bank_ore", 0)
	if ore_bank > 0:
		bank_label.text += " · %d mineral" % ore_bank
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
	depart_button.disabled = blocked or botica_menu.visible
	counter_toggle.visible = generate_sendero and not active
	counter_toggle.disabled = blocked or botica_menu.visible
	pueblo.botica = state.botica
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
	if blocked or is_instance_valid(route) or botica_menu.visible:
		return
	var next = Route.instantiate()
	next.campaign_route = true
	if state.active_run.is_empty():
		next.combat.prepare_kit(state.potion_kit)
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
	if not slope_test_visible or is_instance_valid(route) or botica_menu.visible:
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
		get_tree().create_timer(route.FALL_VISUAL_DURATION).timeout.connect(_return_to_village)
	else:
		_return_to_village.call_deferred()

func _return_to_village() -> void:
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

func _notification(what: int) -> void:
	if state.is_empty():
		return
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_on_route_changed()
		if not is_instance_valid(route) or route.save_error.is_empty():
			get_tree().quit()
	elif what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		_on_route_changed()
