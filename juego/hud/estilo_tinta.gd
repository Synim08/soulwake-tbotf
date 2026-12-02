extends StyleBox
## Estilo de tema que viste cualquier panel o botón con una salpicadura de tinta (mancha_tinta.gd),
## generada al tamaño con el que se dibuja. Así un mismo tema sirve para piezas de todos los tamaños.
## Cada pieza conserva su salpicadura: la semilla sale del lienzo en que se dibuja.

const ManchaTinta = preload("res://hud/mancha_tinta.gd")

# shortcut: la caché no se vacía nunca (una textura por pieza y tamaño); vaciarla si la ventana cambia mucho de tamaño
static var _texturas := {}  # (ancho, alto, lienzo) -> ImageTexture, compartidas por todos los estilos

@export var modulado := Color.WHITE  # para los estados de los botones: más clara, más oscura, apagada
@export var pixel := 2  # tamaño del píxel de la tinta, en píxeles del lienzo
@export var sobria := false  # aguada para piezas dentro de otra mancha (mancha_tinta.gd)


func _init(tono := Color.WHITE, aguada := false) -> void:
	modulado = tono
	sobria = aguada
	for lado in [SIDE_LEFT, SIDE_RIGHT]:
		set_content_margin(lado, 16)
	for lado in [SIDE_TOP, SIDE_BOTTOM]:
		set_content_margin(lado, 10)


func _draw(to_canvas_item: RID, rect: Rect2) -> void:
	var w := ceili(rect.size.x / pixel)
	var h := ceili(rect.size.y / pixel)
	if w < 4 or h < 4:
		return
	var pad := 3 if sobria else clampi(h * 2 / 5, 8, 14)
	var clave := [w, h, to_canvas_item.get_id(), sobria]
	if not _texturas.has(clave):
		_texturas[clave] = ImageTexture.create_from_image(ManchaTinta.imagen(w, h, pad, hash(clave), sobria))
	var borde := (pad + ManchaTinta.RESERVA) * pixel
	var destino := Rect2(rect.position - Vector2(borde, borde), Vector2(w, h) * pixel + Vector2(borde, borde) * 2)
	RenderingServer.canvas_item_set_default_texture_filter(to_canvas_item, RenderingServer.CANVAS_ITEM_TEXTURE_FILTER_NEAREST)
	RenderingServer.canvas_item_add_texture_rect(to_canvas_item, destino, _texturas[clave], false, modulado)
