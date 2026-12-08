extends Area2D
class_name PinoMapa

signal pin_selected(pin: PinoMapa)

@export var pin_id: String = "aldeia_base"
@export var title: String = "Aldeia Principal"
@export var category: String = "Base Aliada"
@export_multiline var description: String = "Base oculta sob a copa da mata."
@export var threat_level: String = "Seguro"
@export var icon_texture: Texture2D
@export var pulse_color: Color = Color(1.0, 0.84, 0.30, 0.0)
@export var base_scale: float = 0.25

var is_hovered: bool = false
var is_available_mission: bool = false
var is_completed_pin: bool = false
var pulse_time: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	if icon_texture != null:
		sprite.texture = icon_texture
	sprite.scale = Vector2(base_scale, base_scale)
	# Alinha a ponta inferior do pino (y=248 de 256) exatamente sobre a coordenada do mapa
	sprite.offset = Vector2(0.0, -120.0)
	_atualizar_aparencia()
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)


func configurar_estado_missao(disponivel: bool, concluida: bool) -> void:
	is_available_mission = disponivel
	is_completed_pin = concluida
	if disponivel:
		pulse_color = Color(1.0, 0.84, 0.30, 0.92)
	else:
		pulse_color = Color(0.0, 0.0, 0.0, 0.0)
	_atualizar_aparencia()
	queue_redraw()


func _atualizar_aparencia() -> void:
	if not is_node_ready():
		return
	if is_available_mission:
		sprite.modulate = Color(0.96, 0.92, 0.82, 1.0)
	elif is_completed_pin:
		sprite.modulate = Color(0.68, 0.72, 0.66, 0.80)
	else:
		sprite.modulate = Color(0.84, 0.80, 0.74, 0.90)


func _process(delta: float) -> void:
	var target_s: float = base_scale * (1.18 if is_hovered else 1.0)
	sprite.scale = sprite.scale.lerp(Vector2(target_s, target_s), minf(1.0, delta * 14.0))
	if pulse_color.a > 0.01:
		pulse_time += delta * 2.0
		queue_redraw()


func _draw() -> void:
	# Aro escuro sutil na base e atras do medalhao para suavizar fundos claros
	draw_circle(Vector2(0.0, -32.0), 25.0, Color(0.04, 0.05, 0.04, 0.48))
	draw_arc(Vector2(0.0, -32.0), 26.0, 0.0, TAU, 32, Color(0.10, 0.08, 0.05, 0.85), 2.5)
	if is_available_mission:
		draw_arc(Vector2(0.0, -32.0), 27.5, 0.0, TAU, 32, Color(0.96, 0.80, 0.32, 0.85), 2.0)

	if pulse_color.a > 0.01:
		var t: float = fmod(pulse_time, 1.0)
		var r: float = lerpf(10.0, 38.0, t)
		var col: Color = Color(pulse_color.r, pulse_color.g, pulse_color.b, pulse_color.a * (1.0 - t))
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 28, col, 2.8)


func _on_mouse_entered() -> void:
	is_hovered = true
	z_index = 20
	if is_node_ready():
		sprite.modulate = Color(1.05, 1.0, 0.90, 1.0)


func _on_mouse_exited() -> void:
	is_hovered = false
	z_index = 10
	_atualizar_aparencia()


func _input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			pin_selected.emit(self)
