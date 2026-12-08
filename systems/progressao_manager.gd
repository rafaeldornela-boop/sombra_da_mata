extends Node

signal guerreiro_promovido(guerreiro_id: String, novo_nivel: int, precisa_escolher_espirito: bool)
signal espirito_vinculado(guerreiro_id: String, espirito_id: String)

const DATA_PATH: String = "res://data/regras/evolucao_classes_espiritos.json"

var xp_por_nivel: Dictionary = {}
var nivel_ritual_espirito: int = 2
var classes: Dictionary = {}
var espiritos: Dictionary = {}


func _ready() -> void:
	carregar_dados()


func carregar_dados() -> void:
	if not FileAccess.file_exists(DATA_PATH):
		push_warning("ProgressaoManager: JSON ausente em " + DATA_PATH)
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if parsed is Dictionary:
		var d: Dictionary = parsed as Dictionary
		xp_por_nivel = d.get("xp_por_nivel", {}) as Dictionary
		nivel_ritual_espirito = int(d.get("nivel_ritual_espirito", 2))
		classes = d.get("classes", {}) as Dictionary
		espiritos = d.get("espiritos_guia", {}) as Dictionary


func conceder_xp(guerreiro: Dictionary, quantidade_xp: int) -> Dictionary:
	var mult_xp: float = 1.0
	var cicatrizes: Array = guerreiro.get("cicatrizes", []) as Array
	if cicatrizes.has("marca_veterano"):
		mult_xp += 0.15

	var xp_ganho: int = int(roundf(float(quantidade_xp) * mult_xp))
	var xp_atual: int = int(guerreiro.get("xp", 0)) + xp_ganho
	guerreiro["xp"] = xp_atual

	var nivel_antes: int = int(guerreiro.get("nivel", 1))
	var nivel_novo: int = nivel_antes
	for n: int in range(nivel_antes + 1, 6):
		var req: int = int(xp_por_nivel.get(str(n), 999999))
		if xp_atual >= req:
			nivel_novo = n

	var subiu: bool = nivel_novo > nivel_antes
	var precisa_espirito: bool = false
	if subiu:
		guerreiro["nivel"] = nivel_novo
		var esp_atual: String = String(guerreiro.get("espirito", ""))
		precisa_espirito = (nivel_novo >= nivel_ritual_espirito and esp_atual == "")
		guerreiro_promovido.emit(String(guerreiro.get("id", "")), nivel_novo, precisa_espirito)

	return {
		"xp_ganho": xp_ganho,
		"xp_total": xp_atual,
		"subiu_nivel": subiu,
		"nivel_atual": nivel_novo,
		"precisa_ritual_espirito": precisa_espirito
	}


# Uso exclusivo de CampaignState.vincular_espirito() durante a campanha (ou sandbox autorizado).
func vincular_espirito_guia(guerreiro: Dictionary, espirito_id: String, autorizado_campanha: bool = false) -> bool:
	if not autorizado_campanha:
		push_warning("ProgressaoManager: vincular_espirito_guia deve ser chamado via CampaignState.vincular_espirito().")
		return false
	if not espiritos.has(espirito_id):
		return false
	if not bool(guerreiro.get("vivo", true)):
		return false
	if int(guerreiro.get("nivel", 1)) < nivel_ritual_espirito:
		return false
	if String(guerreiro.get("espirito", "")) != "":
		return false
	guerreiro["espirito"] = espirito_id
	guerreiro["espirito_guia"] = espirito_id
	espirito_vinculado.emit(String(guerreiro.get("id", "")), espirito_id)
	return true


func calcular_atributos_totais(guerreiro: Dictionary) -> Dictionary:
	var classe_id: String = String(guerreiro.get("classe", "lanceiro"))
	var nivel: int = clampi(int(guerreiro.get("nivel", 1)), 1, 5)
	var esp_id: String = String(guerreiro.get("espirito", ""))

	var c_def: Dictionary = classes.get(classe_id, {}) as Dictionary
	var base: Dictionary = (c_def.get("atributos_base", {}) as Dictionary).duplicate(true)
	var cresc: Dictionary = c_def.get("crescimento_nivel", {}) as Dictionary

	var stats: Dictionary = {
		"hp_max": int(base.get("hp_max", 100)) + int(cresc.get("hp_max", 10)) * (nivel - 1),
		"armadura": int(base.get("armadura", 10)) + int(cresc.get("armadura", 2)) * (nivel - 1),
		"velocidade": float(base.get("velocidade", 170.0)),
		"dano_bonus": int(base.get("dano_bonus", 0)) + int(cresc.get("dano_bonus", 2)) * (nivel - 1),
		"precisao_bonus": float(base.get("precisao_bonus", 0.0)),
		"furtividade": float(base.get("furtividade", 0.20)),
		"alcance_bonus": 0.0,
		"perfuracao_bonus": 0.0,
		"critico_bonus": 0.0,
		"reducao_projetil": 0.0,
		"dano_foco_bonus": 0.0,
		"arma_melee": String(c_def.get("arma_melee", "lanca_pesada")),
		"arma_distancia": String(c_def.get("arma_distancia", "azagaia_arremesso")),
		"habilidades_desbloqueadas": []
	}

	# Habilidades de classe desbloqueadas ate o nivel atual
	var habs_cls: Dictionary = c_def.get("habilidades_nivel", {}) as Dictionary
	var desbl: Array[String] = []
	for n: int in range(1, nivel + 1):
		if habs_cls.has(str(n)):
			var h: Dictionary = habs_cls[str(n)] as Dictionary
			desbl.append(String(h.get("nome", "")))

	# Passivas do Espirito-Guia
	if esp_id != "" and espiritos.has(esp_id):
		var e_def: Dictionary = espiritos[esp_id] as Dictionary
		var pb: Dictionary = e_def.get("passiva_base", {}) as Dictionary
		stats["hp_max"] = int(stats["hp_max"]) + int(pb.get("hp_max", 0))
		stats["armadura"] = int(stats["armadura"]) + int(pb.get("armadura", 0))
		stats["velocidade"] = float(stats["velocidade"]) + float(pb.get("velocidade", 0.0))
		stats["furtividade"] = float(stats["furtividade"]) + float(pb.get("furtividade", 0.0))
		stats["alcance_bonus"] = float(stats["alcance_bonus"]) + float(pb.get("alcance_bonus", 0.0))
		stats["precisao_bonus"] = float(stats["precisao_bonus"]) + float(pb.get("precisao_bonus", 0.0))
		stats["perfuracao_bonus"] = float(stats["perfuracao_bonus"]) + float(pb.get("perfuracao_bonus", 0.0))
		stats["critico_bonus"] = float(stats["critico_bonus"]) + float(pb.get("critico_emboscada", 0.0))
		stats["reducao_projetil"] = float(stats["reducao_projetil"]) + float(pb.get("reducao_projetil", 0.0))
		stats["dano_foco_bonus"] = float(stats["dano_foco_bonus"]) + float(pb.get("dano_foco_bonus", 0.0))

		var marcos: Dictionary = e_def.get("marcos", {}) as Dictionary
		for mn: String in ["2", "4", "5"]:
			if nivel >= int(mn) and marcos.has(mn):
				desbl.append("Espírito (%s): %s" % [String(e_def.get("nome", esp_id)), String(marcos[mn])])

	stats["habilidades_desbloqueadas"] = desbl
	return stats
