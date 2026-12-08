extends SceneTree

var _passou: int = 0
var _falhou: int = 0
var _fase: int = 0
var _frames_espera: int = 0

var _bloco4_container: Node2D = null
var _bloco4_capitao: Node2D = null
var _bloco4_guerreiro: Node2D = null
var _bloco4_muro: StaticBody2D = null
var _bloco4_especiais: Array[Node2D] = []


func _assert_eq(obtido: Variant, esperado: Variant, rotulo: String) -> void:
	if obtido == esperado:
		_passou += 1
	else:
		_falhou += 1
		push_error("FALHOU [%s]: esperado=%s obtido=%s" % [rotulo, str(esperado), str(obtido)])


func _assert_true(condicao: bool, rotulo: String) -> void:
	if condicao:
		_passou += 1
	else:
		_falhou += 1
		push_error("FALHOU [%s]: condicao falsa" % rotulo)


func _limpar_nos(nos: Array) -> void:
	for n: Variant in nos:
		if n is Node and is_instance_valid(n as Node):
			var node_ref: Node = n as Node
			if node_ref.get_parent() != null:
				node_ref.get_parent().remove_child(node_ref)
			node_ref.queue_free()


func _process(_delta: float) -> bool:
	_frames_espera += 1

	if _fase == 0:
		if _frames_espera < 2:
			return false
		_executar_bloco_1_autonomia_subordinada()
		_executar_bloco_2_furtividade_recuperavel()
		_executar_bloco_3_recarga_cobertura_arcabuzeiro()
		_preparar_bloco_4_especiais_nav_los()
		_fase = 1
		_frames_espera = 0
		return false

	if _fase == 1:
		if _frames_espera < 3:
			return false
		_executar_bloco_4a_los_bloqueada()
		_fase = 2
		_frames_espera = 0
		return false

	if _fase == 2:
		if _frames_espera < 3:
			return false
		_executar_bloco_4b_los_livre()
		_executar_bloco_5_ciclos_ia_desacoplados()
		_fase = 3
		_frames_espera = 0
		return false

	if _fase == 3:
		if _frames_espera < 2:
			return false
		print("=== RESULTADO TESTE PACOTE 3B: %d OK | %d FALHAS ===" % [_passou, _falhou])
		quit(0 if _falhou == 0 else 1)
		return true

	return false


func _criar_guerreiro(classe_id: String, id_g: String, pos: Vector2) -> Node2D:
	var cena: PackedScene = load("res://entities/squad/guerreiro.tscn") as PackedScene
	var g: Node2D = cena.instantiate() as Node2D
	g.set("classe_id", classe_id)
	g.set("guerreiro_id", id_g)
	g.set("nome_exibicao", id_g)
	g.global_position = pos
	root.add_child(g)
	return g


func _criar_inimigo_base(tipo_id: String, pos: Vector2) -> Node2D:
	var cena: PackedScene = load("res://entities/enemies/inimigo_base.tscn") as PackedScene
	var ini: Node2D = cena.instantiate() as Node2D
	ini.set("tipo_id", tipo_id)
	ini.global_position = pos
	root.add_child(ini)
	return ini


