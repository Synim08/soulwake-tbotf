extends Node2D

# Visual-only node. Combat physics and timing remain in arena.gd.
# Select AnimatedSprite2D > Sprite Frames to preview each whole-body action.
const DISPLAY_HEIGHT := 72.0
# Prueba del títere de papel (tools/caelan_titere_atlas.py): la figura mide 39 px en la celda,
# con su anillo de tinta (ALTO en el generador), y se muestra a la misma altura de pantalla que antes.
const SOURCE_HEIGHT := 39.0
const ART_SCALE := DISPLAY_HEIGHT / SOURCE_HEIGHT
# The frame's centre stays 32.33 px above the feet, as vista_3d.gd's CAELAN_CENTRO expects.
const ACTION_ORIGIN := Vector2(-32.0 * ART_SCALE, -32.33 - 32.0 * ART_SCALE)
const FRAME_CENTER := ACTION_ORIGIN + Vector2(32, 32) * ART_SCALE
const Grips = preload("res://realtime/caelan_simple_grips.gd")
const FRAME_STARTS := {
	"light_first": [0.0, 0.07, 0.28, 0.43, 0.63, 0.83],
	"light_second": [0.0, 0.08, 0.16, 0.285, 0.44, 0.62, 0.84],
	"heavy": [0.0, 0.13, 0.23, 0.34, 0.43, 0.57, 0.74, 0.9],
	# Mazo a dos manos: el golpe cae en el cuadro 3 (0,40/0,75; 0,29/0,69; 0,32/0,69).
	"mace_slam": [0.0, 0.2, 0.4, 0.53, 0.6, 0.75, 0.88],
	"mace_sweep": [0.0, 0.1, 0.25, 0.42, 0.55, 0.72, 0.87],
	"mace_heavy": [0.0, 0.15, 0.3, 0.46, 0.6, 0.75, 0.9],
	"guard": [0.0, 0.24, 0.57, 0.8],
	"guard_step": [0.0, 0.25, 0.5, 0.75],
	"guard_break": [0.0, 0.08, 0.24, 0.43, 0.67, 0.87],
	"drink": [0.0, 0.1, 0.24, 0.41, 0.58, 0.74, 0.91],
	"pulse": [0.0, 0.08, 0.28, 0.57, 0.82],
	"hurt": [0.0, 0.23, 0.51, 0.78],
	"fall": [0.0, 0.16, 0.34, 0.49, 0.62, 0.79, 0.88],
	"start": [0.0, 0.28, 0.61],
	"stop": [0.0, 0.29, 0.72],
	"turn": [0.0, 0.28, 0.68],
	"backstep": [0.0, 0.25, 0.5, 0.75],
	"sidestep": [0.0, 0.25, 0.5, 0.75],
}

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
var sword_length := 0.0
var sword_grip := Vector2.ZERO
var sword_direction := Vector2.RIGHT
var sword_heavy := false

func _ready() -> void:
	$Weapon.draw.connect(_draw_weapon)

func _draw() -> void:
	# Dual contact shadow: a soft wide halo plus a darker core. This keeps Caelan
	# grounded while giving a subtle 2.5D separation from the floor.
	draw_set_transform(Vector2(0, 5), 0.0, Vector2(1.08, 0.42))
	draw_circle(Vector2.ZERO, 21.0, Color(0.03, 0.08, 0.07, 0.26))
	draw_set_transform(Vector2(0, 5), 0.0, Vector2(0.92, 0.36))
	draw_circle(Vector2.ZERO, 17.0, Color(0.02, 0.05, 0.05, 0.54))
	draw_set_transform(Vector2.ZERO)

func _draw_weapon() -> void:
	if sword_length > 0.0:
		var cross := sword_grip + sword_direction * 4.0
		var tip := sword_grip + sword_direction * sword_length
		$Weapon.draw_line(cross, tip, Color("554435"), 6.0 if sword_heavy else 5.0)
		$Weapon.draw_line(cross + sword_direction * 2.0, tip, Color("efe1b1"), 3.0)
		$Weapon.draw_line(cross - sword_direction.orthogonal() * 4.0, cross + sword_direction.orthogonal() * 4.0, Color("ad853f"), 2.0)

func display_sword(grip: Vector2, direction: Vector2, length: float, heavy: bool) -> void:
	sword_grip = grip
	sword_direction = direction
	sword_length = length
	sword_heavy = heavy
	$Weapon.queue_redraw()

func hide_sword() -> void:
	if sword_length > 0.0:
		sword_length = 0.0
		$Weapon.queue_redraw()

func _sync_sprite(layer: AnimatedSprite2D, animation_name: StringName, frame_index: int) -> void:
	if layer.animation != animation_name:
		layer.animation = animation_name
	if layer.is_playing():
		layer.stop()
	layer.frame = clampi(frame_index, 0, layer.sprite_frames.get_frame_count(animation_name) - 1)

func display_pose(world_position: Vector2, facing: Vector2, running: bool,
		frame_index: int, flash: bool) -> void:
	var name := animation_name("run" if running else "idle", facing)
	_show_frame(name, frame_index, world_position, flash)

static func animation_name(action: String, facing: Vector2) -> StringName:
	var direction_name: String = "right" if facing.x >= 0.0 else "left"
	if facing.y < -0.45 and -facing.y >= absf(facing.x) * 0.78:
		direction_name = "back"
	elif facing.y > 0.45 and facing.y >= absf(facing.x) * 0.78:
		direction_name = "front"
	return StringName(action + "_" + direction_name)

static func action_frame(action: String, progress: float) -> int:
	var starts: Array = FRAME_STARTS[action]
	var frame := 0
	for index in range(1, starts.size()):
		if progress < starts[index]:
			break
		frame = index
	return frame

static func grip_offset(action: String, facing: Vector2, progress: float) -> Vector2:
	var anchors: Array = Grips.FRAMES[animation_name(action, facing)]
	var grip: Vector2 = anchors[action_frame(action, progress)]
	return ACTION_ORIGIN + grip * ART_SCALE

func display_action(action: String, facing: Vector2, progress: float,
		world_position: Vector2, flash: bool) -> void:
	_show_frame(animation_name(action, facing), action_frame(action, progress), world_position, flash)

func _show_frame(name: StringName, frame_index: int, world_position: Vector2, flash: bool) -> void:
	_sync_sprite(sprite, name, frame_index)

	sprite.position = FRAME_CENTER
	sprite.scale = Vector2.ONE * ART_SCALE
	sprite.visible = true
	$Weapon.z_index = -1 if String(name).ends_with("_back") else 1
	sprite.modulate = Color(1.62, 1.62, 1.62) if flash else Color.WHITE

	position = world_position.round()
	visible = true

