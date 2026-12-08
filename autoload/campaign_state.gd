extends Node

signal state_changed()
signal resources_changed()
signal roster_changed()
signal research_changed()
signal alliances_changed()
signal mission_progress_updated(mission_id: String)
signal state_message(msg: String)

const SAVE_PATH: String = "user://sombra_da_mata_save.json"

const ITEM_ALIASES: Dictionary = {
	"cataplasma": "cataplasmas",
	"ervas_tocaia": "ervas_rituais",
	"flecha_incendiaria": "flechas_incendiarias",
	"dardo_curare": "dardos_curare",
	"ponta_aco": "pontas_aco",
}

const RETRATOS_CLASSE: Dictionary = {
	"lanceiro": "res://assets/sprites/portraits/retrato_lanceiro.png",
	"arqueiro": "res://assets/sprites/portraits/retrato_arqueiro.png",
	"curandeiro": "res://assets/sprites/portraits/retrato_curandeiro.png",
	"paje": "res://assets/sprites/portraits/retrato_paje.png",
	"batedor": "res://assets/sprites/portraits/retrato_batedor.png",
}

var dia_atual: int = 1
var estacao_atual: String = "chuva"
var limite_esquadrao: int = 4

# 4 Recursos da economia enxuta
var mantimentos: int = 24
var botanica: int = 18
var espolio_colonial: int = 8
var harmonia: int = 30
var recursos: Dictionary = {
	"mantimentos": 24,
	"botanica": 18,
	"espolio": 8,
	"espolio_colonial": 8,
	"harmonia": 30,
}

# 2 Relogios de pressao (0 a 10)
var avanco_colonial: int = 2
var furia_da_mata: int = 1

# Fluxo entre cenas e estado da campanha
var dilema_pendente_geoscape: bool = false
var desfecho_campanha: String = ""
var esquadrao_ativo_campanha: String = "A"
var modo_dev_desbloqueio: bool = false

# Pesquisas, aliancas e persistencia de missoes
var pesquisas: Dictionary = {}
var pesquisas_concluidas: Array[String] = []
var aliancas: Dictionary = {}
var aliancas_tribais: Dictionary = {
	"tribo_cachoeiras": false,
	"tribo_ilha": false,
	"tribo_sul": false,
	"tribo_norte": false,
}
var tribos_descobertas: Dictionary = {
	"tribo_cachoeiras": false,
	"tribo_ilha": false,
	"tribo_sul": false,
	"tribo_norte": false,
}
var missoes_concluidas: Array[String] = []
var progresso_missoes: Dictionary = {}

# Inventario da Aldeia (8 itens canonicos de itens_missao.json)
var inventario: Dictionary = {}

# Elenco de guerreiros (morte permanente)
var elenco: Array[Dictionary] = []


func _ready() -> void:
	if elenco.is_empty():
		iniciar_nova_campanha()


func normalizar_item_id(item_id: String) -> String:
	return String(ITEM_ALIASES.get(item_id, item_id))


func _sincronizar_dicionario_recursos() -> void:
	recursos["mantimentos"] = mantimentos
	recursos["botanica"] = botanica
	recursos["espolio"] = espolio_colonial
	recursos["espolio_colonial"] = espolio_colonial
	recursos["harmonia"] = harmonia


func sincronizar_guerreiro(g: Dictionary) -> void:
	EstadoGuerreiro.garantir_campos_clinicos(g)
	var classe_norm: String = String(g.get("classe", "lanceiro")).to_lower()
	classe_norm = classe_norm.replace("é", "e").replace("á", "a")
	g["classe"] = classe_norm
	if not g.has("espirito") or String(g.get("espirito", "")) == "":
		if String(g.get("espirito_guia", "")) != "":
			g["espirito"] = String(g["espirito_guia"])
	g["espirito_guia"] = String(g.get("espirito", ""))
	if String(g.get("retrato", "")) == "":
		g["retrato"] = String(RETRATOS_CLASSE.get(classe_norm, RETRATOS_CLASSE["lanceiro"]))

	var stats: Dictionary = ProgressaoManager.calcular_atributos_totais(g)
	var hp_calc: int = int(stats.get("hp_max", 100))
	g["hp_max"] = hp_calc
	g["vida_max"] = hp_calc
	var hp_val: int = int(g.get("hp", g.get("vida", hp_calc)))
	hp_val = clampi(hp_val, 0, hp_calc)
	g["hp"] = hp_val
	g["vida"] = hp_val
	if not g.has("esquadrao_campanha"):
		g["esquadrao_campanha"] = "A" if bool(g.get("ativo_esquadrao", false)) else "B"


