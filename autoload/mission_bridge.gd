extends Node

signal missao_preparada(mission_data: Dictionary)
signal missao_iniciada(contexto: Dictionary)
signal missao_finalizada(relatorio: Dictionary)

const PREPARACAO_SCENE_PATH: String = "res://scenes/ui/preparacao_esquadrao.tscn"
const RELATORIO_SCENE_PATH: String = "res://scenes/ui/relatorio_pos_missao.tscn"
const ALDEIA_SCENE_PATH: String = "res://scenes/aldeia/aldeia.tscn"
const GEOSCAPE_SCENE_PATH: String = "res://scenes/geoscape/mapa_regional.tscn"
const REGISTRO_MAPAS_PATH: String = "res://data/mapas/registro_mapas.json"
const MAPA_TATICO_FALLBACK: String = "res://maps/mapa_tatico_01.tscn"

const BIOMA_PARA_CENA: Dictionary = {
	"mata_densa": "res://maps/mapa_tatico_01.tscn",
	"margem_rio": "res://maps/mapa_margem_rio.tscn",
	"ruinas_serra": "res://maps/mapa_ruinas_serra.tscn",
	"pantano_seco": "res://maps/mapa_pantano_seco.tscn",
	"charco_fogo": "res://maps/mapa_charco_fogo.tscn",
	"forte_colonial": "res://maps/mapa_forte_colonial.tscn",
}

var missao_atual: Dictionary = {}
var missao_atual_id: String = ""
var esquadrao_ids_selecionados: Array[String] = []
var consumiveis_levados: Dictionary = {}
var ultimo_relatorio: Dictionary = {}
var ultimo_erro_lancamento: String = ""
var _mapa_por_missao: Dictionary = {}
var _campanha_db: CampanhaDB = CampanhaDB.new()


func _ready() -> void:
	_carregar_registro_mapas()
	obter_campanha_db()


func obter_campanha_db() -> CampanhaDB:
	if _campanha_db == null:
		_campanha_db = CampanhaDB.new()
	if _campanha_db.missoes_principais.is_empty():
		_campanha_db.load_database()
	return _campanha_db


func pode_lancar_missao(mission_id: String) -> bool:
	if CampaignState.modo_dev_desbloqueio:
		return true
	var db: CampanhaDB = obter_campanha_db()
	return db.is_mission_unlocked(mission_id, CampaignState.missoes_concluidas)


func _carregar_registro_mapas() -> void:
	if not FileAccess.file_exists(REGISTRO_MAPAS_PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(REGISTRO_MAPAS_PATH))
	if parsed is Dictionary:
		var d: Dictionary = parsed as Dictionary
		var mpm: Variant = d.get("mapa_por_missao", {})
		if mpm is Dictionary:
			_mapa_por_missao = mpm as Dictionary


func resolver_cena_mapa(mission_id: String, bioma: String, fallback_cena: String = "") -> String:
	if _mapa_por_missao.is_empty():
		_carregar_registro_mapas()
	if mission_id != "" and _mapa_por_missao.has(mission_id):
		var c_reg: String = String(_mapa_por_missao[mission_id])
		if c_reg != "" and ResourceLoader.exists(c_reg):
			return c_reg
	if fallback_cena != "" and ResourceLoader.exists(fallback_cena):
		return fallback_cena
	if BIOMA_PARA_CENA.has(bioma):
		var c_bio: String = String(BIOMA_PARA_CENA[bioma])
		if ResourceLoader.exists(c_bio):
			return c_bio
	return MAPA_TATICO_FALLBACK


