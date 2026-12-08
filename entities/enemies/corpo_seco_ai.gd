extends CharacterBody2D
class_name CorpoSecoAI

signal emboscada_disparada(vitima: Node2D)

enum Estado { CAMUFLADO, RASTEJANDO, BOTE, EM_CHAMAS }

@export var tipo_id: String = "corpo_seco"
@export var enemy_name: String = "Corpo-Seco"
@export var faction: String = "folclore"
@export var vida_max: float = 135.0
@export var armadura: int = 12
@export var velocidade_rastejo: float = 110.0
@export var velocidade_bote: float = 340.0
@export var raio_gatilho_emboscada: float = 165.0
@export var dano_bote: float = 30.0
@export var estresse_bote: float = 22.0
@export var faccoes_hostis: Array[String] = ["esquadrao", "portugueses"]

var vida: float = 135.0
var estado: Estado = Estado.CAMUFLADO
var alvo_atual: Node2D = null
var timer_chamas: float = 0.0
var timer_ataque: float = 0.0
var rooted_timer: float = 0.0
var _anim_t: float = 0.0
var _col: int = 0

@onready var sprite: Sprite2D = get_node_or_null("Sprite2D") as Sprite2D


func _ready() -> void:
	vida = vida_max
	add_to_group("inimigos")
	add_to_group("folclore")
	collision_layer = 8
	collision_mask = 1
	_atualizar_camuflagem_visual(0.0)


func _physics_process(delta: float) -> void:
	if rooted_timer > 0.0:
		rooted_timer = maxf(0.0, rooted_timer - delta)
	if timer_ataque > 0.0:
		timer_ataque -= delta

	if rooted_timer > 0.0 and estado != Estado.EM_CHAMAS:
		velocity = Vector2.ZERO
	else:
		match estado:
			Estado.CAMUFLADO:
				velocity = Vector2.ZERO
				var vitima_fila: Node2D = _selecionar_ultimo_da_fila()
				if is_instance_valid(vitima_fila):
					if global_position.distance_to(vitima_fila.global_position) <= raio_gatilho_emboscada:
						alvo_atual = vitima_fila
						estado = Estado.BOTE
						emboscada_disparada.emit(alvo_atual)
						AudioManager.tocar_sfx("lanca_golpe", global_position)

			Estado.RASTEJANDO:
				if not is_instance_valid(alvo_atual):
					alvo_atual = _selecionar_ultimo_da_fila()
				if not is_instance_valid(alvo_atual):
					estado = Estado.CAMUFLADO
				else:
					var dist: float = global_position.distance_to(alvo_atual.global_position)
					if dist <= 130.0:
						estado = Estado.BOTE
					else:
						velocity = global_position.direction_to(alvo_atual.global_position) * velocidade_rastejo

			Estado.BOTE:
				if not is_instance_valid(alvo_atual):
					estado = Estado.RASTEJANDO
				else:
					var dist_bote: float = global_position.distance_to(alvo_atual.global_position)
					velocity = global_position.direction_to(alvo_atual.global_position) * velocidade_bote
					if dist_bote <= 46.0 and timer_ataque <= 0.0:
						_aplicar_golpe_garras()
						estado = Estado.RASTEJANDO

			Estado.EM_CHAMAS:
				timer_chamas -= delta
				if is_instance_valid(alvo_atual):
					velocity = alvo_atual.global_position.direction_to(global_position) * (velocidade_rastejo * 1.1)
				else:
					velocity = Vector2.ZERO
				vida -= 10.0 * delta
				if vida <= 0.0:
					queue_free()
					return
				if timer_chamas <= 0.0:
					estado = Estado.RASTEJANDO

	move_and_slide()
	_atualizar_camuflagem_visual(delta)