func _sincronizar_esquadroes_tatica() -> void:
	var grupos: Dictionary = {"A": [], "B": [], "C": []}
	for g: Dictionary in elenco:
		if not bool(g.get("vivo", true)):
			continue
		var sg: String = String(g.get("esquadrao_campanha", "A"))
		if not grupos.has(sg):
			sg = "A"
		(grupos[sg] as Array).append(String(g.get("id", "")))

	var tatica: Node = get_node_or_null("/root/TaticaEsquadrao")
	if tatica != null:
		var esq_dict: Dictionary = tatica.get("esquadroes_campanha") as Dictionary
		for chave: String in ["A", "B", "C"]:
			if esq_dict.has(chave) and esq_dict[chave] is Dictionary:
				(esq_dict[chave] as Dictionary)["membros"] = (grupos[chave] as Array).duplicate()
		tatica.esquadroes_campanha_atualizados.emit()


func iniciar_nova_campanha() -> void:
	dia_atual = 1
	estacao_atual = "chuva"
	limite_esquadrao = 4
	mantimentos = 24
	botanica = 18
	espolio_colonial = 8
	harmonia = 30
	_sincronizar_dicionario_recursos()

	avanco_colonial = 2
	furia_da_mata = 1
	dilema_pendente_geoscape = false
	desfecho_campanha = ""
	esquadrao_ativo_campanha = "A"

	missoes_concluidas.clear()
	progresso_missoes.clear()

	inventario = {
		"cataplasmas": 3,
		"ervas_rituais": 2,
		"flechas_incendiarias": 2,
		"dardos_curare": 2,
		"iscas_sonoras": 2,
		"armadilhas_estaca": 1,
		"pontas_aco": 1,
		"tonico_estamina": 1,
	}

	pesquisas = {
		"bot_curare": {
			"ramo": "botanico",
			"nome": "Veneno Curare Paralisante",
			"custo_botanica": 6,
			"custo_espolio": 0,
			"custo_harmonia": 0,
			"concluida": false,
			"desc": "Dardos paralisam Couraceiros e ignoram armadura."
		},
		"bot_fumaca": {
			"ramo": "botanico",
			"nome": "Fumaça Alucinógena",
			"custo_botanica": 8,
			"custo_espolio": 0,
			"custo_harmonia": 6,
			"concluida": false,
			"desc": "Desorienta Cães de Caça e reduz detecção na mata."
		},
		"con_pontas_aco": {
			"ramo": "contra_colonial",
			"nome": "Pontas de Aço Saqueado",
			"custo_botanica": 0,
			"custo_espolio": 5,
			"custo_harmonia": 0,
			"concluida": false,
			"desc": "+35% dano perfurante contra Couraceiros portugueses."
		},
		"con_lama_polvora": {
			"ramo": "contra_colonial",
			"nome": "Tática da Pólvora Úmida",
			"custo_botanica": 4,
			"custo_espolio": 4,
			"custo_harmonia": 0,
			"concluida": false,
			"desc": "Aumenta chance de falha de arcabuzes inimigos na chuva."
		},
		"anc_canto_boitata": {
			"ramo": "ancestral",
			"nome": "Canto de Contenção do Boitatá",
			"custo_botanica": 0,
			"custo_espolio": 0,
			"custo_harmonia": 10,
			"concluida": false,
			"desc": "Pajé repele o Boitatá e reduz dano de fogo em 40%."
		},
		"anc_rastro_curupira": {
			"ramo": "ancestral",
			"nome": "Pintura contra Ilusão do Curupira",
			"custo_botanica": 4,
			"custo_espolio": 0,
			"custo_harmonia": 10,
			"concluida": false,
			"desc": "Revela pegadas falsas e armadilhas do Curupira."
		},
	}
	pesquisas_concluidas.clear()

	aliancas = {
		"tribo_cachoeiras": {
			"nome": "Povo das Cachoeiras",
			"status": "Neutra",
			"bonus": "+Resistência a venenos e recrutas Flecheiros",
			"custo_harmonia": 12
		},
		"tribo_ilha": {
			"nome": "Povo da Ilha",
			"status": "Neutra",
			"bonus": "+4 Mantimentos por ciclo e extração rápida por canoa",
			"custo_harmonia": 12
		},
		"tribo_sul": {
			"nome": "Povo do Litoral Sul",
			"status": "Neutra",
			"bonus": "Alerta antecipado de Caravelas e reforços Guarinis",
			"custo_harmonia": 15
		},
		"tribo_norte": {
			"nome": "Povo do Norte",
			"status": "Neutra",
			"bonus": "+Bônus de armadilhas e recrutas Mateiros",
			"custo_harmonia": 15
		},
	}
	aliancas_tribais = {
		"tribo_cachoeiras": false,
		"tribo_ilha": false,
		"tribo_sul": false,
		"tribo_norte": false,
	}
	tribos_descobertas = {
		"tribo_cachoeiras": false,
		"tribo_ilha": false,
		"tribo_sul": false,
		"tribo_norte": false,
	}

	elenco = [
		{
			"id": "g_lanceiro_01",
			"nome": "Kauã",
			"classe": "lanceiro",
			"espirito": "jiboia",
			"nivel": 2,
			"xp": 100,
			"hp": 140,
			"estresse": 10,
			"fadiga": 0,
			"ativo_esquadrao": true,
			"esquadrao_campanha": "A",
			"vivo": true,
			"retrato": RETRATOS_CLASSE["lanceiro"],
		},
		{
			"id": "g_arqueiro_01",
			"nome": "Jaci",
			"classe": "arqueiro",
			"espirito": "harpia",
			"nivel": 2,
			"xp": 100,
			"hp": 100,
			"estresse": 12,
			"fadiga": 0,
			"ativo_esquadrao": true,
			"esquadrao_campanha": "A",
			"vivo": true,
			"retrato": RETRATOS_CLASSE["arqueiro"],
		},
		{
			"id": "g_curandeiro_01",
			"nome": "Iara",
			"classe": "curandeiro",
			"espirito": "onca_pintada",
			"nivel": 1,
			"xp": 40,
			"hp": 95,
			"estresse": 8,
			"fadiga": 0,
			"ativo_esquadrao": true,
			"esquadrao_campanha": "A",
			"vivo": true,
			"retrato": RETRATOS_CLASSE["curandeiro"],
		},
		{
			"id": "g_paje_01",
			"nome": "Aruã",
			"classe": "paje",
			"espirito": "tatu_canastra",
			"nivel": 2,
			"xp": 110,
			"hp": 100,
			"estresse": 20,
			"fadiga": 0,
			"ativo_esquadrao": true,
			"esquadrao_campanha": "A",
			"vivo": true,
			"retrato": RETRATOS_CLASSE["paje"],
		},
		{
			"id": "g_batedor_01",
			"nome": "Raoni",
			"classe": "batedor",
			"espirito": "lobo_guara",
			"nivel": 2,
			"xp": 100,
			"hp": 112,
			"estresse": 5,
			"fadiga": 0,
			"ativo_esquadrao": false,
			"esquadrao_campanha": "B",
			"vivo": true,
			"retrato": RETRATOS_CLASSE["batedor"],
		},
	]
	for g: Dictionary in elenco:
		sincronizar_guerreiro(g)
	_sincronizar_esquadroes_tatica()

	state_changed.emit()
	resources_changed.emit()
	roster_changed.emit()
	research_changed.emit()
	alliances_changed.emit()


