extends CharacterBody2D

signal furtividade_farejada(guerreiro: Node2D)

@export var tipo_id: String = "cao_caca"
@export var enemy_name: String = "Cão de Caça"
@export var faction: String = "portugueses"
@export var hp_max: int = 75
@export var armadura: int = 0
@export var velocidade_caca: float = 225.0
@export var raio_olfato_px: float = 210.0
@export var intervalo_percepcao: float = 0.18

var hp_atual: int = 75
var alvo_atual: Node2D = null
var nav_agent: NavigationAgent2D = null
var _acum_percepcao: float = 0.0
var _contagem_ticks_percepcao: int = 0
var cooldown_mordida: float = 0.0
var rooted_timer: float = 0.0
var _anim_t: float = 0.0
var _col: int = 0

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	hp_atual = hp_max
	add_to_group("inimigos")
	add_to_group("portugueses")
	add_to_group("farejadores")
	collision_layer = 4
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
	if cooldown_mordida > 0.0:
		cooldown_mordida = maxf(0.0, cooldown_mordida - delta)

	_acum_percepcao += delta
	if _acum_percepcao >= intervalo_percepcao:
		_acum_percepcao = fmod(_acum_percepcao, maxf(0.01, intervalo_percepcao))
		_contagem_ticks_percepcao += 1
		_farejar_guerreiros_ocultos()
	elif alvo_atual != null and not is_instance_valid(alvo_atual):
		alvo_atual = null

	if rooted_timer <= 0.0 and alvo_atual != null and is_instance_valid(alvo_atual):
		var dist: float = global_position.distance_to(alvo_atual.global_position)
		if dist > 42.0:
			velocity = _mover_com_nav(alvo_atual.global_position, velocidade_caca)
			if sprite != null and absf(velocity.x) > 1.0:
				sprite.flip_h = velocity.x < 0.0
			move_and_slide()
		else:
			velocity = Vector2.ZERO
			if cooldown_mordida <= 0.0:
				cooldown_mordida = 1.15
				if alvo_atual.has_method("receber_dano"):
					alvo_atual.call("receber_dano", 16.0, "hemorragia", global_position.direction_to(alvo_atual.global_position))
				elif alvo_atual.has_method("take_damage"):
					alvo_atual.call("take_damage", 16.0)
	else:
		velocity = Vector2.ZERO

	_anim_t += delta * 8.0
	if _anim_t >= 1.0:
		_anim_t = 0.0
		_col = (_col + 1) % 4
		var linha: int = 2 if cooldown_mordida > 0.8 else (1 if velocity.length() > 15.0 else 0)
		sprite.frame = linha * 4 + _col


func _farejar_guerreiros_ocultos() -> void:
	for fac: String in ["guerreiros", "folclore"]:
		for g_node: Node in get_tree().get_nodes_in_group(fac):
			if not is_instance_valid(g_node) or not (g_node is Node2D):
				continue
			var g2d: Node2D = g_node as Node2D
			if g2d.global_position.distance_to(global_position) <= raio_olfato_px:
				alvo_atual = g2d
				if g2d.has_method("quebrar_ocultacao"):
					g2d.call("quebrar_ocultacao")
					VoiceManager.falar_combate("batedor", "alerta_cao", 1)
				furtividade_farejada.emit(g2d)
				return


func apply_jiboia_root(dur: float) -> void:
	rooted_timer = maxf(rooted_timer, dur)


func repel_from(_origin: Vector2) -> void:
	pass


func take_damage(amount: float, _is_arrow: bool = false, _attacker: Node2D = null) -> void:
	receber_dano(amount, "fisico", Vector2.ZERO)


func receber_dano(valor: float, _origem: String = "fisico", _direcao: Vector2 = Vector2.ZERO, _ja_mitigado: bool = false) -> void:
	hp_atual = maxi(0, hp_atual - int(roundf(valor)))
	sprite.frame = 3 * 4 + 1
	var sc: Node = get_tree().current_scene
	if sc != null:
		DanoFlutuante.criar(sc, global_position + Vector2(0, -24), "-%d" % int(roundf(valor)), Color(1.0, 0.78, 0.32))
	if hp_atual <= 0:
		queue_free()
