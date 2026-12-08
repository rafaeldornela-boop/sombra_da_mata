extends CharacterBody2D
class_name InimigoBase

enum State { PATROL, INVESTIGATE, COMBAT, REPELLING }

@export var tipo_id: String = "arcabuzeiro"
@export var enemy_name: String = "Arcabuzeiro"
@export var faction: String = "portugueses"
@export var hostile_factions: Array[String] = ["esquadrao", "folclore"]
@export var patrol_points: Array[Vector2] = []
@export var max_hp: float = 90.0
@export var armadura: int = 0
@export var armor_arrow_reduction: float = 0.0
@export var vision_range: float = 260.0
@export var vision_angle_deg: float = 68.0
@export var move_speed: float = 78.0
@export var attack_range: float = 210.0
@export var attack_damage: float = 22.0
@export var attack_cooldown: float = 2.4
@export var attack_noise_radius: float = 380.0
@export var spritesheet_texture: Texture2D
@export var walk_dir_texture: Texture2D
@export var walk_dir_cols: int = 6
@export var attack_dir_texture: Texture2D
@export var attack_dir_cols: int = 6
@export var anim_fps: float = 8.5
@export var sprite_faces_right_by_default: bool = true
@export var light_color: Color = Color(1.0, 0.72, 0.35, 1.0)
@export var light_energy: float = 0.85
@export var light_scale: float = 1.6
@export var tempo_perda_contato: float = 2.4
@export var tempo_investigacao: float = 4.0
@export var intervalo_percepcao: float = 0.18
@export var intervalo_decisao_ia: float = 0.20

var hp: float = 90.0
var moral: float = 100.0
var recarga_restante: float = 0.0
var state: State = State.PATROL
var patrol_index: int = 0
var current_target: Node2D = null
var ultima_posicao_conhecida: Vector2 = Vector2.ZERO
var tempo_sem_visao: float = 0.0
var timer_investigacao: float = 0.0
var _em_recarga_cobertura: bool = false
var _destino_cobertura_atual: Vector2 = Vector2.ZERO
var _tem_visao_alvo_atual: bool = false
var _acum_percepcao: float = 0.0
var _acum_decisao_ia: float = 0.0
var _contagem_ticks_percepcao: int = 0
var _contagem_ticks_ia: int = 0
var _ultima_decisao_ia: Dictionary = {}
var _ultimo_eu_dict_ia: Dictionary = {}
var facing_angle: float = 0.0
var attack_timer: float = 0.4
var attack_anim_timer: float = 0.0
var attack_anim_total: float = 0.65
var hurt_anim_timer: float = 0.0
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
var investigate_wait: float = 0.0
var shot_flash_target: Vector2 = Vector2.ZERO
var shot_flash_timer: float = 0.0
var anim_time: float = 0.0

var last_dir_row: int = 0
var last_flip_h: bool = false
var active_sheet_tag: String = ""

@onready var nav_agent: NavigationAgent2D = $NavigationAgent2D
@onready var ouvido: Area2D = $Ouvido
@onready var sprite: Sprite2D = $Sprite2D
@onready var aura_light: PointLight2D = $PointLight2D


