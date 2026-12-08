extends Node2D

const GUERREIRO_SCENE: PackedScene = preload("res://entities/squad/guerreiro.tscn")
const BATEDOR_SCENE: PackedScene = preload("res://entities/squad/batedor.tscn")

const CLASSE_RES_MAP: Dictionary = {
	"lanceiro": "res://data/classes/lanceiro.tres",
	"arqueiro": "res://data/classes/arqueiro.tres",
	"curandeiro": "res://data/classes/curandeiro.tres",
	"paje": "res://data/classes/paje.tres",
	"batedor": "res://data/classes/batedor.tres",
}

const SHEETS_DIR_MAP: Dictionary = {
	"lanceiro": {
		"sheet": "res://assets/sprites/sheets/lanceiro_sheet.png",
		"walk": "res://assets/sprites/sheets_dir/lanceiro_walk_dir.png",
		"walk_cols": 7,
		"atk": "res://assets/sprites/sheets_dir/lanceiro_attack_dir.png",
		"atk_cols": 6,
		"stealth": "res://assets/sprites/sheets_dir/lanceiro_stealth_dir.png",
		"stealth_cols": 6,
	},
	"arqueiro": {
		"sheet": "res://assets/sprites/sheets/arqueiro_sheet.png",
		"walk": "res://assets/sprites/sheets_dir/arqueiro_walk_dir.png",
		"walk_cols": 8,
		"atk": "res://assets/sprites/sheets_dir/arqueiro_attack_dir.png",
		"atk_cols": 6,
		"stealth": "res://assets/sprites/sheets_dir/arqueiro_stealth_dir.png",
		"stealth_cols": 6,
	},
	"curandeiro": {
		"sheet": "res://assets/sprites/sheets/curandeiro_sheet.png",
		"walk": "res://assets/sprites/sheets_dir/curandeiro_walk_dir.png",
		"walk_cols": 6,
		"atk": "res://assets/sprites/sheets_dir/curandeiro_attack_dir.png",
		"atk_cols": 6,
		"stealth": "res://assets/sprites/sheets_dir/curandeiro_stealth_dir.png",
		"stealth_cols": 6,
	},
	"paje": {
		"sheet": "res://assets/sprites/sheets/paje_sheet.png",
		"walk": "res://assets/sprites/sheets_dir/paje_walk_dir.png",
		"walk_cols": 8,
		"atk": "res://assets/sprites/sheets_dir/paje_attack_dir.png",
		"atk_cols": 6,
		"stealth": "res://assets/sprites/sheets_dir/paje_stealth_dir.png",
		"stealth_cols": 6,
	},
}

@export var stealth_speed: float = 95.0
@export var run_speed: float = 185.0
@export var formation_offsets: Array[Vector2] = [
	Vector2(0, -32),
	Vector2(-36, 12),
	Vector2(36, 12),
	Vector2(0, 38),
	Vector2(-48, -24),
]

var noise_timer: float = 0.0
var last_order_pos: Vector2 = Vector2.ZERO
var order_marker_timer: float = 0.0
var cd_isca: float = 0.0
var cd_jiboia: float = 0.0
var cd_paje: float = 0.0

var members: Array[Guerreiro] = []


func _ready() -> void:
	y_sort_enabled = true
	_configurar_membros_iniciais()
	_conectar_tatica_esquadrao()
	_update_members_speed()


