extends SceneTree

const TEST_SAVE_PATH: String = "user://test_save_consolidacao.json"

var _iniciado: bool = false
var _aguardando_saida: bool = false
var _frames_espera: int = 0
var _falhas: int = 0
var _passos_ok: int = 0


func _process(_delta: float) -> bool:
	if _aguardando_saida:
		_frames_espera += 1
		if _frames_espera >= 3:
			print("=== RESUMO: %d assercoes OK, %d falhas ===" % [_passos_ok, _falhas])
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


func _executar_todos_os_testes() -> void:
	print("=== INICIANDO SUITE DE CONSOLIDACAO DA CAMPANHA ===")
	_teste_1_progressao_missoes()
	_teste_2_regras_espirito_guia()
	_teste_3_inventario_transacional()
	_teste_4_save_reset_load()
	_teste_5_individualizacao_objetivos_e_persistencia()
	_smoke_test_cenas()

	if FileAccess.file_exists(TEST_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE_PATH))


func _teste_1_progressao_missoes() -> void:
	print("[Teste 1] Progressao e desbloqueio de missoes...")
	var camp: Node = root.get_node("CampaignState")
	var mb: Node = root.get_node("MissionBridge")
	camp.call("iniciar_nova_campanha")
	camp.set("modo_dev_desbloqueio", false)

	var db: CampanhaDB = CampanhaDB.new()
	_assert_true(db.load_database(), "CampanhaDB carrega campanha_missoes.json")
	_assert_eq(db.missoes_principais.size(), 15, "CampanhaDB contem exatamente 15 missoes")

	var apenas_m01: Array[String] = ["m01_sabotagem_polvora"]
	_assert_true(not db.is_mission_unlocked("m11_resgate_gaiolas", apenas_m01), "m11 permanece bloqueada apos concluir apenas m01")
	_assert_true(not db.is_mission_unlocked("missao_inexistente", apenas_m01), "Missao inexistente retorna false")

	var pino_oeste_apenas_m01: Array[Dictionary] = db.get_available_missions_for_pin("acampamento_oeste", apenas_m01)
	_assert_eq(pino_oeste_apenas_m01.size(), 0, "acampamento_oeste nao tem missao disponivel apos concluir apenas m01")
	var prox_oeste: Dictionary = db.get_next_available_mission_for_pin("acampamento_oeste", apenas_m01)
	_assert_true(prox_oeste.is_empty(), "get_next_available_mission_for_pin retorna {} para acampamento_oeste apos m01")

	camp.set("missoes_concluidas", apenas_m01)
	var m11_def: Dictionary = db.get_mission_by_id("m11_resgate_gaiolas")
	var abriu_bloqueada: bool = bool(mb.call("abrir_preparacao_para_missao", m11_def, false))
	_assert_true(not abriu_bloqueada, "MissionBridge recusa abrir preparacao para m11 bloqueada")

	var com_reqs_m11: Array[String] = [
		"m01_sabotagem_polvora",
		"m05_ponte_ilha",
		"m07_emboscada_foz",
		"m08_defesa_litoral_sul",
		"m10_bloqueio_bandeira_norte",
	]
	_assert_true(db.is_mission_unlocked("m11_resgate_gaiolas", com_reqs_m11), "m11 desbloqueia quando m08 e m10 estao concluidas")
	var prox_oeste_desbl: Dictionary = db.get_next_available_mission_for_pin("acampamento_oeste", com_reqs_m11)
	_assert_eq(String(prox_oeste_desbl.get("id", "")), "m11_resgate_gaiolas", "get_next_available_mission_for_pin retorna m11 quando desbloqueada")

	camp.set("missoes_concluidas", com_reqs_m11)
	var abriu_desbl: bool = bool(mb.call("abrir_preparacao_para_missao", m11_def, false))
	_assert_true(abriu_desbl, "MissionBridge autoriza m11 apos pre-requisitos concluidos")