func reset_new_campaign() -> void:
	iniciar_nova_campanha()


func obter_guerreiros_vivos() -> Array[Dictionary]:
	var vivos: Array[Dictionary] = []
	for g: Dictionary in elenco:
		if bool(g.get("vivo", true)):
			vivos.append(g)
	return vivos


func obter_guerreiro_por_id(guerreiro_id: String) -> Dictionary:
	for g: Dictionary in elenco:
		if String(g.get("id", "")) == guerreiro_id:
			return g
	return {}


func tem_recursos(custo_mant: int, custo_bot: int, custo_esp: int, custo_harm: int) -> bool:
	return mantimentos >= custo_mant and botanica >= custo_bot and espolio_colonial >= custo_esp and harmonia >= custo_harm


func gastar_recursos(custo_mant: int, custo_bot: int, custo_esp: int, custo_harm: int) -> bool:
	if not tem_recursos(custo_mant, custo_bot, custo_esp, custo_harm):
		state_message.emit("Recursos insuficientes para esta ação.")
		return false
	mantimentos -= custo_mant
	botanica -= custo_bot
	espolio_colonial -= custo_esp
	harmonia -= custo_harm
	_sincronizar_dicionario_recursos()
	state_changed.emit()
	resources_changed.emit()
	return true


func can_afford(cost: Dictionary) -> bool:
	var m: int = int(cost.get("mantimentos", 0))
	var b: int = int(cost.get("botanica", 0))
	var e: int = int(cost.get("espolio_colonial", cost.get("espolio", 0)))
	var h: int = int(cost.get("harmonia", 0))
	return tem_recursos(m, b, e, h)