func _selecionar_ultimo_da_fila() -> Node2D:
	var candidatos: Array[Node2D] = []
	for fac: String in faccoes_hostis:
		for n: Node in get_tree().get_nodes_in_group(fac):
			if n is Node2D:
				candidatos.append(n as Node2D)
	if candidatos.is_empty():
		return null

	var centro: Vector2 = Vector2.ZERO
	for c: Node2D in candidatos:
		centro += c.global_position
	centro /= float(candidatos.size())

	var escolhido: Node2D = null
	var melhor_pontuacao: float = -INF
	for c: Node2D in candidatos:
		var dist_ao_corpo: float = global_position.distance_to(c.global_position)
		if dist_ao_corpo > 420.0:
			continue
		var isolamento: float = c.global_position.distance_to(centro)
		var pontuacao: float = isolamento * 1.4 - dist_ao_corpo * 0.5
		if pontuacao > melhor_pontuacao:
			melhor_pontuacao = pontuacao
			escolhido = c
	return escolhido


func _aplicar_golpe_garras() -> void:
	timer_ataque = 1.45
	if is_instance_valid(alvo_atual):
		if alvo_atual.has_method("receber_dano"):
			alvo_atual.call("receber_dano", dano_bote, "hemorragia", global_position.direction_to(alvo_atual.global_position))
		elif alvo_atual.has_method("take_damage"):
			alvo_atual.call("take_damage", dano_bote)
		if alvo_atual.has_method("adicionar_estresse"):
			alvo_atual.call("adicionar_estresse", estresse_bote)
		var sc: Node = get_tree().current_scene
		if sc != null:
			DanoFlutuante.criar(sc, alvo_atual.global_position + Vector2(0, -28), "BOTE! +%d Estresse" % int(estresse_bote), Color(0.82, 0.35, 0.95))


func detectar_camuflagem() -> void:
	if estado == Estado.CAMUFLADO:
		estado = Estado.RASTEJANDO


func apply_jiboia_root(dur: float) -> void:
	rooted_timer = maxf(rooted_timer, dur)
	armadura = 0


func repel_from(origin: Vector2) -> void:
	estado = Estado.RASTEJANDO
	velocity = origin.direction_to(global_position) * velocidade_rastejo


func take_damage(amount: float, is_arrow: bool = false, _attacker: Node2D = null) -> void:
	receber_dano(amount, "projetil" if is_arrow else "fisico", Vector2.ZERO)


func receber_dano(quantidade: float, tipo_dano: String = "fisico", _direcao: Vector2 = Vector2.ZERO) -> void:
	var mult: float = 2.0 if tipo_dano == "fogo" else 1.0
	var final_dano: float = quantidade * mult
	vida -= final_dano

	var cor: Color = Color(1.0, 0.45, 0.12) if tipo_dano == "fogo" else Color(0.95, 0.85, 0.75)
	var sufixo: String = " (FOGO x2!)" if tipo_dano == "fogo" else ""
	var sc: Node = get_tree().current_scene
	if sc != null:
		DanoFlutuante.criar(sc, global_position + Vector2(0, -26), "-%d%s" % [int(roundf(final_dano)), sufixo], cor)

	if tipo_dano == "fogo":
		estado = Estado.EM_CHAMAS
		timer_chamas = 3.5
	elif estado == Estado.CAMUFLADO:
		estado = Estado.RASTEJANDO

	if vida <= 0.0:
		queue_free()


func _atualizar_camuflagem_visual(delta: float) -> void:
	if sprite == null:
		return
	sprite.flip_h = velocity.x < -5.0
	if estado == Estado.CAMUFLADO:
		sprite.modulate = Color(0.55, 0.52, 0.45, 0.48)
	elif estado == Estado.EM_CHAMAS:
		sprite.modulate = Color(1.0, 0.55, 0.2, 1.0)
	else:
		sprite.modulate = Color(1.0, 1.0, 1.0, 1.0)
	_anim_t += delta * 7.0
	if _anim_t >= 1.0:
		_anim_t = 0.0
		_col = (_col + 1) % 4
		var row: int = 3 if estado == Estado.EM_CHAMAS else (2 if estado == Estado.BOTE else (1 if estado == Estado.RASTEJANDO else 0))
		sprite.frame = row * 4 + _col
