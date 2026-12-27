extends RefCounted

const Upgrade = preload("res://realtime/run_upgrade.gd")
const Armas = preload("res://realtime/armas/armas.gd")
const THRESHOLDS := [4, 9, 15, 21, 26]
const PICKUP_RADIUS := 44.0
const GUARDIAN_XP := 3
const LEGACY_VERSION := 1
const EMBER_VERSION := 2
const WATER_VERSION := 3
const GALE_VERSION := 4
const ICE_VERSION := 5
const STYLE_VERSION := 6  # tres estilos y elementos al azar, sin guion
const GUARDIAN_VERSION := 7  # el Guardián recibe la tanda 2 de mejoras
const COUNTER_VERSION := 8  # el Contraataque recibe la tanda 3 de mejoras
const MACE_VERSION := 9  # las mejoras propias del mazo
const SPEAR_VERSION := 10  # las mejoras propias de la lanza y su Corte y parada
const BERSERKER_VERSION := 11  # las mejoras propias del Berserker
const SLOTS_VERSION := 12  # el Guardián pasa a huecos y rangos (run_slots.gd)
const WEAPON_VERSION := 13  # la segunda tanda de mejoras de las armas
const BERSERKER_BATCH_VERSION := 14  # la primera tanda nueva del Berserker
const BERSERKER_BATCH_TWO_VERSION := 15  # la segunda tanda nueva del Berserker
const BERSERKER_BATCH_THREE_VERSION := 16  # la tercera tanda nueva del Berserker
const BERSERKER_BATCH_FOUR_VERSION := 17  # la cuarta y última tanda del Berserker
const COUNTER_BATCH_VERSION := 18  # la primera tanda nueva del Contraataque
const COUNTER_BATCH2_VERSION := 19  # la segunda tanda del Contraataque
const VERSION := 19
const FIRE_SOURCES := [Upgrade.EMBER_HEAVY, Upgrade.GUARD_EMBERS, Upgrade.BURNING_FURY]
const WATER_SOURCES := [Upgrade.WATER_PULSE, Upgrade.TIDE_WALL, Upgrade.TIDE_PARRY]

static func fresh() -> Dictionary:
	return {"v": VERSION, "xp": 0, "choices": [], "drops": []}

static func next_threshold(choices: Array) -> int:
	return THRESHOLDS[choices.size()] if choices.size() < THRESHOLDS.size() else 0

static func has_offer(progress: Dictionary) -> bool:
	if progress.is_empty():
		return false
	var threshold := next_threshold(progress.choices)
	return threshold > 0 and int(progress.xp) >= threshold

static func offer(seed_value: int, choices: Array, counter_style: bool = false, version: int = VERSION, ice_trial: bool = false, guardian_style: bool = false, addons: Array = [], weapon: String = "sword", berserker_style: bool = false) -> Array:
	if ice_trial:
		if choices.is_empty():
			return [Upgrade.WATER_PULSE]
		if choices.size() == 1:
			return [Upgrade.GALE_CUT]
	if version >= STYLE_VERSION:
		return _style_offer(seed_value, choices, counter_style, guardian_style, version, addons, weapon, berserker_style)
	var remaining := Upgrade.LEVEL_NAMES.keys()
	for elemental in [Upgrade.EMBER_PULSE, Upgrade.EMBER_SPREAD, Upgrade.WATER_PULSE, Upgrade.GALE_CUT] + Armas.SCRIPTS.mace.own_upgrades() + Upgrade.SPEAR_UPGRADES + Upgrade.SWORD_V13 + Upgrade.SPEAR_V13:
		remaining.erase(elemental)
	var counter_pool := Upgrade.COUNTER_V7.duplicate() if counter_style else []
	if version == LEGACY_VERSION:
		counter_pool.erase(Upgrade.EMBER_HEAVY)
	if counter_style:
		remaining.erase(Upgrade.STEADY_GUARD)
	for choice in choices:
		remaining.erase(choice)
		counter_pool.erase(choice)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value ^ (0x53debc * (choices.size() + 1))
	if counter_style and version >= EMBER_VERSION and choices.is_empty():
		return [Upgrade.EMBER_HEAVY, remaining[rng.randi_range(0, remaining.size() - 1)]]
	if version >= WATER_VERSION:
		var has_fire := choices.has(Upgrade.EMBER_HEAVY)
		if choices.size() == 1 and has_fire:
			return [Upgrade.EMBER_PULSE, Upgrade.EMBER_SPREAD]
		if not choices.has(Upgrade.WATER_PULSE) and (choices.size() == 2 or (choices.size() == 1 and not has_fire)):
			return [Upgrade.WATER_PULSE, remaining[rng.randi_range(0, remaining.size() - 1)]]
	if version >= VERSION and choices.size() == 2 and choices.has(Upgrade.WATER_PULSE) and not choices.has(Upgrade.EMBER_HEAVY):
		return [Upgrade.GALE_CUT, remaining[rng.randi_range(0, remaining.size() - 1)]]
	if version >= GALE_VERSION and choices.size() == 3 and choices.has(Upgrade.EMBER_HEAVY):
		return [Upgrade.GALE_CUT, remaining[rng.randi_range(0, remaining.size() - 1)]]
	if not counter_pool.is_empty():
		return [counter_pool[rng.randi_range(0, counter_pool.size() - 1)], remaining[rng.randi_range(0, remaining.size() - 1)]]
	var first: String = remaining.pop_at(rng.randi_range(0, remaining.size() - 1))
	return [first, remaining[rng.randi_range(0, remaining.size() - 1)]]