func configurar_tipo(tipo: String) -> void:
	tipo_id = tipo
	match tipo:
		"arcabuzeiro":
			enemy_name = "Arcabuzeiro Português"
			faction = "portugueses"
			hostile_factions = ["esquadrao", "folclore"]
			max_hp = 85.0
			armadura = 5
			armor_arrow_reduction = 0.0
			vision_range = 270.0
			vision_angle_deg = 65.0
			move_speed = 74.0
			attack_range = 260.0
			attack_damage = 28.0
			attack_cooldown = 3.2
			attack_noise_radius = 440.0
			spritesheet_texture = load("res://assets/sprites/sheets/arcabuzeiro_sheet.png") as Texture2D
			walk_dir_texture = load("res://assets/sprites/sheets_dir/arcabuzeiro_walk_dir.png") as Texture2D
			walk_dir_cols = 8
			attack_dir_texture = load("res://assets/sprites/sheets_dir/arcabuzeiro_attack_dir.png") as Texture2D
			attack_dir_cols = 6
		"couraceiro":
			enemy_name = "Couraceiro Blindado"
			faction = "portugueses"
			hostile_factions = ["esquadrao", "folclore"]
			max_hp = 155.0
			armadura = 35
			armor_arrow_reduction = 0.72
			vision_range = 220.0
			vision_angle_deg = 70.0
			move_speed = 62.0
			attack_range = 84.0
			attack_damage = 28.0
			attack_cooldown = 1.7
			attack_noise_radius = 140.0
			spritesheet_texture = load("res://assets/sprites/sheets/couraceiro_sheet.png") as Texture2D
			walk_dir_texture = load("res://assets/sprites/sheets_dir/couraceiro_walk_dir.png") as Texture2D
			walk_dir_cols = 6
			attack_dir_texture = load("res://assets/sprites/sheets_dir/couraceiro_attack_dir.png") as Texture2D
			attack_dir_cols = 6
		"boitata":
			enemy_name = "Boitatá"
			faction = "folclore"
			hostile_factions = ["esquadrao", "portugueses"]
			max_hp = 190.0
			armadura = 10
			armor_arrow_reduction = 0.0
			vision_range = 250.0
			vision_angle_deg = 360.0
			move_speed = 92.0
			attack_range = 175.0
			attack_damage = 24.0
			attack_cooldown = 1.8
			attack_noise_radius = 180.0
			light_color = Color(1.0, 0.45, 0.1, 1.0)
			light_energy = 1.55
			light_scale = 2.6
			spritesheet_texture = load("res://assets/sprites/sheets/boitata_sheet.png") as Texture2D
			walk_dir_texture = load("res://assets/sprites/sheets_dir/boitata_walk_dir.png") as Texture2D
			walk_dir_cols = 6
			attack_dir_texture = load("res://assets/sprites/sheets_dir/boitata_attack_dir.png") as Texture2D
			attack_dir_cols = 6
	hp = max_hp


func configurar_patrulha(dx: float, dy: float) -> void:
	if absf(dx) > 1.0 or absf(dy) > 1.0:
		patrol_points = [global_position, global_position + Vector2(dx, dy)]
		if nav_agent != null and is_inside_tree():
			nav_agent.target_position = patrol_points[1]


func _ready() -> void:
	if tipo_id == "" or tipo_id == "arcabuzeiro":
		if enemy_name.to_lower().contains("couraceiro"):
			tipo_id = "couraceiro"
			armadura = 35
		elif enemy_name.to_lower().contains("boitat"):
			tipo_id = "boitata"
			armadura = 10
		else:
			tipo_id = "arcabuzeiro"
			armadura = 5

	hp = max_hp
	add_to_group("inimigos")
	add_to_group(faction)
	collision_layer = 4 if faction == "portugueses" else 8
	collision_mask = 1

	if walk_dir_texture != null:
		_apply_sheet("walk_dir", walk_dir_texture, walk_dir_cols, 3)
	elif spritesheet_texture != null:
		_apply_sheet("fallback", spritesheet_texture, 4, 4)

	if aura_light != null:
		aura_light.color = light_color
		aura_light.energy = light_energy
		aura_light.texture_scale = light_scale

	if ouvido != null:
		ouvido.area_entered.connect(_on_noise_heard)
	if patrol_points.size() > 0 and nav_agent != null:
		nav_agent.target_position = patrol_points[0]
	_acum_percepcao = randf_range(0.0, intervalo_percepcao)
	_acum_decisao_ia = randf_range(0.0, intervalo_decisao_ia)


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
		var target_px: float = 98.0 if faction == "folclore" else 84.0
		var s: float = target_px / maxf(cell_h, 1.0)
		sprite.scale = Vector2(s, s)


func _update_dir_from_vec(vec: Vector2) -> void:
	if vec.length() < 2.0:
		return
	if vec.x < -2.0:
		last_flip_h = sprite_faces_right_by_default
	elif vec.x > 2.0:
		last_flip_h = not sprite_faces_right_by_default
	if absf(vec.x) >= absf(vec.y):
		last_dir_row = 1
	else:
		last_dir_row = 0 if vec.y > 0.0 else 2


