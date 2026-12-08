extends SceneTree

var _iniciado: bool = false
var _aguardando_saida: bool = false
var _frames_espera: int = 0
var _falhas: int = 0
var _passos_ok: int = 0


func _process(_delta: float) -> bool:
	if _aguardando_saida:
		_frames_espera += 1
		if _frames_espera >= 3:
			print("=== RESUMO PACOTE 3A: %d assercoes OK, %d falhas ===" % [_passos_ok, _falhas])
			quit(0 if _falhas == 0 else 1)
			return true
		return false
	if _iniciado:
		return false
	_iniciado = true
	_executar_todos_os_testes()
	_aguardando_saida = true
	return false


func _assert_true(condicao: bool, mensagem: String) -> void:
	if condicao:
		_passos_ok += 1
	else:
		_falhas += 1
		push_error("[FALHA] " + mensagem)
		print("[FALHA] " + mensagem)


func _assert_eq(obtido: Variant, esperado: Variant, mensagem: String) -> void:
	if obtido == esperado:
		_passos_ok += 1
	else:
		_falhas += 1
		var txt: String = "[FALHA] %s (esperado=%s, obtido=%s)" % [mensagem, str(esperado), str(obtido)]
		push_error(txt)
		print(txt)


func _assert_near(obtido: float, esperado: float, tol: float, mensagem: String) -> void:
	if absf(obtido - esperado) <= tol:
		_passos_ok += 1
	else:
		_falhas += 1
		var txt: String = "[FALHA] %s (esperado=%.2f +-%.2f, obtido=%.2f)" % [mensagem, esperado, tol, obtido]
		push_error(txt)
		print(txt)


func _executar_todos_os_testes() -> void:
	print("=== INICIANDO SUITE DE COMBATE PACOTE 3A ===")
	_teste_1_subgrupos_ab_e_alvo_foco_b()
	_teste_2_furtividade_contextual()
	_teste_3_efeitos_especiais()
	_teste_4_jiboia_restauracao_armadura()
	_teste_5_mapinguari_dano_unico_e_jiboia()
	_teste_6_corpo_seco_fogo_unico()
	_teste_7_clima_e_estresse()


func _teste_1_subgrupos_ab_e_alvo_foco_b() -> void:
	print("[Teste 1] Subgrupos A/B sem recursao + alvo prioritario do Grupo B...")
	var tatica: Node = root.get_node("TaticaEsquadrao")
	var camp: Node = root.get_node("CampaignState")
	camp.call("iniciar_nova_campanha")
	tatica.set("modo_controle", "COESO")
	tatica.set("subgrupo_ativo", "A")
	tatica.set("alvo_foco_id", "")

	var sq_packed: PackedScene = load("res://entities/squad/esquadrao.tscn") as PackedScene
	_assert_true(sq_packed != null, "Carrega esquadrao.tscn")
	if sq_packed == null:
		return

	var sq: Node2D = sq_packed.instantiate() as Node2D
	root.add_child(sq)

	# Ativa modo SUBGRUPOS_AB via TaticaEsquadrao conectado ao EsquadraoController (nao deve entrar em recursao)
	tatica.call("definir_modo_controle", "SUBGRUPOS_AB")
	_assert_eq(String(tatica.get("modo_controle")), "SUBGRUPOS_AB", "Modo SUBGRUPOS_AB ativado sem recursao")

	var mapa_sg: Dictionary = tatica.get("mapa_subgrupos_missao") as Dictionary
	var count_a: int = 0
	var count_b: int = 0
	for sg_v: Variant in mapa_sg.values():
		if String(sg_v) == "A":
			count_a += 1
		elif String(sg_v) == "B":
			count_b += 1
	_assert_true(count_a >= 1 and count_b >= 1, "Integrantes divididos entre Grupo A e Grupo B")

	# Define posturas independentes: A = DEFENSIVO, B = FOCO_DE_FOGO
	tatica.call("definir_postura", "DEFENSIVO", "A")
	tatica.call("definir_postura", "FOCO_DE_FOGO", "B")
	tatica.set("subgrupo_ativo", "B")
	_assert_eq(String(tatica.call("obter_postura_ativa")), "FOCO_DE_FOGO", "Postura ativa reflete Grupo B")

	var alvo_dummy: Node2D = Node2D.new()
	alvo_dummy.name = "AlvoTesteGrupoB"
	alvo_dummy.global_position = Vector2(500.0, 300.0)
	root.add_child(alvo_dummy)

	var acao_b: String = String(sq.call("resolver_clique_direito", alvo_dummy.global_position, alvo_dummy))
	_assert_eq(acao_b, "foco", "Clique direito com Grupo B em FOCO marca alvo prioritario")
	_assert_eq(String(tatica.get("alvo_foco_id")), str(alvo_dummy.get_instance_id()), "alvo_foco_id gravado a partir do Grupo B")

	# Troca para Grupo A (DEFENSIVO): clique direito nao marca foco
	tatica.set("subgrupo_ativo", "A")
	var acao_a: String = String(sq.call("resolver_clique_direito", alvo_dummy.global_position, alvo_dummy))
	_assert_eq(acao_a, "mover", "Clique direito com Grupo A em DEFENSIVO ordena movimento")

	alvo_dummy.queue_free()
	sq.queue_free()


