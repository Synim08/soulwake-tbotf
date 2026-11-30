extends Node2D
## Escenario de 288 × 156 píxeles lógicos, ampliado cuatro veces.
## La decoración no modifica el área caminable ni las colisiones de la arena.

const INK := Color("#101e21")
const SHADE := Color("#192d2a")
const GRASS_DARK := Color("#294137")
const GRASS := Color("#364e3c")
const GRASS_LIT := Color("#405743")
const GRASS_TIP := Color("#617451")
const DIRT_DARK := Color("#63583d")
const DIRT := Color("#78684a")
const DIRT_LIT := Color("#8d7954")
const WOOD_DARK := Color("#322e2a")
const WOOD := Color("#534537")
const WOOD_LIT := Color("#786247")
const CANOPY_DARK := Color("#203731")
const CANOPY := Color("#2d4938")
const CANOPY_LIT := Color("#425e40")
const LEAF_LIGHT := Color("#58734a")
const STONE_DARK := Color("#364b43")
const STONE := Color("#536358")
const STONE_LIT := Color("#718070")
const TEAL := Color("#77b5a0")
const DULL_TEAL := Color("#456e62")
const SLOPE_GROUND: Array[Color] = [
	Color("#272e37"), Color("#37404a"), Color("#424b54"),
	Color("#49494a"), Color("#5b5855"), Color("#6b665d"),
]

var _rng := RandomNumberGenerator.new()
var zone := ""
var generated_entry := false

func set_zone(value: String, entry_has_trail: bool = false) -> void:
	if zone != value or generated_entry != entry_has_trail:
		zone = value
		generated_entry = entry_has_trail
		queue_redraw()


func _draw() -> void:
	_rng.seed = 48119 if zone in ["", "entry"] else 48119 + absi(zone.hash())
	draw_set_transform(Vector2.ZERO, 0, Vector2(4, 4))
	_ground()
	_scatter_ground_details()
	if zone == "slope":
		_slope_border()
		_slope_terraces()
	elif zone == "lookout":
		_slope_border()
		_lookout_terraces()
	elif zone == "ridge":
		_slope_border()
		_ridge_floor()
	else:
		_forest_border()
	_entry_markers()
	if zone == "threshold":
		# Las losas bajas marcan el acceso sin invadir la zona de combate.
		for x in range(128, 269, 18):
			for y in [50, 112]:
				_pixel_rect(x, y, 13, 5, STONE_DARK)
				_pixel_rect(x + 1, y, 11, 2, STONE_LIT)
		_waystone(226, 55)
		_waystone(226, 119)
	elif zone == "trial":
		for x in [83, 121, 163, 206, 246]:
			for y in [59, 121]:
				_pixel_rect(x, y, 11, 5, STONE_DARK)
				_pixel_rect(x + 1, y, 9, 2, STONE)
		_waystone(106, 61)
		_waystone(205, 116)
	draw_set_transform(Vector2.ZERO)


func _pixel_rect(x: int, y: int, width: int, height: int, tint: Color) -> void:
	draw_rect(Rect2(x, y, width, height), tint)


func _ellipse(x: int, y: int, rx: int, ry: int, tint: Color, step: int = 1) -> void:
	for row in range(-ry, ry + 1, step):
		var depth := float(row) / ry
		var half_width := maxi(1, floori(rx * sqrt(1.0 - depth * depth)))
		_pixel_rect(x - half_width, y + row, 2 * half_width + 1, step, tint)


func _terrain_noise(x: int, y: int) -> float:
	return sin(x * 0.13 + cos(y * 0.21) * 0.9) + cos(y * 0.22 - x * 0.08)


