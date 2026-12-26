extends Control
## Interfaz del prototipo. Solo presenta el estado recibido de la arena.

signal resume_requested
signal restart_requested
signal show_damage_changed(enabled: bool)
signal show_charge_numbers_changed(enabled: bool)
signal upgrade_chosen(choice: String)
signal reroll_requested
signal forget_picked(id: String)
signal spring_chosen(choice: String)
signal pact_accepted
signal altar_closed

const Upgrade = preload("res://realtime/run_upgrade.gd")
const Slots = preload("res://realtime/run_slots.gd")
const Fork = preload("res://realtime/route_fork.gd")
const Combat = preload("res://realtime/combat_state.gd")
const PIXEL_FONT = preload("res://hud/assets/fonts/PixelifySans-Variable.ttf")
const Encuadre = preload("res://realtime/encuadre.gd")
const EstiloTinta = preload("res://hud/estilo_tinta.gd")
const POTION_ICON = preload("res://realtime/assets/potion.svg")
const INK := Color("f0e4cb")
const GOLD := Color("dfb97a")
const MUTED := Color("b0baae")
const TEAL := Color("83d8b0")
const DANGER := Color("ffa994")

var _state: Dictionary = {}
var _status := "active"
var _paused := false
var _confirm_restart := false
var _show_damage := true
var _show_charge_numbers := true
var _health: ProgressBar
var _health_amount: Label
var _stamina: ProgressBar
var _stamina_amount: Label
var _mana: ProgressBar
var _mana_amount: Label
var _player_mode: Label
var _keyboard_controls: Label
var _pad_controls: Label
var _controls_box: Control  # los controles, solo en la pausa
const KEYBOARD_CONTROLS := "WASD  mover  ·  Ratón  apuntar  ·  Izq.  ataque  ·  Der. / F  pesado  ·  Espacio  %s  ·  Q  poción  ·  R  pulso  ·  Esc  pausa"
const PAD_CONTROLS := "Stick izq.  mover  ·  Stick der.  apuntar  ·  X  ataque  ·  Y  pesado  ·  LB  %s  ·  B  poción  ·  RB  pulso  ·  Start  pausa"
var _potions: Label
var _charge: ProgressBar
var _charge_note: Label
var _enemies: Label
var _location: Label
var _message: Label
var _active_upgrade: Label
var _overlay: ColorRect
const MODAL := Rect2(316, 174, 520, 414)
var _modal_title: Label
var _modal_note: Label
var _resume: Button
var _restart: Button
var _damage_option: CheckButton
var _charge_option: CheckButton
var _upgrade_choices: Control
var _modal: Panel
var _reroll: Button  # solo con huecos y rangos
var _upgrade_cards: Dictionary = {}
var _spring_choices: Control
var _first_spring: Button
var _altar_choices: Control
var _oblivion_list: Control  # altar del olvido: lo que llevas, para elegir qué olvidar
var _oblivion_back: Button
var _decline_pact: Button
var _resonant_hint: Label  # estos dos hablan de bloquear, y el Berserker no bloquea
var _pact_hint: Label

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var skin := Theme.new()
	skin.default_font = PIXEL_FONT
	skin.default_font_size = 17
	skin.set_color("font_color", "Label", INK)
	skin.set_color("font_color", "Button", INK)
	skin.set_color("font_hover_color", "Button", Color("fff1cd"))
	skin.set_color("font_pressed_color", "Button", Color("fff1cd"))
	# los botones van dentro de la mancha del menú: aguada sin filo; el foco la aclara
	for type in ["Button", "CheckButton"]:
		skin.set_stylebox("normal", type, EstiloTinta.new(Color.WHITE, true))
		skin.set_stylebox("hover", type, EstiloTinta.new(Color(1.5, 1.35, 1.4), true))
		skin.set_stylebox("pressed", type, EstiloTinta.new(Color(0.75, 0.75, 0.8), true))
		skin.set_stylebox("focus", type, EstiloTinta.new(Color(1.6, 1.45, 1.5, 0.5), true))
	theme = skin
	_build_board()
	_build_overlay()
	set_preferences(_show_damage, _show_charge_numbers)
	sync(_state)
	_refresh_overlay()

