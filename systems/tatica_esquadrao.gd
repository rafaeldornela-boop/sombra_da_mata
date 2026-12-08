extends Node

signal postura_alterada(nova_postura: String, subgrupo: String)
signal modo_controle_alterado(novo_modo: String)
signal alvo_foco_definido(alvo_id: String)
signal esquadroes_campanha_atualizados()

const POSTURA_AGRESSIVO: String = "AGRESSIVO"
const POSTURA_DEFENSIVO: String = "DEFENSIVO"
const POSTURA_FURTIVO: String = "FURTIVO_SEGURAR_FOGO"
const POSTURA_FOCO: String = "FOCO_DE_FOGO"

const MODO_COESO: String = "COESO"
const MODO_SUBGRUPOS: String = "SUBGRUPOS_AB"
const MODO_INDIVIDUAL: String = "INDIVIDUAL"

const CONFIG_POSTURAS: Dictionary = {
	"AGRESSIVO": {
		"nome": "Agressivo (Fogo Livre)",
		"atira_automatico": true,
		"persegue_inimigo": true,
		"quebra_ocultacao": true,
		"mult_alcance_engajamento": 1.15,
		"bonus_defesa": -0.08,
		"bonus_dano": 0.12,
		"desc": "Ataca qualquer ameaça no alcance, avança para encurtar distância e prioriza abate rápido."
	},
	"DEFENSIVO": {
		"nome": "Defensivo (Manter Formação)",
		"atira_automatico": true,
		"persegue_inimigo": false,
		"quebra_ocultacao": false,
		"mult_alcance_engajamento": 0.90,
		"bonus_defesa": 0.20,
		"bonus_dano": 0.0,
		"desc": "Mantém cobertura e formação cerrada. Só revida quem entra no perímetro seguro."
	},
	"FURTIVO_SEGURAR_FOGO": {
		"nome": "Furtivo (Segurar Fogo)",
		"atira_automatico": false,
		"persegue_inimigo": false,
		"quebra_ocultacao": false,
		"mult_alcance_engajamento": 0.0,
		"bonus_defesa": 0.10,
		"bonus_dano": 0.0,
		"desc": "Não dispara sem ordem explícita. Ideal para atravessar patrulhas na Mata Densa e armar Fogo Cruzado."
	},
	"FOCO_DE_FOGO": {
		"nome": "Foco de Fogo (Alvo Marcado)",
		"atira_automatico": true,
		"persegue_inimigo": false,
		"quebra_ocultacao": true,
		"mult_alcance_engajamento": 1.10,
		"bonus_defesa": 0.0,
		"bonus_dano": 0.15,
		"desc": "Todos os guerreiros concentram ataques à distância e habilidades no alvo prioritário marcado."
	}
}

# Controle em missao (divisao em subgrupos A / B ou individual)
var modo_controle: String = MODO_COESO
var postura_grupo_a: String = POSTURA_DEFENSIVO
var postura_grupo_b: String = POSTURA_FURTIVO
var subgrupo_ativo: String = "A"
var guerreiro_selecionado_id: String = ""
var alvo_foco_id: String = ""

# Mapa guerreiro_id -> "A" ou "B" durante incursao
var mapa_subgrupos_missao: Dictionary = {}

# Divisao na Campanha (Esquadroes A, B e C para rodizio de fadiga e missoes paralelas)
var esquadroes_campanha: Dictionary = {
	"A": {"nome": "Esquadrão Onça (Principal)", "membros": ["g1", "g2", "g3", "g4"], "missao_alocada": ""},
	"B": {"nome": "Esquadrão Harpia (Reserva)", "membros": [], "missao_alocada": ""},
	"C": {"nome": "Esquadrão Jiboia (Batedores)", "membros": [], "missao_alocada": ""}
}


var _alterando_modo: bool = false


func definir_postura(nova_postura: String, subgrupo: String = "TODOS") -> void:
	if not CONFIG_POSTURAS.has(nova_postura):
		return
	if subgrupo == "TODOS":
		postura_grupo_a = nova_postura
		postura_grupo_b = nova_postura
	elif subgrupo == "B":
		postura_grupo_b = nova_postura
	else:
		postura_grupo_a = nova_postura
	postura_alterada.emit(nova_postura, subgrupo)


func obter_postura_do_guerreiro(guerreiro_id: String) -> String:
	if modo_controle == MODO_COESO:
		return postura_grupo_a
	var sg: String = String(mapa_subgrupos_missao.get(guerreiro_id, "A"))
	return postura_grupo_b if sg == "B" else postura_grupo_a


