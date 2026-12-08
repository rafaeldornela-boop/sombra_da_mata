extends CharacterBody2D
class_name Guerreiro

@export var classe_data: ClasseData
@export var espirito_data: EspiritoData
@export var spritesheet_texture: Texture2D
@export var walk_dir_texture: Texture2D
@export var walk_dir_cols: int = 6
@export var attack_dir_texture: Texture2D
@export var attack_dir_cols: int = 6
@export var stealth_dir_texture: Texture2D
@export var stealth_dir_cols: int = 6
@export var anim_fps: float = 9.5
@export var move_speed: float = 95.0
@export var classe_id: String = ""
@export var raio_coleira_defensivo: float = 140.0
@export var raio_coleira_agressivo: float = 240.0
@export var intervalo_percepcao: float = 0.18
@export var intervalo_decisao_ia: float = 0.20

var guerreiro_id: String = ""
var nome_exibicao: String = ""
var dados_campanha: Dictionary = {}

var hp: float = 100.0
var max_hp: float = 100.0
var estresse: int = 0
var is_stealth_mode: bool = true
var in_dense_foliage: bool = false
var revealed_by_light: bool = false
var alive: bool = true

var hemorragia: bool = false
var hemorragia_timer: float = 0.0
var hemorragia_dps: float = 2.0
var veneno_timer: float = 0.0
var veneno_dps: float = 3.0
var queimadura_timer: float = 0.0
var queimadura_dps: float = 3.5
var lentidao_timer: float = 0.0
var lentidao_fator: float = 0.45
var enredamento_timer: float = 0.0
var atordoado_timer: float = 0.0
var farejado_timer: float = 0.0
var bonus_vel_timer: float = 0.0
var _velocidade_base: float = 170.0
var municao_fogo_cargas: int = 0
var municao_curare_cargas: int = 0

var attack_timer: float = 0.0
var action_anim_timer: float = 0.0
var action_anim_total: float = 0.55
var shot_flash_target: Vector2 = Vector2.ZERO
var shot_flash_timer: float = 0.0
var anim_time: float = 0.0

var last_dir_row: int = 0
var last_flip_h: bool = false
var active_sheet_tag: String = ""
var em_cobertura: bool = false
var posicao_ancora_ordem: Vector2 = Vector2.ZERO
var acao_autonoma_atual: String = ""
var _ordem_manual_ativa: bool = false
var _cover_seek_timer: float = 0.0
var _sob_fogo_timer: float = 0.0
var _acum_percepcao: float = 0.0
var _acum_decisao_ia: float = 0.0
var _contagem_ticks_percepcao: int = 0
var _contagem_ticks_ia: int = 0

@onready var nav_agent: NavigationAgent2D = $NavigationAgent2D
@onready var detector_mata: Area2D = $DetectorMata
@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	add_to_group("esquadrao")
	add_to_group("guerreiros")

	if classe_id == "":
		if classe_data != null:
			classe_id = classe_data.nome.to_lower().replace("é", "e").replace("á", "a")
		else:
			classe_id = "lanceiro"
	if nome_exibicao == "":
		nome_exibicao = classe_data.nome if classe_data != null else String(name)
	if guerreiro_id == "":
		guerreiro_id = "g_%s_01" % classe_id

	if dados_campanha.is_empty():
		dados_campanha = {
			"id": guerreiro_id,
			"nome": nome_exibicao,
			"classe": classe_id,
			"nivel": 1,
			"xp": 0,
			"espirito": espirito_data.nome.to_lower().replace("ç", "c").replace("ã", "a").replace("-", "_").replace(" ", "_") if espirito_data != null else "",
			"vivo": true,
			"estresse": 0,
			"fadiga": 0,
			"traumas": [],
			"cicatrizes": [],
		}
		EstadoGuerreiro.garantir_campos_clinicos(dados_campanha)

	var stats: Dictionary = ProgressaoManager.calcular_atributos_totais(dados_campanha)
	_velocidade_base = float(stats.get("velocidade", 170.0))
	if classe_data != null:
		max_hp = maxf(classe_data.vida_max, float(stats.get("hp_max", 100)))
	else:
		max_hp = float(stats.get("hp_max", 100))
	hp = float(dados_campanha.get("hp", max_hp))
	if hp <= 0.0:
		hp = max_hp
	hp = minf(hp, max_hp)
	estresse = int(dados_campanha.get("estresse", 0))
	atualizar_furtividade_contextual(TaticaEsquadrao.guerreiro_esta_furtivo(guerreiro_id), _velocidade_base)

	if walk_dir_texture != null:
		_apply_sheet("walk_dir", walk_dir_texture, walk_dir_cols, 3)
	elif spritesheet_texture != null:
		_apply_sheet("fallback", spritesheet_texture, 4, 4)

	if detector_mata != null:
		detector_mata.area_entered.connect(_on_foliage_entered)
		detector_mata.area_exited.connect(_on_foliage_exited)

	if nav_agent != null:
		nav_agent.path_desired_distance = 14.0
		nav_agent.target_desired_distance = 18.0
		nav_agent.avoidance_enabled = true
		nav_agent.radius = 18.0

	posicao_ancora_ordem = global_position
	_acum_percepcao = randf_range(0.0, intervalo_percepcao)
	_acum_decisao_ia = randf_range(0.0, intervalo_decisao_ia)


