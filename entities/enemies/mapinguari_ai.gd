extends CharacterBody2D
class_name MapinguariAI

signal rugido_disparado(posicao: Vector2, raio: float)
signal ponto_fraco_mudou(aberto: bool)

enum Estado { PATRULHA, PERSEGUIR, RUGIDO, PONTO_FRACO_ABERTO }

@export var tipo_id: String = "mapinguari"
@export var enemy_name: String = "Mapinguari (Chefe)"
@export var faction: String = "folclore"
@export var vida_max: float = 380.0
@export var armadura: int = 30
@export var velocidade: float = 78.0
@export var raio_rugido: float = 260.0
@export var estresse_rugido: float = 28.0
@export var intervalo_rugido: float = 9.0
@export var duracao_ponto_fraco: float = 3.2
@export var dano_garras: float = 42.0
@export var faccoes_hostis: Array[String] = ["esquadrao", "portugueses"]
@export var intervalo_percepcao: float = 0.18

var vida: float = 380.0
var estado: Estado = Estado.PATRULHA
var direcao_frente: Vector2 = Vector2.RIGHT
var alvo_atual: Node2D = null
var nav_agent: NavigationAgent2D = null
var _acum_percepcao: float = 0.0
var _contagem_ticks_percepcao: int = 0
var ponto_fraco_aberto: bool = false
var timer_rugido: float = 4.0
var timer_ponto_fraco: float = 0.0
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
	add_to_group("chefes")
	collision_layer = 8
	collision_mask = 1
	_garantir_nav_agent()
	_acum_percepcao = randf_range(0.0, maxf(0.01, intervalo_percepcao))


func _garantir_nav_agent() -> void:
	nav_agent = get_node_or_null("NavigationAgent2D") as NavigationAgent2D
	if nav_agent == null:
		nav_agent = NavigationAgent2D.new()
		nav_agent.name = "NavigationAgent2D"
		nav_agent.path_desired_distance = 14.0
		nav_agent.target_desired_distance = 16.0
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
	if timer_rugido > 0.0:
		timer_rugido -= delta
	if timer_ataque > 0.0:
		timer_ataque -= delta

	_processar_efeitos_combate(delta)
	if vida <= 0.0:
		return

	_acum_percepcao += delta
	if _acum_percepcao >= intervalo_percepcao:
		_acum_percepcao = fmod(_acum_percepcao, maxf(0.01, intervalo_percepcao))
		_contagem_ticks_percepcao += 1
		_buscar_alvo()
	elif alvo_atual != null and not is_instance_valid(alvo_atual):
		alvo_atual = null

	if estado == Estado.PONTO_FRACO_ABERTO:
		velocity = Vector2.ZERO
		timer_ponto_fraco -= delta
		if timer_ponto_fraco <= 0.0:
			timer_ponto_fraco = 0.0
			ponto_fraco_aberto = false
			ponto_fraco_mudou.emit(false)
			estado = Estado.PERSEGUIR
	elif rooted_timer > 0.0 or enredamento_timer > 0.0 or atordoado_timer > 0.0:
		velocity = Vector2.ZERO
	else:
		var vel_mult: float = (1.0 - clampf(lentidao_fator, 0.1, 0.7)) if lentidao_timer > 0.0 else 1.0
		match estado:
			Estado.PATRULHA:
				velocity = velocity.move_toward(Vector2.ZERO, 160.0 * delta)
				if is_instance_valid(alvo_atual):
					estado = Estado.PERSEGUIR

			Estado.PERSEGUIR:
				if not is_instance_valid(alvo_atual):
					estado = Estado.PATRULHA
				else:
					var dist: float = global_position.distance_to(alvo_atual.global_position)
					var dir: Vector2 = global_position.direction_to(alvo_atual.global_position)
					direcao_frente = dir
					if timer_rugido <= 0.0 and dist <= raio_rugido:
						_executar_rugido()
					elif dist <= 72.0:
						velocity = Vector2.ZERO
						if timer_ataque <= 0.0:
							_golpear_garras()
					else:
						velocity = _mover_com_nav(alvo_atual.global_position, velocidade * vel_mult)
						if velocity.length() > 1.0:
							direcao_frente = velocity.normalized()

			Estado.RUGIDO:
				velocity = Vector2.ZERO
				estado = Estado.PONTO_FRACO_ABERTO

	move_and_slide()
	_atualizar_visual(delta)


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


func _buscar_alvo() -> void:
	var melhor: Node2D = null
	var melhor_dist: float = 380.0
	for fac: String in faccoes_hostis:
		for n: Node in get_tree().get_nodes_in_group(fac):
			if not (n is Node2D):
				continue
			var n2d: Node2D = n as Node2D
			var d: float = global_position.distance_to(n2d.global_position)
			if d < melhor_dist:
				melhor_dist = d
				melhor = n2d
	alvo_atual = melhor


