extends Node

const TABELA_PATH: String = "res://data/regras/tabela_combate.json"

var constantes: Dictionary = {}
var armas: Dictionary = {}
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	carregar_tabela()


func carregar_tabela() -> void:
	if not FileAccess.file_exists(TABELA_PATH):
		push_warning("CombateRegras: arquivo nao encontrado: " + TABELA_PATH)
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(TABELA_PATH))
	if parsed is Dictionary:
		var d: Dictionary = parsed as Dictionary
		constantes = d.get("constantes", {}) as Dictionary
		armas = d.get("armas", {}) as Dictionary


func obter_arma(arma_id: String) -> Dictionary:
	if armas.has(arma_id) and armas[arma_id] is Dictionary:
		return (armas[arma_id] as Dictionary).duplicate(true)
	return {}


func escolher_arma_para_distancia(classe_id: String, distancia_px: float) -> String:
	match classe_id:
		"lanceiro":
			return "lanca_pesada" if distancia_px <= 90.0 else "azagaia_arremesso"
		"arqueiro":
			return "borduna_curta" if distancia_px <= 58.0 else "arco_guerra"
		"curandeiro":
			return "borduna_curta" if distancia_px <= 62.0 else "zarabatana_curta"
		"paje":
			return "borduna_curta" if distancia_px <= 56.0 else "rajada_espiritual"
		"batedor":
			return "lanca_pesada" if distancia_px <= 74.0 else "boleadeira_funda"
		"arcabuzeiro":
			return "arcabuz_polvora"
		"couraceiro":
			return "alabarda_aco"
		"capitao_mato":
			return "pistola_bandeirante"
		"cao_caca":
			return "mordida_cao"
		"boitata":
			return "jato_boitata"
		"curupira":
			return "lanca_curupira"
		"corpo_seco":
			return "garras_corpo_seco"
		"mapinguari":
			return "esmagar_mapinguari"
	return "arco_guerra"