func _build_board() -> void:
	var band := ColorRect.new()
	band.name = "CombatBoard"
	band.color = Color("101e19")
	_put(band, self, Rect2(0, 624, 1152, 144))
	band.hide()  # sustituida por la HUD del juego (hud/compact_hud); los controles viven en la pausa
	var edge := ColorRect.new()
	edge.color = Color("8e744c")
	_put(edge, band, Rect2(0, 0, 1152, 2))
	var fighter := _panel(band, "Fighter", Rect2(18, 8, 384, 92))
	_label(fighter, "Caelan", Rect2(15, 4, 185, 21), 21, GOLD, PIXEL_FONT)
	_player_mode = _label(fighter, "", Rect2(210, 5, 159, 20), 15, MUTED)
	_player_mode.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_label(fighter, "VIDA", Rect2(15, 24, 85, 20), 14, INK, PIXEL_FONT)
	_label(fighter, "ESTAMINA", Rect2(15, 44, 85, 20), 14, INK, PIXEL_FONT)
	_label(fighter, "MANÁ", Rect2(15, 64, 85, 20), 14, INK, PIXEL_FONT)
	_health = _bar(fighter, "HealthBar", Rect2(105, 27, 264, 15), Color("b4523e"))
	_stamina = _bar(fighter, "StaminaBar", Rect2(105, 47, 264, 15), Color("4e9d72"))
	_mana = _bar(fighter, "ManaBar", Rect2(105, 67, 264, 15), Color("426eb0"))
	_health_amount = _meter_caption(fighter, "HealthValue", Rect2(107, 24, 256, 21))
	_stamina_amount = _meter_caption(fighter, "StaminaValue", Rect2(107, 44, 256, 21))
	_mana_amount = _meter_caption(fighter, "ManaValue", Rect2(107, 64, 256, 21))

	var potion := _panel(band, "Potion", Rect2(411, 8, 288, 92))
	var icon := TextureRect.new()
	icon.texture = POTION_ICON
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_put(icon, potion, Rect2(11, 7, 26, 28))
	_label(potion, "Poción", Rect2(43, 9, 147, 22), 21, GOLD, PIXEL_FONT)
	_potions = _label(potion, "", Rect2(197, 8, 74, 23), 18, INK, PIXEL_FONT)
	_potions.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_charge = _bar(potion, "PotionCharge", Rect2(15, 42, 258, 13), Color("9f679e"))
	_charge_note = _label(potion, "", Rect2(15, 60, 258, 21), 15, MUTED)
	_charge_note.name = "PotionChargeNote"

	var encounter := _panel(band, "Encounter", Rect2(708, 8, 426, 92))
	_location = _label(encounter, "Claro de savia", Rect2(15, 8, 395, 24), 21, GOLD, PIXEL_FONT)
	_enemies = _label(encounter, "", Rect2(15, 32, 395, 20), 16, INK, PIXEL_FONT)
	_enemies.name = "EnemiesAlive"
	_message = _label(encounter, "", Rect2(15, 52, 395, 35), 14, MUTED)
	_message.name = "CombatMessage"
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_message.max_lines_visible = 2
	_message.clip_text = true
	_message.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_active_upgrade = _label(encounter, "", Rect2(15, 52, 395, 17), 13, GOLD)
	_active_upgrade.hide()