func aplicar_dados_campanha(g_dict: Dictionary) -> void:
	dados_campanha = g_dict.duplicate(true)
	EstadoGuerreiro.garantir_campos_clinicos(dados_campanha)
	guerreiro_id = String(dados_campanha.get("id", guerreiro_id))
	nome_exibicao = String(dados_campanha.get("nome", nome_exibicao))
	classe_id = String(dados_campanha.get("classe", classe_id))
	var stats: Dictionary = ProgressaoManager.calcular_atributos_totais(dados_campanha)
	max_hp = float(stats.get("hp_max", max_hp))
	hp = clampf(float(dados_campanha.get("hp", max_hp)), 1.0, max_hp)
	estresse = int(dados_campanha.get("estresse", 0))
	var esp_id: String = String(dados_campanha.get("espirito", ""))
	if esp_id != "":
		var esp_res_map: Dictionary = {
			"harpia": "res://data/espiritos/harpia.tres",
			"jiboia": "res://data/espiritos/jiboia.tres",
			"onca_pintada": "res://data/espiritos/onca.tres",
			"tamandua_bandeira": "res://data/espiritos/tamandua.tres",
		}
		if esp_res_map.has(esp_id) and ResourceLoader.exists(String(esp_res_map[esp_id])):
			espirito_data = load(String(esp_res_map[esp_id])) as EspiritoData


func _apply_sheet(tag: String, tex: Texture2D, cols: int, rows: int) -> void:
	if sprite == null:
		return
	if active_sheet_tag == tag and sprite.texture == tex:
		return
	active_sheet_tag = tag
	sprite.texture = tex
	sprite.hframes = cols
	sprite.vframes = rows
	if tex != null:
		var cell_h: float = float(tex.get_height()) / float(rows)
		var target_px: float = 82.0
		var s: float = target_px / maxf(cell_h, 1.0)
		sprite.scale = Vector2(s, s)


func _on_foliage_entered(_a: Area2D) -> void:
	in_dense_foliage = true
	queue_redraw()


func _on_foliage_exited(_a: Area2D) -> void:
	if detector_mata != null:
		in_dense_foliage = detector_mata.has_overlapping_areas()
	else:
		in_dense_foliage = false
	queue_redraw()


func _projetar_ponto_nav(ponto: Vector2) -> Vector2:
	if not is_inside_tree():
		return ponto
	var map_rid: RID = get_world_2d().navigation_map
	if map_rid.is_valid() and NavigationServer2D.map_get_iteration_id(map_rid) > 0:
		return NavigationServer2D.map_get_closest_point(map_rid, ponto)
	return ponto


func set_move_target(pos: Vector2, manual: bool = false) -> void:
	if alive and nav_agent != null:
		var destino: Vector2 = _projetar_ponto_nav(pos)
		nav_agent.target_position = destino
		if manual:
			posicao_ancora_ordem = destino
			acao_autonoma_atual = ""
			_ordem_manual_ativa = true
			_cover_seek_timer = 1.6


func _aplicar_destino_autonomo(destino_bruto: Vector2, postura: String, acao_nome: String) -> bool:
	if not alive or nav_agent == null:
		return false
	if _ordem_manual_ativa or postura == TaticaEsquadrao.POSTURA_FURTIVO:
		return false
	var ancora: Vector2 = posicao_ancora_ordem
	var raio_max: float = raio_coleira_defensivo if postura == TaticaEsquadrao.POSTURA_DEFENSIVO else raio_coleira_agressivo
	var destino_limitado: Vector2 = destino_bruto
	var desloc: Vector2 = destino_bruto - ancora
	if desloc.length() > raio_max:
		destino_limitado = ancora + desloc.normalized() * raio_max
	var destino_final: Vector2 = _projetar_ponto_nav(destino_limitado)
	nav_agent.target_position = destino_final
	acao_autonoma_atual = acao_nome
	return true


func trigger_action_animation(duration: float = 0.60, aim_target: Vector2 = Vector2.ZERO) -> void:
	action_anim_total = maxf(duration, 0.2)
	action_anim_timer = action_anim_total
	if aim_target != Vector2.ZERO:
		_update_facing_direction(aim_target - global_position)


func _update_facing_direction(vec: Vector2) -> void:
	if vec.length() < 2.0:
		return
	if vec.x < -2.0:
		last_flip_h = true
	elif vec.x > 2.0:
		last_flip_h = false
	if absf(vec.x) >= absf(vec.y):
		last_dir_row = 1
	else:
		last_dir_row = 0 if vec.y > 0.0 else 2


func atualizar_furtividade_contextual(ativo: bool, vel_base: float = -1.0) -> void:
	if vel_base > 0.0:
		_velocidade_base = vel_base
	is_stealth_mode = ativo
	move_speed = (_velocidade_base * 0.55) if is_stealth_mode else _velocidade_base
	dados_campanha["oculto"] = is_hidden()


