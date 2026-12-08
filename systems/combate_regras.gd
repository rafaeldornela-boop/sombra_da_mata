extends Node

const TABELA_PATH: String = "res://data/regras/tabela_combate.json"

const EFEITOS_PADRAO: Dictionary = {
	"hemorragia": {"duracao": 4.0, "dano_tick": 4.0, "intensidade": 4.0},
	"veneno": {"duracao": 6.0, "dano_tick": 7.0, "intensidade": 7.0},
	"queimadura": {"duracao": 4.0, "dano_tick": 5.0, "intensidade": 5.0},
	"lentidao": {"duracao": 4.5, "dano_tick": 0.0, "intensidade": 0.45},
	"enredamento": {"duracao": 3.5, "dano_tick": 0.0, "intensidade": 1.0},
	"atordoamento": {"duracao": 2.0, "dano_tick": 0.0, "intensidade": 1.0},
}

var constantes: Dictionary = {}
var armas: Dictionary = {}
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	carregar_tabela()


func normalizar_efeito_id(efeito_id: String) -> String:
	var norm: String = efeito_id.strip_edges().to_lower()
	if norm == "enredado":
		return "enredamento"
	return norm


func esta_chovendo_no_combate(origem: Node = null) -> bool:
	var tree: SceneTree = null
	if origem != null and origem.is_inside_tree():
		tree = origem.get_tree()
	elif is_inside_tree():
		tree = get_tree()
	if tree != null:
		for n: Node in tree.get_nodes_in_group("clima_tatico"):
			if is_instance_valid(n) and n.get("clima_atual") != null:
				return String(n.get("clima_atual")) == "chuva"
		if tree.current_scene != null:
			var clima_node: Node = tree.current_scene.get_node_or_null("ClimaTatico")
			if clima_node != null and clima_node.get("clima_atual") != null:
				return String(clima_node.get("clima_atual")) == "chuva"
	var camp: Node = get_node_or_null("/root/CampaignState")
	if camp != null and camp.get("estacao_atual") != null:
		return String(camp.get("estacao_atual")) == "chuva"
	return false


