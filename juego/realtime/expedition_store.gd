extends RefCounted
## Guardado de la campaña en tiempo real: escritura atómica con respaldo .bak y validación
## estricta de lo que se lee del disco.

const LIMIT := 1048576
var last_error := ""


const Combat = preload("res://realtime/combat_state.gd")
const Upgrade = preload("res://realtime/run_upgrade.gd")
const Fork = preload("res://realtime/route_fork.gd")
const Zones = preload("res://realtime/route_zones.gd")
const Kits = preload("res://realtime/potion_kit.gd")
const Forge = preload("res://realtime/forge.gd")
const Estilos = preload("res://realtime/estilos.gd")
const Layout = preload("res://realtime/route_layout.gd")
const ForestRoom = preload("res://realtime/forest_room.gd")
const BranchLayout = preload("res://realtime/branch_layout.gd")
const EntryLayout = preload("res://realtime/entry_layout.gd")
const SenderoEvents = preload("res://realtime/sendero_events.gd")
const RunProgress = preload("res://realtime/run_progress.gd")
const Slots = preload("res://realtime/run_slots.gd")
const SLOT_FIELDS := ["v", "xp", "floor", "level", "earned", "rerolls", "beat_floor", "altar_floor"]
const REALTIME_PATH := "user://soulwake_realtime_slot_v1.json"
const MAX_BANK := 2147483647
const MAX_LAYOUT_SEED := 2147483647
const MAX_NARROW_STREAK := 2
const MAX_RUN_WOOD := 6
const MAX_RUN_ESSENCE := 99
const ESSENCES := ["fire", "water", "wind"]
const ENEMY_MAX_HP := [48, 58, 48, 84]
const BOSS_INDEX := 3
const CHECKPOINT_MIN := Vector2(66, 97)
const CHECKPOINT_MAX := Vector2(1086, 559)

func write(state: Dictionary) -> bool:
	last_error = ""
	if not _valid_state(state):
		last_error = "No se guardó un estado de expedición inválido. La copia anterior sigue intacta."
		return false
	var encoded := JSON.stringify(state, "\t")
	if encoded.to_utf8_buffer().size() > LIMIT:
		last_error = "La copia supera el tamaño permitido."
		return false
	var slot := path()
	var file := FileAccess.open(slot + ".tmp", FileAccess.WRITE)
	if file == null:
		last_error = "No se pudo escribir la expedición. Exporta una copia."
		return false
	file.store_string(encoded)
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK:
		last_error = "No se pudo completar la escritura de la expedición."
		return false
	# Never replace a valid backup with a damaged primary file.
	if FileAccess.file_exists(slot) and not _read_file(slot).is_empty():
		if DirAccess.copy_absolute(slot, slot + ".bak") != OK:
			last_error = "No se pudo conservar el respaldo anterior."
			return false
	if DirAccess.rename_absolute(slot + ".tmp", slot) != OK:
		last_error = "No se pudo finalizar el guardado de la expedición."
		return false
	return true

func read() -> Dictionary:
	last_error = ""
	var slot := path()
	for candidate in [slot, slot + ".bak"]:
		if not FileAccess.file_exists(candidate):
			continue
		var parsed := _read_file(candidate)
		if not parsed.is_empty():
			if candidate != slot:
				last_error = "Se recuperó el respaldo de la expedición; el archivo principal no era válido."
			return parsed
	if FileAccess.file_exists(slot) or FileAccess.file_exists(slot + ".bak"):
		last_error = "No se pudo cargar la expedición. Los archivos se conservaron; recupera una copia antes de guardar."
	return {}

func _read_file(filename: String) -> Dictionary:
	var file := FileAccess.open(filename, FileAccess.READ)
	if file == null or file.get_length() > LIMIT:
		return {}
	return _decode_state(file.get_as_text())

func path() -> String:
	return REALTIME_PATH

static func fresh() -> Dictionary:
	var state := {"schema": 1, "bank": 0, "active_run": {}, "last_result": {}, "botica": false, "potion_kit": Kits.CONCENTRATED, "narrow_streak": MAX_NARROW_STREAK, "forge": false, "addons": [], "weapon_addons": [], "slots": 1, "weapon": "sword", "style": Estilos.BASE}
	_weapon_defaults(state)
	return state