func apply_jiboia_root(duration: float = 5.5) -> void:
	if not _armadura_quebrada_jiboia:
		_armadura_pre_jiboia = armadura
		_armadura_quebrada_jiboia = true
	armadura = 0
	rooted_timer = maxf(rooted_timer, duration)
	queue_redraw()


func obter_velocidade_efetiva() -> float:
	if rooted_timer > 0.0 or enredamento_timer > 0.0 or atordoado_timer > 0.0:
		return 0.0
	if lentidao_timer > 0.0:
		return move_speed * (1.0 - clampf(lentidao_fator, 0.1, 0.7))
	return move_speed


func aplicar_efeito_combate(efeito_id: String, duracao: float, intensidade: float = 0.0) -> void:
	var ef_norm: String = CombateRegras.normalizar_efeito_id(efeito_id)
	var dur_val: float = maxf(0.1, duracao)
	var rotulo_fx: String = ""
	var cor_fx: Color = Color(0.95, 0.85, 0.45)

	match ef_norm:
		"hemorragia":
			hemorragia_timer = maxf(hemorragia_timer, dur_val)
			hemorragia_dps = intensidade if intensidade > 0.0 else 4.0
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


func repel_from(origin: Vector2) -> void:
	var away: Vector2 = (global_position - origin).normalized()
	if away == Vector2.ZERO:
		away = Vector2.RIGHT
	if nav_agent != null:
		nav_agent.target_position = global_position + away * 260.0
	state = State.REPELLING
	current_target = null


func reduzir_moral(valor: float) -> void:
	moral = maxf(0.0, moral - valor)
	if moral < 25.0 and faction == "portugueses":
		VoiceManager.falar_combate("soldado_portugues", "panico", 2)
		repel_from(global_position + Vector2.RIGHT)


func receber_dano(quantidade: float, tipo_dano: String = "fisico", _direcao: Vector2 = Vector2.ZERO, ja_mitigado: bool = false) -> void:
	var is_arrow: bool = (tipo_dano == "projetil")
	take_damage(quantidade, is_arrow, null, ja_mitigado)


func take_damage(amount: float, is_arrow: bool = false, attacker: Node2D = null, ja_mitigado: bool = false) -> void:
	var final_dmg: float = amount
	if not ja_mitigado and is_arrow and armor_arrow_reduction > 0.0 and rooted_timer <= 0.0:
		final_dmg *= (1.0 - armor_arrow_reduction)

	hp -= final_dmg
	hurt_anim_timer = 0.35
	var sc: Node = get_tree().current_scene
	if sc != null:
		DanoFlutuante.criar(sc, global_position + Vector2(0, -32), "-%d" % int(roundf(final_dmg)), Color(1.0, 0.86, 0.38))
	if is_instance_valid(attacker) and state != State.REPELLING:
		current_target = attacker
		state = State.COMBAT

	if hp <= 0.0:
		TacticalManager.push_log("%s abatido!" % enemy_name)
		queue_free()
	queue_redraw()