func _configurar_membros_iniciais() -> void:
	var ctx: Dictionary = MissionBridge.obter_contexto_tatico()
	var equipe_ctx: Array = ctx.get("esquadrao", []) as Array

	if not equipe_ctx.is_empty():
		for c: Node in get_children():
			c.queue_free()
		members.clear()

		for i: int in range(equipe_ctx.size()):
			var g_dict: Dictionary = equipe_ctx[i] as Dictionary
			var cls: String = String(g_dict.get("classe", "lanceiro"))
			var inst: Guerreiro = null
			if cls == "batedor":
				inst = BATEDOR_SCENE.instantiate() as Guerreiro
			else:
				inst = GUERREIRO_SCENE.instantiate() as Guerreiro
				_aplicar_visuais_classe(inst, cls)
			inst.name = String(g_dict.get("nome", "Guerreiro_%d" % i))
			inst.position = formation_offsets[i % formation_offsets.size()]
			add_child(inst)
			inst.aplicar_dados_campanha(g_dict)
			members.append(inst)
	else:
		members.clear()
		for child: Node in get_children():
			if child is Guerreiro:
				members.append(child as Guerreiro)

	var ids_str: Array[String] = []
	for m: Guerreiro in members:
		ids_str.append(m.guerreiro_id)
		var cor_sil: Color = m.classe_data.cor_identificacao if m.classe_data != null else Color(0.32, 0.96, 0.64, 0.85)
		CamadasYSortCopa.anexar_marcador_silhueta(m, cor_sil)
	if not ids_str.is_empty():
		TaticaEsquadrao.guerreiro_selecionado_id = ids_str[0]
		if TaticaEsquadrao.modo_controle == TaticaEsquadrao.MODO_SUBGRUPOS:
			TaticaEsquadrao.atribuir_subgrupos_padrao(ids_str)


func _aplicar_visuais_classe(inst: Guerreiro, cls: String) -> void:
	if CLASSE_RES_MAP.has(cls) and ResourceLoader.exists(String(CLASSE_RES_MAP[cls])):
		inst.classe_data = load(String(CLASSE_RES_MAP[cls])) as ClasseData
	if SHEETS_DIR_MAP.has(cls):
		var sh: Dictionary = SHEETS_DIR_MAP[cls] as Dictionary
		inst.spritesheet_texture = load(String(sh["sheet"])) as Texture2D
		inst.walk_dir_texture = load(String(sh["walk"])) as Texture2D
		inst.walk_dir_cols = int(sh["walk_cols"])
		inst.attack_dir_texture = load(String(sh["atk"])) as Texture2D
		inst.attack_dir_cols = int(sh["atk_cols"])
		inst.stealth_dir_texture = load(String(sh["stealth"])) as Texture2D
		inst.stealth_dir_cols = int(sh["stealth_cols"])


func _conectar_tatica_esquadrao() -> void:
	if not TaticaEsquadrao.postura_alterada.is_connected(_on_postura_tatica_alterada):
		TaticaEsquadrao.postura_alterada.connect(_on_postura_tatica_alterada)
	if not TaticaEsquadrao.modo_controle_alterado.is_connected(_on_modo_controle_alterado):
		TaticaEsquadrao.modo_controle_alterado.connect(_on_modo_controle_alterado)


func _on_postura_tatica_alterada(_nova_postura: String, _subgrupo: String) -> void:
	_update_members_speed()


func _on_modo_controle_alterado(novo_modo: String) -> void:
	if novo_modo == TaticaEsquadrao.MODO_SUBGRUPOS:
		var ids_str: Array[String] = []
		for m: Guerreiro in get_alive_members():
			ids_str.append(m.guerreiro_id)
		TaticaEsquadrao.atribuir_subgrupos_padrao(ids_str)
		TaticaEsquadrao.subgrupo_ativo = "A"
		_update_members_speed()
		TacticalManager.push_log("Modo Subgrupos A/B ativado ([TAB] alterna entre Grupo A e B).")
	elif novo_modo == TaticaEsquadrao.MODO_INDIVIDUAL and not get_alive_members().is_empty():
		TaticaEsquadrao.guerreiro_selecionado_id = get_alive_members()[0].guerreiro_id
		_update_members_speed()
		TacticalManager.push_log("Modo Individual ativado.")
	else:
		_update_members_speed()


func alternar_modo_furtivo(forcar_valor: Variant = null) -> void:
	var subgrupo_alvo: String = TaticaEsquadrao.obter_subgrupo_alvo_atual()
	var estava_furtivo: bool = TaticaEsquadrao.obter_postura_ativa() == TaticaEsquadrao.POSTURA_FURTIVO
	var novo_furtivo: bool = bool(forcar_valor) if (forcar_valor is bool) else (not estava_furtivo)
	var nova_postura: String = TaticaEsquadrao.POSTURA_FURTIVO if novo_furtivo else TaticaEsquadrao.POSTURA_DEFENSIVO
	TaticaEsquadrao.definir_postura(nova_postura, subgrupo_alvo)
	if novo_furtivo and not get_alive_members().is_empty():
		VoiceManager.falar_combate(get_alive_members()[0].classe_id, "furtivo", 1)
	TacticalManager.push_log("Postura (%s): FURTIVO (agachado, silencioso)" % subgrupo_alvo if novo_furtivo else "Postura (%s): CORRIDA (rápido, gera barulho!)" % subgrupo_alvo)


