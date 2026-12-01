extends RefCounted
## Terreno del diorama, igual para todas las salas (D35). Solo parte de lo que todas comparten:
## dónde se puede caminar (FIELD y los muros de la sala) y por dónde se entra y se sale.
## Con eso calcula un montículo de bosque con borde orgánico alrededor de la zona caminable
## y senderos que unen las puertas esquivando obstáculos. La zona caminable queda plana (altura 0),
## así que las reglas 2D no cambian.

const CELDA := 12.0  # píxeles de arena por celda
const ORIGEN := Vector2(-204, -96)  # la rejilla es la plancha de la maqueta: la arena y un margen
const COLUMNAS := 130
const FILAS := 74  # la plancha llega bajo la HUD de abajo; el canto queda fuera de cuadro
const ALTURA_MAX := 1.1  # m
const SUBIDA := 5.0  # celdas que tarda el montículo en llegar a su altura
const CAMINO_ESCALA := 4  # píxeles de arena por píxel de la textura de caminos
const ABERTURA := 46.0  # medio ancho del hueco que se abre en el bosque en cada puerta


static func celda(p: Vector2) -> Vector2i:
	return Vector2i(floori((p.x - ORIGEN.x) / CELDA), floori((p.y - ORIGEN.y) / CELDA))


static func centro(c: Vector2i) -> Vector2:
	return ORIGEN + (Vector2(c) + Vector2(0.5, 0.5)) * CELDA


static func construir(field: Rect2, muros: Array[Rect2], obstaculos: Array[Rect2], puertas: Array[Vector2], semilla: int) -> Dictionary:
	var ruido := FastNoiseLite.new()
	ruido.seed = semilla
	ruido.frequency = 0.012
	var abierto := PackedByteArray()  # 1 = suelo llano (caminable o abertura de una puerta)
	abierto.resize(COLUMNAS * FILAS)
	for y in FILAS:
		for x in COLUMNAS:
			var p := centro(Vector2i(x, y))
			var dentro := field.has_point(p) and not muros.any(func(m: Rect2) -> bool: return m.has_point(p))
			abierto[y * COLUMNAS + x] = int(dentro or _en_abertura(p, field, puertas))
	var distancia := _distancias(abierto)
	var alturas := PackedFloat32Array()
	alturas.resize(COLUMNAS * FILAS)
	for i in alturas.size():
		var p := centro(Vector2i(i % COLUMNAS, i / COLUMNAS))
		# el borde se ondula con ruido: el bosque no termina en línea recta
		var d := float(distancia[i]) - 0.5 + ruido.get_noise_2dv(p) * 2.2
		alturas[i] = ALTURA_MAX * smoothstep(0.0, SUBIDA, d) * (0.85 + 0.3 * (ruido.get_noise_2dv(p * 3.0) * 0.5 + 0.5))
	return {
		"abierto": abierto,
		"distancia": distancia,
		"alturas": alturas,
		"caminos": _caminos(abierto, obstaculos, puertas),
	}


static func _en_abertura(p: Vector2, field: Rect2, puertas: Array[Vector2]) -> bool:
	## Un pasillo llano desde cada puerta hasta fuera de la arena, por el borde más cercano.
	for puerta in puertas:
		var salida := _hacia_fuera(puerta, field)
		if Geometry2D.get_closest_point_to_segment(p, puerta, salida).distance_to(p) < ABERTURA:
			return true
	return false


static func _hacia_fuera(puerta: Vector2, field: Rect2) -> Vector2:
	var hasta := {
		Vector2.LEFT: puerta.x - field.position.x, Vector2.RIGHT: field.end.x - puerta.x,
		Vector2.UP: puerta.y - field.position.y, Vector2.DOWN: field.end.y - puerta.y,
	}
	var mejor := Vector2.RIGHT
	for dir: Vector2 in hasta:
		if hasta[dir] < hasta[mejor]:
			mejor = dir
	return puerta + mejor * (hasta[mejor] + 260.0)