func _executar_rugido() -> void:
	estado = Estado.RUGIDO
	timer_rugido = intervalo_rugido
	ponto_fraco_aberto = true
	timer_ponto_fraco = duracao_ponto_fraco
	ponto_fraco_mudou.emit(true)
	rugido_disparado.emit(global_position, raio_rugido)

	TacticalManager.emit_noise(global_position, raio_rugido * 1.6, "folclore")
	CameraJuice.solicitar_tremor(14.0, 0.45)
	AudioManager.tocar_sfx("rugido_mapinguari", global_position)

	var sc: Node = get_tree().current_scene
	if sc != null:
		DanoFlutuante.criar(sc, global_position + Vector2(0, -48), "RUGIDO! PONTO FRACO ABERTO", Color(1.0, 0.25, 0.25))

	for fac: String in faccoes_hostis:
		for n: Node in get_tree().get_nodes_in_group(fac):
			if n is Node2D:
				var n2d: Node2D = n as Node2D
				if global_position.distance_to(n2d.global_position) <= raio_rugido:
					if n2d.has_method("adicionar_estresse"):
						n2d.call("adicionar_estresse", estresse_rugido)
					if n2d.has_method("atordoar"):
						n2d.call("atordoar", 1.1)


func _golpear_garras() -> void:
	timer_ataque = 2.0
	if is_instance_valid(alvo_atual):
		if alvo_atual.has_method("receber_dano"):
			alvo_atual.call("receber_dano", dano_garras, "fisico", direcao_frente)
		elif alvo_atual.has_method("take_damage"):
			alvo_atual.call("take_damage", dano_garras)
		CameraJuice.solicitar_tremor(8.0, 0.22)


func apply_jiboia_root(dur: float = 5.5) -> void:
	if not _armadura_quebrada_jiboia:
		_armadura_pre_jiboia = armadura
		_armadura_quebrada_jiboia = true
	armadura = 0
	rooted_timer = maxf(rooted_timer, dur)
	ponto_fraco_aberto = true
	timer_ponto_fraco = maxf(timer_ponto_fraco, dur)
	estado = Estado.PONTO_FRACO_ABERTO
	ponto_fraco_mudou.emit(true)


func repel_from(_origin: Vector2) -> void:
	ponto_fraco_aberto = true
	timer_ponto_fraco = 2.5
	estado = Estado.PONTO_FRACO_ABERTO
	ponto_fraco_mudou.emit(true)


func take_damage(amount: float, is_arrow: bool = false, attacker: Node2D = null) -> void:
	var dir_atk: Vector2 = (global_position - attacker.global_position).normalized() if is_instance_valid(attacker) else Vector2.ZERO
	receber_dano(amount, "projetil" if is_arrow else "fisico", dir_atk, false)


func receber_dano(quantidade: float, tipo_dano: String = "fisico", direcao_ataque: Vector2 = Vector2.ZERO, ja_mitigado: bool = false) -> void:
	var final_dano: float = quantidade
	var texto: String = ""
	var cor: Color = Color(1.0, 0.9, 0.4)
	var ataque_frontal: bool = direcao_ataque != Vector2.ZERO and direcao_frente.dot(-direcao_ataque.normalized()) > 0.35

	if ja_mitigado:
		final_dano = quantidade
		if ponto_fraco_aberto:
			texto = "-%d CRÍTICO!" % int(roundf(final_dano))
			cor = Color(1.0, 0.2, 0.2)
		elif ataque_frontal and (tipo_dano == "projetil" or tipo_dano == "fisico"):
			texto = "-%d (COURAÇA)" % int(roundf(final_dano))
			cor = Color(0.7, 0.75, 0.85)
		else:
			texto = "-%d" % int(roundf(final_dano))
	else:
		if ponto_fraco_aberto:
			final_dano = quantidade * 1.5
			texto = "-%d CRÍTICO!" % int(roundf(final_dano))
			cor = Color(1.0, 0.2, 0.2)
		elif ataque_frontal and (tipo_dano == "projetil" or tipo_dano == "fisico"):
			final_dano = maxf(2.0, quantidade * 0.2)
			texto = "-%d (COURAÇA)" % int(roundf(final_dano))
			cor = Color(0.7, 0.75, 0.85)
		else:
			texto = "-%d" % int(roundf(final_dano))

	vida -= final_dano
	if is_inside_tree() and get_tree().current_scene != null:
		DanoFlutuante.criar(get_tree().current_scene, global_position + Vector2(0, -34), texto, cor)
	if vida <= 0.0:
		queue_free()


func _atualizar_visual(delta: float) -> void:
	if sprite == null:
		return
	sprite.flip_h = direcao_frente.x < -0.1
	sprite.modulate = Color(1.0, 0.65, 0.65, 1.0) if ponto_fraco_aberto else Color(1.0, 1.0, 1.0, 1.0)
	_anim_t += delta * 6.0
	if _anim_t >= 1.0:
		_anim_t = 0.0
		_col = (_col + 1) % 4
		var row: int = 3 if ponto_fraco_aberto else (2 if estado == Estado.RUGIDO else (1 if velocity.length() > 10.0 else 0))
		sprite.frame = row * 4 + _col