## Las armas que se forjan empiezan sin forjar, sin runas y con un hueco (también en guardados antiguos).
static func _weapon_defaults(state: Dictionary) -> void:
	for weapon: String in Forge.WEAPONS:
		if weapon != "sword":
			state[weapon] = state.get(weapon, false)
			state[Forge.key(weapon, "addons")] = state.get(Forge.key(weapon, "addons"), [])
			state[Forge.key(weapon, "weapon_addons")] = state.get(Forge.key(weapon, "weapon_addons"), [])
			state[Forge.key(weapon, "slots")] = int(state.get(Forge.key(weapon, "slots"), 1))

func _valid_state(state: Dictionary) -> bool:
	if not integer(state.get("schema"), 1, 1) or not integer(state.get("bank"), 0, MAX_BANK):
		return false
	if not integer(state.get("bank_ore", 0), 0, MAX_BANK):
		return false
	if state.has("bank_essences") and not valid_essences(state.bank_essences, MAX_BANK):
		return false
	if not integer(state.get("narrow_streak", MAX_NARROW_STREAK), 0, MAX_NARROW_STREAK):
		return false
	if not integer(state.get("last_entry_route", -1), -1, 1):
		return false
	if not state.get("ice_trial_used", false) is bool or not state.get("weaver_trial_used", false) is bool:
		return false
	if not state.get("heavy_hint_seen", false) is bool:
		return false
	if not state.get("style", Estilos.BASE) in Estilos.STYLES:
		return false
	var run: Variant = state.get("active_run")
	var result: Variant = state.get("last_result")
	if not run is Dictionary or not result is Dictionary:
		return false
	var botica: Variant = state.get("botica", false)
	var kit: Variant = state.get("potion_kit", Kits.CONCENTRATED)
	if not botica is bool or not kit is String or not Kits.KITS.has(kit) or (not botica and kit != Kits.CONCENTRATED):
		return false
	var forge: Variant = state.get("forge", false)
	if not forge is bool:
		return false
	for weapon: String in Forge.WEAPONS:
		var forged: Variant = state.get(weapon, false) if weapon != "sword" else false
		if not forged is bool or (forged and not forge):
			return false
	var chosen: Variant = state.get("weapon", "sword")
	if not chosen in Forge.WEAPONS or not Forge.owned(state, chosen):
		return false
	for weapon: String in Forge.WEAPONS:
		var open: bool = forge and Forge.owned(state, weapon)  # sin herrería (o sin forjarla) no hay runas ni temple
		var addons: Variant = state.get(Forge.key(weapon, "addons"), [])
		var slots: Variant = state.get(Forge.key(weapon, "slots"), 1)
		if not Forge.valid_addon_list(addons, Forge.ADDONS.size()) or (not open and not addons.is_empty()):
			return false
		if not integer(slots, 1, Forge.MAX_SLOTS) or (not open and int(slots) > 1):
			return false
		var worn: Variant = state.get(Forge.key(weapon, "weapon_addons"), [])
		if not Forge.valid_addon_list(worn, int(slots)) or worn.any(func(id: String) -> bool: return not addons.has(id)):
			return false
	var legacy: Variant = state.get("weapon_addon", "")
	if not legacy is String or (not legacy.is_empty() and not state.get("addons", []).has(legacy)):
		return false
	if not result.is_empty():
		if result.get("outcome") not in ["retired", "won", "lost"] or not integer(result.get("wood"), 0, MAX_RUN_WOOD):
			return false
		if not integer(result.get("ore", 0), 0, 2):
			return false
	return run.is_empty() or _valid_run(run)

