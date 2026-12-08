extends CharacterBody2D

signal capitao_abatido(pos: Vector2)

@export var tipo_id: String = "capitao_mato"
@export var enemy_name: String = "Capitão-do-Mato"
@export var faction: String = "portugueses"
@export var hp_max: int = 165
@export var armadura: int = 24
@export var raio_aura_moral: float = 320.0
@export var move_speed: float = 82.0
@export var intervalo_percepcao: float = 0.18

var hp_atual: int = 165
var alvo_atual: Node2D = null
var nav_agent: NavigationAgent2D = null
var _acum_percepcao: float = 0.0
var _contagem_ticks_percepcao: int = 0
var cooldown_tiro: float = 0.0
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
var ultimo_contexto_ataque: Dictionary = {}
var ultimo_resultado_ataque: Dictionary = {}
var _anim_t: float = 0.0
var _col: int = 0

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	hp_atual = hp_max
	add_to_group("inimigos")
	add_to_group("portugueses")
	add_to_group("lider_colonial")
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


func _tem_linha_visao(pos_alvo: Vector2) -> bool:
	if not is_inside_tree() or get_world_2d() == null:
		return true
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	if space == null:
		return true
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(global_position, pos_alvo, 1)
	query.exclude = [get_rid()]
	var hit: Dictionary = space.intersect_ray(query)
	return hit.is_empty()


func _physics_process(delta: float) -> void:
	if rooted_timer > 0.0:
		rooted_timer = maxf(0.0, rooted_timer - delta)
		if rooted_timer <= 0.0 and _armadura_quebrada_jiboia:
			armadura = _armadura_pre_jiboia
			_armadura_quebrada_jiboia = false
	if cooldown_tiro > 0.0:
		cooldown_tiro = maxf(0.0, cooldown_tiro - delta)

	_processar_efeitos_combate(delta)
	if hp_atual <= 0:
		return

	_acum_percepcao += delta
	if _acum_percepcao >= intervalo_percepcao:
		_acum_percepcao = fmod(_acum_percepcao, maxf(0.01, intervalo_percepcao))
		_contagem_ticks_percepcao += 1
		alvo_atual = _buscar_alvo_hostil()
	elif alvo_atual != null and not is_instance_valid(alvo_atual):
		alvo_atual = null

	if rooted_timer <= 0.0 and enredamento_timer <= 0.0 and atordoado_timer <= 0.0 and is_instance_valid(alvo_atual):
		var vel_mult: float = (1.0 - clampf(lentidao_fator, 0.1, 0.7)) if lentidao_timer > 0.0 else 1.0
		var dist: float = global_position.distance_to(alvo_atual.global_position)
		var tem_los: bool = _tem_linha_visao(alvo_atual.global_position)
		if dist > 220.0 or not tem_los:
			velocity = _mover_com_nav(alvo_atual.global_position, move_speed * vel_mult)
			if sprite != null and absf(velocity.x) > 1.0:
				sprite.flip_h = velocity.x < 0.0
			move_and_slide()
		else:
			velocity = Vector2.ZERO
			if cooldown_tiro <= 0.0:
				if _disparar_pistola(alvo_atual):
					cooldown_tiro = 2.6
	else:
		velocity = Vector2.ZERO

	_anim_t += delta * 6.0
	if _anim_t >= 1.0:
		_anim_t = 0.0
		_col = (_col + 1) % 4
		var linha: int = 2 if cooldown_tiro > 2.1 else (1 if velocity.length() > 10.0 else 0)
		sprite.frame = linha * 4 + _col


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
		hp_atual = maxi(0, hp_atual - int(ceilf(dano_dot)))
		if hp_atual <= 0:
			_quebrar_moral_soldados_proximos()
			capitao_abatido.emit(global_position)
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


func _buscar_alvo_hostil() -> Node2D:
	var best: Node2D = null
	var best_d: float = 340.0
	for fac: String in ["esquadrao", "folclore"]:
		for n: Node in get_tree().get_nodes_in_group(fac):
			if not is_instance_valid(n) or not (n is Node2D):
				continue
			var n2d: Node2D = n as Node2D
			var d: float = global_position.distance_to(n2d.global_position)
			if d < best_d and _tem_linha_visao(n2d.global_position):
				best_d = d
				best = n2d
	return best


