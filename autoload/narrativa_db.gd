extends Node

const DATA_PATH: String = "res://data/narrativa/briefings_e_dialogos.json"

var _dados: Dictionary = {}
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	carregar_dados()


func carregar_dados() -> void:
	if not FileAccess.file_exists(DATA_PATH):
		push_warning("NarrativaDB: JSON nao encontrado em " + DATA_PATH)
		return
	var raw: String = FileAccess.get_file_as_string(DATA_PATH)
	var parsed: Variant = JSON.parse_string(raw)
	if parsed is Dictionary:
		_dados = parsed as Dictionary


func obter_caminho_retrato(chave_retrato: String) -> String:
	var mapa: Variant = _dados.get("retratos_personagens", {})
	if mapa is Dictionary:
		return String((mapa as Dictionary).get(chave_retrato, ""))
	return ""


func obter_briefing(mission_id: String) -> Dictionary:
	var todos: Variant = _dados.get("briefings_missoes", {})
	if todos is Dictionary:
		var d: Dictionary = todos as Dictionary
		if d.has(mission_id) and d[mission_id] is Dictionary:
			return (d[mission_id] as Dictionary).duplicate(true)
	return {}


func listar_ids_briefings() -> Array[String]:
	var ids: Array[String] = []
	var todos: Variant = _dados.get("briefings_missoes", {})
	if todos is Dictionary:
		for k_var: Variant in (todos as Dictionary).keys():
			ids.append(String(k_var))
	ids.sort()
	return ids


func obter_dilemas() -> Array[Dictionary]:
	var res: Array[Dictionary] = []
	var lista: Variant = _dados.get("dilemas_geoscape", [])
	if lista is Array:
		for item: Variant in (lista as Array):
			if item is Dictionary:
				res.append((item as Dictionary).duplicate(true))
	return res


func obter_dilema_aleatorio() -> Dictionary:
	var lista: Array[Dictionary] = obter_dilemas()
	if lista.is_empty():
		return {}
	return lista[_rng.randi_range(0, lista.size() - 1)]


func obter_passos_tutorial() -> Array[Dictionary]:
	var res: Array[Dictionary] = []
	var lista: Variant = _dados.get("tutorial_missao_1", [])
	if lista is Array:
		for item: Variant in (lista as Array):
			if item is Dictionary:
				res.append((item as Dictionary).duplicate(true))
	return res


func verificar_condicao_fim_campanha() -> String:
	var camp: Node = get_node_or_null("/root/CampaignState")
	if camp == null:
		return ""
	var concluidas: Variant = camp.get("missoes_concluidas")
	if concluidas is Array and (concluidas as Array).has("m15_fogo_nas_caravelas"):
		return "vitoria"
	var avanco: int = int(camp.get("avanco_colonial"))
	if avanco >= 10:
		return "derrota_colonial"
	var furia: int = int(camp.get("furia_da_mata"))
	if furia >= 10:
		return "derrota_furia"
	if camp.has_method("obter_guerreiros_vivos"):
		var vivos: Variant = camp.call("obter_guerreiros_vivos")
		if vivos is Array and (vivos as Array).is_empty():
			return "derrota_elenco"
	return ""