func _build_overlay() -> void:
	_overlay = ColorRect.new()
	_overlay.name = "PracticeMenu"
	_overlay.color = Color(0.06, 0.05, 0.045, 0.76)  # penumbra neutra, como la HUD; antes tiraba a verde
	_put(_overlay, self, Rect2(0, 0, 1152, 768))
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var container := _panel(_overlay, "Modal", MODAL)
	_modal = container
	_modal_title = _label(container, "", Rect2(24, 21, 472, 42), 36, GOLD, PIXEL_FONT)
	_modal_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_modal_note = _label(container, "", Rect2(34, 68, 452, 58), 19, INK)
	_modal_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_modal_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_controls_box = Control.new()
	_put(_controls_box, _overlay, Rect2(0, 0, 1152, 768))
	_controls_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label(_controls_box, "TECLADO", Rect2(23, 650, 90, 19), 14, GOLD, PIXEL_FONT)
	_keyboard_controls = _label(_controls_box, KEYBOARD_CONTROLS % "bloqueo", Rect2(105, 650, 1027, 19), 15, MUTED)
	_label(_controls_box, "MANDO", Rect2(23, 672, 90, 19), 14, GOLD, PIXEL_FONT)
	_pad_controls = _label(_controls_box, PAD_CONTROLS % "bloqueo", Rect2(105, 672, 1027, 19), 15, MUTED)
	_resume = _button(container, "Resume", "Volver al claro", Rect2(58, 143, 404, 48))
	_resume.pressed.connect(func(): resume_requested.emit())
	_damage_option = _check(container, "ShowDamage", "Números de daño", Rect2(58, 203, 404, 43))
	_damage_option.toggled.connect(_toggle_damage)
	_charge_option = _check(container, "ShowChargeNumbers", "Cifras de recarga de poción", Rect2(58, 252, 404, 43))
	_charge_option.toggled.connect(_toggle_charge_numbers)
	_restart = _button(container, "Restart", "Reiniciar prueba", Rect2(58, 318, 404, 48))
	_restart.pressed.connect(_on_restart)
	_upgrade_choices = Control.new()
	_put(_upgrade_choices, container, Rect2(0, 0, 520, 414))
	var choices := Upgrade.NAMES.merged(Upgrade.LEVEL_NAMES).merged(Upgrade.COUNTER_NAMES).merged(Upgrade.GUARDIAN_NAMES).merged(Upgrade.BERSERKER_NAMES).merged(Upgrade.DEFENSE_NAMES)
	for id: String in choices:
		var card := Control.new()
		_put(card, _upgrade_choices, Rect2(0, 0, 520, 414))
		var choice := _choice_button(card, id, choices[id], Upgrade.description(id), 0)
		choice.pressed.connect(upgrade_chosen.emit.bind(id))
		_upgrade_cards[id] = card
		var popup := _panel(card, "Synergy", Rect2(530, 138, 230, 108))  # al lado del panel, a la altura de su carta
		var text := _label(popup, "", Rect2(14, 8, 202, 92), 13, Color("edca89"))
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.clip_text = false
		text.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		popup.visible = false
		choice.mouse_entered.connect(_show_popup.bind(card))
		choice.focus_entered.connect(_show_popup.bind(card))
		choice.mouse_exited.connect(popup.hide)
		choice.focus_exited.connect(popup.hide)
	_resonant_hint = _upgrade_cards[Upgrade.RESONANT_GUARD].get_child(1)
	_reroll = _button(_upgrade_choices, "Reroll", "", Rect2(128, 488, 264, 40))
	_reroll.pressed.connect(reroll_requested.emit)
	_oblivion_back = _button(_upgrade_choices, "OblivionBack", "Volver", Rect2(128, 488, 264, 40))
	_oblivion_back.pressed.connect(func(): forget_picked.emit(""))
	_oblivion_list = Control.new()
	_put(_oblivion_list, container, Rect2(0, 0, 520, 560))
	for slot in Slots.MAX_SLOTS:
		var held := _button(_oblivion_list, "Forget%d" % slot, "", Rect2(58, 132 + slot * 43, 404, 38))
		held.pressed.connect(func(): forget_picked.emit(_state.run_progress.choices[slot]))
	var leave := _button(_oblivion_list, "Leave", "No olvidar nada", Rect2(128, 488, 264, 40))
	leave.pressed.connect(func(): altar_closed.emit())
	_spring_choices = Control.new()
	_put(_spring_choices, container, Rect2(0, 0, 520, 414))
	_first_spring = _choice_button(_spring_choices, Fork.HEALTH, "Recuperar vida", "Restaura hasta %d PV." % Fork.SPRING_HEALTH, 0)
	_first_spring.pressed.connect(spring_chosen.emit.bind(Fork.HEALTH))
	var mana := _choice_button(_spring_choices, Fork.MANA, "Recuperar maná", "Restaura hasta %d de maná." % int(Fork.SPRING_MANA), 1)
	mana.pressed.connect(spring_chosen.emit.bind(Fork.MANA))
	_altar_choices = Control.new()
	_put(_altar_choices, container, Rect2(0, 0, 520, 414))
	var accept := _choice_button(_altar_choices, "AcceptPact", "Aceptar el pacto", "", 0)
	accept.pressed.connect(func(): pact_accepted.emit())
	_pact_hint = _altar_choices.get_child(1)
	_decline_pact = _choice_button(_altar_choices, "DeclinePact", "Seguir sin pacto", "Conservas tu vida máxima.", 1)
	_decline_pact.pressed.connect(func(): altar_closed.emit())
	_overlay.hide()