func _decode_state(text: String) -> Dictionary:
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary:
		return {}
	var state: Dictionary = json.data
	if not _valid_state(state):
		return {}
	state.schema = int(state.schema)
	state.bank = int(state.bank)
	if state.has("bank_ore"):
		state.bank_ore = int(state.bank_ore)
	if state.has("bank_essences"):
		for key in state.bank_essences:
			state.bank_essences[key] = int(state.bank_essences[key])
	state["narrow_streak"] = int(state.get("narrow_streak", MAX_NARROW_STREAK))
	state["botica"] = state.get("botica", false)
	state["potion_kit"] = state.get("potion_kit", Kits.CONCENTRATED)
	state["forge"] = state.get("forge", false)
	state["addons"] = state.get("addons", [])
	state["weapon_addons"] = Forge.run_addons(state).duplicate()  # la herrería de un hueco guardaba un texto
	state.erase("weapon_addon")
	state["slots"] = int(state.get("slots", 1))
	_weapon_defaults(state)
	state["weapon"] = state.get("weapon", "sword")
	state["style"] = state.get("style", Estilos.BASE)
	if not state.last_result.is_empty():
		state.last_result.wood = int(state.last_result.wood)
		if state.last_result.has("ore"):
			state.last_result.ore = int(state.last_result.ore)
	if not state.active_run.is_empty():
		var run: Dictionary = state.active_run
		if run.has("forest_room") and not ForestRoom.validate(run.forest_room):
			return {}
		if run.has("forest_crossing") and not ForestRoom.validate(run.forest_crossing, true, true):
			return {}
		if run.has("sendero_rooms"):
			for plan: Dictionary in [run.forest_room, run.forest_crossing, run.sendero_rooms[Zones.GROVE], run.sendero_rooms[Zones.STONES]]:
				if ForestRoom.extra_spawn(plan) == Vector2.ZERO:
					return {}
			for plan: Dictionary in run.sendero_rooms.values():
				if not ForestRoom.validate(plan):
					return {}
		if run.has("layout_seed"):
			run.layout_seed = int(run.layout_seed)
		if run.has("essences"):
			for key in run.essences:
				run.essences[key] = int(run.essences[key])
		var combat := Combat.new()
		var progress: Dictionary = run.get("run_progress", {})
		if progress.has("ranks"):  # el JSON devuelve decimales, y la oferta sale de un hash que los distingue
			for field in SLOT_FIELDS:
				progress[field] = int(progress[field])
			for id in progress.ranks:
				progress.ranks[id] = int(progress.ranks[id])
		combat.restore(run.combat, run.enemy_health.size(), true, Slots.bonus_health(progress) if progress.has("ranks") else 0)
		run.combat = combat.snapshot()
		for index in run.enemy_health.size():
			run.enemy_health[index] = int(run.enemy_health[index])
	return state