func obter_velocidade_efetiva() -> float:
	if atordoado_timer > 0.0 or enredamento_timer > 0.0:
		return 0.0
	var vel_mult: float = 1.25 if bonus_vel_timer > 0.0 else 1.0
	if lentidao_timer > 0.0:
		vel_mult *= (1.0 - clampf(lentidao_fator, 0.1, 0.7))
	return move_speed * vel_mult


func is_hidden() -> bool:
	return alive and is_stealth_mode and in_dense_foliage and not revealed_by_light and farejado_timer <= 0.0


func quebrar_ocultacao(duracao: float = 4.5) -> void:
	farejado_timer = maxf(farejado_timer, duracao)
	revealed_by_light = true
	queue_redraw()


func get_stealth_factor() -> float:
	var base: float = 0.32 if is_hidden() else 1.0
	var stats: Dictionary = ProgressaoManager.calcular_atributos_totais(dados_campanha)
	var furt: float = float(stats.get("furtividade", 0.0))
	if is_hidden():
		base = maxf(0.16, base - furt * 0.25)
	if espirito_data != null and is_hidden():
		base = maxf(0.15, base - espirito_data.reducao_visibilidade)
	return base


func adicionar_estresse(valor: float) -> void:
	if not alive:
		return
	var res: Dictionary = EstadoGuerreiro.aplicar_desequilibrio(dados_campanha, int(roundf(valor)), "geral")
	estresse = int(res.get("estresse_atual", estresse))
	dados_campanha["estresse"] = estresse
	TacticalManager.add_stress(valor * 0.5)
	if estresse >= 75:
		VoiceManager.falar_combate(classe_id, "panico", 1)
	var novo_tr: Dictionary = res.get("novo_trauma", {}) as Dictionary
	if not novo_tr.is_empty():
		var sc: Node = get_tree().current_scene
		if sc != null:
			DanoFlutuante.criar(sc, global_position + Vector2(0, -40), "TRAUMA: " + String(novo_tr.get("nome", "")), Color(0.95, 0.35, 0.85))


func atordoar(duracao: float) -> void:
	aplicar_efeito_combate("atordoamento", duracao, 1.0)


func aplicar_efeito_combate(efeito_id: String, duracao: float, intensidade: float = 0.0) -> void:
	if not alive:
		return
	var ef_norm: String = CombateRegras.normalizar_efeito_id(efeito_id)
	var dur_val: float = maxf(0.1, duracao)
	var rotulo_fx: String = ""
	var cor_fx: Color = Color(0.95, 0.85, 0.45)

	match ef_norm:
		"hemorragia":
			hemorragia = true
			hemorragia_timer = maxf(hemorragia_timer, dur_val)
			hemorragia_dps = intensidade if intensidade > 0.0 else 4.0
			dados_campanha["hemorragia"] = true
			rotulo_fx = "HEMORRAGIA"
			cor_fx = Color(0.95, 0.22, 0.22)
		"veneno":
			veneno_timer = maxf(veneno_timer, dur_val)
			veneno_dps = intensidade if intensidade > 0.0 else 7.0
			rotulo_fx = "VENENO"
			cor_fx = Color(0.45, 0.92, 0.32)
		"queimadura":
			queimadura_timer = maxf(queimadura_timer, dur_val)
			queimadura_dps = intensidade if intensidade > 0.0 else 5.0
			rotulo_fx = "QUEIMADURA"
			cor_fx = Color(1.0, 0.48, 0.14)
		"lentidao":
			lentidao_timer = maxf(lentidao_timer, dur_val)
			lentidao_fator = clampf(intensidade if intensidade > 0.0 else 0.45, 0.1, 0.7)
			rotulo_fx = "LENTIDÃO"
			cor_fx = Color(0.55, 0.78, 0.96)
		"enredamento":
			enredamento_timer = maxf(enredamento_timer, dur_val)
			velocity = Vector2.ZERO
			rotulo_fx = "ENREDADO"
			cor_fx = Color(0.48, 0.88, 0.40)
		"atordoamento":
			atordoado_timer = maxf(atordoado_timer, dur_val)
			velocity = Vector2.ZERO
			rotulo_fx = "ATORDOADO"
			cor_fx = Color(1.0, 0.88, 0.25)
		_:
			return

	if is_inside_tree() and get_tree().current_scene != null:
		DanoFlutuante.criar(get_tree().current_scene, global_position + Vector2(0, -44), rotulo_fx, cor_fx)


func take_damage(amount: float) -> void:
	receber_dano(amount, "fisico", Vector2.ZERO, false)


