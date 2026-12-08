extends Node

signal trauma_adquirido(guerreiro_id: String, trauma: Dictionary)
signal cicatriz_adquirida(guerreiro_id: String, cicatriz: Dictionary)

const DATA_PATH: String = "res://data/regras/estados_traumas_cicatrizes.json"

var faixas_desequilibrio: Array[Dictionary] = []
var traumas: Array[Dictionary] = []
var cicatrizes: Array[Dictionary] = []
var niveis_fadiga: Array[Dictionary] = []
var niveis_ferimento: Dictionary = {}
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	carregar_dados()


func carregar_dados() -> void:
	if not FileAccess.file_exists(DATA_PATH):
		push_warning("EstadoGuerreiro: JSON ausente em " + DATA_PATH)
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if parsed is Dictionary:
		var d: Dictionary = parsed as Dictionary
		faixas_desequilibrio.clear()
		for item: Variant in (d.get("faixas_desequilibrio", []) as Array):
			if item is Dictionary:
				faixas_desequilibrio.append(item as Dictionary)
		traumas.clear()
		for item2: Variant in (d.get("traumas_permanentes", []) as Array):
			if item2 is Dictionary:
				traumas.append(item2 as Dictionary)
		cicatrizes.clear()
		for item3: Variant in (d.get("cicatrizes_permanentes", []) as Array):
			if item3 is Dictionary:
				cicatrizes.append(item3 as Dictionary)
		niveis_fadiga.clear()
		for item4: Variant in (d.get("niveis_fadiga", []) as Array):
			if item4 is Dictionary:
				niveis_fadiga.append(item4 as Dictionary)
		niveis_ferimento = d.get("niveis_ferimento", {}) as Dictionary


func garantir_campos_clinicos(guerreiro: Dictionary) -> void:
	if not guerreiro.has("estresse"):
		guerreiro["estresse"] = 0
	if not guerreiro.has("fadiga"):
		guerreiro["fadiga"] = 0
	if not guerreiro.has("ferimento"):
		guerreiro["ferimento"] = "saudavel"
	if not guerreiro.has("dias_recuperacao"):
		guerreiro["dias_recuperacao"] = 0
	if not guerreiro.has("hemorragia"):
		guerreiro["hemorragia"] = false
	if not guerreiro.has("traumas"):
		guerreiro["traumas"] = []
	if not guerreiro.has("cicatrizes"):
		guerreiro["cicatrizes"] = []


func obter_faixa_desequilibrio(estresse: int) -> Dictionary:
	for f: Dictionary in faixas_desequilibrio:
		if estresse >= int(f.get("min", 0)) and estresse <= int(f.get("max", 100)):
			return f.duplicate(true)
	return {"id": "calmo", "nome": "Calmo", "precisao_mod": 0.0, "dano_mod": 0.0, "vel_mod": 0.0}


func obter_faixa_fadiga(fadiga: int) -> Dictionary:
	for f: Dictionary in niveis_fadiga:
		if fadiga >= int(f.get("min", 0)) and fadiga <= int(f.get("max", 100)):
			return f.duplicate(true)
	return {"id": "descansado", "nome": "Descansado", "vel_mod": 0.0, "estresse_inicial": 0}


func aplicar_desequilibrio(guerreiro: Dictionary, delta: int, origem: String = "geral") -> Dictionary:
	garantir_campos_clinicos(guerreiro)
	var mult: float = 1.0
	var lista_tr: Array = guerreiro["traumas"] as Array
	var lista_cic: Array = guerreiro["cicatrizes"] as Array

	if delta > 0:
		if origem == "tiro" and lista_tr.has("pavor_polvora"):
			mult += 0.50
		if origem == "tiro" and lista_cic.has("estilhaco_arcabuz"):
			mult -= 0.25
		if origem == "folclore" and lista_tr.has("pesadelo_boitata"):
			mult += 0.25
	else:
		if lista_tr.has("desconfianca"):
			mult *= 0.75

	var novo: int = clampi(int(guerreiro["estresse"]) + int(roundf(float(delta) * mult)), 0, 100)
	guerreiro["estresse"] = novo
	var novo_trauma: Dictionary = {}

	if novo >= 100:
		novo_trauma = _sortear_trauma_novo(guerreiro)
		guerreiro["estresse"] = 75 # Volta para Panico apos colapso
		if not novo_trauma.is_empty():
			trauma_adquirido.emit(String(guerreiro.get("id", "")), novo_trauma)

	return {
		"estresse_atual": int(guerreiro["estresse"]),
		"faixa": obter_faixa_desequilibrio(int(guerreiro["estresse"])),
		"novo_trauma": novo_trauma
	}