func _choice_button(parent: Control, id: String, title: String, hint: String, index: int) -> Button:
	var top := 142.0 + index * 112.0
	var choice := _button(parent, id, title, Rect2(58, top, 404, 46))
	var description := _label(parent, hint, Rect2(20, top + 49, 480, 62), 15, MUTED)  # caben tres líneas
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.add_theme_constant_override("line_spacing", -3)  # sin esto la tercera línea no cabe
	description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	description.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	return choice

func sync(state: Dictionary) -> void:
	var changed_save_error: bool = _state.get("save_error", "") != state.get("save_error", "")
	var changed_upgrade_prompt: bool = _state.get("upgrade_pending", false) != state.get("upgrade_pending", false)
	var changed_offer: bool = _state.get("upgrade_offer", Upgrade.LEGACY_OFFER) != state.get("upgrade_offer", Upgrade.LEGACY_OFFER) or _state.get("run_progress", {}).get("level", 0) != state.get("run_progress", {}).get("level", 0)
	var changed_spring_prompt: bool = _state.get("spring_open", false) != state.get("spring_open", false)
	var changed_altar_prompt: bool = _state.get("altar_open", false) != state.get("altar_open", false) or _state.get("oblivion", {}) != state.get("oblivion", {})
	_state = state
	var new_status := str(state.get("status", "active"))
	var changed_status := _status != new_status
	_status = new_status
	if _health == null:
		return
	var hp := int(state.get("hp", 0))
	var max_hp := int(state.get("max_hp", 1))
	var stamina := float(state.get("stamina", 0.0))
	var max_stamina := int(state.get("max_stamina", 1))
	_health.max_value = maxi(1, max_hp)
	_health.value = hp
	_health_amount.text = "%d/%d" % [hp, max_hp]
	_health_amount.modulate = DANGER if hp <= max_hp * 0.25 else INK
	_stamina.max_value = maxi(1, max_stamina)
	_stamina.value = stamina
	_stamina_amount.text = "%d/%d" % [floori(stamina), max_stamina]
	_stamina_amount.modulate = DANGER if stamina < 1.0 else INK
	var mana := float(state.get("mana", 0.0))
	var max_mana := int(state.get("max_mana", 100))
	_mana.max_value = maxi(1, max_mana)
	_mana.value = mana
	_mana_amount.text = "%d/%d" % [floori(mana), max_mana]
	var mode := str(state.get("player_mode", "Listo"))
	_player_mode.text = mode
	var defense := "parry" if state.get("counter_style", false) else ("ataque de ira" if state.get("berserker_style", false) else "bloqueo")
	var rages: bool = state.get("berserker_style", false)
	_resonant_hint.text = "Recupera %d de maná al acertar con Espacio." % int(Upgrade.GUARD_MANA) if rages else Upgrade.description(Upgrade.RESONANT_GUARD)
	_pact_hint.text = "%s potencia tu próximo pesado un %d %%." % ["Acertar con Espacio" if rages else "Un bloqueo frontal sin ruptura", roundi((Combat.PACT_DAMAGE_MULTIPLIER - 1.0) * 100.0)]
	_keyboard_controls.text = KEYBOARD_CONTROLS % defense
	_pad_controls.text = PAD_CONTROLS % defense
	_player_mode.modulate = DANGER if mode == "Guardia rota" else MUTED
	var alive := int(state.get("enemies_alive", 0))
	var total := int(state.get("enemy_total", 0))
	_enemies.text = "Enemigos vivos  %d/%d" % [alive, total]
	if state.get("exploration", false):
		_location.text = "Sendero de prueba"
		_enemies.text += "   ·   Fuera de combate" if state.get("exit_open", false) else "   ·   En alerta o combate"
	if state.get("campaign_route", false):
		var place: String = {"entry":"Entrada", "forest":"Claro", "grove":"Arboleda", "crossing":"Tronco caído", "stones":"Mojones", "river":"Ribera", "edge":"Linde", "trial":"Ruinas", "threshold":"Umbral", "slope":"Laderas", "lookout":"Mirador", "ridge":"Explanada"}.get(state.get("zone", ""), "Sendero")
		_location.text = "%s · %d madera en riesgo" % [place, int(state.get("cargo", 0))]
		if state.get("ascent_practice", false):
			_location.text = "%s · prueba" % place
		if state.get("ore", 0) > 0:
			_location.text += " · %d mineral" % int(state.ore)
		if total == 0:
			_enemies.text = "Zona tranquila"
		var progress: Dictionary = state.get("run_progress", {})
		if not progress.is_empty():
			var next := int(progress.next)
			var exp := "%d/%d EXP" % [int(progress.xp), next] if next > 0 else "Nivel máx."
			var activity := "En calma" if state.get("exit_open", false) else "En combate"
			_enemies.text = "%d/%d enemigos · %s · Nv. %d · %s" % [alive, total, activity, progress.level + 1, exp]
	var save_error := str(state.get("save_error", ""))
	_message.text = str(state.get("message", "")) if save_error.is_empty() else save_error
	var upgrade: String = state.get("upgrade", "")
	var show_upgrade := not upgrade.is_empty() and save_error.is_empty()
	_active_upgrade.visible = show_upgrade
	_message.position.y = 69.0 if show_upgrade else 52.0
	_message.size.y = 21.0 if show_upgrade else 35.0
	_message.max_lines_visible = 1 if show_upgrade else 2
	if show_upgrade:
		_active_upgrade.text = Upgrade.NAMES[upgrade]
		if state.get("upgrade_charged", false):
			_active_upgrade.text += " listo"
		var second: String = state.get("second_upgrade", "")
		if not second.is_empty():
			_active_upgrade.text += " · " + Upgrade.NAMES[second]
			if state.get("second_upgrade_charged", false):
				_active_upgrade.text += " listo"
		if state.get("sap_pulse", false):
			_active_upgrade.text += " · Pulso de savia" if second.is_empty() else " · Pulso"
		if state.get("grove_cache_found", false):
			_active_upgrade.text += " · Filo de raíz"
		if state.get("pact", "") == Combat.RETALIATION_PACT:
			_active_upgrade.text += " · Represalia lista" if state.get("pact_charged", false) else " · Represalia"
		var level_choices: Array = state.get("run_progress", {}).get("choices", [])
		var names := PackedStringArray()
		for id: String in level_choices:
			names.append(Upgrade.display_name(id))
		_active_upgrade.tooltip_text = ", ".join(names)
		if not names.is_empty():
			_active_upgrade.text += " · +%d por nivel" % names.size()
	_refresh_charge()
	if changed_status:
		_paused = false
		_confirm_restart = false
		_refresh_overlay()
	elif changed_upgrade_prompt or (changed_offer and state.get("upgrade_pending", false)) or changed_spring_prompt or changed_altar_prompt or (changed_save_error and (_status in ["won", "lost"] or state.get("upgrade_pending", false) or state.get("spring_open", false) or state.get("altar_open", false))):
		_refresh_overlay()