func _trail_center(x: int) -> float:
	match zone:
		"river": return 97.0 - sin(float(x) / 78.0) * 19.0
		"edge": return 99.0 - clampf(float(x) / 170.0, 0.0, 1.0) * 26.0
		"trial": return 97.0 - sin(float(x) / 96.0) * 17.0
		"slope": return 101.0 - clampf((x - 20.0) / 220.0, 0.0, 1.0) * 16.0 + sin(x * 0.036) * 3.0
		"lookout": return 97.0 - clampf((x - 22.0) / 223.0, 0.0, 1.0) * 14.0 + sin(x * 0.07) * 3.0
		"ridge": return 93.0 - clampf((x - 30.0) / 250.0, 0.0, 1.0) * 12.0
		"threshold": return 97.0 - clampf(float(x) / 190.0, 0.0, 1.0) * 17.0
	return 103.0 - x * 0.16 + sin(x * 0.036) * 6.0


func _ground() -> void:
	_pixel_rect(0, 0, 288, 156, GRASS_DARK)
	# Contornos irregulares con bandas de píxeles continuas.
	var terrain: Array[Color] = [GRASS_DARK, GRASS, GRASS_LIT, DIRT_DARK, DIRT, DIRT_LIT]
	match zone:
		"river": terrain = [Color("#233d3a"), Color("#2f5148"), Color("#395c52"), Color("#4e6052"), Color("#667764"), Color("#77836c")]
		"edge": terrain = [Color("#393c33"), Color("#4a4937"), Color("#55513c"), Color("#655239"), Color("#846747"), Color("#947958")]
		"trial": terrain = [Color("#2f3439"), Color("#424044"), Color("#4d4949"), Color("#4e4846"), Color("#645752"), Color("#78675b")]
		"slope", "lookout", "ridge": terrain = SLOPE_GROUND
		"threshold": terrain = [Color("#273233"), Color("#384541"), Color("#465448"), Color("#50534b"), Color("#676b58"), Color("#7f806c")]
	for y in range(156):
		var run_start := 0
		var previous := -1
		for x in range(289):
			var terrain_index := -1
			if x < 288:
				var noise := _terrain_noise(x, y)
				var lit := Vector2((x - 158) / 143.0, (y - 81) / 61.0).length()
				var trail_distance := absf(y - _trail_center(x))
				var trail_radius := 8.0 + sin(x * 0.073) * 2.2 + noise * 1.2
				terrain_index = 0 if lit > 0.93 + noise * 0.055 else 1
				if lit < 0.63 + noise * 0.075:
					terrain_index = 2
				if not generated_entry and trail_distance < trail_radius + 2.0:
					terrain_index = 3
				if not generated_entry and trail_distance < trail_radius:
					terrain_index = 5 if noise > 0.85 else 4
			if terrain_index != previous:
				if previous >= 0:
					_pixel_rect(run_start, y, x - run_start, 1, terrain[previous])
				run_start = x
				previous = terrain_index
	# Entrada de tierra entre las copas y un poco de desgaste en el borde interior.
	_pixel_rect(0, 97, 21, 12, terrain[4] if zone in ["slope", "lookout", "ridge"] else DIRT)
	_pixel_rect(0, 109, 17, 2, terrain[3] if zone in ["slope", "lookout", "ridge"] else DIRT_DARK)


func _scatter_ground_details() -> void:
	if zone in ["slope", "lookout", "ridge"]:
		_scatter_slope_details()
		return
	for n in range(330):
		var x := _rng.randi_range(8, 280)
		var y := _rng.randi_range(16, 147)
		var near_trail := absf(y - _trail_center(x)) < 9
		if near_trail:
			var pebble := DIRT_DARK if n % 3 == 0 else DIRT_LIT
			_pixel_rect(x, y, _rng.randi_range(1, 3), 1, pebble)
		else:
			var grass_color := GRASS_TIP if n % 5 == 0 else GRASS_DARK
			_pixel_rect(x, y, _rng.randi_range(1, 3), 1, grass_color)
			if n % 4 == 0:
				_pixel_rect(x + 1, y - 1, 1, 2, grass_color)

	for p: Vector2i in [
		Vector2i(37, 67), Vector2i(42, 136), Vector2i(75, 119),
		Vector2i(113, 45), Vector2i(116, 131), Vector2i(166, 121),
		Vector2i(209, 35), Vector2i(224, 124), Vector2i(246, 53),
		Vector2i(262, 98)
	]:
		_grass_tuft(p.x, p.y, p.x % 2 == 0)

	for p: Vector2i in [
		Vector2i(30, 125), Vector2i(62, 83), Vector2i(85, 111),
		Vector2i(132, 103), Vector2i(187, 48), Vector2i(200, 110),
		Vector2i(232, 91), Vector2i(248, 135), Vector2i(255, 77)
	]:
		_pebbles(p.x, p.y)