## [propias, genéricas] que aún se pueden ofrecer: los elementos salen al azar, y lo que depende de uno pide su fuente.
static func pools(choices: Array, counter_style: bool, guardian_style: bool, version: int, addons: Array = [], weapon: String = "sword", berserker_style: bool = false) -> Array:
	var own: Array = Upgrade.COUNTER_NAMES.keys() if counter_style else (Upgrade.GUARDIAN_NAMES.keys() if guardian_style else [])
	if berserker_style and version >= BERSERKER_VERSION:
		own = Upgrade.BERSERKER_NAMES.keys()
		if version < BERSERKER_BATCH_TWO_VERSION:
			own = (Upgrade.BERSERKER_V14 if version >= BERSERKER_BATCH_VERSION else Upgrade.BERSERKER_V11).duplicate()
		elif version < BERSERKER_BATCH_THREE_VERSION:
			own = Upgrade.BERSERKER_V15.duplicate()
		elif version < BERSERKER_BATCH_FOUR_VERSION:
			own = Upgrade.BERSERKER_V16.duplicate()
	var generic: Array = Upgrade.LEVEL_NAMES.keys()
	var fire := addons.has("fire") or choices.any(func(id: String) -> bool: return FIRE_SOURCES.has(id))
	var water := addons.has("water") or choices.any(func(id: String) -> bool: return WATER_SOURCES.has(id))
	if addons.has("wind"):  # la espada ya lanza el vendaval
		generic.erase(Upgrade.GALE_CUT)
	if not fire:
		generic.erase(Upgrade.EMBER_PULSE)
		generic.erase(Upgrade.EMBER_SPREAD)
	if not fire and not water:
		generic.erase(Upgrade.GALE_CUT)
	if guardian_style and version < GUARDIAN_VERSION:
		own = own.filter(func(id: String) -> bool: return Upgrade.GUARDIAN_V6.has(id))
	if counter_style and version < COUNTER_VERSION:
		own = own.filter(func(id: String) -> bool: return Upgrade.COUNTER_V7.has(id))
	if counter_style and version < COUNTER_BATCH_VERSION:
		own = own.filter(func(id: String) -> bool: return Upgrade.COUNTER_V17.has(id))
	if counter_style and version < COUNTER_BATCH2_VERSION:
		own = own.filter(func(id: String) -> bool: return not Upgrade.COUNTER_BATCH2.has(id))
	if not water:
		own.erase(Upgrade.FROST_SHIELD)
		own.erase(Upgrade.FROST_PARRY)
		own.erase(Upgrade.STORM_RIPOSTE)
	if counter_style or berserker_style:  # no bloquean
		generic.erase(Upgrade.STEADY_GUARD)
	var excluded := Armas.excluded_upgrades(weapon)
	if version < MACE_VERSION:
		excluded += Armas.SCRIPTS.mace.own_upgrades()
	if version < SPEAR_VERSION:
		excluded += Upgrade.SPEAR_UPGRADES + ([Upgrade.CUT_AND_PARRY] if weapon == "spear" else [])
	if version < WEAPON_VERSION:
		excluded += Upgrade.SWORD_V13 + Upgrade.SPEAR_V13 + Upgrade.MACE_V13
	for id in excluded:
		own.erase(id)
		generic.erase(id)
	for choice in choices:
		own.erase(choice)
		generic.erase(choice)
	return [own, generic]

## Una propia del estilo y una genérica.
static func _style_offer(seed_value: int, choices: Array, counter_style: bool, guardian_style: bool, version: int, addons: Array = [], weapon: String = "sword", berserker_style: bool = false) -> Array:
	var available := pools(choices, counter_style, guardian_style, version, addons, weapon, berserker_style)
	var own: Array = available[0]
	var generic: Array = available[1]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value ^ (0x53debc * (choices.size() + 1))
	if not own.is_empty():
		return [own[rng.randi_range(0, own.size() - 1)], generic[rng.randi_range(0, generic.size() - 1)]]
	var first: String = generic.pop_at(rng.randi_range(0, generic.size() - 1))
	return [first, generic[rng.randi_range(0, generic.size() - 1)]]

static func grant(index: int, guardian_index: int) -> int:
	return GUARDIAN_XP if index == guardian_index else 1