func _disparar_pistola(alvo: Node2D) -> bool:
	if not is_instance_valid(alvo):
		return false
	if not _tem_linha_visao(alvo.global_position):
		return false
	var chovendo: bool = CombateRegras.esta_chovendo_no_combate(self)
	var em_cob: bool = bool(alvo.get("em_cobertura")) if alvo.get("em_cobertura") != null else false
	var atk: Dictionary = {"nome": enemy_name, "tipo_id": tipo_id, "faccao": faction}
	var tipo_alvo_v: Variant = alvo.get("classe_id")
	if tipo_alvo_v == null:
		tipo_alvo_v = alvo.get("tipo_id")
	var tipo_alvo_s: String = String(tipo_alvo_v) if tipo_alvo_v != null else ""
	var def: Dictionary = {
		"nome": String(alvo.name),
		"tipo_id": tipo_alvo_s,
		"faccao": "esquadrao" if alvo.is_in_group("esquadrao") else "folclore",
		"armadura": int(alvo.get("armadura")) if alvo.get("armadura") != null else 0,
	}
	var ctx_tiro: Dictionary = {"chovendo": chovendo, "alvo_em_cobertura": em_cob}
	ultimo_contexto_ataque = ctx_tiro
	var res: Dictionary = CombateRegras.calcular_ataque(atk, def, "pistola_bandeirante", ctx_tiro)
	ultimo_resultado_ataque = res

	if bool(res.get("falha_polvora", false)):
		AudioManager.tocar_sfx("falha_polvora", global_position)
		if is_inside_tree() and get_tree().current_scene != null:
			DanoFlutuante.criar(get_tree().current_scene, global_position + Vector2(0, -30), "PÓLVORA ÚMIDA!", Color(0.55, 0.82, 1.0))
		return true

	VoiceManager.falar_combate("capitao_mato", "disparo", 1)
	AudioManager.tocar_sfx("tiro_arcabuz", global_position)
	TacticalManager.emit_noise(global_position, 420.0, "portugueses")
	if bool(res.get("acertou", false)):
		CombateRegras.aplicar_resultado_ataque(self, alvo, res, global_position.direction_to(alvo.global_position))
	return true


func apply_jiboia_root(dur: float = 5.5) -> void:
	if not _armadura_quebrada_jiboia:
		_armadura_pre_jiboia = armadura
		_armadura_quebrada_jiboia = true
	armadura = 0
	rooted_timer = maxf(rooted_timer, dur)


func repel_from(_origin: Vector2) -> void:
	pass


func take_damage(amount: float, _is_arrow: bool = false, _attacker: Node2D = null) -> void:
	receber_dano(amount, "fisico", Vector2.ZERO, false)


func receber_dano(valor: float, _origem: String = "fisico", _direcao: Vector2 = Vector2.ZERO, _ja_mitigado: bool = false) -> void:
	hp_atual = maxi(0, hp_atual - int(roundf(valor)))
	sprite.frame = 3 * 4 + 2
	var sc: Node = get_tree().current_scene
	if sc != null:
		DanoFlutuante.criar(sc, global_position + Vector2(0, -30), "-%d" % int(roundf(valor)), Color(1.0, 0.85, 0.35))
	if hp_atual > 0 and hp_atual < hp_max * 0.5:
		VoiceManager.falar_combate("capitao_mato", "ferido", 1)
	if hp_atual <= 0:
		VoiceManager.falar_combate("capitao_mato", "derrota", 2)
		_quebrar_moral_soldados_proximos()
		capitao_abatido.emit(global_position)
		queue_free()


func _quebrar_moral_soldados_proximos() -> void:
	for aliado: Node in get_tree().get_nodes_in_group("portugueses"):
		if aliado == self or not (aliado is Node2D):
			continue
		if (aliado as Node2D).global_position.distance_to(global_position) <= raio_aura_moral:
			if aliado.has_method("reduzir_moral"):
				aliado.call("reduzir_moral", 80.0)