func _teste_2_regras_espirito_guia() -> void:
	print("[Teste 2] Regras de Espirito-Guia...")
	var camp: Node = root.get_node("CampaignState")
	var prog: Node = root.get_node("ProgressaoManager")
	camp.call("iniciar_nova_campanha")

	# Guerreira nivel 1 (Iara) deve ser rejeitada
	var iara: Dictionary = camp.call("obter_guerreiro_por_id", "g_curandeiro_01") as Dictionary
	_assert_eq(int(iara.get("nivel", 0)), 1, "Iara inicia no nivel 1")
	_assert_eq(String(iara.get("espirito", "")), "", "Iara nivel 1 inicia sem vinculo de Espirito-Guia")

	var harm_inicial: int = int(camp.get("harmonia"))
	var res_nv1: Dictionary = camp.call("vincular_espirito", "g_curandeiro_01", "onca_pintada") as Dictionary
	_assert_true(not bool(res_nv1.get("ok", true)), "Guerreiro de nivel 1 e rejeitado para vinculo espiritual")
	_assert_eq(int(camp.get("harmonia")), harm_inicial, "Harmonia permanece inalterada ao rejeitar nivel 1")

	# Chamada direta nao autorizada em ProgressaoManager deve ser bloqueada
	var res_direto: bool = bool(prog.call("vincular_espirito_guia", iara, "onca_pintada", false))
	_assert_true(not res_direto, "Chamada direta nao autorizada a ProgressaoManager.vincular_espirito_guia falha")

	# Cria guerreiro nivel 2 sem vinculo e testa Harmonia insuficiente
	var elenco_arr: Array = camp.get("elenco") as Array
	elenco_arr.append({
		"id": "g_teste_nv2",
		"nome": "Tupa",
		"classe": "arqueiro",
		"espirito": "",
		"nivel": 2,
		"xp": 120,
		"hp": 100,
		"estresse": 0,
		"fadiga": 0,
		"ativo_esquadrao": false,
		"esquadrao_campanha": "B",
		"vivo": true,
	})
	camp.set("harmonia", 3)
	var res_sem_harm: Dictionary = camp.call("vincular_espirito", "g_teste_nv2", "harpia") as Dictionary
	_assert_true(not bool(res_sem_harm.get("ok", true)), "Harmonia insuficiente e rejeitada")
	_assert_eq(int(camp.get("harmonia")), 3, "Harmonia insuficiente nao altera saldo")
	var g_t2_apos_falha: Dictionary = camp.call("obter_guerreiro_por_id", "g_teste_nv2") as Dictionary
	_assert_eq(String(g_t2_apos_falha.get("espirito", "")), "", "Espirito permanece vazio apos falha de Harmonia")

	# Vinculo valido com Harmonia suficiente
	camp.set("harmonia", 20)
	var custo_esp: int = int(camp.get("CUSTO_HARMONIA_ESPIRITO"))
	var res_ok: Dictionary = camp.call("vincular_espirito", "g_teste_nv2", "harpia") as Dictionary
	_assert_true(bool(res_ok.get("ok", false)), "Guerreiro nivel 2 com Harmonia suficiente vincula com sucesso")
	_assert_eq(int(camp.get("harmonia")), 20 - custo_esp, "Debita exatamente o custo de Harmonia do vinculo")
	var g_t2_ok: Dictionary = camp.call("obter_guerreiro_por_id", "g_teste_nv2") as Dictionary
	_assert_eq(String(g_t2_ok.get("espirito", "")), "harpia", "Espirito Harpia gravado no guerreiro")

	# Vinculo permanente impede troca posterior
	var res_troca: Dictionary = camp.call("vincular_espirito", "g_teste_nv2", "jiboia") as Dictionary
	_assert_true(not bool(res_troca.get("ok", true)), "Vinculo permanente bloqueia troca de espirito")
	_assert_eq(int(camp.get("harmonia")), 20 - custo_esp, "Tentativa de troca bloqueada nao debita Harmonia")