func spend(cost: Dictionary) -> bool:
	var m: int = int(cost.get("mantimentos", 0))
	var b: int = int(cost.get("botanica", 0))
	var e: int = int(cost.get("espolio_colonial", cost.get("espolio", 0)))
	var h: int = int(cost.get("harmonia", 0))
	return gastar_recursos(m, b, e, h)


func adicionar_recursos(delta_mant: int, delta_bot: int, delta_esp: int, delta_harm: int) -> void:
	mantimentos = maxi(0, mantimentos + delta_mant)
	botanica = maxi(0, botanica + delta_bot)
	espolio_colonial = maxi(0, espolio_colonial + delta_esp)
	harmonia = maxi(0, harmonia + delta_harm)
	_sincronizar_dicionario_recursos()
	state_changed.emit()
	resources_changed.emit()


func alterar_relogios(delta_colonial: int, delta_furia: int) -> void:
	avanco_colonial = clampi(avanco_colonial + delta_colonial, 0, 10)
	furia_da_mata = clampi(furia_da_mata + delta_furia, 0, 10)
	state_changed.emit()
	resources_changed.emit()


func avancar_dia(dias: int = 1) -> void:
	dia_atual += maxi(1, dias)
	if ((dia_atual - 1) / 7) % 2 == 0:
		estacao_atual = "chuva"
	else:
		estacao_atual = "seca"
	state_changed.emit()
	resources_changed.emit()


func descansar_dia_aldeia() -> void:
	for g: Dictionary in elenco:
		if bool(g.get("vivo", true)):
			EstadoGuerreiro.processar_dia_descanso_aldeia(g, true, true)
			var hp_max_val: int = int(g.get("hp_max", 100))
			var cura_hp: int = int(roundf(float(hp_max_val) * 0.25))
			g["hp"] = mini(hp_max_val, int(g.get("hp", hp_max_val)) + cura_hp)
			g["vida"] = int(g["hp"])
	avancar_dia(1)
	if bool(aliancas_tribais.get("tribo_ilha", false)):
		adicionar_recursos(2, 0, 0, 0)
	roster_changed.emit()
	state_message.emit("Dia %d: Guerreiros descansaram na Aldeia (Cansaço, ferimentos e Abalo Espiritual reduzidos)." % dia_atual)


func has_any_trauma() -> bool:
	for g: Dictionary in elenco:
		if not bool(g.get("vivo", true)):
			continue
		var tr_arr: Array = g.get("traumas", []) as Array
		if not tr_arr.is_empty() or int(g.get("estresse", 0)) >= 45:
			return true
	return false


func has_any_wounded() -> bool:
	for g: Dictionary in elenco:
		if not bool(g.get("vivo", true)):
			continue
		if int(g.get("hp", 100)) < int(g.get("hp_max", 100)) or String(g.get("ferimento", "saudavel")) != "saudavel":
			return true
	return false


func registrar_progresso_parcial(mission_id: String, objetivos_feitos: Array[String], reforco_extra: int = 1) -> void:
	var atual: Dictionary = progresso_missoes.get(mission_id, {
		"objetivos_feitos": [],
		"nivel_reforco": 0,
		"visitas": 0
	})
	var feitos: Array[String] = []
	for obj_existente: Variant in (atual.get("objetivos_feitos", []) as Array):
		var s: String = String(obj_existente)
		if not feitos.has(s):
			feitos.append(s)
	for novo_obj: String in objetivos_feitos:
		if not feitos.has(novo_obj):
			feitos.append(novo_obj)

	atual["objetivos_feitos"] = feitos
	atual["nivel_reforco"] = int(atual.get("nivel_reforco", 0)) + reforco_extra
	atual["visitas"] = int(atual.get("visitas", 0)) + 1
	progresso_missoes[mission_id] = atual
	mission_progress_updated.emit(mission_id)
	state_changed.emit()


