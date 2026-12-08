extends Node
class_name IAGuerreiro

## Cerebro tatico autonomo de cada guerreiro indigena.
## Decide acao a cada tick respeitando: Postura, Classe, Arma Melee vs Distancia,
## Desequilibrio Espiritual (Paranoia) e Suporte automatico (Curandeiro / Paje).

static func decidir_acao(guerreiro: Dictionary, aliados: Array[Dictionary], inimigos_visiveis: Array[Dictionary], contexto: Dictionary) -> Dictionary:
	var gid: String = String(guerreiro.get("id", "g1"))
	var classe: String = String(guerreiro.get("classe", "lanceiro"))
	var postura: String = String(contexto.get("postura", "DEFENSIVO"))
	var oculto: bool = bool(guerreiro.get("oculto", false))
	var estresse: int = int(guerreiro.get("estresse", 0))
	var traumas: Array = guerreiro.get("traumas", []) as Array

	# Trauma Paranoia da Mata: pode quebrar postura furtiva se estresse >= 65
	var quebrou_disciplina: bool = (postura == "FURTIVO_SEGURAR_FOGO" and traumas.has("paranoia_mata") and estresse >= 65 and not inimigos_visiveis.is_empty())

	# 1. Prioridade de Suporte Automatico (Curandeiro e Paje)
	if classe == "curandeiro":
		var aliado_critico: Dictionary = _encontrar_aliado_ferido(aliados)
		if not aliado_critico.is_empty():
			return {
				"acao": "curar_aliado",
				"alvo_id": String(aliado_critico.get("id", "")),
				"motivo": "Curandeiro trata ferimento/hemorragia de %s." % String(aliado_critico.get("nome", "aliado"))
			}

	if classe == "paje":
		var aliado_estressado: Dictionary = _encontrar_aliado_estressado(aliados)
		if not aliado_estressado.is_empty():
			return {
				"acao": "canto_calmaria",
				"alvo_id": String(aliado_estressado.get("id", "")),
				"motivo": "Pajé entoa Canto de Calmaria para estabilizar %s." % String(aliado_estressado.get("nome", "esquadrão"))
			}

	# 2. Se esta em Furtivo / Segurar Fogo e nao quebrou disciplina, mantem silencio
	# So dispara se for descoberto a queima-roupa (nao oculto e distancia < 72px)
	if postura == "FURTIVO_SEGURAR_FOGO" and not quebrou_disciplina:
		if not oculto and not inimigos_visiveis.is_empty():
			var prox: Dictionary = inimigos_visiveis[0]
			for en_f: Dictionary in inimigos_visiveis:
				if float(en_f.get("distancia", 999.0)) < float(prox.get("distancia", 999.0)):
					prox = en_f
			if float(prox.get("distancia", 999.0)) < 72.0:
				var arma_qd: String = CombateRegras.escolher_arma_para_distancia(classe, float(prox.get("distancia", 50.0)))
				return {
					"acao": "atacar",
					"alvo_id": String(prox.get("id", "")),
					"arma_id": arma_qd,
					"emboscada": false,
					"motivo": "%s reage à queima-roupa!" % String(guerreiro.get("nome", gid))
				}
		return {
			"acao": "manter_furtivo",
			"alvo_id": "",
			"motivo": "%s segura fogo e permanece oculto." % String(guerreiro.get("nome", gid))
		}

	if inimigos_visiveis.is_empty():
		return {"acao": "manter_formacao", "alvo_id": "", "motivo": "Nenhuma ameaça visível."}

	# 3. Selecao de alvo conforme Postura e Classe
	var alvo: Dictionary = _escolher_alvo(guerreiro, inimigos_visiveis, postura, String(contexto.get("alvo_foco_id", "")))
	if alvo.is_empty():
		return {"acao": "manter_formacao", "alvo_id": "", "motivo": "Aguardando alvo no alcance."}

	var dist: float = float(alvo.get("distancia", 999.0))
	var arma_id: String = CombateRegras.escolher_arma_para_distancia(classe, dist)
	var arma: Dictionary = CombateRegras.obter_arma(arma_id)
	var alcance: float = float(arma.get("alcance_px", 240.0)) + float(guerreiro.get("alcance_bonus", 0.0))

	# Em Defensivo, nao persegue inimigos fora do alcance da arma
	if postura == "DEFENSIVO" and dist > alcance * 0.95:
		return {
			"acao": "manter_cobertura",
			"alvo_id": String(alvo.get("id", "")),
			"motivo": "%s mantém cobertura defensiva aguardando aproximação." % String(guerreiro.get("nome", gid))
		}

	# Classes a distancia (Flecheiro, Raizeiro, Paje) recuam se inimigo encostar (< 95px)
	if classe in ["arqueiro", "curandeiro", "paje"] and dist < 95.0:
		return {
			"acao": "manter_distancia",
			"alvo_id": String(alvo.get("id", "")),
			"arma_id": arma_id,
			"motivo": "%s recua para manter distância ideal de disparo." % String(guerreiro.get("nome", gid))
		}

	# Lanceiro (Guarini) intercepta inimigos que ameacem aliados ou avancem em Agressivo/Foco
	if classe == "lanceiro" and dist > 84.0 and dist < 240.0 and (postura == "AGRESSIVO" or postura == "FOCO_DE_FOGO" or dist < 135.0):
		return {
			"acao": "avancar_interceptar",
			"alvo_id": String(alvo.get("id", "")),
			"arma_id": "lanca_pesada",
			"motivo": "Guarini avança para interceptar %s na linha de frente." % String(alvo.get("nome", "inimigo"))
		}

	# Ataque (melee ou distancia da propria classe!)
	if dist <= alcance:
		return {
			"acao": "atacar",
			"alvo_id": String(alvo.get("id", "")),
			"arma_id": arma_id,
			"emboscada": oculto and not quebrou_disciplina,
			"motivo": "%s engaja %s com %s%s." % [
				String(guerreiro.get("nome", gid)),
				String(alvo.get("nome", "alvo")),
				String(arma.get("nome", arma_id)),
				" (PÂNICO/PARANOIA!)" if quebrou_disciplina else ""
			]
		}

	return {
		"acao": "reposicionar_para_alcance",
		"alvo_id": String(alvo.get("id", "")),
		"arma_id": arma_id,
		"motivo": "%s ajusta posição para alcançar %s." % [String(guerreiro.get("nome", gid)), String(alvo.get("nome", "alvo"))]
	}