func _physics_process(delta: float) -> void:
	attack_timer = maxf(0.0, attack_timer - delta)
	recarga_restante = attack_timer
	attack_anim_timer = maxf(0.0, attack_anim_timer - delta)
	hurt_anim_timer = maxf(0.0, hurt_anim_timer - delta)
	shot_flash_timer = maxf(0.0, shot_flash_timer - delta)
	if rooted_timer > 0.0:
		rooted_timer = maxf(0.0, rooted_timer - delta)
		if rooted_timer <= 0.0 and _armadura_quebrada_jiboia:
			armadura = _armadura_pre_jiboia
			_armadura_quebrada_jiboia = false

	_processar_efeitos_combate(delta)
	if hp <= 0.0:
		return

	if atordoado_timer > 0.0:
		velocity = Vector2.ZERO
		_update_spritesheet_animation(delta)
		queue_redraw()
		return

	_acum_percepcao += delta
	if _acum_percepcao >= intervalo_percepcao:
		_acum_percepcao -= intervalo_percepcao
		_contagem_ticks_percepcao += 1
		_tem_visao_alvo_atual = is_instance_valid(current_target) and _can_see(current_target)
		if _tem_visao_alvo_atual:
			ultima_posicao_conhecida = current_target.global_position

	_acum_decisao_ia += delta
	if _acum_decisao_ia >= intervalo_decisao_ia:
		_acum_decisao_ia -= intervalo_decisao_ia
		_contagem_ticks_ia += 1
		if state != State.REPELLING:
			_scan_for_targets_ia()

	match state:
		State.PATROL:
			_move_along_nav(move_speed)
			if patrol_points.size() > 0 and nav_agent != null and nav_agent.is_navigation_finished():
				patrol_index = (patrol_index + 1) % patrol_points.size()
				nav_agent.target_position = patrol_points[patrol_index]

		State.INVESTIGATE:
			var chegou_inv: bool = (nav_agent == null or nav_agent.is_navigation_finished() or (ultima_posicao_conhecida != Vector2.ZERO and global_position.distance_to(ultima_posicao_conhecida) <= 28.0))
			if not chegou_inv:
				_move_along_nav(move_speed * 1.15)
			else:
				velocity = Vector2.ZERO
				investigate_wait += delta
				timer_investigacao = maxf(0.0, timer_investigacao - delta)
				facing_angle += delta * 1.8
				_update_dir_from_vec(Vector2.RIGHT.rotated(facing_angle))
				if timer_investigacao <= 0.0:
					investigate_wait = 0.0
					state = State.PATROL
					if patrol_points.size() > 0 and nav_agent != null:
						nav_agent.target_position = patrol_points[patrol_index]

		State.COMBAT:
			if not is_instance_valid(current_target):
				current_target = null
				_tem_visao_alvo_atual = false
				_em_recarga_cobertura = false
				_destino_cobertura_atual = Vector2.ZERO
				if ultima_posicao_conhecida != Vector2.ZERO:
					state = State.INVESTIGATE
					timer_investigacao = tempo_investigacao
					investigate_wait = 0.0
					if nav_agent != null:
						nav_agent.target_position = ultima_posicao_conhecida
				else:
					state = State.PATROL
			elif _tem_visao_alvo_atual:
				tempo_sem_visao = 0.0
				if ultima_posicao_conhecida == Vector2.ZERO:
					ultima_posicao_conhecida = current_target.global_position
				var to_target: Vector2 = ultima_posicao_conhecida - global_position
				var dist: float = to_target.length()
				facing_angle = lerp_angle(facing_angle, to_target.angle(), 0.16)
				if tipo_id == "arcabuzeiro" and (_em_recarga_cobertura or recarga_restante > 0.1):
					var cov_pt: Vector2 = _destino_cobertura_atual if _destino_cobertura_atual != Vector2.ZERO else _encontrar_cobertura_recarga(ultima_posicao_conhecida)
					_destino_cobertura_atual = cov_pt
					if cov_pt != Vector2.ZERO and global_position.distance_to(cov_pt) > 18.0:
						if nav_agent != null:
							nav_agent.target_position = cov_pt
						_move_along_nav(move_speed * 1.15)
					else:
						velocity = Vector2.ZERO
						_update_dir_from_vec(to_target)
				else:
					_em_recarga_cobertura = false
					_destino_cobertura_atual = Vector2.ZERO
					if dist <= attack_range and _has_los(ultima_posicao_conhecida):
						velocity = Vector2.ZERO
						_update_dir_from_vec(to_target)
						if attack_timer <= 0.0:
							_perform_attack()
					else:
						if nav_agent != null:
							nav_agent.target_position = ultima_posicao_conhecida
						_move_along_nav(move_speed * 1.25)
			else:
				tempo_sem_visao += delta
				if ultima_posicao_conhecida != Vector2.ZERO:
					if nav_agent != null:
						nav_agent.target_position = ultima_posicao_conhecida
					_move_along_nav(move_speed * 1.15)
				if tempo_sem_visao >= tempo_perda_contato:
					current_target = null
					tempo_sem_visao = 0.0
					_em_recarga_cobertura = false
					_destino_cobertura_atual = Vector2.ZERO
					state = State.INVESTIGATE
					timer_investigacao = tempo_investigacao
					investigate_wait = 0.0
					if nav_agent != null and ultima_posicao_conhecida != Vector2.ZERO:
						nav_agent.target_position = ultima_posicao_conhecida

		State.REPELLING:
			_move_along_nav(move_speed * 1.55)
			if nav_agent != null and nav_agent.is_navigation_finished():
				state = State.PATROL

	_update_spritesheet_animation(delta)
	queue_redraw()