static func _distancias(abierto: PackedByteArray) -> PackedInt32Array:
	## Distancia en celdas (8 vecinos) desde cada celda cerrada hasta el suelo llano más cercano.
	var d := PackedInt32Array()
	d.resize(abierto.size())
	var cola: Array[int] = []
	for i in abierto.size():
		d[i] = 0 if abierto[i] == 1 else 9999
		if abierto[i] == 1:
			cola.append(i)
	var cabeza := 0
	while cabeza < cola.size():
		var i := cola[cabeza]
		cabeza += 1
		var x := i % COLUMNAS
		var y := i / COLUMNAS
		for dy in [-1, 0, 1]:
			for dx in [-1, 0, 1]:
				var nx: int = x + dx
				var ny: int = y + dy
				if nx < 0 or ny < 0 or nx >= COLUMNAS or ny >= FILAS:
					continue
				var j := ny * COLUMNAS + nx
				if d[j] > d[i] + 1:
					d[j] = d[i] + 1
					cola.append(j)
	return d


static func _caminos(abierto: PackedByteArray, obstaculos: Array[Rect2], puertas: Array[Vector2]) -> Image:
	## Senderos de la primera puerta (la llegada) a cada una de las demás, por el centro del suelo libre.
	var img := Image.create(1152 / CAMINO_ESCALA, 768 / CAMINO_ESCALA, false, Image.FORMAT_L8)
	if puertas.size() < 2:
		return img
	var astar := AStarGrid2D.new()
	astar.region = Rect2i(0, 0, COLUMNAS, FILAS)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.update()
	var libre := PackedByteArray(abierto)
	for i in libre.size():
		var p := centro(Vector2i(i % COLUMNAS, i / COLUMNAS))
		if obstaculos.any(func(o: Rect2) -> bool: return o.grow(14.0).has_point(p)):
			libre[i] = 0
	var lejos := _distancias(_invertir(libre))  # cuánto se aleja cada celda libre de bordes y obstáculos
	for i in libre.size():
		var c := Vector2i(i % COLUMNAS, i / COLUMNAS)
		astar.set_point_solid(c, libre[i] == 0)
		if libre[i] == 1:
			astar.set_point_weight_scale(c, 1.0 + 6.0 / float(1 + lejos[i]))  # preferir el centro del paso
	for k in range(1, puertas.size()):
		var ruta := astar.get_point_path(_libre_mas_cercana(libre, celda(puertas[0])), _libre_mas_cercana(libre, celda(puertas[k])))
		_pintar(img, _suavizar(ruta))
	return img


static func _invertir(a: PackedByteArray) -> PackedByteArray:
	var b := PackedByteArray(a)
	for i in b.size():
		b[i] = 1 - a[i]
	return b


static func _libre_mas_cercana(libre: PackedByteArray, c: Vector2i) -> Vector2i:
	var mejor := c
	var mejor_d := INF
	for i in libre.size():
		if libre[i] == 1:
			var o := Vector2i(i % COLUMNAS, i / COLUMNAS)
			var d := Vector2(o - c).length_squared()
			if d < mejor_d:
				mejor_d = d
				mejor = o
	return mejor


static func _suavizar(ruta: PackedVector2Array) -> PackedVector2Array:
	## De celdas a arena, y dos pasadas de Chaikin para que el sendero curve en vez de escalonarse.
	var puntos := PackedVector2Array()
	for p in ruta:
		puntos.append(ORIGEN + (p + Vector2(0.5, 0.5)) * CELDA)
	for pasada in 2:
		if puntos.size() < 3:
			break
		var nuevos := PackedVector2Array([puntos[0]])
		for i in puntos.size() - 1:
			nuevos.append(puntos[i].lerp(puntos[i + 1], 0.25))
			nuevos.append(puntos[i].lerp(puntos[i + 1], 0.75))
		nuevos.append(puntos[-1])
		puntos = nuevos
	return puntos


