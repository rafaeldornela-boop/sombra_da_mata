extends Node
class_name CameraJuice

static var _instancia_ativa: CameraJuice = null

@export var camera_alvo: Camera2D = null
@export var zoom_min: float = 0.65
@export var zoom_max: float = 1.65

var intensidade_atual: float = 0.0
var decaimento_por_segundo: float = 20.0
var rng: RandomNumberGenerator = RandomNumberGenerator.new()


static func solicitar_tremor(intensidade: float, duracao: float = 0.25) -> void:
	if _instancia_ativa != null:
		_instancia_ativa.tremer(intensidade, duracao)


func _ready() -> void:
	rng.randomize()
	process_mode = Node.PROCESS_MODE_ALWAYS
	_instancia_ativa = self
	if camera_alvo == null and get_parent() is Camera2D:
		camera_alvo = get_parent() as Camera2D


func _exit_tree() -> void:
	if _instancia_ativa == self:
		_instancia_ativa = null


func _process(delta: float) -> void:
	if camera_alvo == null:
		return
	if intensidade_atual > 0.05:
		camera_alvo.offset = Vector2(
			rng.randf_range(-intensidade_atual, intensidade_atual),
			rng.randf_range(-intensidade_atual, intensidade_atual)
		)
		intensidade_atual = maxf(0.0, intensidade_atual - decaimento_por_segundo * delta)
	else:
		camera_alvo.offset = Vector2.ZERO


func tremer(intensidade: float, duracao: float = 0.25) -> void:
	intensidade_atual = maxf(intensidade_atual, intensidade)
	decaimento_por_segundo = intensidade_atual / maxf(duracao, 0.05)


func aplicar_zoom_suave(fator: float, duracao: float = 0.18) -> void:
	if camera_alvo == null:
		return
	var z: float = clampf(fator, zoom_min, zoom_max)
	var tw: Tween = create_tween()
	tw.tween_property(camera_alvo, "zoom", Vector2(z, z), duracao)