func _teste_2_furtividade_contextual() -> void:
	print("[Teste 2] Furtividade contextual por subgrupo...")
	var tatica: Node = root.get_node("TaticaEsquadrao")
	tatica.set("modo_controle", "COESO")
	var sq_packed: PackedScene = load("res://entities/squad/esquadrao.tscn") as PackedScene
	var sq: Node2D = sq_packed.instantiate() as Node2D
	root.add_child(sq)

	tatica.call("definir_modo_controle", "SUBGRUPOS_AB")
	tatica.call("definir_postura", "FURTIVO_SEGURAR_FOGO", "A")
	tatica.call("definir_postura", "AGRESSIVO", "B")

	var membros: Array = sq.call("get_alive_members") as Array
	var mapa_sg: Dictionary = tatica.get("mapa_subgrupos_missao") as Dictionary
	var vel_a_furtivo: float = 0.0
	var membro_a_ref: Node2D = null

	for m_v: Variant in membros:
		var g: Node2D = m_v as Node2D
		var gid: String = String(g.get("guerreiro_id"))
		var sg: String = String(mapa_sg.get(gid, "A"))
		if sg == "A":
			_assert_true(bool(g.get("is_stealth_mode")), "Guerreiro %s do Grupo A esta furtivo" % gid)
			vel_a_furtivo = float(g.get("move_speed"))
			membro_a_ref = g
		else:
			_assert_true(not bool(g.get("is_stealth_mode")), "Guerreiro %s do Grupo B (AGRESSIVO) NAO esta furtivo" % gid)

	# Muda Grupo A para DEFENSIVO: furtividade desativa automaticamente e velocidade aumenta
	tatica.call("definir_postura", "DEFENSIVO", "A")
	for m_v2: Variant in membros:
		var g2: Node2D = m_v2 as Node2D
		var gid2: String = String(g2.get("guerreiro_id"))
		var sg2: String = String(mapa_sg.get(gid2, "A"))
		if sg2 == "A":
			_assert_true(not bool(g2.get("is_stealth_mode")), "Guerreiro %s saiu automaticamente do modo furtivo ao mudar para DEFENSIVO" % gid2)

	if membro_a_ref != null:
		_assert_true(float(membro_a_ref.get("move_speed")) > vel_a_furtivo, "Velocidade do Grupo A restaurada apos sair de FURTIVO")

	sq.queue_free()