func _unhandled_input(event: InputEvent) -> void:
	if TacticalManager.mission_over or get_tree().paused:
		return

	if event.is_action_pressed("toggle_stealth"):
		alternar_modo_furtivo()
	elif event is InputEventKey and (event as InputEventKey).pressed and (event as InputEventKey).keycode == KEY_TAB:
		if TaticaEsquadrao.modo_controle == TaticaEsquadrao.MODO_SUBGRUPOS:
			TaticaEsquadrao.subgrupo_ativo = "B" if TaticaEsquadrao.subgrupo_ativo == "A" else "A"
			TacticalManager.push_log("Controlando Subgrupo " + TaticaEsquadrao.subgrupo_ativo)
		elif TaticaEsquadrao.modo_controle == TaticaEsquadrao.MODO_INDIVIDUAL:
			var vivos: Array[Guerreiro] = get_alive_members()
			if not vivos.is_empty():
				var cur_i: int = 0
				for i: int in range(vivos.size()):
					if vivos[i].guerreiro_id == TaticaEsquadrao.guerreiro_selecionado_id:
						cur_i = (i + 1) % vivos.size()
						break
				TaticaEsquadrao.guerreiro_selecionado_id = vivos[cur_i].guerreiro_id
				TacticalManager.push_log("Controlando: " + vivos[cur_i].nome_exibicao)
	elif event.is_action_pressed("ability_1"):
		activate_ability(1)
	elif event.is_action_pressed("ability_2"):
		activate_ability(2)
	elif event.is_action_pressed("ability_3"):
		activate_ability(3)
	elif event.is_action_pressed("ability_4"):
		activate_ability(4)
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed:
			var mouse_pos: Vector2 = get_global_mouse_position()
			if mb.button_index == MOUSE_BUTTON_RIGHT:
				var clicado_en: Node2D = _encontrar_inimigo_em(mouse_pos, 42.0)
				resolver_clique_direito(mouse_pos, clicado_en)
			elif mb.button_index == MOUSE_BUTTON_LEFT and TacticalManager.active_ability_mode != 0:
				_execute_targeted_ability(TacticalManager.active_ability_mode, mouse_pos)


func resolver_clique_direito(pos: Vector2, clicado_en: Node2D = null) -> String:
	var postura_atual: String = TaticaEsquadrao.obter_postura_ativa()
	if clicado_en != null and postura_atual == TaticaEsquadrao.POSTURA_FOCO:
		TaticaEsquadrao.definir_alvo_foco(str(clicado_en.get_instance_id()))
		TacticalManager.push_log("Alvo de Foco marcado: " + String(clicado_en.name))
		return "foco"
	TacticalManager.set_ability_mode(0)
	order_move(pos)
	return "mover"


func _encontrar_inimigo_em(pos: Vector2, raio: float) -> Node2D:
	var best: Node2D = null
	var best_d: float = raio
	for g_name: String in ["portugueses", "folclore"]:
		for n: Node in get_tree().get_nodes_in_group(g_name):
			if is_instance_valid(n) and n is Node2D:
				var d: float = pos.distance_to((n as Node2D).global_position)
				if d < best_d:
					best_d = d
					best = n as Node2D
	return best


func _trigger_class_anim(class_id_str: String, aim_pos: Vector2 = Vector2.ZERO) -> void:
	for m: Guerreiro in get_alive_members():
		if m.classe_id == class_id_str:
			m.trigger_action_animation(0.75, aim_pos)


