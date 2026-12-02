extends PanelContainer
## Cartel de tinta (D35) para los mensajes sobre la maqueta: qué tecla pulsar junto a algo, una
## salida, una pista o un consejo. Es una salpicadura como las de la HUD que se levanta desde abajo
## con un rebote al aparecer y se pliega al irse. Quien lo usa le dice cada cuadro si debe verse
## (quiere) y dónde (pie: el punto del que cuelga, abajo en el centro) y llama a avanzar().

const EstiloTinta = preload("res://hud/estilo_tinta.gd")
const LETRA = preload("res://hud/assets/fonts/PixelifySans-Variable.ttf")
const SUBIR := 0.28  # s
const PLEGAR := 0.14

var quiere := true
var k := 0.0  # 0 plegado, 1 de pie
var etiqueta: Label


func _init(texto: String, color := Color("e2d4b8"), tam := 16) -> void:
	add_theme_stylebox_override("panel", EstiloTinta.new())
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	etiqueta = Label.new()
	etiqueta.text = texto
	etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiqueta.add_theme_font_override("font", LETRA)
	etiqueta.add_theme_font_size_override("font_size", tam)
	etiqueta.add_theme_color_override("font_color", color)
	add_child(etiqueta)
	scale = Vector2(1, 0)
	visible = false


## Avanza la animación; devuelve false cuando ya está plegado y no se quiere: entonces sobra.
func avanzar(delta: float, pie: Vector2) -> bool:
	var paso := minf(delta, 1.0 / 30.0)  # un cuadro largo no salta la animación
	k = clampf(k + (paso / SUBIR if quiere else -paso / PLEGAR), 0.0, 1.0)
	var y := k - 1.0
	scale = Vector2(1.0, maxf(0.0, 1.0 + 2.1 * y * y * y + 1.1 * y * y) if k > 0.0 else 0.0)
	visible = k > 0.0
	size = Vector2.ZERO  # al tamaño del texto
	pivot_offset = Vector2(size.x / 2.0, size.y)
	var ancho := get_viewport_rect().size.x
	position = Vector2(clampf(pie.x - size.x / 2.0, 8.0, ancho - size.x - 8.0), pie.y - size.y)
	return quiere or k > 0.0


## Mantiene un cartel por texto en `padre`: los que siguen en `mensajes` se quedan (y se mueven),
## los nuevos se levantan, los que faltan se pliegan y se borran. mensajes: texto -> {pie, color, tam}.
static func sincronizar(carteles: Dictionary, padre: Node, mensajes: Dictionary, delta: float) -> void:
	for texto in mensajes:
		if not carteles.has(texto):
			var m: Dictionary = mensajes[texto]
			var nuevo = new(texto, m.get("color", Color("e2d4b8")), m.get("tam", 16))
			padre.add_child(nuevo)
			carteles[texto] = nuevo
			preload("res://realtime/sonido.gd").tocar(padre, "pagina-abrir", -14.0, 0.1)
	for texto in carteles.keys():
		var cartel = carteles[texto]
		cartel.quiere = mensajes.has(texto)
		var pie: Vector2 = mensajes[texto].pie if mensajes.has(texto) else cartel.position + Vector2(cartel.size.x / 2.0, cartel.size.y)
		if not cartel.avanzar(delta, pie):
			cartel.queue_free()
			carteles.erase(texto)