func calcular_precisao_ataque(atacante: Dictionary, arma: Dictionary, contexto: Dictionary = {}) -> float:
	var esta_chovendo: bool = bool(contexto.get("chovendo", false))
	var precisao: float = float(arma.get("precisao", 0.80))
	precisao += float(atacante.get("precisao_bonus", 0.0))
	if bool(contexto.get("alvo_em_cobertura", false)):
		precisao -= 0.18
	if esta_chovendo and String(arma.get("tipo", "")) == "fogo_polvora":
		precisao -= 0.15
	if bool(contexto.get("emboscada", false)):
		precisao += 0.15
	var estresse_val: float = clampf(float(contexto.get("estresse", atacante.get("estresse", 0.0))), 0.0, 100.0)
	precisao -= estresse_val * 0.003
	return clampf(precisao, 0.15, 0.98)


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
	var efeitos_lista: Array[Dictionary] = []
	var resultado: Dictionary = {
		"acertou": false,
		"falha_polvora": false,
		"critico": false,
		"dano_bruto": 0,
		"dano_final": 0,
		"bloqueado_armadura": 0,
		"estresse_gerado": int(arma.get("estresse_alvo", 0)),
		"ruido_px": float(arma.get("ruido_px", 80.0)),
		"tipo_dano": "fisico",
		"ja_mitigado": true,
		"precisao_calculada": 0.0,
		"efeito_aplicado": "nenhum",
		"efeito_id": "",
		"efeito_duracao": 0.0,
		"efeito_dano_tick": 0.0,
		"efeitos": efeitos_lista,
		"resumo": ""
	}
	if arma.is_empty():
		resultado["resumo"] = "Arma desconhecida: " + arma_id
		return resultado

	# 1. Regra climatica: falha de polvora na chuva
	var esta_chovendo: bool = bool(contexto.get("chovendo", false))
	var forcar_acerto: bool = bool(contexto.get("forcar_acerto", false))
	if bool(arma.get("usa_polvora", false)) and esta_chovendo and not forcar_acerto:
		var chance_falha: float = float(constantes.get("chance_falha_polvora_chuva", 0.35))
		if _rng.randf() < chance_falha:
			resultado["falha_polvora"] = true
			resultado["ruido_px"] = 45.0
			resultado["estresse_gerado"] = 0
			resultado["resumo"] = "%s: PÓLVORA ÚMIDA! Disparo falhou na chuva." % String(arma.get("nome", arma_id))
			return resultado

	# 2. Calculo de precisao (base + bonus atacante - cobertura - chuva - estresse)
	var precisao: float = calcular_precisao_ataque(atacante, arma, contexto)
	resultado["precisao_calculada"] = precisao

	if not forcar_acerto and _rng.randf() > precisao:
		resultado["resumo"] = "%s errou o alvo (precisão %d%%)." % [String(arma.get("nome", arma_id)), int(precisao * 100.0)]
		return resultado

	resultado["acertou"] = true

	# 3. Dano base + bonus
	var d_min: int = int(arma.get("dano_min", 10))
	var d_max: int = int(arma.get("dano_max", 15))
	var dano: float = float(contexto.get("dano_base_override", -1.0))
	if dano < 0.0:
		dano = float(_rng.randi_range(d_min, d_max))
	dano += float(atacante.get("dano_bonus", 0))
	dano += float(contexto.get("bonus_municao_dano", 0))
	dano *= (1.0 + float(atacante.get("dano_mod", 0.0)))

	var alvo_tipo: String = String(defensor.get("tipo_id", ""))
	var alvo_faccao: String = String(defensor.get("faccao", ""))

	# 4. Modificadores taticos (Emboscada, Flanco/Costas, Foco de Fogo)
	var eh_flanco: bool = bool(contexto.get("flanco_ou_costas", contexto.get("flanco_costas", false)))
	if bool(contexto.get("emboscada", false)):
		var mult_crit: float = float(constantes.get("mult_critico_emboscada", 1.65)) + float(atacante.get("critico_bonus", 0.0))
		dano *= mult_crit
		resultado["critico"] = true
	elif eh_flanco and alvo_tipo != "mapinguari":
		dano *= float(constantes.get("mult_flanco_costas", 1.35))

	if bool(contexto.get("foco_de_fogo", false)):
		dano *= (1.15 + float(atacante.get("dano_foco_bonus", 0.0)))

	# 5. Interacoes especiais por elemento e criatura (fonte unica de verdade)
	var elemento: String = String(contexto.get("elemento_override", String(arma.get("tipo", "fisico"))))
	if elemento == "distancia" or elemento == "fogo_polvora":
		resultado["tipo_dano"] = "projetil"
	elif elemento == "melee":
		resultado["tipo_dano"] = "fisico"
	else:
		resultado["tipo_dano"] = elemento

	if elemento == "fogo" and alvo_tipo == "corpo_seco":
		dano *= float(constantes.get("mult_fogo_corpo_seco", 2.0))
	if String(arma.get("tipo", "")) == "espiritual" and alvo_faccao == "folclore":
		dano *= float(arma.get("bonus_vs_folclore", 1.75))

	# Mapinguari: ponto fraco aberto (1.5x), ataque frontal fechado (0.2x, piso 2.0), flanco/costas fechado (1.0x)
	if alvo_tipo == "mapinguari":
		if bool(contexto.get("ponto_fraco_aberto", false)):
			dano *= float(constantes.get("mult_ponto_fraco_mapinguari", 1.50))
			resultado["critico"] = true
		else:
			var eh_frontal: bool = bool(contexto.get("ataque_frontal", not eh_flanco))
			if eh_frontal:
				dano = maxf(2.0, dano * (1.0 - float(constantes.get("reducao_frontal_mapinguari", 0.80))))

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

	var piso_dano: int = 2 if (alvo_tipo == "mapinguari" and not bool(contexto.get("ponto_fraco_aberto", false)) and bool(contexto.get("ataque_frontal", not eh_flanco))) else 1
	resultado["dano_final"] = maxi(piso_dano, int(roundf(dano)))

	# 7. Efeito secundario (hemorragia, veneno, queimadura, lentidao, enredamento, atordoamento)
	var ef_raw: String = String(contexto.get("efeito_override", String(arma.get("efeito", "nenhum"))))
	var ef_norm: String = normalizar_efeito_id(ef_raw)
	if ef_norm == "nenhum" and elemento == "fogo":
		ef_norm = "queimadura"
	var ef_chance: float = float(arma.get("chance_efeito", 0.0))
	if String(contexto.get("efeito_override", "")) != "" or (elemento == "fogo" and ef_norm == "queimadura"):
		ef_chance = maxf(ef_chance, 0.90)
	var forcar_efeito: bool = bool(contexto.get("forcar_efeito", false))
	if ef_norm != "" and ef_norm != "nenhum" and (forcar_efeito or _rng.randf() < ef_chance):
		var ef_cfg: Dictionary = EFEITOS_PADRAO.get(ef_norm, {"duracao": 3.0, "dano_tick": 0.0, "intensidade": 1.0}) as Dictionary
		var dur_ef: float = float(contexto.get("efeito_duracao_override", ef_cfg.get("duracao", 3.0)))
		var tick_ef: float = float(contexto.get("efeito_dano_tick_override", ef_cfg.get("dano_tick", 0.0)))
		var int_ef: float = float(contexto.get("efeito_intensidade_override", ef_cfg.get("intensidade", tick_ef)))
		resultado["efeito_aplicado"] = ef_norm
		resultado["efeito_id"] = ef_norm
		resultado["efeito_duracao"] = dur_ef
		resultado["efeito_dano_tick"] = tick_ef
		efeitos_lista.append({
			"id": ef_norm,
			"duracao": dur_ef,
			"dano_tick": tick_ef,
			"intensidade": int_ef,
		})
		resultado["efeitos"] = efeitos_lista

	var tag_crit: String = " [CRÍTICO!]" if bool(resultado["critico"]) else ""
	var tag_ef: String = " +%s" % String(resultado["efeito_id"]).to_upper() if String(resultado["efeito_id"]) != "" else ""
	resultado["resumo"] = "%s causou %d de dano (armadura bloqueou %d)%s%s." % [
		String(arma.get("nome", arma_id)),
		int(resultado["dano_final"]),
		int(resultado["bloqueado_armadura"]),
		tag_crit,
		tag_ef
	]
	return resultado


