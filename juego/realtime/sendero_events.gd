extends RefCounted

const Zones = preload("res://realtime/route_zones.gd")
const SECOND_SPITTER_HP := 40

const CAMP := Vector2(360, 449.5)
const MOJON := Vector2(828, 206.5)
const NICHE := Vector2(936, 206.5)
const CAMP_HEAL := 0.15
const NICHE_MANA := 45
const BEETLE_HP := 42
const HERON_HP := 38
const FLAGS := ["camp_used", "mojon_open", "niche_used", "sap_bud_broken", "crossing_bud_broken", "weaver_trial", "enemy_prototypes", "paired_spitters"]

static func paired_spitter_rooms(events: Dictionary, open_edge: bool, trial: bool, ascent: bool) -> Array[String]:
	var rooms: Array[String] = []
	if not events.get("paired_spitters", false):
		return rooms
	rooms.assign([Zones.FOREST, Zones.GROVE, Zones.CROSSING, Zones.STONES])
	if open_edge:
		rooms.append(Zones.EDGE)
	if trial:
		rooms.append(Zones.TRIAL)
	if ascent:
		rooms.append(Zones.SLOPE)
	return rooms

static func guarded_spring(seed_value: int) -> bool:
	return (seed_value & 0x10) != 0

static func camp_has_potion(seed_value: int) -> bool:
	return (seed_value & 0x20) == 0

static func ruins_gate(seed_value: int, ribera: bool) -> Vector2:
	var north := ((seed_value & 0x40) == 0) == ribera
	return Vector2(928, 190 if north else 486)

static func river_rocks(seed_value: int) -> Array[Rect2]:
	var upper_bank := (seed_value & 0x80) == 0
	return [
		Rect2(318, 244 if upper_bank else 500, 96, 34),
		Rect2(818, 524 if upper_bank else 128, 92, 30),
	]