func _executar_bloco_1_autonomia_subordinada() -> void:
	print("--- Bloco 1: Autonomia de movimentacao subordinada a ordem ---")
	var tatica: Node = root.get_node_or_null("TaticaEsquadrao")
	_assert_true(tatica != null, "B1: TaticaEsquadrao autoload disponivel")
	if tatica == null:
		return

	tatica.call("definir_modo_controle", "COESO")
	tatica.call("definir_postura", "AGRESSIVO", "TODOS")

	var arq: Node2D = _criar_guerreiro("arqueiro", "g_arq_3b", Vector2(200.0, 200.0))
	var lanc: Node2D = _criar_guerreiro("lanceiro", "g_lanc_3b", Vector2(200.0, 420.0))
	var ini_perto: Node2D = _criar_inimigo_base("soldado", Vector2(250.0, 200.0))
	var ini_longe: Node2D = _criar_inimigo_base("soldado", Vector2(560.0, 420.0))

	arq.set("posicao_ancora_ordem", Vector2(200.0, 200.0))
	arq.set("_ordem_manual_ativa", false)
	arq.set("attack_timer", 0.5)
	var nav_arq: NavigationAgent2D = arq.get("nav_agent") as NavigationAgent2D
	nav_arq.target_position = Vector2(200.0, 200.0)
	arq.call("_processar_ia_autonoma")

	_assert_eq(String(arq.get("acao_autonoma_atual")), "manter_distancia", "B1: arqueiro executa manter_distancia com inimigo proximo")
	_assert_true(nav_arq.target_position.distance_to(Vector2(200.0, 200.0)) > 10.0, "B1: arqueiro atualiza nav_agent.target_position para recuo")
	_assert_true(nav_arq.target_position.x < 200.0, "B1: arqueiro recua para longe do inimigo a direita")

	var ancora_lanc: Vector2 = Vector2(200.0, 420.0)
	lanc.set("posicao_ancora_ordem", ancora_lanc)
	lanc.set("_ordem_manual_ativa", false)
	lanc.set("attack_timer", 0.5)
	var nav_lanc: NavigationAgent2D = lanc.get("nav_agent") as NavigationAgent2D
	nav_lanc.target_position = ancora_lanc
	var ini_intercep: Node2D = _criar_inimigo_base("soldado", Vector2(390.0, 420.0))
	lanc.call("_processar_ia_autonoma")

	_assert_eq(String(lanc.get("acao_autonoma_atual")), "avancar_interceptar", "B1: lanceiro executa avancar_interceptar")
	var dist_coleira_agr: float = nav_lanc.target_position.distance_to(ancora_lanc)
	var raio_agr: float = float(lanc.get("raio_coleira_agressivo"))
	_assert_true(dist_coleira_agr > 10.0 and dist_coleira_agr <= raio_agr + 1.0, "B1: lanceiro respeita coleira agressiva a partir da ancora")

	tatica.call("definir_postura", "DEFENSIVO", "TODOS")
	var destino_muito_longe: Vector2 = ancora_lanc + Vector2(600.0, 0.0)
	lanc.call("_aplicar_destino_autonomo", destino_muito_longe, "DEFENSIVO", "avancar_interceptar")
	var dist_coleira_def: float = nav_lanc.target_position.distance_to(ancora_lanc)
	var raio_def: float = float(lanc.get("raio_coleira_defensivo"))
	_assert_true(dist_coleira_def <= raio_def + 1.0, "B1: postura DEFENSIVO limita deslocamento autonomo ao raio de coleira defensivo")

	tatica.call("definir_postura", "FURTIVO_SEGURAR_FOGO", "TODOS")
	lanc.set("acao_autonoma_atual", "")
	nav_lanc.target_position = ancora_lanc
	lanc.call("_processar_ia_autonoma")
	_assert_eq(String(lanc.get("acao_autonoma_atual")), "manter_furtivo", "B1: FURTIVO_SEGURAR_FOGO mantem estado manter_furtivo sem perseguicao")
	_assert_true(nav_lanc.target_position.distance_to(ancora_lanc) < 1.0, "B1: FURTIVO_SEGURAR_FOGO preserva target_position na ancora")

	tatica.call("definir_postura", "AGRESSIVO", "TODOS")
	lanc.set("acao_autonoma_atual", "avancar_interceptar")
	var nova_ordem: Vector2 = Vector2(310.0, 450.0)
	lanc.call("set_move_target", nova_ordem, true)
	_assert_eq(String(lanc.get("acao_autonoma_atual")), "", "B1: ordem manual cancela acao autonoma imediatamente")
	_assert_true((lanc.get("posicao_ancora_ordem") as Vector2).distance_to(nova_ordem) < 1.0, "B1: ordem manual atualiza posicao_ancora_ordem")

	_limpar_nos([arq, lanc, ini_perto, ini_longe, ini_intercep])


