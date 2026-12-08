extends Node

signal mochila_alterada(mochila: Dictionary, slots_usados: int, slots_max: int)
signal item_consumido_em_missao(item_id: String, efeito: Dictionary)

const DATA_PATH: String = "res://data/regras/itens_missao.json"

var slots_base: int = 8
var catalogo_itens: Dictionary = {}
var mochila_atual: Dictionary = {} # item_id -> quantidade


func _ready() -> void:
	carregar_catalogo()


func carregar_catalogo() -> void:
	if not FileAccess.file_exists(DATA_PATH):
		push_warning("LoadoutManager: JSON ausente em " + DATA_PATH)
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if parsed is Dictionary:
		var d: Dictionary = parsed as Dictionary
		slots_base = int(d.get("slots_base_esquadrao", 8))
		catalogo_itens = d.get("itens", {}) as Dictionary


func calcular_slots_max(esquadrao: Array[Dictionary]) -> int:
	var total: int = slots_base
	for g: Dictionary in esquadrao:
		if String(g.get("classe", "")) == "curandeiro" and int(g.get("nivel", 1)) >= 2:
			total += 2
	return total


func calcular_slots_usados() -> int:
	var usados: int = 0
	for k_var: Variant in mochila_atual.keys():
		var item_id: String = String(k_var)
		var qtd: int = int(mochila_atual[item_id])
		var info: Dictionary = catalogo_itens.get(item_id, {}) as Dictionary
		usados += qtd * int(info.get("peso_slots", 1))
	return usados


func limpar_mochila() -> void:
	mochila_atual.clear()
	mochila_alterada.emit(mochila_atual.duplicate(), 0, slots_base)


func adicionar_item_mochila(item_id: String, qtd: int, slots_max: int = 8) -> bool:
	if not catalogo_itens.has(item_id) or qtd <= 0:
		return false
	var info: Dictionary = catalogo_itens[item_id] as Dictionary
	var peso: int = int(info.get("peso_slots", 1)) * qtd
	var atual: int = int(mochila_atual.get(item_id, 0))
	var max_p: int = int(info.get("max_pilha", 4))
	if atual + qtd > max_p:
		return false
	if calcular_slots_usados() + peso > slots_max:
		return false
	mochila_atual[item_id] = atual + qtd
	mochila_alterada.emit(mochila_atual.duplicate(), calcular_slots_usados(), slots_max)
	return true


func remover_item_mochila(item_id: String, qtd: int = 1, slots_max: int = 8) -> void:
	var atual: int = int(mochila_atual.get(item_id, 0))
	var novo: int = maxi(0, atual - qtd)
	if novo == 0:
		mochila_atual.erase(item_id)
	else:
		mochila_atual[item_id] = novo
	mochila_alterada.emit(mochila_atual.duplicate(), calcular_slots_usados(), slots_max)


func consumir_item_em_combate(item_id: String, slots_max: int = 8) -> Dictionary:
	var atual: int = int(mochila_atual.get(item_id, 0))
	if atual <= 0 or not catalogo_itens.has(item_id):
		return {}
	remover_item_mochila(item_id, 1, slots_max)
	var info: Dictionary = catalogo_itens[item_id] as Dictionary
	var efeito: Dictionary = (info.get("efeito", {}) as Dictionary).duplicate(true)
	item_consumido_em_missao.emit(item_id, efeito)
	return efeito


func possui_item(item_id: String) -> bool:
	return int(mochila_atual.get(item_id, 0)) > 0


func obter_bonus_passivo_perfuracao() -> float:
	if possui_item("pontas_aco"):
		var info: Dictionary = catalogo_itens.get("pontas_aco", {}) as Dictionary
		var ef: Dictionary = info.get("efeito", {}) as Dictionary
		return float(ef.get("perfuracao_passiva", 0.35))
	return 0.0