static func _valid_run(run: Dictionary) -> bool:
	if run.has("layout_seed") and not integer(run.layout_seed, 0, MAX_LAYOUT_SEED):
		return false
	if run.has("spitter_enabled") and (not run.spitter_enabled is bool or not run.has("zone")):
		return false
	var mixed: Variant = run.get("mixed_linde", false)
	if not mixed is bool or (mixed and (not run.get("spitter_enabled", false) or not run.has("layout_seed"))):
		return false
	var health_caps := ENEMY_MAX_HP + [Layout.MIXED_JUMPER_HP] if mixed else ENEMY_MAX_HP
	var trial_enabled: Variant = run.get("trial_enabled", false)
	if not trial_enabled is bool or (trial_enabled and (not run.has("zone") or not run.has("layout_seed"))):
		return false
	var trial_first := health_caps.size()
	if trial_enabled:
		health_caps = health_caps + Zones.TRIAL_HEALTH
	var ascent_enabled: Variant = run.get("ascent_enabled", false)
	if not ascent_enabled is bool or (ascent_enabled and (not run.has("zone") or not run.has("layout_seed"))):
		return false
	var slope_first := health_caps.size()
	if ascent_enabled:
		health_caps = health_caps + Zones.SLOPE_HEALTH
	var lookout_watch: Variant = run.get("lookout_watch", false)
	if not lookout_watch is bool or (lookout_watch and not ascent_enabled):
		return false
	if lookout_watch:
		health_caps = health_caps + [Zones.LOOKOUT_WATCH_HP]
	var ridge_ram: Variant = run.get("ridge_ram", false)
	if not ridge_ram is bool or (ridge_ram and not ascent_enabled):
		return false
	var ram_index := health_caps.size()
	if ridge_ram:
		health_caps = health_caps + [Zones.RAM_HP]
	var forest_enabled := run.has("forest_room")
	var forest_first := health_caps.size()
	if forest_enabled:
		if not run.forest_room is Dictionary or not run.has("layout_seed") or not run.has("zone") or not ForestRoom.validate(run.forest_room, false):
			return false
		health_caps = health_caps + ForestRoom.HEALTH
	var crossing_enabled := run.has("forest_crossing")
	var crossing_index := health_caps.size()
	if crossing_enabled:
		if not forest_enabled or not run.forest_crossing is Dictionary or not ForestRoom.validate(run.forest_crossing, false, true):
			return false
		health_caps = health_caps + ForestRoom.CROSSING_HEALTH
	var expanded: Variant = run.get("sendero_rooms", {})
	var expanded_first := health_caps.size()
	if run.has("sendero_rooms"):
		if not crossing_enabled or not trial_enabled or not expanded is Dictionary or expanded.size() != 2:
			return false
		for name: String in [Zones.GROVE, Zones.STONES]:
			if not expanded.get(name) is Dictionary or not ForestRoom.validate(expanded[name], false):
				return false
		health_caps = health_caps + Zones.SENDERO_EXTRA_HP
		for _room in expanded.size():
			health_caps = health_caps + ForestRoom.HEALTH + [ForestRoom.HEALTH[0]]
	for flag in ["grove_trunk_broken", "grove_cache_found"]:
		if not run.get(flag, false) is bool:
			return false
		if run.get(flag, false) and (expanded.is_empty() or int(expanded[Zones.GROVE].v) != ForestRoom.GROVE_VERSION):
			return false
	if run.has("branch_layout") and (not run.has("sendero_rooms") or not BranchLayout.validate(run.branch_layout) or (mixed and int(run.branch_layout.edge[0]) == 1)):
		return false
	if run.has("entry_layout") and (not run.has("branch_layout") or not EntryLayout.validate(run.entry_layout)):
		return false
	var events: Variant = run.get("sendero_events", {})
	if run.has("sendero_events"):
		if not run.has("entry_layout") or not events is Dictionary or events.get("v") != 1:
			return false
		for key in events:
			if key != "v" and (key not in SenderoEvents.FLAGS or not events[key] is bool):
				return false
		if events.get("niche_used", false) and not events.get("mojon_open", false):
			return false
	if events.get("enemy_prototypes", false):
		var beetle_index := expanded_first + Zones.SENDERO_EXTRA_ZONES.find(Zones.CROSSING)
		health_caps[beetle_index] = SenderoEvents.BEETLE_HP
		health_caps = health_caps + [SenderoEvents.HERON_HP]
	var open_edge: bool = run.get("spitter_enabled", false) and run.has("branch_layout") and int(run.branch_layout.edge[0]) != 1
	var paired_rooms := SenderoEvents.paired_spitter_rooms(events, open_edge, trial_enabled, ascent_enabled)
	var second_trial := -1
	for room in paired_rooms:
		if room == Zones.TRIAL:
			second_trial = health_caps.size()
		health_caps.append(SenderoEvents.SECOND_SPITTER_HP)
	var snapshot: Variant = run.get("combat")
	var checkpoint: Variant = run.get("checkpoint")
	var enemy_health: Variant = run.get("enemy_health")
	if not snapshot is Dictionary or snapshot.get("status") != "active" or not snapshot.has("mana"):
		return false
	var slots: bool = run.get("run_progress") is Dictionary and run.run_progress.has("ranks")
	var styled: bool = ["guardian_style", "counter_style", "berserker_style"].any(func(key: String) -> bool: return run.get(key, false) is bool and run.get(key, false))
	if slots and not (styled and _valid_slots(run.run_progress)):
		return false
	var combat := Combat.new()
	if not combat.restore(snapshot, health_caps.size(), true, Slots.bonus_health(run.run_progress) if slots else 0):
		return false
	if not run.get("guardian_style", false) is bool:
		return false
	if not run.get("weapon", "sword") in Forge.WEAPONS:
		return false
	if run.has("essences") and not valid_essences(run.essences, MAX_RUN_ESSENCE):
		return false
	if run.has("weapon_addon") and not (run.weapon_addon is String and Forge.ADDONS.has(run.weapon_addon)):
		return false
	if run.has("weapon_addons") and not Forge.valid_addon_list(run.weapon_addons, Forge.MAX_SLOTS):
		return false
	var berserker_style: Variant = run.get("berserker_style", false)
	if not berserker_style is bool or (berserker_style and not run.has("run_progress")):
		return false
	var counter_style: Variant = run.get("counter_style", false)
	if not counter_style is bool or (counter_style and not run.has("run_progress")):
		return false
	if run.has("run_progress"):
		if not run.has("sendero_events") or not _valid_progress(run.run_progress, int(run.layout_seed), combat.defeated, counter_style, run.get("guardian_style", false), Forge.run_addons(run), str(run.get("weapon", "sword")), berserker_style):
			return false
	if run.get("grove_cache_found", false) and not combat.defeated.has(expanded_first + Zones.SENDERO_EXTRA_ZONES.size() + 1):
		return false
	var zone_name: Variant = run.get("zone", "")
	if events.get("camp_used", false) and zone_name == Zones.ENTRY:
		return false
	if events.get("mojon_open", false) and zone_name in [Zones.ENTRY, Zones.FOREST, Zones.GROVE, Zones.CROSSING]:
		return false
	if zone_name == Zones.FOREST and not forest_enabled:
		return false
	if zone_name in [Zones.GROVE, Zones.STONES] and expanded.is_empty():
		return false
	if zone_name == Zones.CROSSING and not crossing_enabled:
		return false
	if crossing_enabled and zone_name in [Zones.ENTRY, Zones.FOREST, Zones.GROVE] and combat.defeated.has(crossing_index):
		return false
	if forest_enabled and zone_name == Zones.ENTRY and (combat.defeated.has(forest_first) or combat.defeated.has(forest_first + 1)):
		return false
	var in_laderas: bool = zone_name in [Zones.SLOPE, Zones.LOOKOUT, Zones.RIDGE]
	if slots and (int(run.run_progress.floor) == 2) != in_laderas:
		return false
	var guardian_defeated := combat.defeated.has(BOSS_INDEX)
	var guardian_escort_defeated: bool = expanded.is_empty() or combat.defeated.has(expanded_first + Zones.SENDERO_EXTRA_ZONES.find(Zones.THRESHOLD))
	if guardian_defeated and (not ascent_enabled or (zone_name != Zones.THRESHOLD and not in_laderas)):
		return false
	if in_laderas and (not ascent_enabled or not guardian_defeated or not guardian_escort_defeated):
		return false
	if (zone_name == Zones.RIDGE and not ridge_ram) or (ridge_ram and combat.defeated.has(ram_index)):
		return false
	for key in ["lookout_seen", "lookout_collected", "lookout_shortcut_open", "lookout_niche_open", "lookout_mined"]:
		var flag: Variant = run.get(key, false)
		if not flag is bool or (flag and not in_laderas):
			return false
	if not in_laderas and (combat.defeated.has(slope_first) or combat.defeated.has(slope_first + 1)):
		return false
	if not in_laderas and lookout_watch and combat.defeated.has(slope_first + Zones.SLOPE_HEALTH.size()):
		return false
	if run.get("lookout_mined", false) and not run.get("lookout_niche_open", false):
		return false
	if not combat.pact.is_empty() and zone_name != Zones.THRESHOLD and not in_laderas:
		return false
	var choice: Variant = run.get("upgrade", "")
	if not choice is String:
		return false
	var offer: Variant = run.get("upgrade_offer", Upgrade.LEGACY_OFFER)
	if not offer is Array or offer.size() != 2 or offer[0] == offer[1] or not Upgrade.NAMES.has(offer[0]) or not Upgrade.NAMES.has(offer[1]):
		return false
	var entry_extra_defeated: bool = expanded.is_empty() or combat.defeated.has(expanded_first + Zones.SENDERO_EXTRA_ZONES.find(Zones.ENTRY))
	if not choice.is_empty() and (not offer.has(choice) or not (combat.defeated.has(0) and combat.defeated.has(1) and entry_extra_defeated)):
		return false
	if zone_name in Zones.SENDERO_ROOMS and choice.is_empty():
		return false
	var charged: Variant = run.get("upgrade_charged", false)
	if not charged is bool or (charged and choice not in [Upgrade.IMPULSE, Upgrade.SAP_ECHO]):
		return false
	var second: Variant = run.get("second_upgrade", "")
	var second_charged: Variant = run.get("second_upgrade_charged", false)
	if not second is String or not second_charged is bool or (second_charged and second not in [Upgrade.IMPULSE, Upgrade.SAP_ECHO]):
		return false
	var trial_zone: bool = zone_name == Zones.TRIAL
	var trial_first_defeated := combat.defeated.has(trial_first)
	var trial_second_defeated := combat.defeated.has(trial_first + 1)
	var trial_extra_defeated: bool = not expanded.is_empty() and combat.defeated.has(expanded_first + Zones.SENDERO_EXTRA_ZONES.find(Zones.TRIAL))
	if trial_zone and not trial_enabled:
		return false
	if not second.is_empty():
		if not trial_enabled or (zone_name not in [Zones.TRIAL, Zones.THRESHOLD] and not in_laderas) or not (trial_first_defeated and trial_second_defeated and (expanded.is_empty() or trial_extra_defeated) and (second_trial == -1 or combat.defeated.has(second_trial))):
			return false
		if not Upgrade.offer_for_seed(int(run.layout_seed), choice).has(second):
			return false
	elif not trial_zone and (trial_first_defeated or trial_second_defeated or trial_extra_defeated or combat.defeated.has(second_trial)):
		return false
	var branch: Variant = run.get("branch", "")
	var spring: Variant = run.get("spring", "")
	if spring != "" and not events.is_empty() and SenderoEvents.guarded_spring(int(run.layout_seed)):
		var spring_guard := expanded_first + Zones.SENDERO_EXTRA_ZONES.find(Zones.RIVER)
		if not combat.defeated.has(spring_guard):
			return false
	if branch not in ["", Fork.RIVER, Fork.EDGE] or spring not in ["", Fork.HEALTH, Fork.MANA]:
		return false
	if (branch != "" and choice.is_empty()) or (spring != "" and branch != Fork.RIVER):
		return false
	if run.has("zone"):
		var zone: Variant = run.zone
		if not zone is String or not Zones.NAMES.has(zone) or not run.has("layout_seed"):
			return false
		var before_fork: bool = zone == Zones.ENTRY or zone in Zones.SENDERO_ROOMS
		if before_fork != branch.is_empty():
			return false
		if zone in [Zones.RIVER, Zones.EDGE] and branch != zone:
			return false
	if not run.get("trunk_broken") is bool or not checkpoint is Array or checkpoint.size() != 2:
		return false
	if not _valid_coordinate(checkpoint[0], CHECKPOINT_MIN.x, CHECKPOINT_MAX.x) or not _valid_coordinate(checkpoint[1], CHECKPOINT_MIN.y, CHECKPOINT_MAX.y):
		return false
	if not enemy_health is Array or enemy_health.size() != health_caps.size():
		return false
	for index in health_caps.size():
		if not integer(enemy_health[index], 0, health_caps[index]) or (enemy_health[index] == 0) != combat.defeated.has(index):
			return false
	return true

