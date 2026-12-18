extends RefCounted

const ENTRY := "entry"
const FOREST := "forest"
const CROSSING := "crossing"
const GROVE := "grove"
const STONES := "stones"
const RIVER := "river"
const EDGE := "edge"
const TRIAL := "trial"
const THRESHOLD := "threshold"
const SLOPE := "slope"
const LOOKOUT := "lookout"
const RIDGE := "ridge"
const NAMES := {ENTRY: "Entrada del bosque", FOREST: "Claro del Sendero", GROVE: "Arboleda", CROSSING: "Paso del tronco caído", STONES: "Claro de los mojones", RIVER: "Ribera", EDGE: "Linde", TRIAL: "Ruinas del sendero", THRESHOLD: "Umbral del guardián", SLOPE: "Laderas de la Gran Montaña", LOOKOUT: "Mirador de las Laderas", RIDGE: "Explanada del Carnero"}
const SENDERO_ROOMS := [FOREST, GROVE, CROSSING, STONES]
const SENDERO_EXTRA_ZONES := [ENTRY, FOREST, CROSSING, RIVER, EDGE, TRIAL, THRESHOLD]
const SENDERO_EXTRA_HP := [36, 36, 36, 36, 36, 36, 36]
const STANDARD_EXTRA_SPAWNS := {
	ENTRY: Vector2(540, 393),
	RIVER: Vector2(570, 480),
	EDGE: Vector2(918, 471),
	TRIAL: Vector2(766, 444),
	THRESHOLD: Vector2(641, 434),
}
const ARRIVAL := Vector2(120, 390)
const NEXT_GATE := Vector2(1009, 363)
const FOREST_GATE := Vector2(987, 350)
const TRIAL_GATE := Vector2(881, 467)
const TRIAL_SPAWNS := [Vector2(720, 294), Vector2(594, 364)]
const TRIAL_HEALTH := [48, 58]
const TRIAL_COVER: Array[Rect2] = [Rect2(432, 271, 54, 67), Rect2(640, 430, 90, 40)]
const ASCENT_GATE := Vector2(1030, 316)
const SLOPE_EXTRACTION := Vector2(960, 342)
const SLOPE_SPAWNS := [Vector2(700, 300), Vector2(575, 366)]
const SLOPE_HEALTH := [48, 58]
const SLOPE_COVER: Array[Rect2] = [Rect2(422, 270, 76, 68), Rect2(620, 416, 108, 38)]
const LOOKOUT_GATE := Vector2(838, 472)
const LOOKOUT_BACK := Vector2(164, 391)
const LOOKOUT_VIEW := Vector2(706, 202)
const LOOKOUT_ALTAR := Vector2(262, 478)  # altar del olvido
const LOOKOUT_SHORTCUT := Vector2(972, 350)
const LOOKOUT_VANTAGE_RETURN := Vector2(916, 350)
const LOOKOUT_CACHE_POSITIONS := [Vector2(875, 278), Vector2(510, 465)]
const LOOKOUT_RUNE := Vector2(788, 205)
const LOOKOUT_VEIN := Vector2(892, 144)
const LOOKOUT_SEAL := Rect2(822, 118, 23, 98)
const LOOKOUT_NICHE_WALLS: Array[Rect2] = [Rect2(822, 118, 132, 16), Rect2(938, 134, 16, 84), Rect2(822, 202, 132, 16)]
const LOOKOUT_FALL := Rect2(332, 318, 88, 63)
const LOOKOUT_WATCH_SPAWN := Vector2(788, 450)
const LOOKOUT_WATCH_RETREAT := Vector2(1004, 471)
const LOOKOUT_WATCH_HP := 36
const RIDGE_GATE := Vector2(1050, 275)
const RIDGE_BACK := Vector2(164, 390)
const RIDGE_RETURN := Vector2(1004, 283)
const RAM_SPAWN := Vector2(704, 336)
const RAM_HP := 128
const RIDGE_WALLS: Array[Rect2] = [Rect2(366, 226, 48, 112), Rect2(850, 342, 50, 122), Rect2(579, 454, 120, 30)]
const LOOKOUT_WALLS: Array[Rect2] = [Rect2(374, 268, 206, 29), Rect2(494, 375, 213, 29), Rect2(814, 231, 142, 23), Rect2(932, 254, 24, 50)]
const RIVER_OFFSET := Vector2(-114, 124)
const EDGE_OFFSET := Vector2(-82, -218)

static func lookout_cache(seed_value: int) -> Vector2:
	return LOOKOUT_CACHE_POSITIONS[(seed_value >> 5) & 1]