func set_paused(paused: bool) -> void:
	if _paused == paused:
		return
	_paused = paused
	_confirm_restart = false
	_refresh_overlay()

func set_preferences(damage: bool, charge_numbers: bool) -> void:
	_show_damage = damage
	_show_charge_numbers = charge_numbers
	if _damage_option == null:
		return
	_damage_option.set_pressed_no_signal(damage)
	_charge_option.set_pressed_no_signal(charge_numbers)
	_refresh_charge()

func _toggle_damage(enabled: bool) -> void:
	_show_damage = enabled
	show_damage_changed.emit(enabled)

func _toggle_charge_numbers(enabled: bool) -> void:
	_show_charge_numbers = enabled
	_refresh_charge()
	show_charge_numbers_changed.emit(enabled)

func _refresh_charge() -> void:
	var count := int(_state.get("potions", 0))
	var maximum := int(_state.get("max_potions", 1))
	var required := maxi(1, int(_state.get("hits_per_charge", 1)))
	var progress := clampi(int(_state.get("charge", 0)), 0, required)
	var full := count >= maximum
	_potions.text = "%d/%d" % [count, maximum]
	_potions.modulate = INK if count > 0 else MUTED
	_charge.max_value = required
	_charge.value = required if full else progress
	_charge_note.text = "Cargas al máximo" if full else "Se recarga al acertar"
	if not full and _show_charge_numbers:
		var remaining := required - progress
		_charge_note.text = "Falta 1 golpe" if remaining == 1 else "Faltan %d golpes" % remaining