static func _valid_progress(progress: Variant, seed_value: int, defeated: Array[int], counter_style: bool, guardian_style: bool = false, addons: Array = [], weapon: String = "sword", berserker_style: bool = false) -> bool:
	if not progress is Dictionary or not integer(progress.get("v"), RunProgress.LEGACY_VERSION, RunProgress.VERSION):
		return false
	var ice_trial: Variant = progress.get("ice_trial", false)
	if not ice_trial is bool or (ice_trial and int(progress.v) < RunProgress.ICE_VERSION):
		return false
	var choices: Variant = progress.get("choices")
	var drops: Variant = progress.get("drops")
	var max_xp := defeated.size() + (RunProgress.GUARDIAN_XP - 1 if defeated.has(BOSS_INDEX) else 0)
	var slots: bool = progress.has("ranks")  # sus mejoras ya las revisó _valid_slots
	if not choices is Array or (not slots and choices.size() > RunProgress.THRESHOLDS.size()) or not drops is Array or drops.size() > defeated.size():
		return false
	if not integer(progress.get("xp"), 0, max_xp):
		return false
	var previous: Array = []
	for choice in [] if slots else choices:
		if not RunProgress.offer(seed_value, previous, counter_style, int(progress.v), ice_trial, guardian_style, addons, weapon, berserker_style).has(choice) or int(progress.xp) < RunProgress.next_threshold(previous):
			return false
		previous.append(choice)
	var pending_xp := 0
	var sources: Array[int] = []
	for drop in drops:
		if not drop is Array or drop.size() != 4 or not integer(drop[0], 0, 64) or not Zones.NAMES.has(drop[3]):
			return false
		var index := int(drop[0])
		if not defeated.has(index) or sources.has(index):
			return false
		if not _valid_coordinate(drop[1], CHECKPOINT_MIN.x, CHECKPOINT_MAX.x) or not _valid_coordinate(drop[2], CHECKPOINT_MIN.y, CHECKPOINT_MAX.y):
			return false
		sources.append(index)
		pending_xp += RunProgress.grant(index, BOSS_INDEX)
	return int(progress.xp) + pending_xp <= max_xp