func estrutura_desbloqueada(zone_id: String) -> bool:
	if modo_dev_desbloqueio:
		return true
	var concluidas: int = missoes_concluidas.size()
	match zone_id:
		"conselho", "canoa":
			return true
		"ervas", "oficina":
			return concluidas >= 1
		"paje":
			return concluidas >= 2
		"treino":
			return concluidas >= 3
	return true


func relogio_furia_visivel() -> bool:
	return modo_dev_desbloqueio or estrutura_desbloqueada("paje")


func desbloquear_tribo_por_missao(mission_id: String) -> String:
	var tribo_id: String = ""
	if mission_id == "m02_alianca_cachoeiras":
		tribo_id = "tribo_cachoeiras"
	elif mission_id == "m05_ponte_ilha":
		tribo_id = "tribo_ilha"
	elif mission_id == "m08_defesa_litoral_sul":
		tribo_id = "tribo_sul"
	elif mission_id == "m10_bloqueio_bandeira_norte" or mission_id == "m11_resgate_gaiolas":
		tribo_id = "tribo_norte"

	if tribo_id != "" and not bool(tribos_descobertas.get(tribo_id, false)):
		tribos_descobertas[tribo_id] = true
		alliances_changed.emit()
		var nome_t: String = UIThemeManager.nome_tribo(tribo_id)
		state_message.emit("%s respondeu ao chamado e agora pode firmar aliança na Fogueira do Conselho!" % nome_t)
		return tribo_id
	return ""


func marcar_missao_concluida(mission_id: String) -> void:
	if mission_id != "" and not missoes_concluidas.has(mission_id):
		missoes_concluidas.append(mission_id)
	progresso_missoes.erase(mission_id)
	desbloquear_tribo_por_missao(mission_id)
	mission_progress_updated.emit(mission_id)
	state_changed.emit()


func obter_progresso_missao(mission_id: String) -> Dictionary:
	var dados: Variant = progresso_missoes.get(mission_id, {})
	if dados is Dictionary:
		return dados as Dictionary
	return {}


func obter_objetivos_feitos(mission_id: String) -> Array:
	var prog: Dictionary = obter_progresso_missao(mission_id)
	var objs: Variant = prog.get("objetivos_feitos", [])
	if objs is Array:
		return (objs as Array).duplicate()
	return []


func consumir_do_inventario(item_id: String, qtd: int) -> bool:
	var canon: String = normalizar_item_id(item_id)
	var disponivel: int = int(inventario.get(canon, 0))
	if disponivel < qtd:
		return false
	inventario[canon] = disponivel - qtd
	state_changed.emit()
	resources_changed.emit()
	return true


func devolver_ao_inventario(item_id: String, qtd: int) -> void:
	if qtd <= 0:
		return
	var canon: String = normalizar_item_id(item_id)
	var disponivel: int = int(inventario.get(canon, 0))
	inventario[canon] = disponivel + qtd
	state_changed.emit()
	resources_changed.emit()


func purificar_guerreiro(idx: int) -> bool:
	if idx < 0 or idx >= elenco.size():
		return false
	var g: Dictionary = elenco[idx]
	var traumas_arr: Array = g.get("traumas", []) as Array
	var est: int = int(g.get("estresse", 0))
	if traumas_arr.is_empty() and est <= 0:
		state_message.emit("%s já está em equilíbrio espiritual." % String(g.get("nome", "")))
		return false
	if not gastar_recursos(0, 0, 0, 6):
		return false
	var removido: String = EstadoGuerreiro.purificar_trauma_oca_paje(g)
	g["trauma"] = "" if (g.get("traumas", []) as Array).is_empty() else String((g.get("traumas", []) as Array)[0])
	roster_changed.emit()
	if removido != "":
		state_message.emit("Ritual da Oca do Pajé: trauma '%s' purificado em %s!" % [removido, String(g.get("nome", ""))])
	else:
		state_message.emit("Ritual concluído: %s recuperou equilíbrio espiritual." % String(g.get("nome", "")))
	return true


func purificar_trauma(guerreiro_idx: int) -> bool:
	return purificar_guerreiro(guerreiro_idx)