func receber_dano(quantidade: float, tipo_dano: String = "fisico", _direcao: Vector2 = Vector2.ZERO, _ja_mitigado: bool = false) -> void:
	if not alive:
		return
	var postura: String = TaticaEsquadrao.obter_postura_do_guerreiro(guerreiro_id)
	var cfg_p: Dictionary = TaticaEsquadrao.obter_config_postura(postura)
	var bonus_def: float = float(cfg_p.get("bonus_defesa", 0.0))
	if em_cobertura:
		# Esquiva real de cobertura tatica (arvore, rocha, barricada, moita)
		if randf() < 0.18:
			var sc_dodge: Node = get_tree().current_scene
			if sc_dodge != null:
				DanoFlutuante.criar(sc_dodge, global_position + Vector2(0, -28), "ABRIGADO!", Color(0.55, 0.92, 0.72))
			return
		bonus_def += 0.22
	_sob_fogo_timer = 3.5
	var dano_final: float = maxf(1.0, quantidade * (1.0 - clampf(bonus_def, 0.0, 0.70)))
	hp = maxf(0.0, hp - dano_final)
	dados_campanha["hp"] = int(roundf(hp))
	dados_campanha["vida"] = int(roundf(hp))

	var sc: Node = get_tree().current_scene
	if sc != null:
		DanoFlutuante.criar(sc, global_position + Vector2(0, -28), "-%d" % int(roundf(dano_final)), Color(1.0, 0.32, 0.28))

	if tipo_dano == "fogo":
		queimadura_timer = maxf(queimadura_timer, 3.0)
	elif tipo_dano == "hemorragia":
		hemorragia = true
		hemorragia_timer = maxf(hemorragia_timer, 4.0)
		dados_campanha["hemorragia"] = true

	adicionar_estresse(7.0 if tipo_dano == "fogo" else 5.0)
	if hp > 0.0 and hp < max_hp * 0.45:
		VoiceManager.falar_combate(classe_id, "ferido", 1)

	if hp <= 0.0:
		alive = false
		dados_campanha["vivo"] = false
		remove_from_group("esquadrao")
		remove_from_group("guerreiros")
		visible = false
		$CollisionShape2D.set_deferred("disabled", true)
		TacticalManager.push_log("%s caiu em combate!" % nome_exibicao)
	queue_redraw()


func heal(amount: float) -> void:
	if alive:
		hp = minf(max_hp, hp + amount)
		hemorragia = false
		hemorragia_timer = 0.0
		veneno_timer = 0.0
		dados_campanha["hemorragia"] = false
		dados_campanha["hp"] = int(roundf(hp))
		dados_campanha["vida"] = int(roundf(hp))
		var sc: Node = get_tree().current_scene
		if sc != null:
			DanoFlutuante.criar(sc, global_position + Vector2(0, -28), "+%d HP" % int(roundf(amount)), Color(0.35, 0.95, 0.55))
		queue_redraw()


func _physics_process(delta: float) -> void:
	if not alive:
		return

	var furtivo_atual: bool = TaticaEsquadrao.guerreiro_esta_furtivo(guerreiro_id)
	if is_stealth_mode != furtivo_atual:
		atualizar_furtividade_contextual(furtivo_atual)

	if farejado_timer > 0.0:
		farejado_timer = maxf(0.0, farejado_timer - delta)
	if atordoado_timer > 0.0:
		atordoado_timer = maxf(0.0, atordoado_timer - delta)
	if enredamento_timer > 0.0:
		enredamento_timer = maxf(0.0, enredamento_timer - delta)
	if lentidao_timer > 0.0:
		lentidao_timer = maxf(0.0, lentidao_timer - delta)
	if bonus_vel_timer > 0.0:
		bonus_vel_timer = maxf(0.0, bonus_vel_timer - delta)
	if queimadura_timer > 0.0:
		queimadura_timer = maxf(0.0, queimadura_timer - delta)
		hp = maxf(1.0, hp - queimadura_dps * delta)
	if veneno_timer > 0.0:
		veneno_timer = maxf(0.0, veneno_timer - delta)
		hp = maxf(1.0, hp - veneno_dps * delta)
	if hemorragia_timer > 0.0:
		hemorragia_timer = maxf(0.0, hemorragia_timer - delta)
		hp = maxf(1.0, hp - hemorragia_dps * delta)
		if hemorragia_timer <= 0.0:
			hemorragia = false
			dados_campanha["hemorragia"] = false
	elif hemorragia:
		hp = maxf(1.0, hp - hemorragia_dps * delta)

	revealed_by_light = (farejado_timer > 0.0)
	for node: Node in get_tree().get_nodes_in_group("folclore"):
		if is_instance_valid(node) and node is Node2D:
			var f: Node2D = node as Node2D
			if global_position.distance_to(f.global_position) < 175.0:
				revealed_by_light = true
				break

	var vel_efetiva: float = obter_velocidade_efetiva()
	var sep_vec: Vector2 = _calcular_vetor_separacao(56.0)
	var desired_vel: Vector2 = Vector2.ZERO
	if vel_efetiva <= 0.0:
		desired_vel = Vector2.ZERO
	elif nav_agent != null and not nav_agent.is_navigation_finished():
		var next_pos: Vector2 = nav_agent.get_next_path_position()
		var dir_nav: Vector2 = global_position.direction_to(next_pos)
		desired_vel = (dir_nav + sep_vec * 0.65).normalized() * vel_efetiva
	else:
		_ordem_manual_ativa = false
		if sep_vec.length() > 0.12:
			desired_vel = sep_vec.normalized() * (vel_efetiva * 0.55)

	velocity = velocity.lerp(desired_vel, clampf(delta * 10.0, 0.0, 1.0))
	if velocity.length() < 4.0 and desired_vel == Vector2.ZERO:
		velocity = Vector2.ZERO
	if action_anim_timer <= 0.0 and velocity.length() >= 8.0:
		_update_facing_direction(velocity)
	move_and_slide()

	_cover_seek_timer = maxf(0.0, _cover_seek_timer - delta)
	_sob_fogo_timer = maxf(0.0, _sob_fogo_timer - delta)

	_acum_percepcao += delta
	if _acum_percepcao >= intervalo_percepcao:
		_acum_percepcao -= intervalo_percepcao
		_contagem_ticks_percepcao += 1
		_atualizar_estado_cobertura()

	attack_timer = maxf(0.0, attack_timer - delta)
	action_anim_timer = maxf(0.0, action_anim_timer - delta)
	shot_flash_timer = maxf(0.0, shot_flash_timer - delta)

	_acum_decisao_ia += delta
	if _acum_decisao_ia >= intervalo_decisao_ia:
		_acum_decisao_ia -= intervalo_decisao_ia
		_contagem_ticks_ia += 1
		if atordoado_timer <= 0.0:
			_processar_ia_autonoma()

	_update_spritesheet_animation(delta)
	if sprite != null:
		sprite.modulate = Color(0.55, 0.95, 0.72, 0.65) if is_hidden() else Color(1, 1, 1, 1)
	queue_redraw()