func obter_postura_ativa() -> String:
	if modo_controle == MODO_COESO:
		return postura_grupo_a
	if modo_controle == MODO_INDIVIDUAL:
		return obter_postura_do_guerreiro(guerreiro_selecionado_id)
	return postura_grupo_b if subgrupo_ativo == "B" else postura_grupo_a


func obter_subgrupo_alvo_atual() -> String:
	if modo_controle == MODO_COESO:
		return "TODOS"
	if modo_controle == MODO_INDIVIDUAL:
		return String(mapa_subgrupos_missao.get(guerreiro_selecionado_id, "A"))
	return "B" if subgrupo_ativo == "B" else "A"


func guerreiro_esta_furtivo(guerreiro_id: String) -> bool:
	return obter_postura_do_guerreiro(guerreiro_id) == POSTURA_FURTIVO


func obter_config_postura(postura_id: String) -> Dictionary:
	if CONFIG_POSTURAS.has(postura_id):
		return (CONFIG_POSTURAS[postura_id] as Dictionary).duplicate(true)
	return (CONFIG_POSTURAS[POSTURA_DEFENSIVO] as Dictionary).duplicate(true)


func definir_modo_controle(novo_modo: String) -> void:
	if not (novo_modo in [MODO_COESO, MODO_SUBGRUPOS, MODO_INDIVIDUAL]):
		return
	if _alterando_modo or modo_controle == novo_modo:
		return
	_alterando_modo = true
	modo_controle = novo_modo
	modo_controle_alterado.emit(modo_controle)
	_alterando_modo = false


func atribuir_subgrupo_missao(guerreiro_id: String, subgrupo: String) -> void:
	var sg: String = "B" if subgrupo == "B" else "A"
	mapa_subgrupos_missao[guerreiro_id] = sg


func atribuir_subgrupos_padrao(ids_guerreiros: Array[String]) -> void:
	mapa_subgrupos_missao.clear()
	var metade: int = maxi(1, int(ceilf(float(ids_guerreiros.size()) / 2.0)))
	for i: int in range(ids_guerreiros.size()):
		mapa_subgrupos_missao[ids_guerreiros[i]] = "A" if i < metade else "B"


func dividir_esquadrao_meio_a_meio(ids_guerreiros: Array[String]) -> void:
	atribuir_subgrupos_padrao(ids_guerreiros)
	if modo_controle != MODO_SUBGRUPOS:
		definir_modo_controle(MODO_SUBGRUPOS)


func guerreiro_recebe_ordem_atual(guerreiro_id: String) -> bool:
	if modo_controle == MODO_COESO:
		return true
	if modo_controle == MODO_INDIVIDUAL:
		return guerreiro_id == guerreiro_selecionado_id
	var sg: String = String(mapa_subgrupos_missao.get(guerreiro_id, "A"))
	return sg == subgrupo_ativo


func definir_alvo_foco(novo_alvo_id: String) -> void:
	alvo_foco_id = novo_alvo_id
	if alvo_foco_id != "":
		definir_postura(POSTURA_FOCO, subgrupo_ativo if modo_controle == MODO_SUBGRUPOS else "TODOS")
	alvo_foco_definido.emit(alvo_foco_id)


# --- DIVISAO DE GRUPOS NA CAMPANHA (A / B / C) ---

func mover_guerreiro_esquadrao_campanha(guerreiro_id: String, destino_chave: String) -> bool:
	if not esquadroes_campanha.has(destino_chave):
		return false
	for k_var: Variant in esquadroes_campanha.keys():
		var k: String = String(k_var)
		var sq: Dictionary = esquadroes_campanha[k] as Dictionary
		var membros: Array = sq.get("membros", []) as Array
		membros.erase(guerreiro_id)
		sq["membros"] = membros
	var dest: Dictionary = esquadroes_campanha[destino_chave] as Dictionary
	var lista: Array = dest.get("membros", []) as Array
	if lista.size() >= 5:
		return false
	lista.append(guerreiro_id)
	dest["membros"] = lista
	esquadroes_campanha_atualizados.emit()
	return true


func alocar_esquadrao_em_missao(chave_esq: String, mission_id: String) -> bool:
	if not esquadroes_campanha.has(chave_esq):
		return false
	var sq: Dictionary = esquadroes_campanha[chave_esq] as Dictionary
	var membros: Array = sq.get("membros", []) as Array
	if membros.is_empty():
		return false
	sq["missao_alocada"] = mission_id
	esquadroes_campanha_atualizados.emit()
	return true


func liberar_esquadrao_apos_missao(chave_esq: String) -> void:
	if not esquadroes_campanha.has(chave_esq):
		return
	var sq: Dictionary = esquadroes_campanha[chave_esq] as Dictionary
	sq["missao_alocada"] = ""
	esquadroes_campanha_atualizados.emit()
