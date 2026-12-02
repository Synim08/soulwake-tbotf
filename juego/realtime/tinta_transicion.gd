extends CanvasLayer
## Transición de tinta que inunda (D35), entre el pueblo y la expedición.
## Una gota de tinta cae sobre Caelan y se extiende hasta cubrir la pantalla; entonces avisa con
## `cubierta`, y quien la usa cambia de escena debajo (montar la expedición cuesta casi un segundo,
## que así queda tapado). Después la tinta se seca a manchas sobre la escena nueva, avisa con
## `terminada` y se borra. Se anima a mano y no con Tween: tras el cuadro largo del cambio, un
## Tween saltaría de golpe el secado; aquí cada cuadro avanza como mucho un paso.

signal cubierta
signal terminada

const SHADER = preload("res://realtime/tinta_inunda.gdshader")
const CUBRIR := 0.6  # la gota se extiende (s)
const QUIETA := 0.15  # pantalla cubierta
const SECAR := 0.8  # la tinta se seca y se abre
const PASO_MAXIMO := 1.0 / 30.0

var origen := Vector2.ZERO  # dónde cae la gota, en coordenadas del lienzo
var t := 0.0
var lejos := 0.0  # hasta la esquina más lejana: ahí tiene que llegar la gota
var avisada := false
var material: ShaderMaterial


func _ready() -> void:
	preload("res://realtime/sonido.gd").tocar(self, "gota-de-tinta", -3.0, 0.03)
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	var lienzo := get_viewport().get_visible_rect().size
	var tinta := ColorRect.new()
	tinta.size = lienzo
	tinta.mouse_filter = Control.MOUSE_FILTER_STOP  # nada de clics a la escena de debajo mientras dura
	material = ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("tam", lienzo)
	material.set_shader_parameter("centro", origen)
	material.set_shader_parameter("semilla", randf() * 100.0)
	tinta.material = material
	add_child(tinta)
	for esquina in [Vector2.ZERO, Vector2(lienzo.x, 0), lienzo, Vector2(0, lienzo.y)]:
		lejos = maxf(lejos, origen.distance_to(esquina))


func _process(delta: float) -> void:
	t += minf(delta, PASO_MAXIMO)
	var x := clampf(t / CUBRIR, 0.0, 1.0)
	material.set_shader_parameter("radio", lejos * 1.05 * x * x * x)  # empieza despacio y se precipita
	if t >= CUBRIR and not avisada:
		avisada = true
		cubierta.emit()
		return
	var s := clampf((t - CUBRIR - QUIETA) / SECAR, 0.0, 1.0)
	material.set_shader_parameter("seca", 0.5 - 0.5 * cos(s * PI))
	if s >= 1.0:
		terminada.emit()
		queue_free()