func vincular_espirito(idx: int, novo_espirito_id: String) -> bool:
	if idx < 0 or idx >= elenco.size():
		return false
	var g: Dictionary = elenco[idx]
	if int(g.get("nivel", 1)) < ProgressaoManager.nivel_ritual_espirito:
		state_message.emit("%s precisa atingir Nível %d para novo vínculo espiritual." % [String(g.get("nome", "")), ProgressaoManager.nivel_ritual_espirito])
		return false
	if not gastar_recursos(0, 0, 0, 8):
		return false
	if not ProgressaoManager.vincular_espirito_guia(g, novo_espirito_id):
		adicionar_recursos(0, 0, 0, 8)
		return false
	sincronizar_guerreiro(g)
	roster_changed.emit()
	var esp_info: Dictionary = ProgressaoManager.espiritos.get(novo_espirito_id, {}) as Dictionary
	state_message.emit("%s agora caminha sob o Espírito-Guia: %s." % [String(g.get("nome", "")), String(esp_info.get("nome", novo_espirito_id))])
	return true


func curar_guerreiro(idx: int) -> bool:
	if idx < 0 or idx >= elenco.size():
		return false
	var g: Dictionary = elenco[idx]
	var hp_val: int = int(g.get("hp", 0))
	var hp_max_val: int = int(g.get("hp_max", 100))
	if hp_val >= hp_max_val and String(g.get("ferimento", "saudavel")) == "saudavel":
		state_message.emit("%s já está com saúde plena." % String(g.get("nome", "")))
		return false
	if not gastar_recursos(0, 3, 0, 0):
		return false
	g["hp"] = hp_max_val
	g["vida"] = hp_max_val
	g["ferimento"] = "saudavel"
	g["dias_recuperacao"] = 0
	g["hemorragia"] = false
	roster_changed.emit()
	state_message.emit("Cataplasma aplicado: %s curado completamente." % String(g.get("nome", "")))
	return true


func fabricar_item(item_id: String, nome_item: String, custo: Dictionary) -> bool:
	if not spend(custo):
		return false
	var canon: String = normalizar_item_id(item_id)
	inventario[canon] = int(inventario.get(canon, 0)) + 1
	state_changed.emit()
	resources_changed.emit()
	state_message.emit("Fabricado +1 %s (Estoque: %d)." % [nome_item, int(inventario[canon])])
	return true


func pesquisar(pesquisa_id: String) -> bool:
	if not pesquisas.has(pesquisa_id):
		return false
	var p: Dictionary = pesquisas[pesquisa_id] as Dictionary
	if bool(p.get("concluida", false)):
		return false
	var c_bot: int = int(p.get("custo_botanica", 0))
	var c_esp: int = int(p.get("custo_espolio", 0))
	var c_harm: int = int(p.get("custo_harmonia", 0))
	if not gastar_recursos(0, c_bot, c_esp, c_harm):
		return false
	p["concluida"] = true
	if not pesquisas_concluidas.has(pesquisa_id):
		pesquisas_concluidas.append(pesquisa_id)
	research_changed.emit()
	state_changed.emit()
	state_message.emit("Pesquisa concluída: %s!" % String(p.get("nome", "")))
	return true


func selar_alianca(tribo_id: String) -> bool:
	if not aliancas.has(tribo_id):
		return false
	var a: Dictionary = aliancas[tribo_id] as Dictionary
	if String(a.get("status", "")) == "Aliada":
		return false
	if not gastar_recursos(0, 0, 0, int(a.get("custo_harmonia", 12))):
		return false
	a["status"] = "Aliada"
	aliancas_tribais[tribo_id] = true
	alliances_changed.emit()
	state_changed.emit()
	state_message.emit("Aliança selada com %s!" % String(a.get("nome", "")))
	return true


func expandir_esquadrao() -> bool:
	if limite_esquadrao >= 5:
		state_message.emit("Bando já está na capacidade máxima (5 guerreiros).")
		return false
	if not gastar_recursos(8, 0, 0, 12):
		return false
	limite_esquadrao = 5
	state_changed.emit()
	resources_changed.emit()
	state_message.emit("Conselho aprovado! Capacidade da Travessia aumentada para 5 guerreiros.")
	return true


