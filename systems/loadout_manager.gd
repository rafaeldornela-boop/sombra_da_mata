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


func calcular_slots_dicionario(itens: Dictionary) -> int:
	var usados: int = 0
	for k_var: Variant in itens.keys():
		var item_id: String = String(k_var)
		var qtd: int = int(itens[k_var])
		if qtd <= 0:
			continue
		var info: Dictionary = catalogo_itens.get(item_id, {}) as Dictionary
		usados += qtd * int(info.get("peso_slots", 1))
	return usados


func calcular_slots_usados() -> int:
	return calcular_slots_dicionario(mochila_atual)


func limpar_mochila() -> void:
	mochila_atual.clear()
	mochila_alterada.emit(mochila_atual.duplicate(), 0, slots_base)


func pode_adicionar_item(item_id: String, quantidade: int, slots_max: int = -1) -> Dictionary:
	var limite: int = slots_max if slots_max >= 0 else slots_base
	if not catalogo_itens.has(item_id):
		return {"ok": false, "motivo": "Item desconhecido: %s." % item_id}
	if quantidade <= 0:
		return {"ok": false, "motivo": "Quantidade inválida para %s." % item_id}
	var info: Dictionary = catalogo_itens[item_id] as Dictionary
	var peso_unit: int = int(info.get("peso_slots", 1))
	var peso_total: int = peso_unit * quantidade
	var atual: int = int(mochila_atual.get(item_id, 0))
	var max_p: int = int(info.get("max_pilha", 4))
	if atual + quantidade > max_p:
		return {"ok": false, "motivo": "Limite de pilha excedido para %s (%d/%d)." % [String(info.get("nome", item_id)), atual + quantidade, max_p]}
	var usados: int = calcular_slots_usados()
	if usados + peso_total > limite:
		return {"ok": false, "motivo": "Aió (Bornal) sem capacidade (%d/%d slots)." % [usados + peso_total, limite]}
	return {"ok": true, "motivo": ""}


func validar_lote_mochila(itens: Dictionary, slots_max: int = -1) -> Dictionary:
	var limite: int = slots_max if slots_max >= 0 else slots_base
	var usados: int = 0
	for k_var: Variant in itens.keys():
		var item_id: String = String(k_var)
		var qtd: int = int(itens[k_var])
		if qtd == 0:
			continue
		if qtd < 0:
			return {"ok": false, "motivo": "Quantidade negativa para %s." % item_id, "slots_usados": usados, "slots_max": limite}
		if not catalogo_itens.has(item_id):
			return {"ok": false, "motivo": "Item desconhecido na mochila: %s." % item_id, "slots_usados": usados, "slots_max": limite}
		var info: Dictionary = catalogo_itens[item_id] as Dictionary
		var max_p: int = int(info.get("max_pilha", 4))
		if qtd > max_p:
			return {"ok": false, "motivo": "Limite de pilha excedido para %s (%d/%d)." % [String(info.get("nome", item_id)), qtd, max_p], "slots_usados": usados, "slots_max": limite}
		usados += qtd * int(info.get("peso_slots", 1))
		if usados > limite:
			return {"ok": false, "motivo": "Capacidade do Aió (Bornal) excedida (%d/%d slots)." % [usados, limite], "slots_usados": usados, "slots_max": limite}
	return {"ok": true, "motivo": "", "slots_usados": usados, "slots_max": limite}


func adicionar_item(item_id: String, quantidade: int, slots_max: int = 8) -> bool:
	var val: Dictionary = pode_adicionar_item(item_id, quantidade, slots_max)
	if not bool(val.get("ok", false)):
		return false
	var atual: int = int(mochila_atual.get(item_id, 0))
	mochila_atual[item_id] = atual + quantidade
	mochila_alterada.emit(mochila_atual.duplicate(), calcular_slots_usados(), slots_max)
	return true


func adicionar_item_mochila(item_id: String, qtd: int, slots_max: int = 8) -> bool:
	return adicionar_item(item_id, qtd, slots_max)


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
