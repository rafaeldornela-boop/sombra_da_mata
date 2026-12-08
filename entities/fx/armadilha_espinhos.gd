extends Area2D
class_name ArmadilhaEspinhos

signal disparada(vitima: Node2D)

@export var dano: float = 22.0
@export var estresse_extra: float = 12.0
@export var raio: float = 26.0

var ativa: bool = true


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2 | 4 # Detecta Esquadrao (2) e Portugueses (3 -> bit 4)
	var shape_node: CollisionShape2D = CollisionShape2D.new()
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = raio
	shape_node.shape = circle
	add_child(shape_node)
	body_entered.connect(_on_body_entered)
	queue_redraw()


func _on_body_entered(body: Node2D) -> void:
	if not ativa:
		return
	if body.is_in_group("folclore"):
		return
	ativa = false
	if body.has_method("receber_dano"):
		body.call("receber_dano", dano, "fisico", Vector2.ZERO)
	if body.has_method("adicionar_estresse"):
		body.call("adicionar_estresse", estresse_extra)
	if AudioManager != null:
		AudioManager.tocar_sfx("armadilha", global_position)
	disparada.emit(body)
	queue_free()


func _draw() -> void:
	draw_circle(Vector2.ZERO, raio, Color(0.28, 0.42, 0.18, 0.35))
	for i: int in range(6):
		var ang: float = (TAU / 6.0) * float(i)
		var p1: Vector2 = Vector2.RIGHT.rotated(ang) * 6.0
		var p2: Vector2 = Vector2.RIGHT.rotated(ang) * (raio * 0.85)
		draw_line(p1, p2, Color(0.55, 0.35, 0.18, 0.9), 2.2)