func recrutar_rito_passagem(classe_forcada: String = "") -> bool:
	if not gastar_recursos(6, 0, 0, 6):
		return false
	var nomes_pool: Array[String] = ["Aruanã", "Iracema", "Tupã", "Yara", "Ubirajara", "Moema", "Tainá", "Cauê"]
	var classes_pool: Array[String] = ["lanceiro", "arqueiro", "curandeiro", "paje", "batedor"]
	var idx_n: int = elenco.size() % nomes_pool.size()
	var idx_c: int = elenco.size() % classes_pool.size()
	var cls_escolhida: String = classe_forcada if classe_forcada in classes_pool else classes_pool[idx_c]
	var novo: Dictionary = {
		"id": "g_recruta_%d" % (elenco.size() + 1),
		"nome": nomes_pool[idx_n],
		"classe": cls_escolhida,
		"espirito": "",
		"nivel": 1,
		"xp": 0,
		"hp": 95,
		"estresse": 0,
		"fadiga": 0,
		"ativo_esquadrao": false,
		"esquadrao_campanha": "B",
		"vivo": true,
		"retrato": String(RETRATOS_CLASSE.get(cls_escolhida, RETRATOS_CLASSE["lanceiro"])),
	}
	sincronizar_guerreiro(novo)
	elenco.append(novo)
	_sincronizar_esquadroes_tatica()
	roster_changed.emit()
	state_message.emit("Rito de Consagração: %s (%s) juntou-se à aldeia!" % [String(novo["nome"]), UIThemeManager.nome_classe(cls_escolhida)])
	return true


func recrutar_novato(nome: String, classe: String) -> bool:
	var ok: bool = recrutar_rito_passagem(classe.to_lower())
	if ok and not elenco.is_empty():
		elenco[elenco.size() - 1]["nome"] = nome
		roster_changed.emit()
	return ok


func alternar_ativo_esquadrao(idx: int) -> void:
	if idx < 0 or idx >= elenco.size():
		return
	var g: Dictionary = elenco[idx]
	if bool(g.get("ativo_esquadrao", false)):
		g["ativo_esquadrao"] = false
	else:
		var count_ativos: int = 0
		for item: Dictionary in elenco:
			if bool(item.get("ativo_esquadrao", false)) and bool(item.get("vivo", true)):
				count_ativos += 1
		if count_ativos >= limite_esquadrao:
			state_message.emit("Bando cheio (%d/%d). Coloque alguém na reserva antes." % [count_ativos, limite_esquadrao])
			return
		g["ativo_esquadrao"] = true
	roster_changed.emit()


func mover_guerreiro_esquadrao(guerreiro_id: String, chave_esq: String) -> bool:
	var g: Dictionary = obter_guerreiro_por_id(guerreiro_id)
	if g.is_empty():
		return false
	if not (chave_esq in ["A", "B", "C"]):
		return false
	var ok: bool = TaticaEsquadrao.mover_guerreiro_esquadrao_campanha(guerreiro_id, chave_esq)
	if ok:
		g["esquadrao_campanha"] = chave_esq
		g["ativo_esquadrao"] = (chave_esq == esquadrao_ativo_campanha)
		roster_changed.emit()
		state_message.emit("%s alocado ao %s." % [String(g.get("nome", "")), UIThemeManager.nome_bando(chave_esq)])
	else:
		state_message.emit("%s já está cheio (máximo 5)." % UIThemeManager.nome_bando(chave_esq))
	return ok


func definir_esquadrao_ativo(chave_esq: String) -> void:
	if not (chave_esq in ["A", "B", "C"]):
		return
	esquadrao_ativo_campanha = chave_esq
	var selecionados: int = 0
	for g: Dictionary in elenco:
		var pertence: bool = bool(g.get("vivo", true)) and String(g.get("esquadrao_campanha", "A")) == chave_esq and selecionados < limite_esquadrao
		g["ativo_esquadrao"] = pertence
		if pertence:
			selecionados += 1
	roster_changed.emit()
	state_message.emit("%s selecionado como ativo para a próxima Travessia." % UIThemeManager.nome_bando(chave_esq))


func aplicar_estado_pos_missao_guerreiro(guerreiro_id: String, vida_final: int, estresse_final: int, morreu: bool, novo_trauma: String = "") -> void:
	for g: Dictionary in elenco:
		if String(g.get("id", "")) == guerreiro_id:
			if morreu or vida_final <= 0:
				g["hp"] = 0
				g["vida"] = 0
				g["vivo"] = false
				g["ativo_esquadrao"] = false
			else:
				var hp_max_val: int = int(g.get("hp_max", 100))
				var clamped_hp: int = clampi(vida_final, 1, hp_max_val)
				g["hp"] = clamped_hp
				g["vida"] = clamped_hp
				g["estresse"] = clampi(estresse_final, 0, 100)
				if novo_trauma != "":
					var tr: Array = g.get("traumas", []) as Array
					if not tr.has(novo_trauma):
						tr.append(novo_trauma)
					g["traumas"] = tr
					g["trauma"] = novo_trauma
			break
	roster_changed.emit()