static func _pintar(img: Image, puntos: PackedVector2Array) -> void:
	for i in puntos.size() - 1:
		var a := puntos[i]
		var b := puntos[i + 1]
		for t in range(0, maxi(1, ceili(a.distance_to(b) / 2.0)) + 1):
			var p := a.lerp(b, float(t) / maxi(1, ceili(a.distance_to(b) / 2.0))) / CAMINO_ESCALA
			for dy in range(-5, 6):
				for dx in range(-5, 6):
					var q := Vector2i(roundi(p.x) + dx, roundi(p.y) + dy)
					if q.x >= 0 and q.y >= 0 and q.x < img.get_width() and q.y < img.get_height():
						var v := clampf(1.0 - Vector2(dx, dy).length() / 5.5, 0.0, 1.0)
						img.set_pixel(q.x, q.y, Color.from_hsv(0, 0, maxf(img.get_pixel(q.x, q.y).r, v)))


static func altura_en(datos: Dictionary, p: Vector2) -> float:
	## Altura (m) del terreno en un punto de la arena, interpolada entre celdas.
	var f := (p - ORIGEN) / CELDA - Vector2(0.5, 0.5)
	var c := Vector2i(floori(f.x), floori(f.y))
	var t := f - Vector2(c)
	var h := func(x: int, y: int) -> float:
		return datos.alturas[clampi(y, 0, FILAS - 1) * COLUMNAS + clampi(x, 0, COLUMNAS - 1)]
	return lerpf(lerpf(h.call(c.x, c.y), h.call(c.x + 1, c.y), t.x), lerpf(h.call(c.x, c.y + 1), h.call(c.x + 1, c.y + 1), t.x), t.y)


static func malla(datos: Dictionary, k: float, centro_arena: Vector2) -> ArrayMesh:
	## Rejilla de alturas con normales suaves; la zona llana coincide con el suelo de las reglas.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var vertice := func(x: int, y: int) -> Vector3:
		var p := ORIGEN + Vector2(x, y) * CELDA
		return Vector3((p.x - centro_arena.x) * k, altura_en(datos, p), (p.y - centro_arena.y) * k)
	for y in FILAS:
		for x in COLUMNAS:
			var a: Vector3 = vertice.call(x, y)
			var b: Vector3 = vertice.call(x + 1, y)
			var c: Vector3 = vertice.call(x, y + 1)
			var d: Vector3 = vertice.call(x + 1, y + 1)
			for v in [a, b, c, b, d, c]:
				st.add_vertex(v)
	st.generate_normals()
	return st.commit()


static func canto(datos: Dictionary, k: float, centro_arena: Vector2, mesa: float) -> ArrayMesh:
	## Las cuatro caras del borde de la plancha, desde el terreno hasta la mesa.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var en := func(x: int, y: int, abajo: bool) -> Vector3:
		var p := ORIGEN + Vector2(x, y) * CELDA
		return Vector3((p.x - centro_arena.x) * k, mesa if abajo else altura_en(datos, p), (p.y - centro_arena.y) * k)
	var borde: Array[Vector2i] = []
	for x in COLUMNAS: borde.append(Vector2i(x, 0))
	for y in FILAS: borde.append(Vector2i(COLUMNAS, y))
	for x in range(COLUMNAS, 0, -1): borde.append(Vector2i(x, FILAS))
	for y in range(FILAS, 0, -1): borde.append(Vector2i(0, y))
	borde.append(Vector2i(0, 0))
	for i in borde.size() - 1:
		var a: Vector2i = borde[i]
		var b: Vector2i = borde[i + 1]
		var a0: Vector3 = en.call(a.x, a.y, false)
		var b0: Vector3 = en.call(b.x, b.y, false)
		var a1: Vector3 = en.call(a.x, a.y, true)
		var b1: Vector3 = en.call(b.x, b.y, true)
		var u := float(i) * CELDA * k  # la textura del corte corre a lo largo del borde, 1 repetición por metro
		var uvs := {a0: Vector2(u, 0), b0: Vector2(u + CELDA * k, 0), a1: Vector2(u, 1), b1: Vector2(u + CELDA * k, 1)}
		for v in [a0, b0, a1, b0, b1, a1]:
			st.set_uv(uvs[v])
			st.add_vertex(v)
	st.generate_normals()
	return st.commit()
