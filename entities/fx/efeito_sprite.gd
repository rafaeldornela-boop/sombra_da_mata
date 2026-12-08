extends Node2D

var start_pos: Vector2 = Vector2.ZERO
var end_pos: Vector2 = Vector2.ZERO
var duration: float = 0.5
var spin_speed: float = 0.0
var start_scale: float = 0.25
var end_scale: float = 0.35
var elapsed: float = 0.0
var is_projectile: bool = false
var tex: Texture2D = null
var additive: bool = true

@onready var sprite: Sprite2D = $Sprite2D

func _ready() -> void:
	global_position = start_pos
	if tex != null:
		sprite.texture = tex
	if additive:
		var mat: CanvasItemMaterial = CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		sprite.material = mat
	if is_projectile:
		var dir: Vector2 = (end_pos - start_pos).normalized()
		# Sprites de flecha apontam para nordeste (~-35 deg) na textura original
		sprite.rotation = dir.angle() + deg_to_rad(35.0)
	sprite.scale = Vector2(start_scale, start_scale)

func _process(delta: float) -> void:
	elapsed += delta
	var t: float = clampf(elapsed / maxf(duration, 0.01), 0.0, 1.0)
	if is_projectile:
		global_position = start_pos.lerp(end_pos, t)
	else:
		global_position = start_pos.lerp(end_pos, t)
		sprite.rotation += spin_speed * delta
	var sc: float = lerpf(start_scale, end_scale, t)
	sprite.scale = Vector2(sc, sc)
	if not is_projectile:
		sprite.modulate.a = sin(t * PI)
	if elapsed >= duration:
		queue_free()