func _teste_3_inventario_transacional() -> void:
	print("[Teste 3] Consumo transacional de inventario na preparacao...")
	var camp: Node = root.get_node("CampaignState")
	var mb: Node = root.get_node("MissionBridge")
	var lm: Node = root.get_node("LoadoutManager")
	camp.call("iniciar_nova_campanha")
	lm.call("limpar_mochila")

	var db: CampanhaDB = mb.call("obter_campanha_db") as CampanhaDB
	var m01: Dictionary = db.get_mission_by_id("m01_sabotagem_polvora")
	_assert_true(bool(mb.call("abrir_preparacao_para_missao", m01, false)), "Abre preparacao de m01 sem trocar cena")

	var inv_antes: Dictionary = (camp.get("inventario") as Dictionary).duplicate(true)
	var equipe: Array[String] = ["g_lanceiro_01", "g_arqueiro_01"]

	# Tentativa 1: acima da capacidade da mochila (8 slots max; lote pede 11 slots)
	var lote_acima_capacidade: Dictionary = {
		"cataplasmas": 3,
		"ervas_rituais": 2,
		"flechas_incendiarias": 2,
		"dardos_curare": 2,
		"iscas_sonoras": 2,
	}
	var ok_cap: bool = bool(mb.call("iniciar_incursao", equipe, lote_acima_capacidade, false))
	_assert_true(not ok_cap, "Rejeita lote acima da capacidade da mochila")
	_assert_eq(camp.get("inventario"), inv_antes, "Estoque da Aldeia 100% inalterado apos erro de capacidade")
	_assert_true((lm.get("mochila_atual") as Dictionary).is_empty(), "Mochila permanece vazia apos erro de capacidade")

	# Tentativa 2: acima do estoque (estoque inicial de cataplasmas = 3, pede 4)
	var lote_acima_estoque: Dictionary = {
		"cataplasmas": 4,
	}
	var ok_est: bool = bool(mb.call("iniciar_incursao", equipe, lote_acima_estoque, false))
	_assert_true(not ok_est, "Rejeita lote acima do estoque da Aldeia")
	_assert_eq(camp.get("inventario"), inv_antes, "Estoque da Aldeia 100% inalterado apos erro de estoque")
	_assert_true((lm.get("mochila_atual") as Dictionary).is_empty(), "Mochila permanece vazia apos erro de estoque")

	# Tentativa 3: transferencia valida
	var lote_valido: Dictionary = {
		"cataplasmas": 2,
		"ervas_rituais": 1,
		"armadilhas_estaca": 1,
	}
	var ok_valido: bool = bool(mb.call("iniciar_incursao", equipe, lote_valido, false))
	_assert_true(ok_valido, "Transferencia transacional valida retorna true")
	var inv_depois: Dictionary = camp.get("inventario") as Dictionary
	_assert_eq(int(inv_depois.get("cataplasmas", -1)), int(inv_antes.get("cataplasmas", 0)) - 2, "Cataplasmas debitadas exatamente do estoque")
	_assert_eq(int(inv_depois.get("ervas_rituais", -1)), int(inv_antes.get("ervas_rituais", 0)) - 1, "Ervas rituais debitadas exatamente do estoque")
	_assert_eq(int(inv_depois.get("armadilhas_estaca", -1)), int(inv_antes.get("armadilhas_estaca", 0)) - 1, "Armadilha debitada exatamente do estoque")
	var mochila_depois: Dictionary = lm.get("mochila_atual") as Dictionary
	_assert_eq(int(mochila_depois.get("cataplasmas", 0)), 2, "Cataplasmas populadas na mochila")
	_assert_eq(int(mochila_depois.get("ervas_rituais", 0)), 1, "Ervas populadas na mochila")
	_assert_eq(int(mochila_depois.get("armadilhas_estaca", 0)), 1, "Armadilha populada na mochila")


