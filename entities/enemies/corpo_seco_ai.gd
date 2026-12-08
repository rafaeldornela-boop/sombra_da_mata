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
@export var intervalo_percepcao: float = 0.18

var vida: float = 135.0
var estado: Estado = Estado.CAMUFLADO
var alvo_atual: Node2D = null
var nav_agent: NavigationAgent2D = null
var _acum_percepcao: float = 0.0
var _contagem_ticks_percepcao: int = 0
var _vitima_cache: Node2D = null
var timer_chamas: float = 0.0
var timer_ataque: float = 0.0
var rooted_timer: float = 0.0
var _armadura_pre_jiboia: int = 0
var _armadura_quebrada_jiboia: bool = false
var hemorragia_timer: float = 0.0
var hemorragia_dps: float = 4.0
var veneno_timer: float = 0.0
var veneno_dps: float = 7.0
var queimadura_timer: float = 0.0
var queimadura_dps: float = 5.0
var lentidao_timer: float = 0.0
var lentidao_fator: float = 0.45
var enredamento_timer: float = 0.0
var atordoado_timer: float = 0.0
var _anim_t: float = 0.0
var _col: int = 0

@onready var sprite: Sprite2D = get_node_or_null("Sprite2D") as Sprite2D


func _ready() -> void:
	vida = vida_max
	add_to_group("inimigos")
	add_to_group("folclore")
	collision_layer = 8
	collision_mask = 1
	_garantir_nav_agent()
	_acum_percepcao = randf_range(0.0, maxf(0.01, intervalo_percepcao))
	_atualizar_camuflagem_visual(0.0)


func _garantir_nav_agent() -> void:
	nav_agent = get_node_or_null("NavigationAgent2D") as NavigationAgent2D
	if nav_agent == null:
		nav_agent = NavigationAgent2D.new()
		nav_agent.name = "NavigationAgent2D"
		nav_agent.path_desired_distance = 12.0
		nav_agent.target_desired_distance = 14.0
		nav_agent.avoidance_enabled = false
		add_child(nav_agent)


func _projetar_ponto_nav(ponto: Vector2) -> Vector2:
	if nav_agent == null or not is_inside_tree():
		return ponto
	var map_rid: RID = nav_agent.get_navigation_map()
	if map_rid.is_valid() and NavigationServer2D.map_get_iteration_id(map_rid) > 0:
		return NavigationServer2D.map_get_closest_point(map_rid, ponto)
	return ponto


func _mover_com_nav(destino: Vector2, velocidade_mov: float) -> Vector2:
	if nav_agent == null:
		_garantir_nav_agent()
	var destino_nav: Vector2 = _projetar_ponto_nav(destino)
	var dir: Vector2 = global_position.direction_to(destino_nav)
	if nav_agent != null:
		nav_agent.target_position = destino_nav
		if is_inside_tree():
			var map_rid: RID = nav_agent.get_navigation_map()
			if map_rid.is_valid() and NavigationServer2D.map_get_iteration_id(map_rid) > 0 and not nav_agent.is_navigation_finished():
				var next_pos: Vector2 = nav_agent.get_next_path_position()
				if global_position.distance_to(next_pos) > 2.0:
					dir = global_position.direction_to(next_pos)
	return dir * velocidade_mov


func _physics_process(delta: float) -> void:
	if rooted_timer > 0.0:
		rooted_timer = maxf(0.0, rooted_timer - delta)
		if rooted_timer <= 0.0 and _armadura_quebrada_jiboia:
			armadura = _armadura_pre_jiboia
			_armadura_quebrada_jiboia = false
	if timer_ataque > 0.0:
		timer_ataque -= delta

	_processar_efeitos_combate(delta)
	if vida <= 0.0:
		return

	_acum_percepcao += delta
	if _acum_percepcao >= intervalo_percepcao:
		_acum_percepcao = fmod(_acum_percepcao, maxf(0.01, intervalo_percepcao))
		_contagem_ticks_percepcao += 1
		_vitima_cache = _selecionar_ultimo_da_fila()
	elif _vitima_cache != null and not is_instance_valid(_vitima_cache):
		_vitima_cache = null

	if (rooted_timer > 0.0 or enredamento_timer > 0.0 or atordoado_timer > 0.0) and estado != Estado.EM_CHAMAS:
		velocity = Vector2.ZERO
	else:
		var vel_mult: float = (1.0 - clampf(lentidao_fator, 0.1, 0.7)) if lentidao_timer > 0.0 else 1.0
		match estado:
			Estado.CAMUFLADO:
				velocity = Vector2.ZERO
				var vitima_fila: Node2D = _vitima_cache
				if is_instance_valid(vitima_fila):
					if global_position.distance_to(vitima_fila.global_position) <= raio_gatilho_emboscada:
						alvo_atual = vitima_fila
						estado = Estado.BOTE
						emboscada_disparada.emit(alvo_atual)
						AudioManager.tocar_sfx("lanca_golpe", global_position)

			Estado.RASTEJANDO:
				if not is_instance_valid(alvo_atual):
					alvo_atual = _vitima_cache
				if not is_instance_valid(alvo_atual):
					estado = Estado.CAMUFLADO
				else:
					var dist: float = global_position.distance_to(alvo_atual.global_position)
					if dist <= 130.0:
						estado = Estado.BOTE
					else:
						velocity = _mover_com_nav(alvo_atual.global_position, velocidade_rastejo * vel_mult)

			Estado.BOTE:
				if not is_instance_valid(alvo_atual):
					estado = Estado.RASTEJANDO
				else:
					var dist_bote: float = global_position.distance_to(alvo_atual.global_position)
					velocity = global_position.direction_to(alvo_atual.global_position) * (velocidade_bote * vel_mult)
					if dist_bote <= 46.0 and timer_ataque <= 0.0:
						_aplicar_golpe_garras()
						estado = Estado.RASTEJANDO

			Estado.EM_CHAMAS:
				timer_chamas -= delta
				if is_instance_valid(alvo_atual):
					var destino_fuga: Vector2 = global_position + alvo_atual.global_position.direction_to(global_position) * 160.0
					velocity = _mover_com_nav(destino_fuga, velocidade_rastejo * 1.1 * vel_mult)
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