func _scatter_slope_details() -> void:
	for n in range(225):
		var x := _rng.randi_range(12, 276)
		var y := _rng.randi_range(22, 143)
		var near_trail := absf(y - _trail_center(x)) < 11
		var color := SLOPE_GROUND[3] if near_trail else SLOPE_GROUND[0]
		if n % 5 == 0:
			color = SLOPE_GROUND[5] if near_trail else SLOPE_GROUND[2]
		_pixel_rect(x, y, _rng.randi_range(1, 3), 1, color)
	for point in [Vector2i(43, 119), Vector2i(73, 54), Vector2i(125, 110), Vector2i(176, 63), Vector2i(208, 118), Vector2i(253, 72)]:
		_pebbles(point.x, point.y)


func _slope_border() -> void:
	# El borde físico de la arena queda en la cresta. La bruma vive detrás de ella.
	_pixel_rect(0, 0, 288, 12, Color("#3a4654"))
	for x in range(0, 288, 2):
		var skyline := roundi(6.0 + sin(x * 0.063) * 3.0 + sin(x * 0.021) * 2.0)
		var crown := roundi(12.0 + cos(x * 0.049) * 4.0 + sin(x * 0.109) * 3.0)
		_pixel_rect(x, skyline, 2, 16 - skyline, Color("#323d4a"))
		_pixel_rect(x, crown, 2, 21 - crown, Color("#202732"))
		_pixel_rect(x, crown, 2, 1, Color("#48525e"))
		if x % 14 < 6 and crown < 17:
			_pixel_rect(x, crown + 3, 2, 18 - crown, Color("#29323b"))
		var rim := 145 + roundi(sin(x * 0.04) * 1.0)
		_pixel_rect(x, rim, 2, 156 - rim, Color("#354451"))
		_pixel_rect(x, rim + 4, 2, 3, Color("#465663"))
		_pixel_rect(x, rim + 8, 2, 2, Color("#3c4a55"))
		_pixel_rect(x, rim - 2, 2, 3, Color("#202731"))
		if x % 8 == 0:
			_pixel_rect(x, rim - 2, 2, 1, Color("#4c565d"))
	# Los fragmentos del valle solo asoman por la bruma bajo el mirador.
	for point: Vector2i in [Vector2i(203, 154), Vector2i(220, 152), Vector2i(231, 155), Vector2i(251, 153)]:
		_pixel_rect(point.x, point.y, 10, 1, Color("#4b5b67"))
	_ellipse(72, 152, 29, 2, Color("#51616c"))
	_ellipse(145, 153, 38, 2, Color("#4d5c69"))
	_ellipse(233, 150, 28, 2, Color("#566673"))


func _slope_terraces() -> void:
	# Estratos bajos fuera del sendero principal. Su altura es solo visual.
	for step: Vector3i in [
		Vector3i(18, 43, 40), Vector3i(58, 39, 26), Vector3i(84, 35, 35),
		Vector3i(119, 31, 40), Vector3i(159, 28, 21),
		Vector3i(25, 127, 38), Vector3i(63, 123, 29), Vector3i(92, 119, 37),
		Vector3i(186, 125, 16), Vector3i(202, 122, 20), Vector3i(242, 117, 25),
	]:
		_pixel_rect(step.x, step.y, step.z, 6, Color("#303742"))
		_pixel_rect(step.x, step.y, step.z, 2, Color("#4b535c"))
		_pixel_rect(step.x + 4, step.y + 3, step.z - 8, 1, Color("#39434c"))
		_pixel_rect(step.x + 7, step.y + 1, 5, 1, Color("#565e65"))
	_draw_slope_overlook()
	_slope_waystone(137, 48)
	_pixel_rect(123, 34, 4, 1, DULL_TEAL)
	_pixel_rect(127, 33, 2, 1, DULL_TEAL)
	_pixel_rect(130, 32, 3, 1, Color("#609384"))
	_pixel_rect(255, 118, 4, 1, DULL_TEAL)
	_pixel_rect(259, 117, 2, 1, Color("#609384"))