func _teste_4_save_reset_load() -> void:
	print("[Teste 4] Auditoria de Save / Reset / Load...")
	var camp: Node = root.get_node("CampaignState")
	camp.call("iniciar_nova_campanha")

	camp.set("dia_atual", 9)
	camp.set("estacao_atual", "seca")
	camp.set("limite_esquadrao", 5)
	camp.set("mantimentos", 41)
	camp.set("botanica", 27)
	camp.set("espolio_colonial", 19)
	camp.set("harmonia", 52)
	camp.set("avanco_colonial", 6)
	camp.set("furia_da_mata", 4)
	camp.set("esquadrao_ativo_campanha", "B")
	var missoes_teste: Array[String] = ["m01_sabotagem_polvora", "m02_alianca_cachoeiras"]
	camp.set("missoes_concluidas", missoes_teste)
	var prog_m05_objs: Array[String] = ["m05_resgatar_pescador_margem"]
	camp.call("registrar_progresso_parcial", "m05_ponte_ilha", prog_m05_objs, 2)
	camp.call("pesquisar", "bot_curare")

	var tribos_desc: Dictionary = camp.get("tribos_descobertas") as Dictionary
	tribos_desc["tribo_cachoeiras"] = true
	tribos_desc["tribo_ilha"] = true
	camp.call("selar_alianca", "tribo_cachoeiras")

	var inv: Dictionary = camp.get("inventario") as Dictionary
	inv["cataplasmas"] = 7
	inv["pontas_aco"] = 2

	var g_kawa: Dictionary = camp.call("obter_guerreiro_por_id", "g_lanceiro_01") as Dictionary
	g_kawa["nivel"] = 3
	g_kawa["xp"] = 310
	g_kawa["hp"] = 84
	g_kawa["estresse"] = 58
	g_kawa["fadiga"] = 45
	g_kawa["ferimento"] = "grave"
	g_kawa["dias_recuperacao"] = 2
	g_kawa["traumas"] = ["pavor_polvora"]
	g_kawa["cicatrizes"] = ["marca_veterano"]
	g_kawa["esquadrao_campanha"] = "B"
	camp.call("sincronizar_guerreiro", g_kawa)

	var g_caido: Dictionary = camp.call("obter_guerreiro_por_id", "g_batedor_01") as Dictionary
	g_caido["vivo"] = false
	g_caido["hp"] = 0
	g_caido["vida"] = 0
	g_caido["ativo_esquadrao"] = false

	var snap_elenco: Array = (camp.get("elenco") as Array).duplicate(true)
	var snap_pesquisas: Dictionary = (camp.get("pesquisas") as Dictionary).duplicate(true)
	var snap_aliancas: Dictionary = (camp.get("aliancas") as Dictionary).duplicate(true)
	var snap_tribos: Dictionary = (camp.get("tribos_descobertas") as Dictionary).duplicate(true)
	var snap_prog: Dictionary = (camp.get("progresso_missoes") as Dictionary).duplicate(true)
	var snap_inv: Dictionary = (camp.get("inventario") as Dictionary).duplicate(true)

	_assert_true(bool(camp.call("salvar_campanha", TEST_SAVE_PATH)), "Salva campanha em arquivo temporario de teste")

	# Limpa estado em memoria antes de recarregar
	camp.call("iniciar_nova_campanha")
	_assert_eq(int(camp.get("dia_atual")), 1, "Estado resetado em memoria antes do load")
	_assert_eq((camp.get("missoes_concluidas") as Array).size(), 0, "Missoes concluidas zeradas antes do load")

	_assert_true(bool(camp.call("carregar_campanha", TEST_SAVE_PATH)), "Carrega campanha do arquivo temporario")
	_assert_eq(int(camp.get("dia_atual")), 9, "dia_atual restaurado")
	_assert_eq(String(camp.get("estacao_atual")), "seca", "estacao_atual restaurada")
	_assert_eq(int(camp.get("limite_esquadrao")), 5, "limite_esquadrao restaurado")
	_assert_eq(int(camp.get("mantimentos")), 41, "mantimentos restaurado")
	_assert_eq(int(camp.get("botanica")), 21, "botanica restaurada apos pesquisa (-6)")
	_assert_eq(int(camp.get("espolio_colonial")), 19, "espolio_colonial restaurado")
	_assert_eq(int(camp.get("harmonia")), 40, "harmonia restaurada apos custo de alianca (-12)")
	_assert_eq(int(camp.get("avanco_colonial")), 6, "avanco_colonial restaurado")
	_assert_eq(int(camp.get("furia_da_mata")), 4, "furia_da_mata restaurada")
	_assert_eq(String(camp.get("esquadrao_ativo_campanha")), "B", "esquadrao_ativo_campanha restaurado")
	_assert_eq(camp.get("missoes_concluidas"), ["m01_sabotagem_polvora", "m02_alianca_cachoeiras"], "missoes_concluidas restauradas")
	_assert_eq(camp.get("progresso_missoes"), snap_prog, "progresso_missoes restaurado com tipos exatos")
	_assert_eq(camp.get("pesquisas_concluidas"), ["bot_curare"], "pesquisas_concluidas restauradas")
	_assert_eq(camp.get("pesquisas"), snap_pesquisas, "pesquisas restauradas")
	_assert_eq(camp.get("tribos_descobertas"), snap_tribos, "tribos_descobertas restauradas")
	_assert_eq(camp.get("aliancas"), snap_aliancas, "aliancas restauradas")
	_assert_eq(camp.get("inventario"), snap_inv, "inventario restaurado")
	_assert_eq((camp.get("elenco") as Array).size(), snap_elenco.size(), "Tamanho do elenco preservado")

	var kawa_load: Dictionary = camp.call("obter_guerreiro_por_id", "g_lanceiro_01") as Dictionary
	_assert_eq(int(kawa_load.get("nivel", 0)), 3, "Nivel de guerreiro restaurado como int")
	_assert_eq(int(kawa_load.get("fadiga", 0)), 45, "Fadiga restaurada")
	_assert_eq(int(kawa_load.get("dias_recuperacao", 0)), 2, "Dias de recuperacao restaurados")
	_assert_eq(String(kawa_load.get("ferimento", "")), "grave", "Ferimento restaurado")
	_assert_eq(kawa_load.get("traumas", []), ["pavor_polvora"], "Traumas restaurados")
	_assert_eq(kawa_load.get("cicatrizes", []), ["marca_veterano"], "Cicatrizes restauradas")
	_assert_eq(String(kawa_load.get("espirito", "")), "jiboia", "Espirito-Guia restaurado")

	var caido_load: Dictionary = camp.call("obter_guerreiro_por_id", "g_batedor_01") as Dictionary
	_assert_true(not bool(caido_load.get("vivo", true)), "Status morto preservado no load")
	_assert_eq(int(caido_load.get("hp", -1)), 0, "HP de guerreiro morto preservado em 0")