func existe_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func has_save_file() -> bool:
	return existe_save()


func salvar_campanha() -> bool:
	var payload: Dictionary = {
		"dia_atual": dia_atual,
		"estacao_atual": estacao_atual,
		"limite_esquadrao": limite_esquadrao,
		"mantimentos": mantimentos,
		"botanica": botanica,
		"espolio_colonial": espolio_colonial,
		"harmonia": harmonia,
		"avanco_colonial": avanco_colonial,
		"furia_da_mata": furia_da_mata,
		"dilema_pendente_geoscape": dilema_pendente_geoscape,
		"desfecho_campanha": desfecho_campanha,
		"esquadrao_ativo_campanha": esquadrao_ativo_campanha,
		"pesquisas": pesquisas,
		"pesquisas_concluidas": pesquisas_concluidas,
		"aliancas": aliancas,
		"aliancas_tribais": aliancas_tribais,
		"tribos_descobertas": tribos_descobertas,
		"missoes_concluidas": missoes_concluidas,
		"progresso_missoes": progresso_missoes,
		"inventario": inventario,
		"elenco": elenco,
	}
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
	state_message.emit("Campanha salva com sucesso (Dia %d)." % dia_atual)
	return true


func save_campaign() -> bool:
	return salvar_campanha()


func carregar_campanha() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var raw: String = FileAccess.get_file_as_string(SAVE_PATH)
	var parsed: Variant = JSON.parse_string(raw)
	if not (parsed is Dictionary):
		return false
	var d: Dictionary = parsed as Dictionary
	dia_atual = int(d.get("dia_atual", 1))
	estacao_atual = String(d.get("estacao_atual", "chuva"))
	limite_esquadrao = int(d.get("limite_esquadrao", 4))
	mantimentos = int(d.get("mantimentos", 24))
	botanica = int(d.get("botanica", 18))
	espolio_colonial = int(d.get("espolio_colonial", 8))
	harmonia = int(d.get("harmonia", 30))
	_sincronizar_dicionario_recursos()

	avanco_colonial = clampi(int(d.get("avanco_colonial", 2)), 0, 10)
	furia_da_mata = clampi(int(d.get("furia_da_mata", 1)), 0, 10)
	dilema_pendente_geoscape = bool(d.get("dilema_pendente_geoscape", false))
	desfecho_campanha = String(d.get("desfecho_campanha", ""))
	esquadrao_ativo_campanha = String(d.get("esquadrao_ativo_campanha", "A"))

	if d.get("pesquisas") is Dictionary:
		pesquisas = d["pesquisas"] as Dictionary
	pesquisas_concluidas.clear()
	for p: Variant in (d.get("pesquisas_concluidas", []) as Array):
		pesquisas_concluidas.append(String(p))

	if d.get("aliancas") is Dictionary:
		aliancas = d["aliancas"] as Dictionary
	if d.get("aliancas_tribais") is Dictionary:
		aliancas_tribais = d["aliancas_tribais"] as Dictionary
	if d.get("tribos_descobertas") is Dictionary:
		tribos_descobertas = d["tribos_descobertas"] as Dictionary
	else:
		tribos_descobertas = {
			"tribo_cachoeiras": false,
			"tribo_ilha": false,
			"tribo_sul": false,
			"tribo_norte": false,
		}

	missoes_concluidas.clear()
	for m: Variant in (d.get("missoes_concluidas", []) as Array):
		missoes_concluidas.append(String(m))

	if d.get("progresso_missoes") is Dictionary:
		progresso_missoes = d["progresso_missoes"] as Dictionary
	if d.get("inventario") is Dictionary:
		inventario = d["inventario"] as Dictionary

	elenco.clear()
	for item: Variant in (d.get("elenco", []) as Array):
		if item is Dictionary:
			var g: Dictionary = item as Dictionary
			sincronizar_guerreiro(g)
			elenco.append(g)

	_sincronizar_esquadroes_tatica()
	state_changed.emit()
	resources_changed.emit()
	roster_changed.emit()
	research_changed.emit()
	alliances_changed.emit()
	return true


func load_campaign() -> bool:
	return carregar_campanha()