func _sortear_trauma_novo(guerreiro: Dictionary) -> Dictionary:
	var existentes: Array = guerreiro["traumas"] as Array
	var disponiveis: Array[Dictionary] = []
	for t: Dictionary in traumas:
		if not existentes.has(String(t.get("id", ""))):
			disponiveis.append(t)
	if disponiveis.is_empty():
		return {}
	var escolhido: Dictionary = disponiveis[_rng.randi_range(0, disponiveis.size() - 1)]
	existentes.append(String(escolhido.get("id", "")))
	guerreiro["traumas"] = existentes
	return escolhido.duplicate(true)


func avaliar_ferimento_e_cicatriz_pos_missao(guerreiro: Dictionary, hp_final: int, hp_max: int) -> Dictionary:
	garantir_campos_clinicos(guerreiro)
	var ratio: float = float(hp_final) / maxf(1.0, float(hp_max))
	var gravidade: String = "saudavel"
	if hp_final <= 0:
		guerreiro["vivo"] = false
		return {"morto": true, "ferimento": "morto", "cicatriz": {}}
	elif ratio <= 0.25:
		gravidade = "critico"
	elif ratio <= 0.55:
		gravidade = "grave"
	elif ratio <= 0.85:
		gravidade = "leve"

	guerreiro["ferimento"] = gravidade
	var f_info: Dictionary = niveis_ferimento.get(gravidade, {}) as Dictionary
	guerreiro["dias_recuperacao"] = int(f_info.get("dias_cura", 0))
	guerreiro["hemorragia"] = false

	# Ganha fadiga da incursao
	var ganho_fadiga: int = 35 if gravidade == "saudavel" else 50
	if (guerreiro["cicatrizes"] as Array).has("estilhaco_arcabuz"):
		ganho_fadiga = int(roundf(float(ganho_fadiga) * 1.15))
	guerreiro["fadiga"] = clampi(int(guerreiro["fadiga"]) + ganho_fadiga, 0, 100)

	# Chance de Cicatriz Permanente ao sobreviver por um triz (Critico ou Grave)
	var nova_cicatriz: Dictionary = {}
	var chance_cic: float = 0.75 if gravidade == "critico" else (0.30 if gravidade == "grave" else 0.0)
	if chance_cic > 0.0 and _rng.randf() < chance_cic:
		nova_cicatriz = _sortear_cicatriz_nova(guerreiro)
		if not nova_cicatriz.is_empty():
			cicatriz_adquirida.emit(String(guerreiro.get("id", "")), nova_cicatriz)

	return {
		"morto": false,
		"ferimento": gravidade,
		"dias_recuperacao": int(guerreiro["dias_recuperacao"]),
		"fadiga_atual": int(guerreiro["fadiga"]),
		"cicatriz": nova_cicatriz
	}


func _sortear_cicatriz_nova(guerreiro: Dictionary) -> Dictionary:
	var existentes: Array = guerreiro["cicatrizes"] as Array
	var disponiveis: Array[Dictionary] = []
	for c: Dictionary in cicatrizes:
		if not existentes.has(String(c.get("id", ""))):
			disponiveis.append(c)
	if disponiveis.is_empty():
		return {}
	var escolhida: Dictionary = disponiveis[_rng.randi_range(0, disponiveis.size() - 1)]
	existentes.append(String(escolhida.get("id", "")))
	guerreiro["cicatrizes"] = existentes
	return escolhida.duplicate(true)


func processar_dia_descanso_aldeia(guerreiro: Dictionary, tem_casa_ervas: bool = true, tem_oca_paje: bool = true) -> void:
	garantir_campos_clinicos(guerreiro)
	if not bool(guerreiro.get("vivo", true)):
		return
	var cura_fadiga: int = 35 if tem_casa_ervas else 25
	guerreiro["fadiga"] = maxi(0, int(guerreiro["fadiga"]) - cura_fadiga)

	var cura_estresse: int = 25 if tem_oca_paje else 12
	guerreiro["estresse"] = maxi(0, int(guerreiro["estresse"]) - cura_estresse)

	var dias: int = int(guerreiro["dias_recuperacao"])
	if dias > 0:
		var reducao_dias: int = 2 if tem_casa_ervas else 1
		dias = maxi(0, dias - reducao_dias)
		guerreiro["dias_recuperacao"] = dias
		if dias == 0:
			guerreiro["ferimento"] = "saudavel"


func purificar_trauma_oca_paje(guerreiro: Dictionary) -> String:
	garantir_campos_clinicos(guerreiro)
	var lista: Array = guerreiro["traumas"] as Array
	if lista.is_empty():
		return ""
	var removido: String = String(lista.pop_front())
	guerreiro["traumas"] = lista
	guerreiro["estresse"] = maxi(0, int(guerreiro["estresse"]) - 40)
	return removido