func _refresh_overlay() -> void:
	if _overlay == null:
		return
	var finished := _status in ["won", "lost"]
	var upgrade_prompt := _status == "active" and bool(_state.get("upgrade_pending", false))
	var spring_prompt := _status == "active" and bool(_state.get("spring_open", false))
	var altar_prompt := _status == "active" and bool(_state.get("altar_open", false))
	_controls_box.visible = _paused and not finished and not upgrade_prompt and not spring_prompt and not altar_prompt
	var choosing := upgrade_prompt or spring_prompt or altar_prompt
	var show_overlay := _paused or finished or choosing
	if not show_overlay:
		var focused := get_viewport().gui_get_focus_owner()
		if focused != null and _overlay.is_ancestor_of(focused):
			focused.release_focus()
		_overlay.hide()
		return
	var was_visible := _overlay.visible
	_overlay.show()
	if not was_visible:
		preload("res://realtime/sonido.gd").tocar(self, "pagina-abrir", -6.0)
	var oblivion: Dictionary = _state.get("oblivion", {}) if altar_prompt else {}
	var forget: String = oblivion.get("forget", "")
	_upgrade_choices.visible = upgrade_prompt or not forget.is_empty()
	_oblivion_list.visible = not oblivion.is_empty() and forget.is_empty()
	_spring_choices.visible = spring_prompt
	_altar_choices.visible = altar_prompt and oblivion.is_empty()
	_restart.visible = not choosing
	if choosing:
		_resume.hide()
		_damage_option.hide()
		_charge_option.hide()
		var options := _upgrade_choices
		var first: Button
		var ranked := false
		var prompt_note := "Se aplica solo durante esta expedición."
		_modal_title.text = "Elige una mejora"
		if not oblivion.is_empty():
			var progress: Dictionary = _state.run_progress
			_modal_title.text = "Altar del olvido"
			if forget.is_empty():
				options = _oblivion_list
				first = _oblivion_list.get_node("Leave")
				prompt_note = "Olvida una mejora y elige otra con un rango menos. Solo una vez."
				for slot in Slots.MAX_SLOTS:
					var held: Button = _oblivion_list.get_child(slot)
					held.visible = slot < progress.choices.size()
					if held.visible:
						held.text = "%s · rango %d" % [Upgrade.display_name(progress.choices[slot]), progress.ranks[progress.choices[slot]]]
			else:
				first = _oblivion_back
				prompt_note = _forget_warning(oblivion)
				_show_cards(oblivion.offer)
				_label_swap(oblivion, progress)
		elif altar_prompt:
			options = _altar_choices
			first = _decline_pact
			_modal_title.text = "Pacto de represalia"
			var sacrifice := roundi((1.0 - Combat.PACT_HEALTH_RATIO) * 100.0)
			prompt_note = "Sacrifica el %d %% de vida máxima (%d → %d PV) hasta volver al pueblo." % [
				sacrifice, int(_state.get("max_hp", Combat.HEALTH_MAX)), Combat.health_limit(Combat.RETALIATION_PACT),
			]
		elif spring_prompt:
			options = _spring_choices
			first = _first_spring
			_modal_title.text = "Fuente de savia"
			prompt_note = "Elige una recuperación. Esc / Start para volver."
		else:
			var offer: Array = _state.get("upgrade_offer", Upgrade.LEGACY_OFFER)
			var progress: Dictionary = _state.get("run_progress", {})
			if progress.get("level_pending", false):
				_modal_title.text = "Nivel %d · elige mejora" % (progress.level + 2)
			elif _state.get("zone") == "trial":
				_modal_title.text = "Elige tu segunda mejora"
			_show_cards(offer)
			first = _upgrade_cards[offer[0]].get_node(NodePath(offer[0]))
			ranked = progress.get("level_pending", false) and progress.has("ranks")
			if ranked:
				prompt_note = "Huecos %d/%d%s" % [progress.choices.size(), progress.slots, " · sube de rango una que ya llevas." if progress.choices.size() >= progress.slots else " · elige una nueva."]
				_label_ranks(offer, progress)
		_reroll.visible = ranked
		_oblivion_back.visible = not forget.is_empty()
		Encuadre.anclar(_modal, Rect2(316, 92, 520, 560) if ranked or not oblivion.is_empty() else MODAL)
		_modal_note.text = str(_state.get("save_error", ""))
		_modal_note.add_theme_font_size_override("font_size", 19 if forget.is_empty() else 13)  # el aviso del altar puede ser largo
		if _modal_note.text.is_empty():
			_modal_note.text = prompt_note
		var focused := get_viewport().gui_get_focus_owner()
		if focused == null or not options.is_ancestor_of(focused):
			first.grab_focus()
			_hide_popups()  # el foco que se pone solo al abrir no es posarse
		return
	Encuadre.anclar(_modal, MODAL)
	_resume.visible = not finished
	_damage_option.visible = not finished
	_charge_option.visible = not finished
	_restart.position.y = 318 if not finished else 222
	_restart.text = "Volver a probar" if finished else "Reiniciar prueba"
	var campaign := bool(_state.get("campaign_route", false))
	var practice := bool(_state.get("ascent_practice", false))
	if campaign and finished:
		var outcome := str(_state.get("route_outcome", ""))
		_modal_title.text = {"retired": "Extracción", "won": "Jefe vencido", "lost": "Expedición terminada"}.get(outcome, "Regreso al pueblo")
		_modal_note.text = str(_state.get("save_error", ""))
		if _modal_note.text.is_empty():
			_modal_note.text = "Guardando el resultado de la expedición."
		_restart.text = "Reintentar guardado"
		if practice:
			_modal_title.text = "Fin de la prueba"
			_modal_note.text = "Volviendo al pueblo."
			var floor_number := int(_state.get("run_progress", {}).get("floor", 0))
			if floor_number > 0 and outcome == "won" and floor_number < 10:
				_modal_title.text = "Piso %d superado" % floor_number
				_modal_note.text = "+3 de vida máxima. Sigue el piso %d." % (floor_number + 1)
			_restart.hide()
	elif _status == "won":
		_modal_title.text = "Salida alcanzada" if _state.get("exploration", false) else "Claro despejado"
		_modal_note.text = "Terminaste la prueba del sendero." if _state.get("exploration", false) else "Venciste a los enemigos del claro."
	elif _status == "lost":
		_modal_title.text = "Caelan ha caído"
		_modal_note.text = "Puedes volver a probar el encuentro desde el inicio."
	else:
		_modal_title.text = "Pausa"
		_resume.text = "Continuar expedición" if campaign else "Volver al claro"
		_modal_note.text = "Ajusta las señales de combate o continúa."
		if campaign:
			_restart.text = "Salir de la prueba" if practice else "Abandonar expedición"
		if _confirm_restart:
			_modal_note.text = "Perderás la madera que está en riesgo y volverás al pueblo." if campaign else "Perderás el progreso de esta prueba. Pulsa de nuevo para reiniciar."
			_restart.text = "Confirmar abandono" if campaign else "Confirmar reinicio"
			if practice:
				_modal_note.text = "Volverás al pueblo."
				_restart.text = "Confirmar salida"
	if finished:
		if _restart.visible:
			_restart.grab_focus()
	else:
		var focused := get_viewport().gui_get_focus_owner()
		if not was_visible or focused == null or not _overlay.is_ancestor_of(focused):
			_resume.grab_focus()

