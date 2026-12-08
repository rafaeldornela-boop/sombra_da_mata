extends Area2D
class_name PinoMapa

signal pin_selected(pin: PinoMapa)

@export var pin_id: String = "aldeia_base"
@export var title: String = "Aldeia Principal"
@export var category: String = "Base Aliada"
@export_multiline var description: String = "Base oculta sob a copa da mata."
@export var threat_level: String = "Seguro"
@export var icon_texture: Texture2D
@export var pulse_color: Color = Color(0.25, 0.85, 0.55, 0.0)
@export var base_scale: float = 0.28

var is_hovered: bool = false
var pulse_time: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D

func _ready() -> void:
	if icon_texture != null:
		sprite.texture = icon_texture
	sprite.scale = Vector2(base_scale, base_scale)
	# Alinha a ponta inferior do pino (y=248 de 256) exatamente sobre a coordenada do mapa
	sprite.offset = Vector2(0.0, -120.0)
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)

func _process(delta: float) -> void:
	var target_s: float = base_scale * (1.18 if is_hovered else 1.0)
	sprite.scale = sprite.scale.lerp(Vector2(target_s, target_s), minf(1.0, delta * 14.0))
	if pulse_color.a > 0.01:
		pulse_time += delta * 2.2
		queue_redraw()

func _draw() -> void:
	if pulse_color.a > 0.01:
		var t: float = fmod(pulse_time, 1.0)
		var r: float = lerpf(8.0, 34.0, t)
		var col: Color = Color(pulse_color.r, pulse_color.g, pulse_color.b, pulse_color.a * (1.0 - t))
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 28, col, 2.5)

func _on_mouse_entered() -> void:
	is_hovered = true
	z_index = 20

func _on_mouse_exited() -> void:
	is_hovered = false
	z_index = 10

func _input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			pin_selected.emit(self)