func _update_spritesheet_animation(delta: float) -> void:
	if sprite == null:
		return
	var vel_len: float = velocity.length()
	var is_moving: bool = vel_len >= 8.0
	var speed_scale: float = clampf(vel_len / maxf(move_speed, 1.0), 0.55, 1.65) if is_moving else 0.0

	if action_anim_timer > 0.0 and attack_dir_texture != null:
		_apply_sheet("attack_dir", attack_dir_texture, attack_dir_cols, 3)
		sprite.flip_h = last_flip_h
		var progress: float = 1.0 - clampf(action_anim_timer / maxf(action_anim_total, 0.01), 0.0, 1.0)
		var col: int = mini(int(progress * float(attack_dir_cols)), attack_dir_cols - 1)
		sprite.frame_coords = Vector2i(col, last_dir_row)
		return

	if is_stealth_mode and (is_moving or in_dense_foliage):
		if stealth_dir_texture != null:
			_apply_sheet("stealth_dir", stealth_dir_texture, stealth_dir_cols, 3)
			sprite.flip_h = last_flip_h
			if is_moving:
				anim_time += delta * anim_fps * speed_scale * 0.85
				sprite.frame_coords = Vector2i(int(anim_time) % stealth_dir_cols, last_dir_row)
			else:
				anim_time = 0.0
				sprite.frame_coords = Vector2i(0, last_dir_row)
			return
		elif spritesheet_texture != null and walk_dir_texture == null:
			_apply_sheet("fallback", spritesheet_texture, 4, 4)
			sprite.flip_h = last_flip_h
			if is_moving:
				anim_time += delta * anim_fps * speed_scale * 0.8
				sprite.frame_coords = Vector2i(int(anim_time) % 4, 2)
			else:
				anim_time = 0.0
				sprite.frame_coords = Vector2i(0, 2)
			return

	if walk_dir_texture != null:
		_apply_sheet("walk_dir", walk_dir_texture, walk_dir_cols, 3)
		sprite.flip_h = last_flip_h
		if is_moving:
			anim_time += delta * anim_fps * speed_scale
			sprite.frame_coords = Vector2i(int(anim_time) % walk_dir_cols, last_dir_row)
		else:
			anim_time = 0.0
			sprite.frame_coords = Vector2i(0, last_dir_row)
		return

	if spritesheet_texture != null:
		_apply_sheet("fallback", spritesheet_texture, 4, 4)
		sprite.flip_h = last_flip_h
		var row: int = 0
		if action_anim_timer > 0.0:
			row = 3
			anim_time += delta * anim_fps * 1.2
			sprite.frame_coords = Vector2i(int(anim_time) % 4, row)
		elif is_stealth_mode and (is_moving or in_dense_foliage):
			row = 2
			if is_moving:
				anim_time += delta * anim_fps * speed_scale * 0.85
				sprite.frame_coords = Vector2i(int(anim_time) % 4, row)
			else:
				anim_time = 0.0
				sprite.frame_coords = Vector2i(0, row)
		elif is_moving:
			row = 1
			anim_time += delta * anim_fps * speed_scale
			sprite.frame_coords = Vector2i(int(anim_time) % 4, row)
		else:
			anim_time = 0.0
			sprite.frame_coords = Vector2i(0, 0)


func _calcular_vetor_separacao(min_dist: float) -> Vector2:
	var sep: Vector2 = Vector2.ZERO
	for n: Node in get_tree().get_nodes_in_group("esquadrao"):
		if n == self or not (n is Guerreiro):
			continue
		var outro: Guerreiro = n as Guerreiro
		if not outro.alive:
			continue
		var diff: Vector2 = global_position - outro.global_position
		var d: float = diff.length()
		if d > 0.01 and d < min_dist:
			sep += diff.normalized() * ((min_dist - d) / min_dist)
	return sep