func _teste_3_efeitos_especiais() -> void:
	print("[Teste 3] Resolucao centralizada de ataques e aplicacao dos 6 efeitos...")
	var cr: Node = root.get_node("CombateRegras")
	var en_packed: PackedScene = load("res://entities/enemies/inimigo_base.tscn") as PackedScene
	var alvo: Node2D = en_packed.instantiate() as Node2D
	alvo.call("configurar_tipo", "couraceiro")
	alvo.set("max_hp", 500.0)
	root.add_child(alvo)
	alvo.set("hp", 500.0)

	var atacante_dummy: Node2D = Node2D.new()
	root.add_child(atacante_dummy)

	var atk_dict: Dictionary = {"nome": "Teste", "dano_bonus": 0}
	var def_dict: Dictionary = {
		"nome": String(alvo.get("enemy_name")),
		"tipo_id": String(alvo.get("tipo_id")),
		"faccao": String(alvo.get("faction")),
		"armadura": 0,
	}

	# 3a) Hemorragia, Veneno e Queimadura (DoT)
	for ef_dot: String in ["hemorragia", "veneno", "queimadura"]:
		var res_dot: Dictionary = cr.call("calcular_ataque", atk_dict, def_dict, "arco_guerra", {
			"forcar_acerto": true,
			"forcar_efeito": true,
			"efeito_override": ef_dot,
			"efeito_duracao_override": 2.0,
			"efeito_dano_tick_override": 10.0,
			"efeito_intensidade_override": 10.0,
			"dano_base_override": 10.0,
		}) as Dictionary
		_assert_eq(String(res_dot.get("efeito_id", "")), ef_dot, "Resultado contem efeito_id=" + ef_dot)
		cr.call("aplicar_resultado_ataque", atacante_dummy, alvo, res_dot, Vector2.RIGHT)

	_assert_true(float(alvo.get("hemorragia_timer")) > 0.0, "Hemorragia ativa no alvo")
	_assert_true(float(alvo.get("veneno_timer")) > 0.0, "Veneno ativo no alvo")
	_assert_true(float(alvo.get("queimadura_timer")) > 0.0, "Queimadura ativa no alvo")

	var hp_antes_dot: float = float(alvo.get("hp"))
	alvo.call("_processar_efeitos_combate", 1.0)
	_assert_true(float(alvo.get("hp")) < hp_antes_dot - 20.0, "DoT de hemorragia+veneno+queimadura reduziu HP do alvo")
	alvo.call("_processar_efeitos_combate", 1.5)
	_assert_near(float(alvo.get("hemorragia_timer")), 0.0, 0.01, "Hemorragia expirou corretamente")
	_assert_near(float(alvo.get("veneno_timer")), 0.0, 0.01, "Veneno expirou corretamente")
	_assert_near(float(alvo.get("queimadura_timer")), 0.0, 0.01, "Queimadura expirou corretamente")

	# 3b) Lentidao
	var vel_normal: float = float(alvo.call("obter_velocidade_efetiva"))
	var res_lent: Dictionary = cr.call("calcular_ataque", atk_dict, def_dict, "zarabatana_curta", {
		"forcar_acerto": true,
		"forcar_efeito": true,
		"efeito_duracao_override": 2.0,
	}) as Dictionary
	cr.call("aplicar_resultado_ataque", atacante_dummy, alvo, res_lent, Vector2.RIGHT)
	_assert_true(float(alvo.get("lentidao_timer")) > 0.0, "Lentidao ativa no alvo")
	_assert_true(float(alvo.call("obter_velocidade_efetiva")) < vel_normal, "Lentidao reduziu velocidade efetiva")
	alvo.call("_processar_efeitos_combate", 2.5)
	_assert_near(float(alvo.get("lentidao_timer")), 0.0, 0.01, "Lentidao expirou")
	_assert_near(float(alvo.call("obter_velocidade_efetiva")), vel_normal, 0.01, "Velocidade restaurada apos expiracao de lentidao")

	# 3c) Enredamento (via boleadeira_funda que tem efeito 'enredado' normalizado para 'enredamento')
	var res_enr: Dictionary = cr.call("calcular_ataque", atk_dict, def_dict, "boleadeira_funda", {
		"forcar_acerto": true,
		"forcar_efeito": true,
		"efeito_duracao_override": 2.0,
	}) as Dictionary
	_assert_eq(String(res_enr.get("efeito_id", "")), "enredamento", "Efeito 'enredado' normalizado para 'enredamento'")
	cr.call("aplicar_resultado_ataque", atacante_dummy, alvo, res_enr, Vector2.RIGHT)
	_assert_true(float(alvo.get("enredamento_timer")) > 0.0, "Enredamento ativo no alvo")
	_assert_near(float(alvo.call("obter_velocidade_efetiva")), 0.0, 0.01, "Enredamento imobiliza velocidade efetiva para 0")
	alvo.call("_processar_efeitos_combate", 2.5)
	_assert_near(float(alvo.get("enredamento_timer")), 0.0, 0.01, "Enredamento expirou")

	# 3d) Atordoamento
	var res_atord: Dictionary = cr.call("calcular_ataque", atk_dict, def_dict, "borduna_curta", {
		"forcar_acerto": true,
		"forcar_efeito": true,
		"efeito_duracao_override": 1.5,
	}) as Dictionary
	cr.call("aplicar_resultado_ataque", atacante_dummy, alvo, res_atord, Vector2.RIGHT)
	_assert_true(float(alvo.get("atordoado_timer")) > 0.0, "Atordoamento ativo no alvo")
	_assert_near(float(alvo.call("obter_velocidade_efetiva")), 0.0, 0.01, "Atordoamento bloqueia movimento")
	alvo.call("_processar_efeitos_combate", 2.0)
	_assert_near(float(alvo.get("atordoado_timer")), 0.0, 0.01, "Atordoamento expirou")
	_assert_near(float(alvo.call("obter_velocidade_efetiva")), vel_normal, 0.01, "Velocidade normal restaurada apos expirar atordoamento")

	atacante_dummy.queue_free()
	alvo.queue_free()


