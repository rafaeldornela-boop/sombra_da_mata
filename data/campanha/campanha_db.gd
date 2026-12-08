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

func get_available_missions(completed_ids: Array[String]) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for m: Dictionary in missoes_principais:
		var mid: String = String(m.get("id", ""))
		if mid in completed_ids:
			continue
		var reqs: Array = m.get("pre_requisitos", [])
		var unlocked: bool = true
		for r: Variant in reqs:
			if not (String(r) in completed_ids):
				unlocked = false
				break
		if unlocked:
			result.append(m)
	return result

func get_weather_info(clima_id: String) -> Dictionary:
	var info: Variant = climas.get(clima_id, {})
	if info is Dictionary:
		return info as Dictionary
	return {}