func _atualizar_estado_cobertura() -> void:
	em_cobertura = false
	for cov: Node in get_tree().get_nodes_in_group("cobertura_tatica"):
		if not is_instance_valid(cov) or not (cov is Node2D):
			continue
		var c2d: Node2D = cov as Node2D
		var r: float = float(c2d.get_meta("raio_cobertura", 58.0)) + 20.0
		if global_position.distance_to(c2d.global_position) <= r:
			em_cobertura = true
			break

	var postura: String = TaticaEsquadrao.obter_postura_do_guerreiro(guerreiro_id)
	if postura != TaticaEsquadrao.POSTURA_DEFENSIVO or em_cobertura or _ordem_manual_ativa or _cover_seek_timer > 0.0:
		return

	var inimigo_prox: Node2D = _encontrar_inimigo_visivel_mais_proximo(460.0)
	if inimigo_prox == null and _sob_fogo_timer <= 0.0:
		return

	var pos_ameaca: Vector2 = inimigo_prox.global_position if inimigo_prox != null else (global_position + Vector2.RIGHT * 200.0)
	var melhor_ponto: Vector2 = _encontrar_ponto_cobertura_oposto(pos_ameaca, 280.0)
	if melhor_ponto != Vector2.ZERO and global_position.distance_to(melhor_ponto) > 20.0:
		_cover_seek_timer = 1.8
		set_move_target(melhor_ponto, false)


func _encontrar_inimigo_visivel_mais_proximo(max_dist: float) -> Node2D:
	var best: Node2D = null
	var best_d: float = max_dist
	for g_name: String in ["portugueses", "folclore"]:
		for n: Node in get_tree().get_nodes_in_group(g_name):
			if is_instance_valid(n) and n is Node2D:
				var e: Node2D = n as Node2D
				var d: float = global_position.distance_to(e.global_position)
				if d < best_d and _has_los(e.global_position):
					best_d = d
					best = e
	return best


func _encontrar_ponto_cobertura_oposto(pos_ameaca: Vector2, max_busca: float) -> Vector2:
	var map_rid: RID = get_world_2d().navigation_map
	var melhor: Vector2 = Vector2.ZERO
	var melhor_dist: float = max_busca
	for cov: Node in get_tree().get_nodes_in_group("cobertura_tatica"):
		if not is_instance_valid(cov) or not (cov is Node2D):
			continue
		var c2d: Node2D = cov as Node2D
		var d_eu: float = global_position.distance_to(c2d.global_position)
		if d_eu > max_busca:
			continue
		var dir_oposta: Vector2 = (c2d.global_position - pos_ameaca).normalized()
		if dir_oposta == Vector2.ZERO:
			dir_oposta = Vector2.LEFT
		var raio_c: float = float(c2d.get_meta("raio_cobertura", 56.0))
		var cand: Vector2 = c2d.global_position + dir_oposta * clampf(raio_c * 0.72, 34.0, 62.0)
		var valido: Vector2 = NavigationServer2D.map_get_closest_point(map_rid, cand) if map_rid.is_valid() else cand
		if d_eu < melhor_dist:
			melhor_dist = d_eu
			melhor = valido
	return melhor