func _executar_bloco_2_furtividade_recuperavel() -> void:
	print("--- Bloco 2: Furtividade recuperavel (COMBAT -> INVESTIGATE -> PATROL) ---")
	var ini_script: GDScript = load("res://entities/enemies/inimigo_base.gd") as GDScript
	var consts: Dictionary = ini_script.get_script_constant_map()
	var state_enum: Dictionary = consts["State"] as Dictionary
	var st_patrol: int = int(state_enum["PATROL"])
	var st_investigate: int = int(state_enum["INVESTIGATE"])
	var st_combat: int = int(state_enum["COMBAT"])

	var g: Node2D = _criar_guerreiro("arqueiro", "g_stealth_3b", Vector2(200.0, 100.0))
	var ini: Node2D = _criar_inimigo_base("soldado", Vector2(100.0, 100.0))
	ini.set("vision_range", 260.0)
	ini.set("tempo_perda_contato", 1.2)
	ini.set("tempo_investigacao", 1.0)
	ini.set("intervalo_percepcao", 0.15)
	ini.set("intervalo_decisao_ia", 0.2)
	ini.set("current_target", g)
	ini.set("state", st_combat)
	ini.set("_tem_visao_alvo_atual", true)
	ini.set("ultima_posicao_conhecida", g.global_position)
	ini.set("tempo_sem_visao", 0.0)
	ini.set("_acum_percepcao", 0.0)
	ini.set("_acum_decisao_ia", 0.0)

	var pos_vista: Vector2 = g.global_position
	g.set("is_stealth_mode", true)
	g.set("in_dense_foliage", true)
	g.set("farejado_timer", 0.0)
	g.set("revealed_by_light", false)
	g.global_position = Vector2(260.0, 100.0)

	var passos_perda: int = 0
	while int(ini.get("state")) == st_combat and passos_perda < 25:
		ini.call("_physics_process", 0.1)
		passos_perda += 1

	var pos_conhecida_pos_perda: Vector2 = ini.get("ultima_posicao_conhecida") as Vector2
	_assert_eq(int(ini.get("state")), st_investigate, "B2: inimigo transita de COMBAT para INVESTIGATE ao perder visao")
	_assert_true(ini.get("current_target") == null, "B2: current_target limpo ao perder contato visual")
	_assert_true(pos_conhecida_pos_perda.distance_to(pos_vista) < 2.0, "B2: inimigo nao rastreia posicao ao vivo do guerreiro oculto")
	var nav_ini: NavigationAgent2D = ini.get("nav_agent") as NavigationAgent2D
	_assert_true(nav_ini.target_position.distance_to(pos_vista) < 2.0, "B2: nav_agent aponta para ultima_posicao_conhecida em INVESTIGATE")

	ini.global_position = pos_vista
	var passos_inv: int = 0
	while int(ini.get("state")) == st_investigate and passos_inv < 30:
		ini.call("_physics_process", 0.1)
		passos_inv += 1

	_assert_eq(int(ini.get("state")), st_patrol, "B2: inimigo retorna para PATROL apos expirar tempo_investigacao")

	_limpar_nos([g, ini])


func _executar_bloco_3_recarga_cobertura_arcabuzeiro() -> void:
	print("--- Bloco 3: Recarga em cobertura do Arcabuzeiro ---")
	var g: Node2D = _criar_guerreiro("lanceiro", "g_alvo_arc_3b", Vector2(260.0, 300.0))
	var arc: Node2D = _criar_inimigo_base("arcabuzeiro", Vector2(100.0, 300.0))
	var cob: Node2D = Node2D.new()
	cob.name = "CoberturaTaticaTeste"
	cob.add_to_group("cobertura_tatica")
	cob.global_position = Vector2(40.0, 320.0)
	root.add_child(cob)

	arc.set("current_target", g)
	arc.set("attack_timer", 0.0)
	arc.call("_perform_attack")

	var recarga_apos_tiro: float = float(arc.get("recarga_restante"))
	_assert_true(recarga_apos_tiro > 0.1, "B3: recarga_restante populada imediatamente apos _perform_attack()")

	arc.call("_scan_for_targets_ia")
	var eu_dict: Dictionary = arc.get("_ultimo_eu_dict_ia") as Dictionary
	var dec: Dictionary = arc.get("_ultima_decisao_ia") as Dictionary
	var nav_arc: NavigationAgent2D = arc.get("nav_agent") as NavigationAgent2D

	_assert_true(float(eu_dict.get("recarga_restante", 0.0)) > 0.1, "B3: _scan_for_targets_ia envia recarga_restante real no eu_dict")
	_assert_eq(String(dec.get("acao", "")), "recarregar_em_cobertura", "B3: IATaticaInimigo decide recarregar_em_cobertura")
	_assert_true(bool(arc.get("_em_recarga_cobertura")), "B3: arcabuzeiro ativa modo _em_recarga_cobertura")
	_assert_true(nav_arc.target_position.distance_to(cob.global_position) <= 60.0, "B3: nav_agent.target_position direcionado para area de cobertura_tatica")
	_assert_true(nav_arc.target_position.distance_to(g.global_position) > cob.global_position.distance_to(g.global_position), "B3: posicao de recarga fica protegida atras da cobertura em relacao ao alvo")

	_limpar_nos([g, arc, cob])