static func _encontrar_aliado_ferido(aliados: Array[Dictionary]) -> Dictionary:
	var pior: Dictionary = {}
	var menor_ratio: float = 0.50
	for a: Dictionary in aliados:
		if not bool(a.get("vivo", true)):
			continue
		if bool(a.get("hemorragia", false)):
			return a
		var hp: float = float(a.get("hp", 100))
		var hp_max: float = maxf(1.0, float(a.get("hp_max", 100)))
		var r: float = hp / hp_max
		if r < menor_ratio:
			menor_ratio = r
			pior = a
	return pior


static func _encontrar_aliado_estressado(aliados: Array[Dictionary]) -> Dictionary:
	var pior: Dictionary = {}
	var maior_estresse: int = 64
	for a: Dictionary in aliados:
		if not bool(a.get("vivo", true)):
			continue
		var est: int = int(a.get("estresse", 0))
		if est > maior_estresse:
			maior_estresse = est
			pior = a
	return pior


static func _escolher_alvo(guerreiro: Dictionary, inimigos: Array[Dictionary], postura: String, alvo_foco_id: String) -> Dictionary:
	if postura == "FOCO_DE_FOGO" and alvo_foco_id != "":
		for en: Dictionary in inimigos:
			if String(en.get("id", "")) == alvo_foco_id and bool(en.get("vivo", true)):
				return en

	var classe: String = String(guerreiro.get("classe", "lanceiro"))
	var melhor: Dictionary = {}
	var melhor_score: float = -9999.0

	for en: Dictionary in inimigos:
		if not bool(en.get("vivo", true)):
			continue
		var dist: float = float(en.get("distancia", 300.0))
		var score: float = 500.0 - dist
		var tipo: String = String(en.get("tipo_id", ""))
		var faccao: String = String(en.get("faccao", ""))
		if classe == "arqueiro" and tipo in ["arcabuzeiro", "capitao_mato"]:
			score += 180.0
		elif classe == "paje" and faccao == "folclore":
			score += 220.0
		elif classe == "batedor" and tipo in ["cao_caca", "curupira"]:
			score += 190.0
		elif classe == "lanceiro" and dist < 140.0:
			score += 200.0
		if score > melhor_score:
			melhor_score = score
			melhor = en
	return melhor