func _processar_ia_autonoma() -> void:
	var postura: String = TaticaEsquadrao.obter_postura_do_guerreiro(guerreiro_id)
	dados_campanha["oculto"] = is_hidden()
	dados_campanha["estresse"] = estresse
	dados_campanha["hp"] = int(roundf(hp))
	dados_campanha["hp_max"] = int(roundf(max_hp))
	dados_campanha["hemorragia"] = hemorragia

	var aliados_dicts: Array[Dictionary] = []
	var mapa_aliados: Dictionary = {}
	for n: Node in get_tree().get_nodes_in_group("esquadrao"):
		if n is Guerreiro and (n as Guerreiro).alive:
			var ag: Guerreiro = n as Guerreiro
			mapa_aliados[ag.guerreiro_id] = ag
			aliados_dicts.append({
				"id": ag.guerreiro_id,
				"nome": ag.nome_exibicao,
				"vivo": ag.alive,
				"hp": ag.hp,
				"hp_max": ag.max_hp,
				"hemorragia": ag.hemorragia,
				"estresse": ag.estresse,
			})

	var inimigos_dicts: Array[Dictionary] = []
	var mapa_inimigos: Dictionary = {}
	for group_name: String in ["portugueses", "folclore"]:
		for node: Node in get_tree().get_nodes_in_group(group_name):
			if not is_instance_valid(node) or not (node is Node2D):
				continue
			var e: Node2D = node as Node2D
			var dist: float = global_position.distance_to(e.global_position)
			if dist > 480.0 or not _has_los(e.global_position):
				continue
			var eid: String = str(e.get_instance_id())
			var etipo: String = String(e.get("tipo_id")) if e.get("tipo_id") != null else String(e.name).to_lower()
			var efac: String = String(e.get("faction")) if e.get("faction") != null else group_name
			if efac == "":
				efac = group_name
			mapa_inimigos[eid] = e
			inimigos_dicts.append({
				"id": eid,
				"nome": String(e.get("enemy_name")) if e.get("enemy_name") != null else String(e.name),
				"tipo_id": etipo,
				"faccao": efac,
				"vivo": true,
				"distancia": dist,
			})

	var ctx_ia: Dictionary = {
		"postura": postura,
		"alvo_foco_id": TaticaEsquadrao.alvo_foco_id,
	}
	var dec: Dictionary = IAGuerreiro.decidir_acao(dados_campanha, aliados_dicts, inimigos_dicts, ctx_ia)
	var acao: String = String(dec.get("acao", "manter_formacao"))

	if acao == "curar_aliado":
		acao_autonoma_atual = acao
		if attack_timer > 0.0:
			return
		var aid: String = String(dec.get("alvo_id", ""))
		if mapa_aliados.has(aid):
			var alvo_al: Guerreiro = mapa_aliados[aid] as Guerreiro
			if global_position.distance_to(alvo_al.global_position) <= 185.0:
				trigger_action_animation(0.6, alvo_al.global_position)
				alvo_al.heal(24.0)
				attack_timer = 2.8
				AudioManager.tocar_sfx("cura_ervas", global_position)
				VoiceManager.falar_combate("curandeiro", "curar", 1)
		return

	if acao == "canto_calmaria":
		acao_autonoma_atual = acao
		if attack_timer > 0.0:
			return
		trigger_action_animation(0.7)
		for ag_v: Variant in mapa_aliados.values():
			var ag2: Guerreiro = ag_v as Guerreiro
			ag2.estresse = maxi(0, ag2.estresse - 18)
			ag2.dados_campanha["estresse"] = ag2.estresse
		TacticalManager.add_stress(-16.0)
		attack_timer = 4.2
		AudioManager.tocar_sfx("canto_paje", global_position)
		VoiceManager.falar_combate("paje", "calmaria", 1)
		return

	if acao == "manter_distancia":
		var tid_rec: String = String(dec.get("alvo_id", ""))
		if mapa_inimigos.has(tid_rec):
			var alvo_rec: Node2D = mapa_inimigos[tid_rec] as Node2D
			var away_dir: Vector2 = (global_position - alvo_rec.global_position).normalized()
			if away_dir == Vector2.ZERO:
				away_dir = Vector2.LEFT
			_aplicar_destino_autonomo(global_position + away_dir * 115.0, postura, "manter_distancia")
		return

	if acao == "avancar_interceptar":
		var tid_int: String = String(dec.get("alvo_id", ""))
		if mapa_inimigos.has(tid_int):
			var alvo_int: Node2D = mapa_inimigos[tid_int] as Node2D
			_aplicar_destino_autonomo(alvo_int.global_position, postura, "avancar_interceptar")
		return

	if acao == "reposicionar_para_alcance":
		var tid_rep: String = String(dec.get("alvo_id", ""))
		if mapa_inimigos.has(tid_rep):
			var alvo_rep: Node2D = mapa_inimigos[tid_rep] as Node2D
			var arma_rep_id: String = String(dec.get("arma_id", CombateRegras.escolher_arma_para_distancia(classe_id, global_position.distance_to(alvo_rep.global_position))))
			var arma_rep: Dictionary = CombateRegras.obter_arma(arma_rep_id)
			var alc_ideal: float = maxf(64.0, float(arma_rep.get("alcance_px", 220.0)) * 0.78)
			var dir_para_eu: Vector2 = alvo_rep.global_position.direction_to(global_position)
			if dir_para_eu == Vector2.ZERO:
				dir_para_eu = Vector2.LEFT
			var ponto_ideal: Vector2 = alvo_rep.global_position + dir_para_eu * alc_ideal
			_aplicar_destino_autonomo(ponto_ideal, postura, "reposicionar_para_alcance")
		return

	if acao == "atacar":
		acao_autonoma_atual = "atacar"
		if attack_timer > 0.0:
			return
		var tid: String = String(dec.get("alvo_id", ""))
		if not mapa_inimigos.has(tid):
			return
		var alvo_en: Node2D = mapa_inimigos[tid] as Node2D
		var arma_id: String = String(dec.get("arma_id", CombateRegras.escolher_arma_para_distancia(classe_id, global_position.distance_to(alvo_en.global_position))))
		_executar_ataque_combate_regras(alvo_en, arma_id, bool(dec.get("emboscada", false)), postura)
		return

	acao_autonoma_atual = acao


