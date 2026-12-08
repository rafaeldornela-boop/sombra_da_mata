extends RefCounted
class_name CampanhaDB

const JSON_PATH: String = "res://data/campanha/campanha_missoes.json"

var data: Dictionary = {}
var missoes_principais: Array[Dictionary] = []
var eventos_dinamicos: Array[Dictionary] = []
var climas: Dictionary = {}

func load_database() -> bool:
	if not FileAccess.file_exists(JSON_PATH):
		push_error("CampanhaDB: arquivo nao encontrado em " + JSON_PATH)
		return false
	var raw_text: String = FileAccess.get_file_as_string(JSON_PATH)
	var parsed: Variant = JSON.parse_string(raw_text)
	if not (parsed is Dictionary):
		push_error("CampanhaDB: JSON invalido.")
		return false
	data = parsed as Dictionary
	missoes_principais.clear()
	eventos_dinamicos.clear()

	var raw_missoes: Array = data.get("missoes_principais", [])
	for item: Variant in raw_missoes:
		if item is Dictionary:
			missoes_principais.append(item as Dictionary)

	var raw_eventos: Array = data.get("eventos_dinamicos", [])
	for ev: Variant in raw_eventos:
		if ev is Dictionary:
			eventos_dinamicos.append(ev as Dictionary)

	var raw_climas: Variant = data.get("climas", {})
	if raw_climas is Dictionary:
		climas = raw_climas as Dictionary
	return true

func _array_has_id(arr: Array, target_id: String) -> bool:
	for item: Variant in arr:
		if String(item) == target_id:
			return true
	return false

func get_mission_by_id(mission_id: String) -> Dictionary:
	for m: Dictionary in missoes_principais:
		if String(m.get("id", "")) == mission_id:
			return m
	return {}

func get_missing_prerequisites(mission_id: String, missoes_concluidas: Array) -> Array[String]:
	var missing: Array[String] = []
	var m: Dictionary = get_mission_by_id(mission_id)
	if m.is_empty():
		return missing
	var reqs_var: Variant = m.get("pre_requisitos", m.get("requisitos", []))
	if reqs_var is Array:
		for r: Variant in (reqs_var as Array):
			var req_id: String = String(r)
			if not _array_has_id(missoes_concluidas, req_id):
				missing.append(req_id)
	return missing

func get_missing_prerequisite_titles(mission_id: String, missoes_concluidas: Array) -> Array[String]:
	var titles: Array[String] = []
	var missing_ids: Array[String] = get_missing_prerequisites(mission_id, missoes_concluidas)
	for req_id: String in missing_ids:
		var req_m: Dictionary = get_mission_by_id(req_id)
		if not req_m.is_empty():
			titles.append(String(req_m.get("titulo", req_id)))
		else:
			titles.append(req_id)
	return titles

func is_mission_unlocked(mission_id: String, missoes_concluidas: Array) -> bool:
	var m: Dictionary = get_mission_by_id(mission_id)
	if m.is_empty():
		return false
	var reqs_var: Variant = m.get("pre_requisitos", m.get("requisitos", []))
	if reqs_var is Array:
		for r: Variant in (reqs_var as Array):
			if not _array_has_id(missoes_concluidas, String(r)):
				return false
	return true

func get_missions_for_pin(pin_id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for m: Dictionary in missoes_principais:
		if String(m.get("pin_id", "")) == pin_id:
			result.append(m)
	return result

func get_missions_by_act(ato: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for m: Dictionary in missoes_principais:
		if int(m.get("ato", 0)) == ato:
			result.append(m)
	return result

func get_available_missions(missoes_concluidas: Array) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for m: Dictionary in missoes_principais:
		var mid: String = String(m.get("id", ""))
		if _array_has_id(missoes_concluidas, mid):
			continue
		if is_mission_unlocked(mid, missoes_concluidas):
			result.append(m)
	return result

func get_available_missions_for_pin(pin_id: String, missoes_concluidas: Array) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for m: Dictionary in get_missions_for_pin(pin_id):
		var mid: String = String(m.get("id", ""))
		if _array_has_id(missoes_concluidas, mid):
			continue
		if is_mission_unlocked(mid, missoes_concluidas):
			result.append(m)
	return result

func get_next_available_mission_for_pin(pin_id: String, missoes_concluidas: Array) -> Dictionary:
	var disponiveis: Array[Dictionary] = get_available_missions_for_pin(pin_id, missoes_concluidas)
	if disponiveis.is_empty():
		return {}
	return disponiveis[0]

func get_weather_info(clima_id: String) -> Dictionary:
	var info: Variant = climas.get(clima_id, {})
	if info is Dictionary:
		return info as Dictionary
	return {}
