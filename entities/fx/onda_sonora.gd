extends Area2D

var max_radius: float = 240.0
var faction_origin: String = "esquadrao"
var ring_color: Color = Color(1.0, 0.85, 0.35, 0.85)
var current_radius: float = 12.0
var alpha: float = 0.9

@onready var shape_node: CollisionShape2D = $CollisionShape2D

func get_faction() -> String:
	return faction_origin

func _ready() -> void:
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = current_radius
	shape_node.shape = circle

	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_method(_set_radius, 12.0, max_radius, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "alpha", 0.0, 0.50)
	tween.chain().tween_callback(queue_free)

func _set_radius(r: float) -> void:
	current_radius = r
	if shape_node.shape is CircleShape2D:
		(shape_node.shape as CircleShape2D).radius = r
	queue_redraw()

func _draw() -> void:
	var c: Color = ring_color
	c.a = alpha
	draw_arc(Vector2.ZERO, current_radius, 0.0, TAU, 48, c, 2.5, true)
	var inner: Color = c
	inner.a = alpha * 0.2
	draw_circle(Vector2.ZERO, current_radius, inner)