func _teste_4_jiboia_restauracao_armadura() -> void:
	print("[Teste 4] Jiboia — quebra e restauracao exata de armadura...")
	var en_packed: PackedScene = load("res://entities/enemies/inimigo_base.tscn") as PackedScene
	var couraceiro: Node2D = en_packed.instantiate() as Node2D
	couraceiro.call("configurar_tipo", "couraceiro")
	root.add_child(couraceiro)

	_assert_eq(int(couraceiro.get("armadura")), 35, "Couraceiro inicia com armadura 35")
	couraceiro.call("apply_jiboia_root", 5.5)
	_assert_eq(int(couraceiro.get("armadura")), 0, "Jiboia zera armadura durante efeito")
	_assert_near(float(couraceiro.get("rooted_timer")), 5.5, 0.01, "rooted_timer ajustado para 5.5s")

	# Avanca 2.5s e reaplica Jiboia no meio da duracao
	couraceiro.call("_physics_process", 2.5)
	_assert_eq(int(couraceiro.get("armadura")), 0, "Armadura continua 0 durante efeito")
	couraceiro.call("apply_jiboia_root", 5.5)
	_assert_eq(int(couraceiro.get("armadura")), 0, "Reaplicar mantem armadura 0 durante renovacao")

	# Avanca 6.0s alem da duracao renovada
	couraceiro.call("_physics_process", 3.0)
	couraceiro.call("_physics_process", 3.0)
	_assert_near(float(couraceiro.get("rooted_timer")), 0.0, 0.01, "Timer da Jiboia zerou")
	_assert_eq(int(couraceiro.get("armadura")), 35, "Armadura original (35) restaurada com exatidao apos 5.5s")

	couraceiro.queue_free()