func activate_ability(id: int) -> void:
	match id:
		1:
			if cd_isca > 0.0:
				TacticalManager.push_log("Isca Sonora recarregando (%.1fs)..." % cd_isca)
				return
			TacticalManager.set_ability_mode(1)
			TacticalManager.push_log("[1] HARPIA / ISCA SONORA: Clique com o botão esquerdo no mapa para atrair inimigos.")
		2:
			if cd_jiboia > 0.0:
				TacticalManager.push_log("Constrição da Jiboia recarregando (%.1fs)..." % cd_jiboia)
				return
			TacticalManager.set_ability_mode(2)
			TacticalManager.push_log("[2] CONSTRIÇÃO DA JIBOIA: Clique em um inimigo para imobilizar e quebrar armadura.")
		3:
			if not TacticalManager.consume_herb():
				TacticalManager.push_log("Sem ervas medicinais restantes!")
				return
			_trigger_class_anim("curandeiro")
			for m: Guerreiro in get_alive_members():
				m.heal(38.0)
			AudioManager.tocar_sfx("cura_ervas", get_squad_center())
			VoiceManager.falar_combate("curandeiro", "curar", 2)
			TacticalManager.push_log("[3] CURANDEIRO: Cataplasma aplicado (+38 HP ao esquadrão).")
		4:
			if cd_paje > 0.0:
				TacticalManager.push_log("Canto do Pajé recarregando (%.1fs)..." % cd_paje)
				return
			cd_paje = 10.0
			_trigger_class_anim("paje")
			TacticalManager.add_stress(-35.0)
			for m: Guerreiro in get_alive_members():
				m.estresse = maxi(0, m.estresse - 30)
				m.dados_campanha["estresse"] = m.estresse
			var center: Vector2 = get_squad_center()
			TacticalManager.emit_noise(center, 220.0, "ritual", Color(0.3, 0.95, 0.9, 0.85))
			TacticalManager.spawn_vfx(TacticalManager.TexOnca, center + Vector2(-40, -20), center + Vector2(40, -45), 0.95, 0.25, 0.36, false, 0.0, true)
			AudioManager.tocar_sfx("canto_paje", center)
			VoiceManager.falar_combate("paje", "revelar", 2)
			for node: Node in get_tree().get_nodes_in_group("folclore"):
				if is_instance_valid(node) and node is Node2D:
					var f: Node2D = node as Node2D
					if center.distance_to(f.global_position) < 380.0:
						if f.has_method("repel_from"):
							f.call("repel_from", center)
						if f.has_method("revelar_pelo_paje"):
							f.call("revelar_pelo_paje", 8.0)
						if f.has_method("detectar_camuflagem"):
							f.call("detectar_camuflagem")
						if f.has_method("materializar_pelo_paje"):
							f.call("materializar_pelo_paje", 8.0)
			TacticalManager.push_log("[4] PAJÉ: Canto ritual acalma (-30 Estresse), revela ilusões e repele entidades!")


func usar_item_mochila(item_id: String) -> void:
	var center: Vector2 = get_squad_center()
	match item_id:
		"cataplasmas":
			for m: Guerreiro in get_alive_members():
				m.heal(45.0)
			AudioManager.tocar_sfx("cura_ervas", center)
			VoiceManager.falar_combate("curandeiro", "curar", 2)
			TacticalManager.push_log("Cataplasma Herbal usado (+45 HP e hemorragia estancada).")
		"ervas_rituais":
			for m: Guerreiro in get_alive_members():
				m.heal(25.0)
				m.estresse = maxi(0, m.estresse - 35)
			TacticalManager.add_stress(-35.0)
			VoiceManager.falar_combate("curandeiro", "tocaia", 2)
			TacticalManager.push_log("Ervas Rituais ativadas (-35 Estresse e +25 HP).")
		"flechas_incendiarias":
			for m: Guerreiro in get_alive_members():
				m.municao_fogo_cargas += 3
			TacticalManager.push_log("Flechas Incendiárias equipadas (próximos 3 disparos causam dano de Fogo!).")
		"dardos_curare":
			for m: Guerreiro in get_alive_members():
				m.municao_curare_cargas += 3
			TacticalManager.push_log("Dardos de Curare equipados (ignoram 100% da armadura!).")
		"iscas_sonoras":
			TacticalManager.emit_noise(center + Vector2(160, 0), 460.0, "isca", Color(0.55, 0.95, 0.45, 0.95))
			AudioManager.tocar_sfx("isca_sonora", center)
			VoiceManager.falar_combate("batedor", "isca", 2)
			TacticalManager.push_log("Isca Sonora arremessada para atrair patrulhas!")
		"armadilhas_estaca":
			var arm: ArmadilhaEspinhos = ArmadilhaEspinhos.new()
			arm.global_position = center
			arm.dano = 35.0
			get_tree().current_scene.add_child(arm)
			VoiceManager.falar_combate("batedor", "armadilha", 2)
			TacticalManager.push_log("Armadilha de Estacas armada na posição do esquadrão!")
		"tonico_estamina":
			for m: Guerreiro in get_alive_members():
				m.bonus_vel_timer = 12.0
			TacticalManager.push_log("Tônico de Guaraná usado (+25% velocidade por 12s).")