func abrir_preparacao_para_missao(mission_data: Dictionary, trocar_cena: bool = true) -> bool:
	ultimo_erro_lancamento = ""
	var mid_cand: String = String(mission_data.get("id", ""))
	if mid_cand == "":
		mid_cand = String(mission_data.get("pin_id", "m01_sabotagem_polvora"))
	if not pode_lancar_missao(mid_cand):
		ultimo_erro_lancamento = "Missão '%s' ainda está bloqueada pelos pré-requisitos da campanha." % mid_cand
		push_warning("MissionBridge: tentativa bloqueada de abrir preparação para missão trancada: " + mid_cand)
		return false

	var base_def: Dictionary = obter_campanha_db().get_mission_by_id(mid_cand)
	var merged: Dictionary = base_def.duplicate(true) if not base_def.is_empty() else {}
	for k_var: Variant in mission_data.keys():
		merged[k_var] = mission_data[k_var]
	missao_atual = merged
	missao_atual["id"] = mid_cand
	missao_atual_id = mid_cand
	if not missao_atual.has("clima"):
		missao_atual["clima"] = CampaignState.estacao_atual
	missao_preparada.emit(missao_atual)
	if trocar_cena and get_tree() != null:
		get_tree().change_scene_to_file(PREPARACAO_SCENE_PATH)
	return true


func _normalizar_lote_consumiveis(consumiveis: Dictionary) -> Dictionary:
	var norm: Dictionary = {}
	for raw_id: Variant in consumiveis.keys():
		var item_id: String = CampaignState.normalizar_item_id(String(raw_id))
		var qtd: int = int(consumiveis[raw_id])
		if qtd == 0:
			continue
		norm[item_id] = int(norm.get(item_id, 0)) + qtd
	return norm


func _obter_equipe_dicts(guerreiro_ids: Array[String]) -> Array[Dictionary]:
	var equipe_dicts: Array[Dictionary] = []
	for gid: String in guerreiro_ids:
		var gd: Dictionary = CampaignState.obter_guerreiro_por_id(gid)
		if not gd.is_empty() and bool(gd.get("vivo", true)):
			equipe_dicts.append(gd)
	return equipe_dicts


func validar_transacao_inventario(guerreiro_ids: Array[String], consumiveis: Dictionary) -> Dictionary:
	var equipe_dicts: Array[Dictionary] = _obter_equipe_dicts(guerreiro_ids)
	if equipe_dicts.is_empty():
		return {"ok": false, "motivo": "Selecione ao menos 1 guerreiro vivo para a Travessia.", "lote": {}, "slots_max": LoadoutManager.slots_base}

	var max_slots: int = LoadoutManager.calcular_slots_max(equipe_dicts)
	var lote: Dictionary = _normalizar_lote_consumiveis(consumiveis)

	for item_var: Variant in lote.keys():
		var item_id: String = String(item_var)
		var qtd: int = int(lote[item_id])
		if qtd < 0:
			return {"ok": false, "motivo": "Quantidade inválida para '%s'." % item_id, "lote": lote, "slots_max": max_slots}
		var disponivel: int = int(CampaignState.inventario.get(item_id, 0))
		if disponivel < qtd:
			return {"ok": false, "motivo": "Estoque insuficiente na Aldeia para '%s' (%d/%d)." % [item_id, disponivel, qtd], "lote": lote, "slots_max": max_slots}

	var val_mochila: Dictionary = LoadoutManager.validar_lote_mochila(lote, max_slots)
	if not bool(val_mochila.get("ok", false)):
		return {"ok": false, "motivo": String(val_mochila.get("motivo", "Capacidade do Aió excedida.")), "lote": lote, "slots_max": max_slots}

	return {"ok": true, "motivo": "", "lote": lote, "slots_max": max_slots}


func preparar_mochila_transacional(guerreiro_ids: Array[String], consumiveis: Dictionary) -> Dictionary:
	var validacao: Dictionary = validar_transacao_inventario(guerreiro_ids, consumiveis)
	if not bool(validacao.get("ok", false)):
		return validacao

	var lote: Dictionary = validacao.get("lote", {}) as Dictionary
	var max_slots: int = int(validacao.get("slots_max", LoadoutManager.slots_base))
	var backup_inventario: Dictionary = CampaignState.inventario.duplicate(true)

	LoadoutManager.limpar_mochila()
	consumiveis_levados = {}

	for item_var: Variant in lote.keys():
		var item_id: String = String(item_var)
		var qtd: int = int(lote[item_id])
		if qtd <= 0:
			continue
		var consumiu: bool = CampaignState.consumir_do_inventario(item_id, qtd)
		var adicionou: bool = false
		if consumiu:
			adicionou = LoadoutManager.adicionar_item(item_id, qtd, max_slots)
		if not consumiu or not adicionou:
			CampaignState.inventario = backup_inventario
			CampaignState.state_changed.emit()
			CampaignState.resources_changed.emit()
			LoadoutManager.limpar_mochila()
			consumiveis_levados = {}
			var msg_rb: String = "Falha transacional ao preparar '%s'; estoque da Aldeia restaurado." % item_id
			push_warning("MissionBridge: " + msg_rb)
			return {"ok": false, "motivo": msg_rb}
		consumiveis_levados[item_id] = qtd

	return {"ok": true, "motivo": "", "lote": lote, "slots_max": max_slots}