func _executar_ataque_combate_regras(alvo_en: Node2D, arma_id: String, is_emboscada: bool, postura: String) -> void:
	var stats_atk: Dictionary = ProgressaoManager.calcular_atributos_totais(dados_campanha)
	stats_atk["estresse"] = estresse
	var arma: Dictionary = CombateRegras.obter_arma(arma_id)
	var def_dict: Dictionary = {
		"nome": String(alvo_en.get("enemy_name")) if alvo_en.get("enemy_name") != null else String(alvo_en.name),
		"tipo_id": String(alvo_en.get("tipo_id")) if alvo_en.get("tipo_id") != null else "arcabuzeiro",
		"faccao": String(alvo_en.get("faction")) if alvo_en.get("faction") != null else ("folclore" if alvo_en.is_in_group("folclore") else "portugueses"),
		"armadura": int(alvo_en.get("armadura")) if alvo_en.get("armadura") != null else 0,
	}
	var chovendo: bool = CombateRegras.esta_chovendo_no_combate(self)
	var dir_ataque: Vector2 = global_position.direction_to(alvo_en.global_position)
	var ponto_fraco_ab: bool = bool(alvo_en.get("ponto_fraco_aberto")) if alvo_en.get("ponto_fraco_aberto") != null else false
	var ataque_frontal: bool = true
	var flanco_ou_costas: bool = false
	var frente_var: Variant = alvo_en.get("direcao_frente")
	if frente_var is Vector2:
		var frente_norm: Vector2 = (frente_var as Vector2).normalized()
		if frente_norm != Vector2.ZERO and dir_ataque != Vector2.ZERO:
			var dot_f: float = frente_norm.dot(-dir_ataque)
			ataque_frontal = dot_f > 0.35
			flanco_ou_costas = not ataque_frontal

	var ctx_atk: Dictionary = {
		"chovendo": chovendo,
		"estresse": estresse,
		"emboscada": is_emboscada,
		"foco_de_fogo": postura == TaticaEsquadrao.POSTURA_FOCO,
		"perfuracao_extra": LoadoutManager.obter_bonus_passivo_perfuracao(),
		"ponto_fraco_aberto": ponto_fraco_ab,
		"ataque_frontal": ataque_frontal,
		"flanco_ou_costas": flanco_ou_costas,
	}
	if municao_fogo_cargas > 0:
		municao_fogo_cargas -= 1
		ctx_atk["elemento_override"] = "fogo"
		ctx_atk["bonus_municao_dano"] = 8
	elif municao_curare_cargas > 0:
		municao_curare_cargas -= 1
		ctx_atk["ignora_armadura"] = true
		ctx_atk["efeito_override"] = "veneno"

	var res: Dictionary = CombateRegras.calcular_ataque(stats_atk, def_dict, arma_id, ctx_atk)
	var cd: float = float(arma.get("recarga_seg", 1.4))
	if estresse >= 70:
		cd *= 1.30
	attack_timer = cd
	trigger_action_animation(0.58, alvo_en.global_position)

	var ruido_px: float = float(arma.get("ruido_px", 50.0))
	if ruido_px > 45.0:
		TacticalManager.emit_noise(global_position, ruido_px, "esquadrao")

	_tocar_som_e_vfx_arma(arma_id, alvo_en.global_position, String(ctx_atk.get("elemento_override", "")))

	if not bool(res.get("acertou", false)):
		var sc_miss: Node = get_tree().current_scene
		if sc_miss != null:
			DanoFlutuante.criar(sc_miss, alvo_en.global_position + Vector2(0, -24), "ESQUIVOU", Color(0.85, 0.85, 0.85))
		return

	CombateRegras.aplicar_resultado_ataque(self, alvo_en, res, dir_ataque)

	if is_emboscada:
		VoiceManager.falar_combate(classe_id, "emboscada", 1)
	else:
		VoiceManager.falar_combate(classe_id, "ataque", 1)


func _tocar_som_e_vfx_arma(arma_id: String, target_pos: Vector2, elem_override: String) -> void:
	shot_flash_target = target_pos
	if arma_id == "arco_guerra" or arma_id == "azagaia_arremesso":
		var tex_proj: Texture2D = TacticalManager.TexFlechaFogo if elem_override == "fogo" else TacticalManager.TexFlecha
		TacticalManager.spawn_vfx(tex_proj, global_position + Vector2(0, -18), target_pos + Vector2(0, -16), 0.18, 0.22, 0.22, true, 0.0, false)
		AudioManager.tocar_sfx("flecha_disparo", global_position)
	elif arma_id == "zarabatana_curta":
		TacticalManager.spawn_vfx(TacticalManager.TexDardo, global_position + Vector2(0, -18), target_pos + Vector2(0, -16), 0.16, 0.20, 0.20, true, 0.0, false)
		AudioManager.tocar_sfx("zarabatana_dardo", global_position)
	elif arma_id == "rajada_espiritual":
		shot_flash_timer = 0.18
		AudioManager.tocar_sfx("canto_paje", global_position)
	elif arma_id == "boleadeira_funda":
		shot_flash_timer = 0.15
		AudioManager.tocar_sfx("flecha_impacto", global_position)
	else:
		shot_flash_timer = 0.14
		AudioManager.tocar_sfx("lanca_golpe", global_position)


func _has_los(target_pos: Vector2) -> bool:
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(global_position, target_pos, 1)
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _draw() -> void:
	if not alive:
		return
	var bar_w: float = 36.0
	var top_left: Vector2 = Vector2(-bar_w * 0.5, -56.0)
	draw_rect(Rect2(top_left, Vector2(bar_w, 5.0)), Color(0.1, 0.1, 0.1, 0.85))
	var ratio: float = clampf(hp / maxf(max_hp, 1.0), 0.0, 1.0)
	var col: Color = Color(0.25, 0.85, 0.45) if ratio > 0.45 else Color(0.95, 0.35, 0.25)
	draw_rect(Rect2(top_left, Vector2(bar_w * ratio, 5.0)), col)

	if is_hidden():
		draw_arc(Vector2.ZERO, 24.0, 0.0, TAU, 24, Color(0.4, 1.0, 0.65, 0.55), 1.8)

	if shot_flash_timer > 0.0:
		var atk_col: Color = classe_data.cor_identificacao if classe_data != null else Color.YELLOW
		draw_line(Vector2(0, -18), to_local(shot_flash_target), atk_col, 2.5)
