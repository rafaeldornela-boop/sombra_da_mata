extends CharacterBody2D
class_name CurupiraAI

signal sofreu_dano(valor: float, tipo: String)
signal revelado_mudou(esta_revelado: bool)

enum Estado { ESPREITAR, FLANQUEAR, PLANTAR_ARMADILHA, RECUAR }

@export var tipo_id: String = "curupira"
@export var enemy_name: String = "Curupira"
@export var faction: String = "folclore"
@export var vida_max: float = 120.0
@export var armadura: int = 8
@export var velocidade_base: float = 145.0
@export var alcance_visao: float = 320.0
@export var alcance_ataque: float = 68.0
@export var dano_lanca: float = 24.0
@export var intervalo_pegada_falsa: float = 1.6
@export var intervalo_armadilha: float = 7.5
@export var faccoes_hostis: Array[String] = ["esquadrao", "portugueses"]
@export var intervalo_percepcao: float = 0.18

var vida: float = 120.0
var estado: Estado = Estado.ESPREITAR
var alvo_atual: Node2D = null
var nav_agent: NavigationAgent2D = null
var _acum_percepcao: float = 0.0
var _contagem_ticks_percepcao: int = 0
var revelado_pelo_paje: bool = false
var tempo_revelado: float = 0.0
var rooted_timer: float = 0.0
var timer_pegada: float = 0.8
var timer_armadilha: float = 3.0
var timer_ataque: float = 0.0
var timer_recuo: float = 0.0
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
	if tempo_revelado > 0.0:
		tempo_revelado -= delta
		if tempo_revelado <= 0.0:
			revelado_pelo_paje = false
			revelado_mudou.emit(false)

	if timer_ataque > 0.0:
		timer_ataque -= delta
	if timer_armadilha > 0.0:
		timer_armadilha -= delta

	_acum_percepcao += delta
	if _acum_percepcao >= intervalo_percepcao:
		_acum_percepcao = fmod(_acum_percepcao, maxf(0.01, intervalo_percepcao))
		_contagem_ticks_percepcao += 1
		_buscar_alvo()
	elif alvo_atual != null and not is_instance_valid(alvo_atual):
		alvo_atual = null

	if velocity.length() > 25.0 and not revelado_pelo_paje:
		timer_pegada -= delta
		if timer_pegada <= 0.0:
			timer_pegada = intervalo_pegada_falsa
			_criar_pegada_falsa()

	if rooted_timer > 0.0:
		velocity = Vector2.ZERO
	else:
		match estado:
			Estado.ESPREITAR:
				if is_instance_valid(alvo_atual):
					estado = Estado.FLANQUEAR
					AudioManager.tocar_sfx("assobio_curupira", global_position)
				else:
					velocity = velocity.move_toward(Vector2.ZERO, 240.0 * delta)

			Estado.FLANQUEAR:
				if not is_instance_valid(alvo_atual):
					estado = Estado.ESPREITAR
				else:
					var dist: float = global_position.distance_to(alvo_atual.global_position)
					if timer_armadilha <= 0.0 and dist < 240.0 and dist > 110.0:
						estado = Estado.PLANTAR_ARMADILHA
					elif dist <= alcance_ataque:
						velocity = Vector2.ZERO
						if timer_ataque <= 0.0:
							_executar_ataque_lanca()
							estado = Estado.RECUAR
							timer_recuo = 1.4
					else:
						var dir: Vector2 = global_position.direction_to(alvo_atual.global_position)
						var lateral: Vector2 = Vector2(-dir.y, dir.x)
						var destino_flanco: Vector2 = alvo_atual.global_position + lateral * minf(dist * 0.45, 96.0)
						velocity = _mover_com_nav(destino_flanco, velocidade_base)

			Estado.PLANTAR_ARMADILHA:
				velocity = Vector2.ZERO
				_plantar_armadilha()
				timer_armadilha = intervalo_armadilha
				estado = Estado.RECUAR
				timer_recuo = 1.1

			Estado.RECUAR:
				timer_recuo -= delta
				if is_instance_valid(alvo_atual):
					var fuga: Vector2 = alvo_atual.global_position.direction_to(global_position)
					var destino_recuo: Vector2 = global_position + fuga * 160.0
					velocity = _mover_com_nav(destino_recuo, velocidade_base * 1.2)
				if timer_recuo <= 0.0:
					estado = Estado.FLANQUEAR if is_instance_valid(alvo_atual) else Estado.ESPREITAR

	move_and_slide()
	_atualizar_visual(delta)


