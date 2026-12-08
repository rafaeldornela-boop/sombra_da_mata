extends Guerreiro
class_name Batedor

signal armadilha_colocada(pos: Vector2)

@export var raio_leitura_rastros: float = 340.0

var cooldown_armadilha: float = 0.0


func _ready() -> void:
	classe_id = "batedor"
	super._ready()


func _physics_process(delta: float) -> void:
	if cooldown_armadilha > 0.0:
		cooldown_armadilha = maxf(0.0, cooldown_armadilha - delta)
	super._physics_process(delta)


func plantar_armadilha_estaca() -> bool:
	if not alive or cooldown_armadilha > 0.0:
		return false
	cooldown_armadilha = 12.0
	trigger_action_animation(0.65)
	var armadilha: ArmadilhaEspinhos = ArmadilhaEspinhos.new()
	armadilha.global_position = global_position
	var sc: Node = get_tree().current_scene
	if sc != null:
		sc.add_child(armadilha)
	armadilha_colocada.emit(global_position)
	VoiceManager.falar_combate("batedor", "armadilha", 1)
	return true