func _show_cards(offer: Array) -> void:
	for id: String in _upgrade_cards:
		var card: Control = _upgrade_cards[id]
		var slot := offer.find(id)
		card.visible = slot >= 0
		card.position.y = 112.0 * maxi(slot, 0)
		_fit(card.get_child(1))
		card.get_child(2).hide()
		card.get_child(2).get_child(0).text = ""

## Achica la letra hasta que el texto de la carta entre entero.
func _fit(text: Label) -> void:
	for size in range(15, 9, -1):
		text.add_theme_font_size_override("font_size", size)
		if text.get_visible_line_count() >= text.get_line_count():
			return

func _hide_popups() -> void:
	for card: Control in _upgrade_cards.values():
		card.get_child(2).hide()

## El recuadro de sinergia solo sale al posarse en su mejora, y nunca dos a la vez.
func _show_popup(card: Control) -> void:
	_hide_popups()
	var popup: Control = card.get_child(2)
	var text: Label = popup.get_child(0)
	if text.text.is_empty():
		return
	popup.show()
	text.size.y = text.get_minimum_size().y
	popup.size.y = text.size.y + 20.0
	popup.position.y = minf(138.0, 560.0 - popup.size.y - card.position.y)  # con varias sinergias sube para no salirse

func _forget_warning(oblivion: Dictionary) -> String:
	var note := "Olvidas %s." % Upgrade.display_name(oblivion.forget)
	if not oblivion.synergies.is_empty():
		note += " Pierdes: %s." % ", ".join(oblivion.synergies)
	if not oblivion.dormant.is_empty():
		note += " Quedan sin su elemento: %s." % ", ".join(oblivion.dormant.map(Upgrade.display_name))
	return note

