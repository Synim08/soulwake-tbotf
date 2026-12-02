extends RefCounted
## Sonidos de papel y tinta. Los propios los genera tools/sonidos.py; los de Sonniss
## (assets/sonido/sonniss/, fuera de git por su licencia) los prepara tools/sonidos_sonniss.py.
## Si un sonido falta, se calla: el juego funciona igual sin ellos.

const D := "res://realtime/assets/sonido/"
static var cargados := {}


static func _stream(nombre: String) -> AudioStream:
	if not cargados.has(nombre):
		cargados[nombre] = null
		for ruta in [D + nombre + ".wav", D + nombre + ".ogg", D + "sonniss/" + nombre + ".ogg"]:
			if ResourceLoader.exists(ruta):
				cargados[nombre] = load(ruta)
				break
	return cargados[nombre]


## Un sonido suelto: suena una vez, con algo de variación de tono para que no canse.
static func tocar(padre: Node, nombre: String, volumen_db := 0.0, variar := 0.06) -> void:
	var stream := _stream(nombre)
	if stream == null:
		return
	var reproductor := AudioStreamPlayer.new()
	reproductor.stream = stream
	reproductor.volume_db = volumen_db
	reproductor.pitch_scale = randf_range(1.0 - variar, 1.0 + variar)
	reproductor.process_mode = Node.PROCESS_MODE_ALWAYS  # suena aunque la escena esté en pausa
	reproductor.finished.connect(reproductor.queue_free)
	padre.add_child(reproductor)
	reproductor.play()


## Un sonido en bucle en un punto de la maqueta (el fuego de un farol): se oye más cerca de él.
static func en_bucle(padre: Node3D, nombre: String, en: Vector3, volumen_db := 0.0, alcance := 9.0) -> void:
	var stream := _stream(nombre)
	if stream == null:
		return
	stream = stream.duplicate()
	stream.loop = true
	var reproductor := AudioStreamPlayer3D.new()
	reproductor.stream = stream
	reproductor.volume_db = volumen_db
	reproductor.max_distance = alcance
	reproductor.unit_size = 3.0
	reproductor.position = en
	padre.add_child(reproductor)
	reproductor.play(randf() * stream.get_length())  # cada fuego empieza en otro punto del bucle


## El ambiente de fondo (el bosque): en bucle, sin posición, empieza en un punto al azar.
static func ambiente(padre: Node, nombre: String, volumen_db := 0.0, al_azar := true) -> void:
	var stream := _stream(nombre)
	if stream == null:
		return
	stream = stream.duplicate()
	stream.loop = true
	var reproductor := AudioStreamPlayer.new()
	reproductor.stream = stream
	reproductor.volume_db = volumen_db
	padre.add_child(reproductor)
	reproductor.play(randf() * stream.get_length() if al_azar else 0.0)  # la música, desde el principio


## Música en capas (tools/musica_bosque.py): todas suenan a la vez desde el principio, para ir a
## la par, y quien las usa sube o baja cada una con fundir(). Devuelve los reproductores.
static func capas(padre: Node, nombres: Array, volumen_db := 0.0) -> Array[AudioStreamPlayer]:
	var reproductores: Array[AudioStreamPlayer] = []
	for nombre in nombres:
		var stream := _stream(nombre)
		if stream == null:
			return []  # sin alguna capa, nada: sueltas se descompasarían
		stream = stream.duplicate()
		stream.loop = true
		var reproductor := AudioStreamPlayer.new()
		reproductor.stream = stream
		reproductor.set_meta("base_db", volumen_db)
		reproductor.set_meta("nivel", 0.0)
		reproductor.volume_db = -80.0
		padre.add_child(reproductor)
		reproductores.append(reproductor)
	for reproductor in reproductores:
		reproductor.play()
	return reproductores


## Lleva cada capa hacia su nivel (0 a 1) en `segundos` de fundido.
static func fundir(reproductores: Array[AudioStreamPlayer], niveles: Array, delta: float, segundos := 1.0) -> void:
	for i in reproductores.size():
		var r := reproductores[i]
		var nivel: float = move_toward(r.get_meta("nivel"), niveles[i], delta / segundos)
		r.set_meta("nivel", nivel)
		r.volume_db = r.get_meta("base_db") + linear_to_db(maxf(nivel, 0.0001))