func _update_spritesheet_animation(delta: float) -> void:
	if sprite == null:
		return
	var vel_len: float = velocity.length()
	var is_moving: bool = vel_len >= 8.0
	var speed_scale: float = clampf(vel_len / maxf(move_speed, 1.0), 0.55, 1.65) if is_moving else 0.0

	if (rooted_timer > 0.0 or state == State.REPELLING) and spritesheet_texture != null:
		_apply_sheet("fallback", spritesheet_texture, 4, 4)
		sprite.flip_h = last_flip_h
		anim_time += delta * anim_fps * maxf(speed_scale, 0.85)
		sprite.frame_coords = Vector2i(int(anim_time) % 4, 3)
		return

	if attack_anim_timer > 0.0 and attack_dir_texture != null:
		_apply_sheet("attack_dir", attack_dir_texture, attack_dir_cols, 3)
		sprite.flip_h = last_flip_h
		var progress: float = 1.0 - clampf(attack_anim_timer / maxf(attack_anim_total, 0.01), 0.0, 1.0)
		var col: int = mini(int(progress * float(attack_dir_cols)), attack_dir_cols - 1)
		sprite.frame_coords = Vector2i(col, last_dir_row)
		return
	elif attack_anim_timer > 0.0 and spritesheet_texture != null:
		_apply_sheet("fallback", spritesheet_texture, 4, 4)
		sprite.flip_h = last_flip_h
		anim_time += delta * anim_fps * 1.3
		sprite.frame_coords = Vector2i(int(anim_time) % 4, 2)
		return

	if walk_dir_texture != null:
		_apply_sheet("walk_dir", walk_dir_texture, walk_dir_cols, 3)
		sprite.flip_h = last_flip_h
		if is_moving or faction == "folclore":
			var spd_mult: float = speed_scale if is_moving else 0.65
			anim_time += delta * anim_fps * spd_mult
			sprite.frame_coords = Vector2i(int(anim_time) % walk_dir_cols, last_dir_row)
		else:
			anim_time = 0.0
			sprite.frame_coords = Vector2i(0, last_dir_row)
		return

	if spritesheet_texture != null:
		_apply_sheet("fallback", spritesheet_texture, 4, 4)
		sprite.flip_h = last_flip_h
		if is_moving:
			anim_time += delta * anim_fps * speed_scale
			sprite.frame_coords = Vector2i(int(anim_time) % 4, 1)
		else:
			anim_time = 0.0
			sprite.frame_coords = Vector2i(0, 0)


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
		hp -= dano_dot
		if hp <= 0.0:
			TacticalManager.push_log("%s abatido!" % enemy_name)
			queue_free()