func _buscar_alvo() -> void:
	var melhor: Node2D = null
	var melhor_dist: float = alcance_visao
	for fac: String in faccoes_hostis:
		for candidato: Node in get_tree().get_nodes_in_group(fac):
			if not (candidato is Node2D):
				continue
			var n2d: Node2D = candidato as Node2D
			var d: float = global_position.distance_to(n2d.global_position)
			if d < melhor_dist:
				melhor_dist = d
				melhor = n2d
	alvo_atual = melhor


func _criar_pegada_falsa() -> void:
	var sc: Node = get_tree().current_scene
	if sc == null:
		return
	var pegada: PegadaFalsa = PegadaFalsa.new()
	pegada.global_position = global_position
	pegada.direcao_falsa = -velocity.normalized()
	sc.add_child(pegada)


func _plantar_armadilha() -> void:
	var sc: Node = get_tree().current_scene
	if sc == null:
		return
	var armadilha: ArmadilhaEspinhos = ArmadilhaEspinhos.new()
	armadilha.global_position = global_position
	sc.add_child(armadilha)


func _executar_ataque_lanca() -> void:
	timer_ataque = 1.6
	if is_instance_valid(alvo_atual):
		if alvo_atual.has_method("receber_dano"):
			alvo_atual.call("receber_dano", dano_lanca, "fisico", global_position.direction_to(alvo_atual.global_position))
		elif alvo_atual.has_method("take_damage"):
			alvo_atual.call("take_damage", dano_lanca)
		if alvo_atual.has_method("adicionar_estresse"):
			alvo_atual.call("adicionar_estresse", 10.0)


func apply_jiboia_root(dur: float) -> void:
	rooted_timer = maxf(rooted_timer, dur)
	armadura = 0


func repel_from(origin: Vector2) -> void:
	estado = Estado.RECUAR
	timer_recuo = 2.0
	velocity = origin.direction_to(global_position) * (velocidade_base * 1.4)


func revelar_pelo_paje(duracao: float = 8.0) -> void:
	revelado_pelo_paje = true
	tempo_revelado = maxf(tempo_revelado, duracao)
	revelado_mudou.emit(true)


func take_damage(amount: float, is_arrow: bool = false, _attacker: Node2D = null) -> void:
	receber_dano(amount, "projetil" if is_arrow else "fisico", Vector2.ZERO)


func receber_dano(quantidade: float, tipo_dano: String = "fisico", _direcao: Vector2 = Vector2.ZERO, _ja_mitigado: bool = false) -> void:
	var mult: float = 0.65 if (not revelado_pelo_paje and tipo_dano == "projetil") else 1.0
	var final_dano: float = quantidade * mult
	vida -= final_dano
	sofreu_dano.emit(final_dano, tipo_dano)
	var sc: Node = get_tree().current_scene
	if sc != null:
		DanoFlutuante.criar(sc, global_position + Vector2(0, -24), "-%d" % int(roundf(final_dano)), Color(0.95, 0.55, 0.2))
	if vida <= 0.0:
		queue_free()
	else:
		estado = Estado.RECUAR
		timer_recuo = 1.2


func _atualizar_visual(delta: float) -> void:
	if sprite == null:
		return
	sprite.flip_h = velocity.x < -5.0
	sprite.modulate = Color(0.65, 1.0, 0.95, 1.0) if revelado_pelo_paje else Color(1.0, 1.0, 1.0, 0.85)
	_anim_t += delta * 7.0
	if _anim_t >= 1.0:
		_anim_t = 0.0
		_col = (_col + 1) % 4
		var row: int = 3 if revelado_pelo_paje else (2 if estado == Estado.PLANTAR_ARMADILHA else (1 if velocity.length() > 15.0 else 0))
		sprite.frame = row * 4 + _col