func _processar_efeitos_combate(delta: float) -> void:
	if atordoado_timer > 0.0:
		atordoado_timer = maxf(0.0, atordoado_timer - delta)
	if enredamento_timer > 0.0:
		enredamento_timer = maxf(0.0, enredamento_timer - delta)
	if lentidao_timer > 0.0:
		lentidao_timer = maxf(0.0, lentidao_timer - delta)

	var dano_dot: float = 0.0
	if hemorragia_timer > 0.0:
		hemorragia_timer = maxf(0.0, hemorragia_timer - delta)
		dano_dot += hemorragia_dps * delta
	if veneno_timer > 0.0:
		veneno_timer = maxf(0.0, veneno_timer - delta)
		dano_dot += veneno_dps * delta
	if queimadura_timer > 0.0:
		queimadura_timer = maxf(0.0, queimadura_timer - delta)
		dano_dot += queimadura_dps * delta
	if dano_dot > 0.0:
		vida -= dano_dot
		if vida <= 0.0:
			queue_free()


func aplicar_efeito_combate(efeito_id: String, duracao: float, intensidade: float = 0.0) -> void:
	var ef_norm: String = CombateRegras.normalizar_efeito_id(efeito_id)
	var dur_val: float = maxf(0.1, duracao)
	match ef_norm:
		"hemorragia":
			hemorragia_timer = maxf(hemorragia_timer, dur_val)
			hemorragia_dps = intensidade if intensidade > 0.0 else 4.0
		"veneno":
			veneno_timer = maxf(veneno_timer, dur_val)
			veneno_dps = intensidade if intensidade > 0.0 else 7.0
		"queimadura":
			queimadura_timer = maxf(queimadura_timer, dur_val)
			queimadura_dps = intensidade if intensidade > 0.0 else 5.0
		"lentidao":
			lentidao_timer = maxf(lentidao_timer, dur_val)
			lentidao_fator = clampf(intensidade if intensidade > 0.0 else 0.45, 0.1, 0.7)
		"enredamento":
			enredamento_timer = maxf(enredamento_timer, dur_val)
			velocity = Vector2.ZERO
		"atordoamento":
			atordoado_timer = maxf(atordoado_timer, dur_val)
			velocity = Vector2.ZERO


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


func apply_jiboia_root(dur: float = 5.5) -> void:
	if not _armadura_quebrada_jiboia:
		_armadura_pre_jiboia = armadura
		_armadura_quebrada_jiboia = true
	armadura = 0
	rooted_timer = maxf(rooted_timer, dur)


func repel_from(origin: Vector2) -> void:
	estado = Estado.RASTEJANDO
	velocity = origin.direction_to(global_position) * velocidade_rastejo


func take_damage(amount: float, is_arrow: bool = false, _attacker: Node2D = null) -> void:
	receber_dano(amount, "projetil" if is_arrow else "fisico", Vector2.ZERO, false)


func receber_dano(quantidade: float, tipo_dano: String = "fisico", _direcao: Vector2 = Vector2.ZERO, ja_mitigado: bool = false) -> void:
	var final_dano: float = quantidade if ja_mitigado else (quantidade * (2.0 if tipo_dano == "fogo" else 1.0))
	vida -= final_dano

	var cor: Color = Color(1.0, 0.45, 0.12) if tipo_dano == "fogo" else Color(0.95, 0.85, 0.75)
	var sufixo: String = " (FOGO x2!)" if tipo_dano == "fogo" else ""
	if is_inside_tree() and get_tree().current_scene != null:
		DanoFlutuante.criar(get_tree().current_scene, global_position + Vector2(0, -26), "-%d%s" % [int(roundf(final_dano)), sufixo], cor)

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