func calcular_ataque(atacante: Dictionary, defensor: Dictionary, arma_id: String, contexto: Dictionary = {}) -> Dictionary:
	var arma: Dictionary = obter_arma(arma_id)
	var resultado: Dictionary = {
		"acertou": false,
		"falha_polvora": false,
		"critico": false,
		"dano_bruto": 0,
		"dano_final": 0,
		"bloqueado_armadura": 0,
		"estresse_gerado": int(arma.get("estresse_alvo", 0)),
		"ruido_px": float(arma.get("ruido_px", 80.0)),
		"efeito_aplicado": "nenhum",
		"resumo": ""
	}
	if arma.is_empty():
		resultado["resumo"] = "Arma desconhecida: " + arma_id
		return resultado

	# 1. Regra climatica: falha de polvora na chuva
	var esta_chovendo: bool = bool(contexto.get("chovendo", false))
	if bool(arma.get("usa_polvora", false)) and esta_chovendo:
		var chance_falha: float = float(constantes.get("chance_falha_polvora_chuva", 0.35))
		if _rng.randf() < chance_falha:
			resultado["falha_polvora"] = true
			resultado["ruido_px"] = 45.0
			resultado["estresse_gerado"] = 0
			resultado["resumo"] = "%s: PÓLVORA ÚMIDA! Disparo falhou na chuva." % String(arma.get("nome", arma_id))
			return resultado

	# 2. Calculo de precisao (base + bonus atacante - cobertura - chuva - estresse)
	var precisao: float = float(arma.get("precisao", 0.80))
	precisao += float(atacante.get("precisao_bonus", 0.0))
	if bool(contexto.get("alvo_em_cobertura", false)):
		precisao -= 0.18
	if esta_chovendo and String(arma.get("tipo", "")) == "fogo_polvora":
		precisao -= 0.15
	if bool(contexto.get("emboscada", false)):
		precisao += 0.15
	precisao = clampf(precisao, 0.15, 0.98)

	if _rng.randf() > precisao:
		resultado["resumo"] = "%s errou o alvo (precisão %d%%)." % [String(arma.get("nome", arma_id)), int(precisao * 100.0)]
		return resultado

	resultado["acertou"] = true

	# 3. Dano base + bonus
	var d_min: int = int(arma.get("dano_min", 10))
	var d_max: int = int(arma.get("dano_max", 15))
	var dano: float = float(_rng.randi_range(d_min, d_max))
	dano += float(atacante.get("dano_bonus", 0))
	dano += float(contexto.get("bonus_municao_dano", 0))
	dano *= (1.0 + float(atacante.get("dano_mod", 0.0)))

	# 4. Modificadores taticos (Emboscada, Flanco/Costas, Foco de Fogo)
	if bool(contexto.get("emboscada", false)):
		var mult_crit: float = float(constantes.get("mult_critico_emboscada", 1.65)) + float(atacante.get("critico_bonus", 0.0))
		dano *= mult_crit
		resultado["critico"] = true
	elif bool(contexto.get("flanco_costas", false)):
		dano *= float(constantes.get("mult_flanco_costas", 1.35))

	if bool(contexto.get("foco_de_fogo", false)):
		dano *= (1.15 + float(atacante.get("dano_foco_bonus", 0.0)))

	# 5. Interacoes especiais por elemento e criatura
	var elemento: String = String(contexto.get("elemento_override", String(arma.get("tipo", ""))))
	var alvo_tipo: String = String(defensor.get("tipo_id", ""))
	var alvo_faccao: String = String(defensor.get("faccao", ""))

	if elemento == "fogo" and alvo_tipo == "corpo_seco":
		dano *= float(constantes.get("mult_fogo_corpo_seco", 2.0))
	if String(arma.get("tipo", "")) == "espiritual" and alvo_faccao == "folclore":
		dano *= float(arma.get("bonus_vs_folclore", 1.75))

	# Mapinguari: couraca frontal quase impenetravel vs ponto fraco aberto/costas
	if alvo_tipo == "mapinguari":
		if bool(contexto.get("ponto_fraco_aberto", false)) or bool(contexto.get("flanco_costas", false)):
			dano *= float(constantes.get("mult_ponto_fraco_mapinguari", 1.50))
			resultado["critico"] = true
		else:
			dano *= (1.0 - float(constantes.get("reducao_frontal_mapinguari", 0.80)))

	resultado["dano_bruto"] = int(roundf(dano))

	# 6. Armadura, perfuracao, cobertura e reducao balistica (Tatu-Canastra)
	var ignora_arm: bool = bool(arma.get("ignora_armadura", false)) or bool(contexto.get("ignora_armadura", false))
	var armadura: float = float(defensor.get("armadura", 0))
	if not ignora_arm and armadura > 0.0:
		var perf: float = clampf(float(arma.get("perfuracao_armadura", 0.0)) + float(atacante.get("perfuracao_bonus", 0.0)) + float(contexto.get("perfuracao_extra", 0.0)), 0.0, 1.0)
		var arm_efetiva: float = armadura * (1.0 - perf)
		var mitigacao: float = clampf(arm_efetiva / (arm_efetiva + 40.0), 0.0, 0.72)
		var bloqueado: float = dano * mitigacao
		resultado["bloqueado_armadura"] = int(roundf(bloqueado))
		dano -= bloqueado

	if bool(contexto.get("alvo_em_cobertura", false)):
		dano *= (1.0 - float(constantes.get("reducao_cobertura", 0.35)))

	if String(arma.get("tipo", "")) == "fogo_polvora":
		var red_proj: float = float(defensor.get("reducao_projetil", 0.0))
		dano *= (1.0 - clampf(red_proj, 0.0, 0.65))

	if elemento == "fogo":
		var res_fogo: float = float(defensor.get("resist_fogo", 0.0))
		dano *= (1.0 - clampf(res_fogo, 0.0, 0.70))

	resultado["dano_final"] = maxi(1, int(roundf(dano)))

	# 7. Efeito secundario (hemorragia, veneno, queimadura, enredado, atordoamento)
	var ef_nome: String = String(contexto.get("efeito_override", String(arma.get("efeito", "nenhum"))))
	var ef_chance: float = float(arma.get("chance_efeito", 0.0))
	if bool(contexto.get("efeito_override", "") != ""):
		ef_chance = 0.90
	if ef_nome != "nenhum" and _rng.randf() < ef_chance:
		resultado["efeito_aplicado"] = ef_nome

	var tag_crit: String = " [CRÍTICO!]" if bool(resultado["critico"]) else ""
	var tag_ef: String = " +%s" % ef_nome.to_upper() if String(resultado["efeito_aplicado"]) != "nenhum" else ""
	resultado["resumo"] = "%s causou %d de dano (armadura bloqueou %d)%s%s." % [
		String(arma.get("nome", arma_id)),
		int(resultado["dano_final"]),
		int(resultado["bloqueado_armadura"]),
		tag_crit,
		tag_ef
	]
	return resultado
