extends Node
class_name IATaticaInimigo

## IA tatica unificada para Expedicao Portuguesa e Criaturas Folcloricas.
## Gerencia: Fogo Cruzado entre faccoes, moral/debandada colonial, recarga lenta
## de arcabuz, escolta Couraceiro + Arcabuzeiro e emboscadas folcloricas.

static func decidir_acao(inimigo: Dictionary, potenciais_alvos: Array[Dictionary], aliados_faccao: Array[Dictionary], contexto: Dictionary) -> Dictionary:
	var tipo: String = String(inimigo.get("tipo_id", "arcabuzeiro"))
	var faccao: String = String(inimigo.get("faccao", "portugueses"))
	var moral: float = float(inimigo.get("moral", 100.0))
	var recarga_rest: float = float(inimigo.get("recarga_restante", 0.0))

	# 1. Moral colonial: se Capitao-do-Mato caiu e moral < 25, soldado entra em debandada
	if faccao == "portugueses" and tipo != "capitao_mato":
		var tem_lider_vivo: bool = false
		for al: Dictionary in aliados_faccao:
			if String(al.get("tipo_id", "")) == "capitao_mato" and bool(al.get("vivo", true)):
				tem_lider_vivo = true
				break
		if not tem_lider_vivo and moral < 25.0:
			return {
				"acao": "recuar_panico",
				"alvo_id": "",
				"motivo": "%s quebrou a moral e recua em pânico!" % String(inimigo.get("nome", tipo))
			}

	# 2. Filtra apenas alvos de OUTRAS faccoes (permite Fogo Cruzado Portugueses <-> Folclore!)
	var hostis: Array[Dictionary] = []
	for a: Dictionary in potenciais_alvos:
		if not bool(a.get("vivo", true)):
			continue
		if String(a.get("faccao", "")) == faccao:
			continue
		# Cães de Caça e Boitatá ignoram ocultação visual comum
		var ignora_furtivo: bool = tipo in ["cao_caca", "boitata"]
		if bool(a.get("oculto", false)) and not ignora_furtivo:
			continue
		hostis.append(a)

	# 3. Sem alvos visiveis: investiga som mais recente ou patrulha
	if hostis.is_empty():
		if bool(contexto.get("som_detectado", false)):
			return {
				"acao": "investigar_som",
				"pos_destino": contexto.get("pos_som", Vector2.ZERO),
				"motivo": "%s ouviu ruído na mata e foi investigar." % String(inimigo.get("nome", tipo))
			}
		return {"acao": "patrulhar", "alvo_id": "", "motivo": "Patrulha padrão."}

	# 4. Escolhe alvo por proximidade e ameaca (Fogo Cruzado: folclore ataca portugueses e indios)
	var alvo: Dictionary = hostis[0]
	var melhor_score: float = -99999.0
	for h: Dictionary in hostis:
		var d: float = float(h.get("distancia", 9999.0))
		if tipo == "corpo_seco" and bool(h.get("ultimo_da_fila", false)):
			alvo = h
			break
		var score: float = 1000.0 - d
		if faccao == "folclore" and String(h.get("faccao", "")) == "portugueses":
			score += 60.0
		elif tipo == "capitao_mato" and bool(h.get("oculto", false)):
			score += 120.0
		if score > melhor_score:
			melhor_score = score
			alvo = h

	var dist_alvo: float = float(alvo.get("distancia", 300.0))
	var arma_id: String = CombateRegras.escolher_arma_para_distancia(tipo, dist_alvo)
	var arma: Dictionary = CombateRegras.obter_arma(arma_id)
	var alcance: float = float(arma.get("alcance_px", 120.0))

	# 5. Arcabuzeiro em recarga lenta busca cobertura
	if tipo == "arcabuzeiro" and recarga_rest > 0.1:
		return {
			"acao": "recarregar_em_cobertura",
			"alvo_id": String(alvo.get("id", "")),
			"motivo": "Arcabuzeiro recarregando pólvora (%.1fs restantes) — janela para flanquear!" % recarga_rest
		}

	# 6. Executa ataque ou avanca
	var fogo_cruzado: bool = (String(alvo.get("faccao", "")) != "esquadrao")
	if dist_alvo <= alcance:
		return {
			"acao": "atacar",
			"alvo_id": String(alvo.get("id", "")),
			"arma_id": arma_id,
			"fogo_cruzado": fogo_cruzado,
			"motivo": "%s ataca %s%s!" % [
				String(inimigo.get("nome", tipo)),
				String(alvo.get("nome", "alvo")),
				" [FOGO CRUZADO!]" if fogo_cruzado else ""
			]
		}

	return {
		"acao": "avancar_alvo",
		"alvo_id": String(alvo.get("id", "")),
		"fogo_cruzado": fogo_cruzado,
		"motivo": "%s avança sobre %s." % [String(inimigo.get("nome", tipo)), String(alvo.get("nome", "alvo"))]
	}