func _preparar_bloco_4_especiais_nav_los() -> void:
	print("--- Bloco 4: Navegacao e Linha de Visao dos Inimigos Especiais ---")
	_bloco4_container = Node2D.new()
	_bloco4_container.name = "Bloco4Container"
	root.add_child(_bloco4_container)

	var cena_cap: PackedScene = load("res://entities/enemies/capitao_mato.tscn") as PackedScene
	var cena_map: PackedScene = load("res://entities/enemies/mapinguari.tscn") as PackedScene
	var cena_cur: PackedScene = load("res://entities/enemies/curupira.tscn") as PackedScene
	var cena_cor: PackedScene = load("res://entities/enemies/corpo_seco.tscn") as PackedScene
	var cena_cao: PackedScene = load("res://entities/enemies/cao_caca.tscn") as PackedScene

	_bloco4_capitao = cena_cap.instantiate() as Node2D
	_bloco4_capitao.global_position = Vector2(100.0, 600.0)
	_bloco4_container.add_child(_bloco4_capitao)

	var map_n: Node2D = cena_map.instantiate() as Node2D
	map_n.global_position = Vector2(900.0, 900.0)
	_bloco4_container.add_child(map_n)

	var cur_n: Node2D = cena_cur.instantiate() as Node2D
	cur_n.global_position = Vector2(1100.0, 900.0)
	_bloco4_container.add_child(cur_n)

	var cor_n: Node2D = cena_cor.instantiate() as Node2D
	cor_n.global_position = Vector2(1300.0, 900.0)
	_bloco4_container.add_child(cor_n)

	var cao_n: Node2D = cena_cao.instantiate() as Node2D
	cao_n.global_position = Vector2(1500.0, 900.0)
	_bloco4_container.add_child(cao_n)

	_bloco4_especiais = [_bloco4_capitao, map_n, cur_n, cor_n, cao_n]

	var cena_g: PackedScene = load("res://entities/squad/guerreiro.tscn") as PackedScene
	_bloco4_guerreiro = cena_g.instantiate() as Node2D
	_bloco4_guerreiro.set("classe_id", "lanceiro")
	_bloco4_guerreiro.set("guerreiro_id", "g_los_3b")
	_bloco4_guerreiro.global_position = Vector2(260.0, 600.0)
	_bloco4_container.add_child(_bloco4_guerreiro)

	_bloco4_muro = StaticBody2D.new()
	_bloco4_muro.name = "MuroObstaculoLayer1"
	_bloco4_muro.collision_layer = 1
	_bloco4_muro.collision_mask = 0
	_bloco4_muro.global_position = Vector2(180.0, 600.0)
	var shape_node: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(40.0, 180.0)
	shape_node.shape = rect
	_bloco4_muro.add_child(shape_node)
	_bloco4_container.add_child(_bloco4_muro)


func _executar_bloco_4a_los_bloqueada() -> void:
	for esp: Node2D in _bloco4_especiais:
		var nav_n: Variant = esp.get("nav_agent")
		_assert_true(nav_n is NavigationAgent2D and is_instance_valid(nav_n as NavigationAgent2D), "B4: %s possui NavigationAgent2D valido" % String(esp.get("tipo_id")))

	var tem_los_bloq: bool = bool(_bloco4_capitao.call("_tem_linha_visao", _bloco4_guerreiro.global_position))
	_assert_true(not tem_los_bloq, "B4: CapitaoMato detecta obstaculo na Layer 1 bloqueando LOS")

	var alvo_bloq: Variant = _bloco4_capitao.call("_buscar_alvo_hostil")
	_assert_true(alvo_bloq == null, "B4: CapitaoMato nao seleciona alvo atras de obstaculo")

	var disparou_bloq: bool = bool(_bloco4_capitao.call("_disparar_pistola", _bloco4_guerreiro))
	_assert_true(not disparou_bloq, "B4: CapitaoMato nao dispara pistola atraves de obstaculo")

	_bloco4_muro.global_position = Vector2(5000.0, 5000.0)
	_bloco4_muro.collision_layer = 0