func _execute_targeted_ability(mode: int, target_pos: Vector2) -> void:
	if mode == 1:
		cd_isca = 5.0
		_trigger_class_anim("arqueiro", target_pos)
		TacticalManager.emit_noise(target_pos, 410.0, "isca", Color(0.55, 0.95, 0.45, 0.95))
		TacticalManager.spawn_vfx(TacticalManager.TexHarpia, target_pos + Vector2(-50, -70), target_pos + Vector2(30, -10), 0.95, 0.24, 0.36, false, 0.0, true)
		AudioManager.tocar_sfx("isca_sonora", target_pos)
		AudioManager.tocar_sfx("grito_harpia", target_pos)
		VoiceManager.falar_combate("batedor", "isca", 1)
		TacticalManager.push_log("Espírito da Harpia lançou Isca Sonora! Patrulhas e criaturas vão investigar.")
	elif mode == 2:
		var nearest: Node2D = _encontrar_inimigo_em(target_pos, 120.0)
		if nearest != null:
			cd_jiboia = 7.0
			_trigger_class_anim("lanceiro", nearest.global_position)
			if nearest.has_method("apply_jiboia_root"):
				nearest.call("apply_jiboia_root", 5.5)
			TacticalManager.spawn_vfx(TacticalManager.TexJiboia, nearest.global_position, nearest.global_position + Vector2(0, -8), 1.35, 0.20, 0.34, false, 0.3, true)
			TacticalManager.push_log("ESPÍRITO DA JIBOIA: %s imobilizado e com armadura quebrada por 5.5s!" % String(nearest.name))
		else:
			TacticalManager.push_log("Nenhum inimigo perto do clique. Clique diretamente sobre o alvo.")
			return
	TacticalManager.set_ability_mode(0)


func _physics_process(delta: float) -> void:
	cd_isca = maxf(0.0, cd_isca - delta)
	cd_jiboia = maxf(0.0, cd_jiboia - delta)
	cd_paje = maxf(0.0, cd_paje - delta)
	order_marker_timer = maxf(0.0, order_marker_timer - delta)

	var alive_list: Array[Guerreiro] = get_alive_members()
	if alive_list.is_empty():
		TacticalManager.trigger_defeat()
		return

	if _tem_membro_correndo(alive_list):
		noise_timer -= delta
		if noise_timer <= 0.0:
			noise_timer = 0.65
			TacticalManager.emit_noise(get_squad_center(), 250.0, "esquadrao")

	queue_redraw()


func _slot_formacao_cunha(classe_id: String, idx_fallback: int) -> Vector2:
	match classe_id:
		"lanceiro":
			return Vector2(44.0, 0.0)
		"batedor":
			return Vector2(-8.0, -60.0)
		"arqueiro":
			return Vector2(-46.0, 56.0)
		"curandeiro":
			return Vector2(-58.0, -16.0)
		"paje":
			return Vector2(-68.0, 22.0)
	return formation_offsets[idx_fallback % formation_offsets.size()]