func _draw_slope_overlook() -> void:
	# Losas del mirador, con un pequeño pretil frente al valle.
	_ellipse(228, 134, 22, 10, Color("#454e57"))
	_ellipse(228, 134, 18, 8, Color("#555c61"))
	for step: Vector3i in [Vector3i(213, 129, 30), Vector3i(209, 134, 37), Vector3i(209, 139, 37)]:
		_pixel_rect(step.x, step.y, step.z, 1, Color("#404951"))
	for stone: Vector3i in [Vector3i(207, 138, 6), Vector3i(214, 141, 7), Vector3i(222, 143, 7), Vector3i(230, 143, 8), Vector3i(239, 141, 7), Vector3i(247, 138, 5)]:
		_pixel_rect(stone.x, stone.y, stone.z, 4, Color("#252c36"))
		_pixel_rect(stone.x + 1, stone.y, stone.z - 2, 1, Color("#6e7371"))

func _lookout_terraces() -> void:
	# Descansos de piedra, puesto derruido y escalera que conecta las terrazas.
	_ellipse(171, 56, 29, 10, Color("#343e47"))
	_ellipse(175, 53, 24, 9, Color("#586067"))
	for tier in range(7):
		var x := 162 + tier
		var y := 79 - tier * 3
		_pixel_rect(x, y, 19, 3, Color("#3c464d"))
		_pixel_rect(x + 1, y, 17, 1, Color("#666c6e"))
	for p in [Vector2i(155, 48), Vector2i(162, 45), Vector2i(170, 43), Vector2i(179, 43), Vector2i(187, 45), Vector2i(194, 48)]:
		_pixel_rect(p.x, p.y, 6, 3, Color("#2d3540"))
		_pixel_rect(p.x, p.y, 5, 1, Color("#788180"))
	_pixel_rect(203, 58, 35, 18, Color("#474c4f"))
	for row in range(4):
		for column in range(6):
			var x := 204 + column * 5 + row % 2
			var y := 60 + row * 4
			_pixel_rect(x, y, 4, 3, Color("#575c5d") if (row + column) % 3 == 0 else Color("#4f5659"))
	_pixel_rect(201, 70, 3, 4, Color("#756858"))
	_pixel_rect(201, 65, 2, 4, Color("#65584d"))
	_pixel_rect(240, 84, 9, 7, Color("#222c35"))
	for step in range(3):
		_pixel_rect(240 + step * 2, 84 + step * 2, 7 - step, 1, Color("#717572"))
	_ellipse(129, 119, 43, 8, Color("#444d55"))
	_ellipse(123, 115, 34, 6, Color("#535a5e"))
	_slope_waystone(198, 49)


func _ridge_floor() -> void:
	_ellipse(169, 87, 89, 35, Color("#424850"))
	_ellipse(170, 85, 81, 32, Color("#535958"))
	for index in range(24):
		var x := 84 + ((index * 37) % 158)
		var y := 64 + ((index * 29) % 41)
		_pixel_rect(x, y, 2 + index % 4, 1, Color("#626661"))
	for section in [Vector3i(45, 44, 66), Vector3i(113, 41, 45), Vector3i(180, 44, 62), Vector3i(60, 130, 74), Vector3i(168, 126, 56)]:
		_pixel_rect(section.x, section.y, section.z, 4, Color("#28333d"))
		_pixel_rect(section.x + 2, section.y, section.z - 4, 1, Color("#697175"))
	_slope_waystone(106, 49)
	_slope_waystone(235, 50)