func _executar_bloco_4b_los_livre() -> void:
	var tem_los_livre: bool = bool(_bloco4_capitao.call("_tem_linha_visao", _bloco4_guerreiro.global_position))
	_assert_true(tem_los_livre, "B4: CapitaoMato recupera LOS apos remocao do obstaculo")

	var alvo_livre: Variant = _bloco4_capitao.call("_buscar_alvo_hostil")
	_assert_eq(alvo_livre, _bloco4_guerreiro, "B4: CapitaoMato encontra alvo com LOS livre")

	var disparou_livre: bool = bool(_bloco4_capitao.call("_disparar_pistola", _bloco4_guerreiro))
	_assert_true(disparou_livre, "B4: CapitaoMato dispara pistola quando LOS esta livre")

	_limpar_nos([_bloco4_container])


func _executar_bloco_5_ciclos_ia_desacoplados() -> void:
	print("--- Bloco 5: Ciclos de percepcao e decisao de IA desacoplados ---")
	var g: Node2D = _criar_guerreiro("arqueiro", "g_perf_3b", Vector2(500.0, 500.0))
	var ini: Node2D = _criar_inimigo_base("soldado", Vector2(700.0, 500.0))

	g.set("intervalo_percepcao", 0.18)
	g.set("intervalo_decisao_ia", 0.20)
	g.set("_acum_percepcao", 0.0)
	g.set("_acum_decisao_ia", 0.0)
	g.set("_contagem_ticks_percepcao", 0)
	g.set("_contagem_ticks_ia", 0)
	g.set("attack_timer", 2.0)

	ini.set("intervalo_percepcao", 0.18)
	ini.set("intervalo_decisao_ia", 0.20)
	ini.set("_acum_percepcao", 0.0)
	ini.set("_acum_decisao_ia", 0.0)
	ini.set("_contagem_ticks_percepcao", 0)
	ini.set("_contagem_ticks_ia", 0)
	ini.set("attack_timer", 2.0)

	var dt: float = 1.0 / 60.0
	for i: int in range(60):
		g.call("_physics_process", dt)
		ini.call("_physics_process", dt)

	var g_perc: int = int(g.get("_contagem_ticks_percepcao"))
	var g_ia: int = int(g.get("_contagem_ticks_ia"))
	var ini_perc: int = int(ini.get("_contagem_ticks_percepcao"))
	var ini_ia: int = int(ini.get("_contagem_ticks_ia"))

	_assert_true(g_perc >= 4 and g_perc <= 8, "B5: Guerreiro percepcao executa ~5x em 60 frames (obtido=%d)" % g_perc)
	_assert_true(g_ia >= 4 and g_ia <= 8, "B5: Guerreiro decisao IA executa ~5x em 60 frames (obtido=%d)" % g_ia)
	_assert_true(ini_perc >= 4 and ini_perc <= 8, "B5: InimigoBase percepcao executa ~5x em 60 frames (obtido=%d)" % ini_perc)
	_assert_true(ini_ia >= 4 and ini_ia <= 8, "B5: InimigoBase decisao IA executa ~5x em 60 frames (obtido=%d)" % ini_ia)

	var g_cd: float = float(g.get("attack_timer"))
	var ini_cd: float = float(ini.get("attack_timer"))
	_assert_true(absf(g_cd - 1.0) < 0.08, "B5: Guerreiro cooldown decrementa continuamente (obtido=%.2f)" % g_cd)
	_assert_true(absf(ini_cd - 1.0) < 0.08, "B5: InimigoBase cooldown decrementa continuamente (obtido=%.2f)" % ini_cd)

	_limpar_nos([g, ini])