func iniciar_incursao(guerreiro_ids: Array[String], consumiveis: Dictionary, trocar_cena: bool = true) -> bool:
	ultimo_erro_lancamento = ""
	var mid_check: String = missao_atual_id if missao_atual_id != "" else String(missao_atual.get("id", ""))
	if not pode_lancar_missao(mid_check):
		ultimo_erro_lancamento = "Missão '%s' bloqueada pelos pré-requisitos da campanha." % mid_check
		push_warning("MissionBridge: tentativa bloqueada de iniciar incursão trancada: " + mid_check)
		return false

	var res_tx: Dictionary = preparar_mochila_transacional(guerreiro_ids, consumiveis)
	if not bool(res_tx.get("ok", false)):
		ultimo_erro_lancamento = String(res_tx.get("motivo", "Falha ao preparar esquadrão e mochila."))
		push_warning("MissionBridge: incursão abortada na validação transacional: " + ultimo_erro_lancamento)
		return false

	esquadrao_ids_selecionados = guerreiro_ids.duplicate()

	TacticalManager.reset_state()
	var ervas_iniciais: int = int(LoadoutManager.mochila_atual.get("ervas_rituais", 0)) + int(LoadoutManager.mochila_atual.get("cataplasmas", 0))
	TacticalManager.herbs = maxi(2, ervas_iniciais)

	var bioma: String = String(missao_atual.get("bioma", "mata_densa"))
	var cena_json: String = String(missao_atual.get("cena_tatica", ""))
	var cena_alvo: String = resolver_cena_mapa(missao_atual_id, bioma, cena_json)

	var contexto: Dictionary = obter_contexto_tatico()
	missao_iniciada.emit(contexto)

	if trocar_cena and get_tree() != null:
		get_tree().change_scene_to_file(cena_alvo)
	return true


func obter_contexto_tatico() -> Dictionary:
	var mission_id: String = missao_atual_id if missao_atual_id != "" else String(missao_atual.get("id", "m01_sabotagem_polvora"))
	var persistencia: Dictionary = CampaignState.obter_progresso_missao(mission_id)
	var membros: Array[Dictionary] = []
	for gid: String in esquadrao_ids_selecionados:
		var g: Dictionary = CampaignState.obter_guerreiro_por_id(gid)
		if not g.is_empty() and bool(g.get("vivo", true)):
			membros.append(g.duplicate(true))

	if membros.is_empty():
		for g: Dictionary in CampaignState.obter_guerreiros_vivos():
			if bool(g.get("ativo_esquadrao", false)) and membros.size() < CampaignState.limite_esquadrao:
				membros.append(g.duplicate(true))

	return {
		"missao": missao_atual.duplicate(true),
		"mission_id": mission_id,
		"clima": String(missao_atual.get("clima", CampaignState.estacao_atual)),
		"esquadrao": membros,
		"consumiveis": LoadoutManager.mochila_atual.duplicate(true),
		"objetivos_ja_concluidos": persistencia.get("objetivos_feitos", []),
		"nivel_reforco_inimigo": int(persistencia.get("nivel_reforco", 0)),
	}