func aplicar_resultado_ataque(atacante: Node2D, alvo: Node2D, resultado: Dictionary, direcao: Vector2 = Vector2.ZERO) -> void:
	if not bool(resultado.get("acertou", false)):
		return
	if not is_instance_valid(alvo):
		return

	var dano_val: float = float(resultado.get("dano_final", 0))
	var tipo_dano: String = String(resultado.get("tipo_dano", "fisico"))
	var ja_mitigado: bool = bool(resultado.get("ja_mitigado", true))
	var dir_final: Vector2 = direcao
	if dir_final == Vector2.ZERO and is_instance_valid(atacante):
		dir_final = atacante.global_position.direction_to(alvo.global_position)

	if dano_val > 0.0:
		if alvo.has_method("receber_dano"):
			alvo.call("receber_dano", dano_val, tipo_dano, dir_final, ja_mitigado)
		elif alvo.has_method("take_damage"):
			alvo.call("take_damage", dano_val, tipo_dano == "projetil", atacante)

		if is_instance_valid(alvo) and alvo is InimigoBase and is_instance_valid(atacante):
			var en_b: InimigoBase = alvo as InimigoBase
			if en_b.state != InimigoBase.State.REPELLING:
				en_b.current_target = atacante
				en_b.state = InimigoBase.State.COMBAT

	if not is_instance_valid(alvo):
		return

	var lista_efeitos: Array = resultado.get("efeitos", []) as Array
	if lista_efeitos.is_empty():
		var ef_id_fallback: String = normalizar_efeito_id(String(resultado.get("efeito_id", resultado.get("efeito_aplicado", ""))))
		if ef_id_fallback != "" and ef_id_fallback != "nenhum":
			var cfg_fb: Dictionary = EFEITOS_PADRAO.get(ef_id_fallback, {"duracao": 3.0, "dano_tick": 0.0, "intensidade": 1.0}) as Dictionary
			lista_efeitos = [{
				"id": ef_id_fallback,
				"duracao": float(resultado.get("efeito_duracao", cfg_fb.get("duracao", 3.0))),
				"dano_tick": float(resultado.get("efeito_dano_tick", cfg_fb.get("dano_tick", 0.0))),
				"intensidade": float(cfg_fb.get("intensidade", 1.0)),
			}]

	for ef_var: Variant in lista_efeitos:
		if not (ef_var is Dictionary):
			continue
		var ef: Dictionary = ef_var as Dictionary
		var ef_id: String = normalizar_efeito_id(String(ef.get("id", "")))
		if ef_id == "" or ef_id == "nenhum":
			continue
		var ef_dur: float = float(ef.get("duracao", 3.0))
		var ef_int: float = float(ef.get("intensidade", ef.get("dano_tick", 0.0)))
		if ef_id == "abalo_moral" and alvo.has_method("reduzir_moral"):
			alvo.call("reduzir_moral", 18.0)
		elif alvo.has_method("aplicar_efeito_combate"):
			alvo.call("aplicar_efeito_combate", ef_id, ef_dur, ef_int)