func _perform_attack() -> void:
	if not is_instance_valid(current_target):
		return
	if atordoado_timer > 0.0:
		return

	var chovendo: bool = CombateRegras.esta_chovendo_no_combate(self)
	var atk_dict: Dictionary = {"nome": enemy_name, "tipo_id": tipo_id, "faccao": faction}
	var tipo_alvo_v: Variant = current_target.get("classe_id")
	if tipo_alvo_v == null:
		tipo_alvo_v = current_target.get("tipo_id")
	var tipo_alvo_s: String = String(tipo_alvo_v) if tipo_alvo_v != null else ""
	var def_dict: Dictionary = {
		"nome": String(current_target.name),
		"tipo_id": tipo_alvo_s,
		"faccao": "esquadrao" if current_target.is_in_group("esquadrao") else "folclore",
		"armadura": int(current_target.get("armadura")) if current_target.get("armadura") != null else 0,
	}
	var arma_id: String = CombateRegras.escolher_arma_para_distancia(tipo_id, global_position.distance_to(current_target.global_position))
	var em_cob: bool = bool(current_target.get("em_cobertura")) if current_target.get("em_cobertura") != null else false
	var ctx_atk: Dictionary = {"chovendo": chovendo, "alvo_em_cobertura": em_cob}
	ultimo_contexto_ataque = ctx_atk
	var res: Dictionary = CombateRegras.calcular_ataque(atk_dict, def_dict, arma_id, ctx_atk)
	ultimo_resultado_ataque = res

	if bool(res.get("falha_polvora", false)):
		attack_timer = attack_cooldown * 0.85
		recarga_restante = attack_timer
		AudioManager.tocar_sfx("falha_polvora", global_position)
		VoiceManager.falar_combate("soldado_portugues", "falha_polvora", 2)
		if is_inside_tree() and get_tree().current_scene != null:
			DanoFlutuante.criar(get_tree().current_scene, global_position + Vector2(0, -30), "PÓLVORA ÚMIDA!", Color(0.55, 0.82, 1.0))
		return

	attack_timer = attack_cooldown
	recarga_restante = attack_timer
	attack_anim_total = 0.68
	attack_anim_timer = attack_anim_total
	shot_flash_target = current_target.global_position
	shot_flash_timer = 0.18
	_update_dir_from_vec(current_target.global_position - global_position)

	if tipo_id == "arcabuzeiro":
		CameraJuice.solicitar_tremor(7.0, 0.20)
		AudioManager.tocar_sfx("tiro_arcabuz", global_position)
		VoiceManager.falar_combate("soldado_portugues", "disparo", 1)
	elif tipo_id == "couraceiro":
		AudioManager.tocar_sfx("alabarda_golpe", global_position)
	elif tipo_id == "boitata":
		AudioManager.tocar_sfx("fogo_boitata", global_position)

	if bool(res.get("acertou", false)):
		CombateRegras.aplicar_resultado_ataque(self, current_target, res, global_position.direction_to(current_target.global_position))

	if attack_noise_radius > 0.0:
		TacticalManager.emit_noise(global_position, attack_noise_radius, faction, Color(1.0, 0.45, 0.2, 0.9))
		if faction == "portugueses" and attack_range > 120.0:
			var muzzle_dir: Vector2 = global_position.direction_to(current_target.global_position)
			TacticalManager.spawn_vfx(TacticalManager.TexClarao, global_position + muzzle_dir * 26.0 + Vector2(0, -18), global_position + muzzle_dir * 34.0 + Vector2(0, -18), 0.24, 0.20, 0.30, false, 0.0, true)
		if current_target.is_in_group("esquadrao"):
			TacticalManager.add_stress(9.0)


func _move_along_nav(spd: float) -> void:
	if rooted_timer > 0.0 or enredamento_timer > 0.0 or atordoado_timer > 0.0 or nav_agent == null or nav_agent.is_navigation_finished():
		velocity = Vector2.ZERO
	else:
		var vel_mult: float = (1.0 - clampf(lentidao_fator, 0.1, 0.7)) if lentidao_timer > 0.0 else 1.0
		var dir: Vector2 = global_position.direction_to(nav_agent.get_next_path_position())
		velocity = dir * (spd * vel_mult)
		facing_angle = lerp_angle(facing_angle, dir.angle(), 0.14)
		_update_dir_from_vec(velocity)
	move_and_slide()