## Huecos y rangos. Con cambios de cartas y altar la oferta de entonces no se puede rehacer: se comprueba que las cuentas cuadren.
static func _valid_slots(progress: Dictionary) -> bool:
	if not integer(progress.get("v"), RunProgress.SLOTS_VERSION, RunProgress.VERSION) or not integer(progress.get("floor"), 1, 2):
		return false
	var floor_number := int(progress.floor)
	var earned := Slots.levels_before(floor_number)
	if not integer(progress.get("xp")):
		return false
	for threshold: int in Slots.floor_thresholds(progress):
		earned += int(int(progress.xp) >= threshold)
	if not integer(progress.get("earned"), earned, earned) or not integer(progress.get("level"), 0, earned):
		return false
	if not integer(progress.get("rerolls"), 0, Slots.START_REROLLS + floor_number - 1) or not integer(progress.get("beat_floor"), 0, floor_number) or not integer(progress.get("altar_floor"), 0, floor_number):
		return false
	var choices: Variant = progress.get("choices")
	var ranks: Variant = progress.ranks
	var seen: Variant = progress.get("seen")
	if not choices is Array or not ranks is Dictionary or not seen is Array or choices.size() != ranks.size() or choices.size() > Slots.slots(floor_number):
		return false
	var total := 0
	for id in choices:
		if not Upgrade.RANKS.has(id) or not integer(ranks.get(id), 1, Slots.MAX_RANK):
			return false
		total += int(ranks[id])
	if not seen.all(func(id: Variant) -> bool: return Upgrade.RANKS.has(id)):
		return false
	# el altar puede quitar un rango
	return total == int(progress.level) or (int(progress.altar_floor) > 0 and total == int(progress.level) - 1)

static func _valid_coordinate(value: Variant, minimum: float, maximum: float) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and value >= minimum and value <= maximum

static func valid_essences(value: Variant, maximum: int) -> bool:
	if not value is Dictionary:
		return false
	for key in value:
		if not ESSENCES.has(key) or not integer(value[key], 0, maximum):
			return false
	return true

static func integer(value: Variant, minimum: int = 0, maximum: int = 999999) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value) == floor(float(value)) and value >= minimum and value <= maximum