func _slope_waystone(x: int, y: int) -> void:
	_ellipse(x, y + 2, 7, 2, Color("#272f38"))
	_pixel_rect(x - 5, y - 2, 11, 4, Color("#2f3941"))
	_pixel_rect(x - 4, y - 13, 9, 12, Color("#35414a"))
	_pixel_rect(x - 3, y - 15, 6, 13, Color("#565e63"))
	_pixel_rect(x - 1, y - 16, 3, 2, Color("#727875"))
	_pixel_rect(x - 2, y - 12, 5, 5, Color("#334148"))
	_pixel_rect(x, y - 12, 1, 1, DULL_TEAL)
	_pixel_rect(x, y - 8, 1, 1, DULL_TEAL)
	_pixel_rect(x - 1, y - 11, 1, 1, TEAL)
	_pixel_rect(x + 1, y - 11, 1, 1, DULL_TEAL)
	_pixel_rect(x - 1, y - 9, 1, 1, DULL_TEAL)
	_pixel_rect(x + 1, y - 9, 1, 1, DULL_TEAL)
	_pixel_rect(x, y - 10, 1, 1, Color("#9dc5ae"))


func _grass_tuft(x: int, y: int, flowering: bool) -> void:
	_pixel_rect(x - 4, y + 3, 9, 1, GRASS_DARK)
	_pixel_rect(x - 3, y, 1, 3, GRASS_TIP)
	_pixel_rect(x, y - 2, 1, 5, GRASS_TIP)
	_pixel_rect(x + 2, y + 1, 2, 2, GRASS_TIP)
	_pixel_rect(x + 3, y, 1, 2, GRASS_LIT)
	if flowering:
		_pixel_rect(x - 1, y - 3, 3, 1, Color("#a59963"))
		_pixel_rect(x, y - 4, 1, 3, Color("#c2af77"))


func _pebbles(x: int, y: int) -> void:
	_pixel_rect(x - 2, y + 2, 7, 1, GRASS_DARK)
	_pixel_rect(x, y, 3, 3, STONE)
	_pixel_rect(x + 1, y - 1, 2, 1, STONE_LIT)
	_pixel_rect(x + 5, y + 2, 2, 1, STONE)
	_pixel_rect(x - 3, y + 1, 1, 1, STONE_LIT)


func _forest_border() -> void:
	_pixel_rect(0, 0, 288, 10, INK)
	_pixel_rect(0, 147, 288, 9, SHADE)
	for patch: Vector2i in [
		Vector2i(0, 14), Vector2i(18, 14), Vector2i(47, 10), Vector2i(74, 11),
		Vector2i(92, 16), Vector2i(122, 12), Vector2i(151, 13), Vector2i(174, 15),
		Vector2i(202, 13), Vector2i(227, 11), Vector2i(255, 16), Vector2i(280, 14)
	]:
		_ellipse(patch.x, patch.y, 17, 9, SHADE, 2)

	for tree: Vector3i in [
		Vector3i(6, 27, 21), Vector3i(32, 16, 14), Vector3i(55, 22, 18),
		Vector3i(83, 15, 15), Vector3i(101, 18, 13), Vector3i(123, 16, 18),
		Vector3i(146, 13, 14), Vector3i(163, 19, 16), Vector3i(191, 15, 18),
		Vector3i(215, 16, 15), Vector3i(239, 17, 17), Vector3i(266, 22, 19),
		Vector3i(286, 30, 19),
		Vector3i(2, 57, 17), Vector3i(3, 88, 14), Vector3i(284, 56, 16),
		Vector3i(288, 94, 19), Vector3i(286, 127, 14), Vector3i(3, 145, 20),
		Vector3i(37, 162, 18), Vector3i(67, 167, 16), Vector3i(95, 161, 13),
		Vector3i(119, 169, 14), Vector3i(145, 163, 13), Vector3i(174, 168, 14),
		Vector3i(200, 165, 16), Vector3i(229, 161, 13), Vector3i(251, 168, 15),
		Vector3i(278, 158, 18)
	]:
		_tree(tree.x, tree.y, tree.z)

	_fern(15, 74)
	_fern(18, 124)
	_fern(267, 112)
	_fern(270, 46)
	_fern(73, 141)
	_fern(218, 143)
	_waystone(103, 19)
	_waystone(255, 21)