func _on_noise_heard(area: Area2D) -> void:
	if state == State.COMBAT or state == State.REPELLING:
		return
	if area.has_method("get_faction"):
		var origin: String = String(area.call("get_faction"))
		if origin == "isca" or origin in hostile_factions:
			state = State.INVESTIGATE
			ultima_posicao_conhecida = area.global_position
			timer_investigacao = tempo_investigacao
			investigate_wait = 0.0
			if nav_agent != null:
				nav_agent.target_position = area.global_position
			if faction == "portugueses":
				VoiceManager.falar_combate("soldado_portugues", "suspeita", 1)


func _scan_for_targets_ia() -> void:
	var alvos_dicts: Array[Dictionary] = []
	var mapa_nodos: Dictionary = {}
	for f: String in hostile_factions:
		for node: Node in get_tree().get_nodes_in_group(f):
			if not is_instance_valid(node) or node == self or not (node is Node2D):
				continue
			var candidate: Node2D = node as Node2D
			if not _can_see(candidate):
				continue
			var cid: String = str(candidate.get_instance_id())
			mapa_nodos[cid] = candidate
			var oculto_flag: bool = bool(candidate.call("is_hidden")) if candidate.has_method("is_hidden") else false
			alvos_dicts.append({
				"id": cid,
				"nome": String(candidate.name),
				"faccao": f,
				"vivo": true,
				"oculto": oculto_flag,
				"distancia": global_position.distance_to(candidate.global_position),
			})

	var aliados_dicts: Array[Dictionary] = []
	for al: Node in get_tree().get_nodes_in_group(faction):
		if is_instance_valid(al):
			aliados_dicts.append({
				"tipo_id": String(al.get("tipo_id")) if al.get("tipo_id") != null else "",
				"vivo": true,
			})

	var eu_dict: Dictionary = {
		"id": str(get_instance_id()),
		"nome": enemy_name,
		"tipo_id": tipo_id,
		"faccao": faction,
		"moral": moral,
		"recarga_restante": recarga_restante,
	}
	_ultimo_eu_dict_ia = eu_dict
	var dec: Dictionary = IATaticaInimigo.decidir_acao(eu_dict, alvos_dicts, aliados_dicts, {})
	_ultima_decisao_ia = dec
	var acao: String = String(dec.get("acao", ""))
	if acao == "recuar_panico":
		repel_from(global_position + Vector2.RIGHT)
		return
	var aid: String = String(dec.get("alvo_id", ""))
	if acao == "recarregar_em_cobertura" or acao == "buscar_cobertura":
		_em_recarga_cobertura = true
		var pos_ameaca: Vector2 = ultima_posicao_conhecida
		if aid != "" and mapa_nodos.has(aid):
			var chosen_cov: Node2D = mapa_nodos[aid] as Node2D
			current_target = chosen_cov
			ultima_posicao_conhecida = chosen_cov.global_position
			pos_ameaca = ultima_posicao_conhecida
			tempo_sem_visao = 0.0
			_tem_visao_alvo_atual = true
			state = State.COMBAT
		var cov_dest: Vector2 = _encontrar_cobertura_recarga(pos_ameaca)
		_destino_cobertura_atual = cov_dest
		if cov_dest != Vector2.ZERO and nav_agent != null:
			nav_agent.target_position = cov_dest
		return
	if aid != "" and mapa_nodos.has(aid):
		var chosen: Node2D = mapa_nodos[aid] as Node2D
		var was_combat: bool = (state == State.COMBAT and current_target == chosen)
		current_target = chosen
		ultima_posicao_conhecida = chosen.global_position
		tempo_sem_visao = 0.0
		_tem_visao_alvo_atual = true
		state = State.COMBAT
		if not was_combat:
			if chosen.is_in_group("esquadrao"):
				TacticalManager.add_alert(18.0)
				TacticalManager.push_log("ALERTA: %s avistou o esquadrão!" % enemy_name)
				if faction == "portugueses":
					VoiceManager.falar_combate("soldado_portugues", "alerta", 1)
			else:
				TacticalManager.push_log("FOGO CRUZADO: %s atacou %s!" % [enemy_name, String(chosen.name)])
				if faction == "portugueses":
					VoiceManager.falar_combate("soldado_portugues", "folclore", 2)
				VoiceManager.falar_combate("arqueiro", "fogo_cruzado", 1)