## Una carta nueva puede llegar ya a rango 2: cuenta entonces lo de los dos rangos.
func _label_swap(oblivion: Dictionary, progress: Dictionary) -> void:
	var kept: Array = progress.get("combo", progress.choices).filter(func(id: String) -> bool: return id != oblivion.forget)
	for id: String in oblivion.offer:
		_label_card(id, oblivion.rank, kept)
		if oblivion.rank > 1:
			var text: Label = _upgrade_cards[id].get_child(1)
			text.text = text.text.replace(Upgrade.RANKS[id][0], Upgrade.description(id) + " " + Upgrade.RANKS[id][0])
			_fit(text)

## Cada carta dice su rango, qué gana y si completa una sinergia.
func _label_ranks(offer: Array, progress: Dictionary) -> void:
	for id: String in offer:
		_label_card(id, int(progress.ranks.get(id, 0)) + 1, progress.get("combo", progress.choices))
	_reroll.text = "Cambiar cartas (%d)" % progress.rerolls
	_reroll.disabled = int(progress.rerolls) <= 0

func _label_card(id: String, rank: int, held: Array) -> void:
	var card: Control = _upgrade_cards[id]
	card.get_child(2).get_child(0).text = "" if held.has(id) else Upgrade.synergy_popup(held, id)
	card.get_child(2).hide()
	if (card.get_child(0) as Button).is_hovered():  # cartas cambiadas con el ratón quieto encima
		_show_popup(card)
	card.get_child(0).text = Upgrade.display_name(id) + ("" if rank == 1 else " · rango %d" % rank)
	card.get_child(1).text = Upgrade.description(id) if rank == 1 else Upgrade.RANKS[id][rank - 2]
	_fit(card.get_child(1))

func _on_restart() -> void:
	if _status in ["won", "lost"] or _confirm_restart:
		_confirm_restart = false
		restart_requested.emit()
		return
	_confirm_restart = true
	_refresh_overlay()

func _put(item: Control, parent: Node, rect: Rect2) -> void:
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(item)
	if parent == self or (parent != null and parent in [_overlay, _controls_box]):
		Encuadre.anclar(item, rect)  # las piezas de pantalla completa se anclan a su lado
	else:
		item.position = rect.position
		item.size = rect.size

func _frame_style(tint: Color = Color.WHITE) -> StyleBox:
	return EstiloTinta.new(tint)  # salpicadura de tinta, como la HUD

func _panel(parent: Node, node_name: String, rect: Rect2) -> Panel:
	var item := Panel.new()
	item.name = node_name
	item.add_theme_stylebox_override("panel", _frame_style())
	_put(item, parent, rect)
	return item

func _label(parent: Node, value: String, rect: Rect2, font_size: int,
		color: Color, font: Font = PIXEL_FONT) -> Label:
	var item := Label.new()
	item.add_theme_font_override("font", font)
	item.add_theme_font_size_override("font_size", font_size)
	item.add_theme_color_override("font_color", color)
	item.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	item.clip_text = true
	item.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	item.text = value
	_put(item, parent, rect)
	return item

func _meter_caption(parent: Node, node_name: String, rect: Rect2) -> Label:
	var item := _label(parent, "", rect, 15, Color.WHITE, PIXEL_FONT)
	item.name = node_name
	item.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	item.add_theme_color_override("font_outline_color", Color("101613"))
	item.add_theme_constant_override("outline_size", 2)
	return item

func _bar(parent: Node, node_name: String, rect: Rect2, color: Color) -> ProgressBar:
	var background := StyleBoxFlat.new()
	background.bg_color = Color("131913")
	background.border_color = Color("a08760")
	background.set_border_width_all(1)
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	var item := ProgressBar.new()
	item.name = node_name
	item.step = 0
	item.show_percentage = false
	item.add_theme_stylebox_override("background", background)
	item.add_theme_stylebox_override("fill", fill)
	_put(item, parent, rect)
	return item

func _button(parent: Node, node_name: String, value: String, rect: Rect2) -> Button:
	var item := Button.new()
	item.name = node_name
	item.text = value
	_put(item, parent, rect)
	item.mouse_filter = Control.MOUSE_FILTER_STOP
	return item

func _check(parent: Node, node_name: String, value: String, rect: Rect2) -> CheckButton:
	var item := CheckButton.new()
	item.name = node_name
	item.text = value
	_put(item, parent, rect)
	item.mouse_filter = Control.MOUSE_FILTER_STOP
	return item