func concluir_missao(
	desfecho: String,
	estados_esquadrao: Array[Dictionary],
	objetivos_feitos: Array[String],
	recompensas_coletadas: Dictionary,
	consumiveis_sobrando: Dictionary = {}
) -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	TacticalManager.reset_state()

	var mission_id: String = missao_atual_id if missao_atual_id != "" else String(missao_atual.get("id", "m01_sabotagem_polvora"))
	var xp_base: int = 120 if desfecho == "vitoria" else (55 if desfecho == "recuo_tatico" else 25)

	var baixas: Array[String] = []
	var traumas_novos: Array[String] = []
	var cicatrizes_novas: Array[String] = []
	var evolucoes: Array[String] = []
	var ferimentos_rel: Array[String] = []
	var descansaram_aldeia: Array[String] = []
	var ids_que_participaram: Array[String] = []

	for st: Dictionary in estados_esquadrao:
		var gid: String = String(st.get("id", ""))
		if gid != "":
			ids_que_participaram.append(gid)
		var g_ref: Dictionary = CampaignState.obter_guerreiro_por_id(gid)
		var nome: String = String(st.get("nome", g_ref.get("nome", gid)))
		var vida_final: int = int(st.get("vida", 0))
		var estresse_final: int = int(st.get("estresse", 0))
		var morreu: bool = bool(st.get("morreu", vida_final <= 0))
		var trauma: String = String(st.get("trauma", ""))

		if g_ref.is_empty():
			if morreu:
				baixas.append(nome)
			continue

		if morreu:
			CampaignState.aplicar_estado_pos_missao_guerreiro(gid, 0, estresse_final, true, "")
			baixas.append(nome)
			continue

		g_ref["estresse"] = clampi(estresse_final, 0, 100)
		if int(g_ref["estresse"]) >= 90 and trauma == "":
			var res_est: Dictionary = EstadoGuerreiro.aplicar_desequilibrio(g_ref, 12, "geral")
			var tr_dict: Dictionary = res_est.get("novo_trauma", {}) as Dictionary
			if not tr_dict.is_empty():
				trauma = String(tr_dict.get("nome", tr_dict.get("id", "")))

		if trauma != "":
			traumas_novos.append("%s (%s)" % [nome, trauma])

		var hp_max_val: int = int(g_ref.get("hp_max", 100))
		var res_pos: Dictionary = EstadoGuerreiro.avaliar_ferimento_e_cicatriz_pos_missao(g_ref, vida_final, hp_max_val)
		var fer_nome: String = String(res_pos.get("ferimento", "saudavel"))
		if fer_nome != "saudavel":
			ferimentos_rel.append("%s (%s, %dd)" % [nome, fer_nome, int(res_pos.get("dias_recuperacao", 0))])
		var cic_dict: Dictionary = res_pos.get("cicatriz", {}) as Dictionary
		if not cic_dict.is_empty():
			cicatrizes_novas.append("%s (%s)" % [nome, String(cic_dict.get("nome", ""))])

		CampaignState.aplicar_estado_pos_missao_guerreiro(gid, vida_final, int(g_ref["estresse"]), false, trauma)
		var res_xp: Dictionary = ProgressaoManager.conceder_xp(g_ref, xp_base)
		if bool(res_xp.get("subiu_nivel", false)):
			var aviso_esp: String = " [Ritual Espírito disponível!]" if bool(res_xp.get("precisa_ritual_espirito", false)) else ""
			evolucoes.append("%s -> Nv.%d%s" % [nome, int(res_xp.get("nivel_atual", 1)), aviso_esp])
		CampaignState.sincronizar_guerreiro(g_ref)

	# Descanso dos guerreiros que ficaram na Aldeia
	for g_ald: Dictionary in CampaignState.elenco:
		if not bool(g_ald.get("vivo", true)):
			continue
		var g_aid: String = String(g_ald.get("id", ""))
		if not ids_que_participaram.has(g_aid) and not esquadrao_ids_selecionados.has(g_aid):
			EstadoGuerreiro.processar_dia_descanso_aldeia(g_ald, true, true)
			var hp_m: int = int(g_ald.get("hp_max", 100))
			g_ald["hp"] = mini(hp_m, int(g_ald.get("hp", hp_m)) + int(roundf(float(hp_m) * 0.25)))
			g_ald["vida"] = int(g_ald["hp"])
			descansaram_aldeia.append(String(g_ald.get("nome", g_aid)))

	# Devolve consumiveis nao gastos
	var sobra_final: Dictionary = LoadoutManager.mochila_atual.duplicate(true)
	if not consumiveis_sobrando.is_empty():
		sobra_final = consumiveis_sobrando
	for item_id: String in sobra_final.keys():
		CampaignState.devolver_ao_inventario(String(item_id), int(sobra_final[item_id]))
	LoadoutManager.limpar_mochila()

	var ganho_mant: int = int(recompensas_coletadas.get("mantimentos", 0))
	var ganho_bot: int = int(recompensas_coletadas.get("botanica", 0))
	var ganho_esp: int = int(recompensas_coletadas.get("espolio_colonial", 0))
	var ganho_harm: int = int(recompensas_coletadas.get("harmonia", 0))
	var delta_col: int = 0
	var delta_fur: int = 0

	if desfecho == "vitoria":
		var base_rew: Dictionary = missao_atual.get("recompensas", {}) as Dictionary
		ganho_mant += int(base_rew.get("mantimentos", 3))
		ganho_bot += int(base_rew.get("botanica", base_rew.get("ervas", 3)))
		ganho_esp += int(base_rew.get("espolio_colonial", 2))
		ganho_harm += int(base_rew.get("harmonia", 8))

		var imp_rel: Dictionary = missao_atual.get("impacto_relogios", {}) as Dictionary
		delta_col = int(imp_rel.get("avanco_colonial", missao_atual.get("delta_colonial_vitoria", -1)))
		delta_fur = int(imp_rel.get("furia_da_mata", missao_atual.get("delta_furia_vitoria", 0)))

		var qtd_recrutas: int = int(base_rew.get("recrutas", 0))
		for _r: int in range(qtd_recrutas):
			CampaignState.adicionar_recursos(6, 0, 0, 6)
			CampaignState.recrutar_rito_passagem()

		CampaignState.marcar_missao_concluida(mission_id)
	elif desfecho == "recuo_tatico":
		CampaignState.registrar_progresso_parcial(mission_id, objetivos_feitos, 1)
		delta_col = 1
		delta_fur = 1
	else:
		CampaignState.registrar_progresso_parcial(mission_id, objetivos_feitos, 2)
		delta_col = 2
		delta_fur = 1

	CampaignState.adicionar_recursos(ganho_mant, ganho_bot, ganho_esp, ganho_harm)
	CampaignState.alterar_relogios(delta_col, delta_fur)
	CampaignState.avancar_dia(1)
	CampaignState.dilema_pendente_geoscape = true
	CampaignState.salvar_campanha()

	ultimo_relatorio = {
		"mission_id": mission_id,
		"titulo": String(missao_atual.get("titulo", "Travessia na Mata")),
		"desfecho": desfecho,
		"objetivos_feitos": objetivos_feitos.duplicate(),
		"baixas": baixas,
		"traumas": traumas_novos,
		"cicatrizes": cicatrizes_novas,
		"ferimentos": ferimentos_rel,
		"evolucoes": evolucoes,
		"descansaram_aldeia": descansaram_aldeia,
		"xp_ganho": xp_base,
		"ganhos": {
			"mantimentos": ganho_mant,
			"botanica": ganho_bot,
			"espolio_colonial": ganho_esp,
			"harmonia": ganho_harm,
		},
		"delta_colonial": delta_col,
		"delta_furia": delta_fur,
	}
	missao_finalizada.emit(ultimo_relatorio)
	get_tree().change_scene_to_file(RELATORIO_SCENE_PATH)


func retornar_para_aldeia() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	var cond_fim: String = NarrativaDB.verificar_condicao_fim_campanha()
	if cond_fim != "":
		CampaignState.desfecho_campanha = cond_fim
		var desfecho_path: String = "res://scenes/ui/tela_desfecho_campanha.tscn"
		if ResourceLoader.exists(desfecho_path):
			get_tree().change_scene_to_file(desfecho_path)
			return
	if ResourceLoader.exists(ALDEIA_SCENE_PATH):
		get_tree().change_scene_to_file(ALDEIA_SCENE_PATH)
	elif ResourceLoader.exists(GEOSCAPE_SCENE_PATH):
		get_tree().change_scene_to_file(GEOSCAPE_SCENE_PATH)