func _can_see(target: Node2D) -> bool:
	var dist: float = global_position.distance_to(target.global_position)
	var mult: float = 1.0
	if target.has_method("get_stealth_factor"):
		mult = float(target.call("get_stealth_factor"))
	if dist > vision_range * mult:
		return false

	if vision_angle_deg < 350.0:
		var dir_to_target: Vector2 = global_position.direction_to(target.global_position)
		var forward: Vector2 = Vector2.RIGHT.rotated(facing_angle)
		if absf(rad_to_deg(forward.angle_to(dir_to_target))) > vision_angle_deg * 0.5:
			return false

	return _has_los(target.global_position)


func _has_los(target_pos: Vector2) -> bool:
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(global_position, target_pos, 1)
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _draw() -> void:
	var cone_col: Color = Color(0.95, 0.3, 0.2, 0.16) if state == State.COMBAT else (
		Color(1.0, 0.75, 0.2, 0.15) if state == State.INVESTIGATE else Color(0.95, 0.85, 0.55, 0.10)
	)
	if faction == "folclore":
		cone_col = Color(1.0, 0.45, 0.1, 0.14)

	if vision_angle_deg >= 350.0:
		draw_circle(Vector2.ZERO, vision_range * 0.72, cone_col)
		draw_arc(Vector2.ZERO, vision_range * 0.72, 0.0, TAU, 36, Color(1.0, 0.55, 0.15, 0.35), 1.5)
	else:
		var half_rad: float = deg_to_rad(vision_angle_deg * 0.5)
		var pts: PackedVector2Array = PackedVector2Array([Vector2.ZERO])
		var steps: int = 14
		for i: int in range(steps + 1):
			var a: float = facing_angle - half_rad + (2.0 * half_rad * float(i) / float(steps))
			pts.append(Vector2.RIGHT.rotated(a) * vision_range)
		draw_colored_polygon(pts, cone_col)

	if rooted_timer > 0.0:
		draw_arc(Vector2.ZERO, 28.0, 0.0, TAU, 24, Color(0.45, 0.95, 0.35, 0.9), 3.5)

	var bar_w: float = 40.0
	var top_left: Vector2 = Vector2(-bar_w * 0.5, -58.0)
	draw_rect(Rect2(top_left, Vector2(bar_w, 5.0)), Color(0.08, 0.08, 0.08, 0.85))
	var ratio: float = clampf(hp / maxf(max_hp, 1.0), 0.0, 1.0)
	var hp_col: Color = Color(1.0, 0.52, 0.15) if faction == "folclore" else Color(0.92, 0.25, 0.25)
	draw_rect(Rect2(top_left, Vector2(bar_w * ratio, 5.0)), hp_col)

	if shot_flash_timer > 0.0:
		draw_line(Vector2(0, -18), to_local(shot_flash_target), Color(1.0, 0.8, 0.3, 0.95), 3.0)

	if state == State.INVESTIGATE:
		var fnt: Font = ThemeDB.fallback_font
		if fnt != null:
			draw_string(fnt, Vector2(-6.0, -68.0), "?", HORIZONTAL_ALIGNMENT_CENTER, -1, 20, Color(1.0, 0.86, 0.28, 0.95))


func _encontrar_cobertura_recarga(pos_ameaca: Vector2) -> Vector2:
	var melhor: Vector2 = Vector2.ZERO
	var melhor_d: float = 240.0
	for cov: Node in get_tree().get_nodes_in_group("cobertura_tatica"):
		if not is_instance_valid(cov) or not (cov is Node2D):
			continue
		var c2d: Node2D = cov as Node2D
		var d: float = global_position.distance_to(c2d.global_position)
		if d < melhor_d:
			melhor_d = d
			var dir_op: Vector2 = (c2d.global_position - pos_ameaca).normalized()
			if dir_op == Vector2.ZERO:
				dir_op = Vector2.RIGHT
			melhor = c2d.global_position + dir_op * 52.0
	return melhor