func _teste_5_mapinguari_dano_unico_e_jiboia() -> void:
	print("[Teste 5] Mapinguari — dano unico (20%/150%/100%) e estado da Jiboia...")
	var cr: Node = root.get_node("CombateRegras")
	var map_packed: PackedScene = load("res://entities/enemies/mapinguari.tscn") as PackedScene
	var map_script: GDScript = load("res://entities/enemies/mapinguari_ai.gd") as GDScript
	var estado_pf: int = int(map_script.get("Estado").get("PONTO_FRACO_ABERTO"))
	var estado_pers: int = int(map_script.get("Estado").get("PERSEGUIR"))

	var chefe: Node2D = map_packed.instantiate() as Node2D
	chefe.set("direcao_frente", Vector2.RIGHT)
	root.add_child(chefe)
	chefe.set("vida", 500.0)
	chefe.set("armadura", 0)

	var atk_dummy: Node2D = Node2D.new()
	root.add_child(atk_dummy)
	var atk_dict: Dictionary = {"nome": "Guerreiro", "dano_bonus": 0}
	var def_dict: Dictionary = {"nome": String(chefe.get("enemy_name")), "tipo_id": "mapinguari", "faccao": "folclore", "armadura": 0}

	# 5a) Golpe frontal com ponto fraco fechado -> 20% (nao 4%)
	var vida_0: float = float(chefe.get("vida"))
	var res_frontal: Dictionary = cr.call("calcular_ataque", atk_dict, def_dict, "arco_guerra", {
		"forcar_acerto": true,
		"dano_base_override": 100.0,
		"ignora_armadura": true,
		"ponto_fraco_aberto": false,
		"ataque_frontal": true,
		"flanco_ou_costas": false,
	}) as Dictionary
	cr.call("aplicar_resultado_ataque", atk_dummy, chefe, res_frontal, Vector2.LEFT)
	_assert_near(vida_0 - float(chefe.get("vida")), 20.0, 0.5, "Mapinguari frontal fechado sofre 20% do dano (e nao 4%)")

	# 5b) Golpe flanco/costas com ponto fraco fechado -> 100%
	var vida_1: float = float(chefe.get("vida"))
	var res_flanco: Dictionary = cr.call("calcular_ataque", atk_dict, def_dict, "arco_guerra", {
		"forcar_acerto": true,
		"dano_base_override": 100.0,
		"ignora_armadura": true,
		"ponto_fraco_aberto": false,
		"ataque_frontal": false,
		"flanco_ou_costas": true,
	}) as Dictionary
	cr.call("aplicar_resultado_ataque", atk_dummy, chefe, res_flanco, Vector2.RIGHT)
	_assert_near(vida_1 - float(chefe.get("vida")), 100.0, 0.5, "Mapinguari por flanco/costas sofre 100% do dano")

	# 5c) Golpe com ponto fraco aberto -> 150% (nao 30%)
	chefe.call("apply_jiboia_root", 5.5)
	_assert_eq(int(chefe.get("estado")), estado_pf, "Jiboia transita Mapinguari para PONTO_FRACO_ABERTO")
	_assert_true(bool(chefe.get("ponto_fraco_aberto")), "Jiboia abre ponto fraco do Mapinguari")

	var vida_2: float = float(chefe.get("vida"))
	var res_aberto: Dictionary = cr.call("calcular_ataque", atk_dict, def_dict, "arco_guerra", {
		"forcar_acerto": true,
		"dano_base_override": 100.0,
		"ignora_armadura": true,
		"ponto_fraco_aberto": bool(chefe.get("ponto_fraco_aberto")),
		"ataque_frontal": true,
		"flanco_ou_costas": false,
	}) as Dictionary
	cr.call("aplicar_resultado_ataque", atk_dummy, chefe, res_aberto, Vector2.LEFT)
	_assert_near(vida_2 - float(chefe.get("vida")), 150.0, 0.5, "Mapinguari com ponto fraco aberto sofre 150% do dano (e nao 30%)")

	# 5d) Janela da Jiboia fecha automaticamente ao expirar o timer
	chefe.call("_physics_process", 3.0)
	_assert_true(bool(chefe.get("ponto_fraco_aberto")), "Ponto fraco permanece aberto durante a janela de 5.5s")
	chefe.call("_physics_process", 3.0)
	_assert_true(not bool(chefe.get("ponto_fraco_aberto")), "Ponto fraco fecha automaticamente apos expirar o timer")
	_assert_eq(int(chefe.get("estado")), estado_pers, "Mapinguari retorna para PERSEGUIR apos fechar ponto fraco")

	atk_dummy.queue_free()
	chefe.queue_free()


func _teste_6_corpo_seco_fogo_unico() -> void:
	print("[Teste 6] Corpo-Seco — vulnerabilidade unica a fogo (2x e EM_CHAMAS)...")
	var cr: Node = root.get_node("CombateRegras")
	var cs_packed: PackedScene = load("res://entities/enemies/corpo_seco.tscn") as PackedScene
	var cs_script: GDScript = load("res://entities/enemies/corpo_seco_ai.gd") as GDScript
	var estado_chamas: int = int(cs_script.get("Estado").get("EM_CHAMAS"))

	var cs: Node2D = cs_packed.instantiate() as Node2D
	root.add_child(cs)
	cs.set("vida", 200.0)

	var atk_dummy: Node2D = Node2D.new()
	root.add_child(atk_dummy)
	var atk_dict: Dictionary = {"nome": "Arqueiro", "dano_bonus": 0}
	var def_dict: Dictionary = {"nome": String(cs.get("enemy_name")), "tipo_id": "corpo_seco", "faccao": "folclore", "armadura": 0}

	var res_fogo: Dictionary = cr.call("calcular_ataque", atk_dict, def_dict, "arco_guerra", {
		"forcar_acerto": true,
		"dano_base_override": 20.0,
		"ignora_armadura": true,
		"elemento_override": "fogo",
	}) as Dictionary
	cr.call("aplicar_resultado_ataque", atk_dummy, cs, res_fogo, Vector2.RIGHT)
	_assert_near(200.0 - float(cs.get("vida")), 40.0, 0.5, "Corpo-Seco recebe exatamente 2x de dano de fogo (40 e nao 80)")
	_assert_eq(int(cs.get("estado")), estado_chamas, "Corpo-Seco entra em estado EM_CHAMAS ao sofrer dano de fogo")

	atk_dummy.queue_free()
	cs.queue_free()


