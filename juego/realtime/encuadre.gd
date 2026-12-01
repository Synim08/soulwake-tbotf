extends RefCounted
## Las interfaces se diseñaron sobre un lienzo de 1152 × 768. Con la ventana en otra proporción
## (1920 × 1080 es más ancha), cada pieza se ancla al lado de la pantalla en el que estaba:
## a la izquierda o a la derecha según dónde caiga su centro, centrada si está en el medio,
## o estirada si ocupa casi todo el ancho.
## Igual en vertical. Solo para piezas cuyo padre cubre la pantalla entera.

const BASE := Vector2(1152, 768)


static func anclar(control: Control, rect: Rect2) -> void:
	var x := _eje(rect.position.x, rect.end.x, BASE.x)
	var y := _eje(rect.position.y, rect.end.y, BASE.y)
	control.anchor_left = x.x
	control.anchor_right = x.y
	control.anchor_top = y.x
	control.anchor_bottom = y.y
	control.offset_left = rect.position.x - BASE.x * x.x
	control.offset_right = rect.end.x - BASE.x * x.y
	control.offset_top = rect.position.y - BASE.y * y.x
	control.offset_bottom = rect.end.y - BASE.y * y.y


## Anclas (inicio, fin) de un tramo [a, b] dentro de un lado de largo `largo`.
static func _eje(a: float, b: float, largo: float) -> Vector2:
	if b <= largo / 2.0:
		return Vector2(0, 0)
	if a >= largo / 2.0:
		return Vector2(1, 1)
	if b - a >= largo * 0.8:
		return Vector2(0, 1)
	var centro := (a + b) / 2.0
	if absf(centro - largo / 2.0) <= largo * 0.05:
		return Vector2(0.5, 0.5)
	return Vector2(0, 0) if centro < largo / 2.0 else Vector2(1, 1)
