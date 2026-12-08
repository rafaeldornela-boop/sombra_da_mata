extends Node2D
class_name PegadaFalsa

@export var duracao: float = 10.0
@export var direcao_falsa: Vector2 = Vector2.RIGHT

var tempo_restante: float = 10.0


func _ready() -> void:
	tempo_restante = duracao
	rotation = direcao_falsa.angle()
	queue_redraw()


func _process(delta: float) -> void:
	tempo_restante -= delta
	modulate.a = clampf(tempo_restante / maxf(duracao, 0.1), 0.0, 0.85)
	if tempo_restante <= 0.0:
		queue_free()


func _draw() -> void:
	# Desenha par de pegadas invertidas brilhantes em tom ambar/musgo
	var cor: Color = Color(0.95, 0.45, 0.18, 0.75)
	draw_circle(Vector2(-6, -4), 4.0, cor)
	draw_circle(Vector2(6, 4), 4.0, cor)
	# Seta sutil indicando o rastro falso
	draw_line(Vector2(-10, 0), Vector2(10, 0), Color(1.0, 0.6, 0.2, 0.5), 2.0)