func _teste_5_individualizacao_objetivos_e_persistencia() -> void:
	print("[Teste 5] Individualizacao de objetivos no mapa compartilhado...")
	var camp: Node = root.get_node("CampaignState")
	var mb: Node = root.get_node("MissionBridge")
	camp.call("iniciar_nova_campanha")
	camp.set("modo_dev_desbloqueio", true)

	var packed_margem: PackedScene = load("res://maps/mapa_margem_rio.tscn") as PackedScene
	_assert_true(packed_margem != null, "Carrega mapa_margem_rio.tscn")
	if packed_margem == null:
		return

	var db: CampanhaDB = mb.call("obter_campanha_db") as CampanhaDB
	var assinaturas: Dictionary = {}

	for mid: String in ["m01_sabotagem_polvora", "m05_ponte_ilha", "m07_emboscada_foz", "m11_resgate_gaiolas"]:
		var m_def: Dictionary = db.get_mission_by_id(mid)
		mb.call("abrir_preparacao_para_missao", m_def, false)
		var inst: Node = packed_margem.instantiate()
		root.add_child(inst)

		var objs: Array = inst.call("obter_objetivos_instanciados") as Array
		var esperados: Array = m_def.get("objetivos_taticos", []) as Array
		_assert_eq(objs.size(), esperados.size(), "Quantidade de objetivos de %s bate com JSON" % mid)

		var ids_inst: Array[String] = []
		for i: int in range(objs.size()):
			var o_dict: Dictionary = objs[i] as Dictionary
			var e_dict: Dictionary = esperados[i] as Dictionary
			ids_inst.append(String(o_dict.get("id", "")))
			_assert_eq(String(o_dict.get("id", "")), String(e_dict.get("id", "")), "Objetivo %d de %s possui ID esperado" % [i, mid])
			_assert_eq(String(o_dict.get("tipo", "")), String(e_dict.get("tipo", "")), "Objetivo %d de %s possui tipo esperado" % [i, mid])

		var sig: String = "|".join(ids_inst)
		_assert_true(not assinaturas.has(sig), "Objetivos de %s sao distintos das demais missoes do mesmo mapa" % mid)
		assinaturas[sig] = mid

		inst.queue_free()

	# Testa persistencia parcial em m01 na segunda incursao
	var prog_m01_objs: Array[String] = ["m01_barril_polvora_oeste"]
	camp.call("registrar_progresso_parcial", "m01_sabotagem_polvora", prog_m01_objs, 1)
	var m01_def: Dictionary = db.get_mission_by_id("m01_sabotagem_polvora")
	mb.call("abrir_preparacao_para_missao", m01_def, false)
	var inst_m01_rec: Node = packed_margem.instantiate()
	root.add_child(inst_m01_rec)
	var concluidos_rec: Array = inst_m01_rec.get("objetivos_concluidos") as Array
	var restantes_rec: Array = inst_m01_rec.get("objetivos_restantes") as Array
	_assert_true(concluidos_rec.has("m01_barril_polvora_oeste"), "Objetivo salvo em progresso parcial nasce concluido na 2a incursao")
	_assert_true(not restantes_rec.has("m01_barril_polvora_oeste"), "Objetivo salvo nao fica em objetivos_restantes")
	_assert_eq(restantes_rec.size(), 2, "Restam exatamente 2 objetivos pendentes na 2a incursao de m01")
	inst_m01_rec.queue_free()
	camp.set("modo_dev_desbloqueio", false)


func _smoke_test_cenas() -> void:
	print("[Smoke Test] Carregando e instanciando cenas principais...")
	var camp: Node = root.get_node("CampaignState")
	var mb: Node = root.get_node("MissionBridge")
	camp.call("iniciar_nova_campanha")
	var db: CampanhaDB = mb.call("obter_campanha_db") as CampanhaDB
	mb.call("abrir_preparacao_para_missao", db.get_mission_by_id("m01_sabotagem_polvora"), false)

	var cenas: Array[String] = [
		"res://scenes/menu/menu_principal.tscn",
		"res://scenes/aldeia/aldeia.tscn",
		"res://scenes/geoscape/mapa_regional.tscn",
		"res://scenes/ui/preparacao_esquadrao.tscn",
	]
	for path: String in cenas:
		var packed: PackedScene = load(path) as PackedScene
		_assert_true(packed != null, "PackedScene valido: " + path)
		if packed != null:
			var inst: Node = packed.instantiate()
			_assert_true(inst != null, "Instancia valida: " + path)
			if inst != null:
				root.add_child(inst)
				inst.queue_free()