func _teste_7_clima_e_estresse() -> void:
	print("[Teste 7] Clima (chovendo) em InimigoBase/CapitaoMato e penalidade de estresse...")
	var cr: Node = root.get_node("CombateRegras")
	var clima_script: GDScript = load("res://systems/clima_tatico.gd") as GDScript
	var clima: CanvasLayer = clima_script.new() as CanvasLayer
	clima.set("clima_atual", "chuva")
	root.add_child(clima)
	clima.call("aplicar_clima", "chuva")

	_assert_true(bool(cr.call("esta_chovendo_no_combate", clima)), "Helper detecta clima de chuva ativo")

	# Alvo dummy para ataques
	var alvo_sq: Node2D = Node2D.new()
	alvo_sq.name = "AlvoClima"
	alvo_sq.add_to_group("esquadrao")
	alvo_sq.global_position = Vector2(180.0, 100.0)
	root.add_child(alvo_sq)

	# 7a) InimigoBase (Arcabuzeiro) propaga chovendo = true
	var en_packed: PackedScene = load("res://entities/enemies/inimigo_base.tscn") as PackedScene
	var arc: Node2D = en_packed.instantiate() as Node2D
	arc.call("configurar_tipo", "arcabuzeiro")
	arc.global_position = Vector2(100.0, 100.0)
	root.add_child(arc)
	arc.set("current_target", alvo_sq)
	arc.call("_perform_attack")
	var ctx_arc: Dictionary = arc.get("ultimo_contexto_ataque") as Dictionary
	_assert_true(bool(ctx_arc.get("chovendo", false)), "InimigoBase envia chovendo=true para CombateRegras")

	# 7b) CapitaoMato propaga chovendo = true
	var cap_packed: PackedScene = load("res://entities/enemies/capitao_mato.tscn") as PackedScene
	var cap: Node2D = cap_packed.instantiate() as Node2D
	cap.global_position = Vector2(100.0, 140.0)
	root.add_child(cap)
	cap.call("_disparar_pistola", alvo_sq)
	var ctx_cap: Dictionary = cap.get("ultimo_contexto_ataque") as Dictionary
	_assert_true(bool(ctx_cap.get("chovendo", false)), "CapitaoMato envia chovendo=true no disparo de pistola")

	# 7c) Chuva reduz precisao de armas de polvora e causa falhas de polvora
	var arma_arc: Dictionary = cr.call("obter_arma", "arcabuz_polvora") as Dictionary
	var prec_seco: float = float(cr.call("calcular_precisao_ataque", {}, arma_arc, {"chovendo": false}))
	var prec_chuva: float = float(cr.call("calcular_precisao_ataque", {}, arma_arc, {"chovendo": true}))
	_assert_true(prec_chuva < prec_seco, "Chuva reduz numericamente a precisao de arma de polvora")

	var falhas_polvora: int = 0
	for _i: int in range(60):
		var r_ch: Dictionary = cr.call("calcular_ataque", {}, {}, "pistola_bandeirante", {"chovendo": true}) as Dictionary
		if bool(r_ch.get("falha_polvora", false)):
			falhas_polvora += 1
	_assert_true(falhas_polvora > 0, "Chuva provoca falhas de polvora na pistola do Capitao-do-Mato")

	# 7d) Estresse elevado reduz numericamente a precisao retornada por CombateRegras
	var arma_arco: Dictionary = cr.call("obter_arma", "arco_guerra") as Dictionary
	var prec_calmo: float = float(cr.call("calcular_precisao_ataque", {"estresse": 0}, arma_arco, {"chovendo": false}))
	var prec_abalo: float = float(cr.call("calcular_precisao_ataque", {"estresse": 80}, arma_arco, {"chovendo": false}))
	_assert_true(prec_abalo < prec_calmo, "Estresse elevado reduz numericamente a precisao (calmo=%.2f vs abalo=%.2f)" % [prec_calmo, prec_abalo])

	var res_abalo: Dictionary = cr.call("calcular_ataque", {"estresse": 80}, {}, "arco_guerra", {"forcar_acerto": true}) as Dictionary
	_assert_near(float(res_abalo.get("precisao_calculada", 0.0)), prec_abalo, 0.001, "calcular_ataque expoe precisao_calculada penalizada pelo estresse")

	cap.queue_free()
	arc.queue_free()
	alvo_sq.queue_free()
	clima.queue_free()