func _tree(x: int, base_y: int, radius: int) -> void:
	var crown_y := base_y - roundi(radius * 0.85)
	var half := floori(radius * 0.5)
	var third := floori(radius / 3.0)
	var quarter := floori(radius * 0.25)
	_ellipse(x + 3, base_y - 1, radius, 4, SHADE)
	_pixel_rect(x - 3, base_y - 13, 7, 13, WOOD_DARK)
	_pixel_rect(x - 2, base_y - 11, 5, 10, WOOD)
	_pixel_rect(x - 1, base_y - 10, 1, 8, WOOD_LIT)
	_pixel_rect(x - 6, base_y - 2, 5, 2, WOOD_DARK)
	_pixel_rect(x + 2, base_y - 2, 7, 2, WOOD_DARK)
	_pixel_rect(x + 5, base_y - 1, 4, 1, WOOD)
	_ellipse(x + 1, crown_y + 2, radius, maxi(6, half), INK, 2)
	_ellipse(x, crown_y, radius - 1, maxi(6, half), CANOPY_DARK, 2)
	_ellipse(x - third, crown_y - 3, maxi(5, floori(radius * 2.0 / 3.0)), maxi(4, third), CANOPY, 2)
	_ellipse(x + third, crown_y - 1, maxi(5, half), maxi(4, third), CANOPY, 2)
	_ellipse(x - 1, crown_y - 6, maxi(4, half), maxi(3, quarter), CANOPY_LIT, 2)
	for n in range(12):
		var lx := x + _rng.randi_range(-radius + 3, radius - 3)
		var ly := crown_y + _rng.randi_range(-maxi(3, third), maxi(2, quarter))
		var color := LEAF_LIGHT if n % 5 == 0 and ly < crown_y else CANOPY_LIT
		_pixel_rect(lx, ly, _rng.randi_range(2, 4), 1, color)
		if n % 2 == 0:
			_pixel_rect(lx + 1, ly + 1, 2, 1, color)


func _fern(x: int, y: int) -> void:
	_ellipse(x, y + 2, 5, 2, SHADE)
	_pixel_rect(x, y - 5, 1, 8, GRASS_TIP)
	_pixel_rect(x - 5, y - 4, 4, 1, CANOPY_LIT)
	_pixel_rect(x - 4, y - 3, 3, 1, GRASS_TIP)
	_pixel_rect(x - 2, y - 2, 2, 1, GRASS_TIP)
	_pixel_rect(x + 1, y - 3, 3, 1, GRASS_TIP)
	_pixel_rect(x + 3, y - 4, 3, 1, CANOPY_LIT)
	_pixel_rect(x + 1, y, 4, 1, CANOPY_LIT)
	_pixel_rect(x - 4, y, 4, 1, CANOPY_LIT)


func _waystone(x: int, y: int) -> void:
	_ellipse(x, y + 1, 7, 2, SHADE)
	_pixel_rect(x - 5, y - 2, 10, 3, STONE_DARK)
	_pixel_rect(x - 3, y - 12, 7, 11, STONE_DARK)
	_pixel_rect(x - 2, y - 11, 5, 9, STONE)
	_pixel_rect(x - 2, y - 13, 5, 2, STONE_LIT)
	_pixel_rect(x, y - 10, 1, 5, DULL_TEAL)
	_pixel_rect(x - 1, y - 8, 3, 1, TEAL)
	_pixel_rect(x, y - 9, 1, 3, TEAL)


func _entry_markers() -> void:
	# Dos postes bajos enmarcan el sendero en el límite, sin tapar la entrada.
	for y in [95, 111]:
		_pixel_rect(2, y + 3, 8, 2, DIRT_DARK)
		_pixel_rect(3, y - 5, 5, 9, WOOD_DARK)
		_pixel_rect(4, y - 5, 3, 7, WOOD)
		_pixel_rect(3, y - 6, 5, 2, WOOD_LIT)
		_pixel_rect(4, y - 2, 3, 1, TEAL)