func order_move(target_pos: Vector2) -> void:
	last_order_pos = target_pos
	order_marker_timer = 0.9
	var center: Vector2 = get_squad_center()
	var dir: Vector2 = (target_pos - center).normalized()
	if dir == Vector2.ZERO:
		dir = Vector2.RIGHT
	var angle: float = dir.angle()
	var map_rid: RID = get_world_2d().navigation_map

	var primeiro_classe: String = ""
	var slots_usados: Array[Vector2] = []
	for i: int in range(members.size()):
		var m: Guerreiro = members[i]
		if not m.alive:
			continue
		if TaticaEsquadrao.guerreiro_recebe_ordem_atual(m.guerreiro_id):
			var offset: Vector2 = _slot_formacao_cunha(m.classe_id, i).rotated(angle)
			if TaticaEsquadrao.modo_controle == TaticaEsquadrao.MODO_INDIVIDUAL:
				offset = Vector2.ZERO
			var bruto: Vector2 = target_pos + offset
			var nav_ok: bool = map_rid.is_valid() and NavigationServer2D.map_get_iteration_id(map_rid) > 0
			var destino_valido: Vector2 = NavigationServer2D.map_get_closest_point(map_rid, bruto) if nav_ok else bruto
			# Garante espaçamento mínimo de 56px entre slots no mesmo destino
			for s_prev: Vector2 in slots_usados:
				if destino_valido.distance_to(s_prev) < 56.0:
					var push_dir: Vector2 = (destino_valido - s_prev).normalized()
					if push_dir == Vector2.ZERO:
						push_dir = Vector2(0.0, 1.0).rotated(float(i) * 1.1)
					var cand: Vector2 = destino_valido + push_dir * 58.0
					destino_valido = NavigationServer2D.map_get_closest_point(map_rid, cand) if nav_ok else cand
			slots_usados.append(destino_valido)
			m.set_move_target(destino_valido, true)
			if primeiro_classe == "":
				primeiro_classe = m.classe_id
	if primeiro_classe != "":
		VoiceManager.falar_combate(primeiro_classe, "mover", 1)


func _update_members_speed() -> void:
	for m: Guerreiro in members:
		if not is_instance_valid(m):
			continue
		var stats: Dictionary = ProgressaoManager.calcular_atributos_totais(m.dados_campanha)
		var base_vel: float = float(stats.get("velocidade", run_speed))
		var furtivo_membro: bool = TaticaEsquadrao.guerreiro_esta_furtivo(m.guerreiro_id)
		m.atualizar_furtividade_contextual(furtivo_membro, base_vel)
	var ativo_furtivo: bool = TaticaEsquadrao.obter_postura_ativa() == TaticaEsquadrao.POSTURA_FURTIVO
	if TacticalManager.is_stealth_mode != ativo_furtivo:
		TacticalManager.is_stealth_mode = ativo_furtivo
		TacticalManager.stealth_changed.emit(TacticalManager.is_stealth_mode)


func _tem_membro_correndo(alive_list: Array[Guerreiro]) -> bool:
	for m: Guerreiro in alive_list:
		if not m.is_stealth_mode and m.velocity.length() > 18.0:
			return true
	return false


func get_alive_members() -> Array[Guerreiro]:
	var res: Array[Guerreiro] = []
	for m: Guerreiro in members:
		if is_instance_valid(m) and m.alive:
			res.append(m)
	return res


func get_squad_center() -> Vector2:
	var alive_list: Array[Guerreiro] = get_alive_members()
	if alive_list.is_empty():
		return global_position
	var sum: Vector2 = Vector2.ZERO
	for m: Guerreiro in alive_list:
		sum += m.global_position
	return sum / float(alive_list.size())


func _is_squad_moving(alive_list: Array[Guerreiro]) -> bool:
	for m: Guerreiro in alive_list:
		if m.velocity.length() > 18.0:
			return true
	return false


func coletar_estados_pos_missao() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for m: Guerreiro in members:
		out.append({
			"id": m.guerreiro_id,
			"nome": m.nome_exibicao,
			"vida": int(roundf(m.hp)),
			"estresse": m.estresse,
			"morreu": not m.alive,
		})
	return out


func _draw() -> void:
	if order_marker_timer > 0.0:
		var local_p: Vector2 = to_local(last_order_pos)
		var r: float = 8.0 + (1.0 - order_marker_timer) * 16.0
		draw_arc(local_p, r, 0.0, TAU, 24, Color(0.45, 0.95, 0.65, order_marker_timer), 2.0)
