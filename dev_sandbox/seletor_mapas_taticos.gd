extends Control

const REGISTRO_PATH: String = "res://data/mapas/registro_mapas.json"

var _mapa_atual_node: Node = null
var _dados: Dictionary = {}

@onready var viewport_holder: Node2D = $MapaHolder
@onready var opt_mapas: OptionButton = $HUD/TopBar/HBox/OptMapas
@onready var lbl_desc: Label = $HUD/BottomBar/LblDesc


func _ready() -> void:
	var ui_mgr: Node = get_node_or_null("/root/UIThemeManager")
	if ui_mgr != null and ui_mgr.has_method("aplicar_tema"):
		ui_mgr.call("aplicar_tema", $HUD)

	if FileAccess.file_exists(REGISTRO_PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(REGISTRO_PATH))
		if parsed is Dictionary:
			_dados = parsed as Dictionary

	var mapas: Dictionary = _dados.get("mapas", {}) as Dictionary
	var chaves: Array = mapas.keys()
	chaves.sort()
	for k_var: Variant in chaves:
		var k: String = String(k_var)
		var info: Dictionary = mapas[k] as Dictionary
		opt_mapas.add_item(String(info.get("nome", k)))
		opt_mapas.set_item_metadata(opt_mapas.item_count - 1, k)

	opt_mapas.item_selected.connect(_carregar_por_indice)
	if opt_mapas.item_count > 0:
		_carregar_por_indice(0)


func _carregar_por_indice(idx: int) -> void:
	var chave: String = String(opt_mapas.get_item_metadata(idx))
	var mapas: Dictionary = _dados.get("mapas", {}) as Dictionary
	if not mapas.has(chave):
		return
	var info: Dictionary = mapas[chave] as Dictionary
	var cena_path: String = String(info.get("cena", ""))
	if _mapa_atual_node != null:
		_mapa_atual_node.queue_free()
		_mapa_atual_node = null

	if ResourceLoader.exists(cena_path):
		var packed: PackedScene = load(cena_path) as PackedScene
		if packed != null:
			_mapa_atual_node = packed.instantiate()
			viewport_holder.add_child(_mapa_atual_node)

	lbl_desc.text = "%s — %s  |  Use WASD / Roda do Mouse / Botão do Meio para explorar." % [
		String(info.get("nome", chave)),
		String(info.get("descricao", ""))
	]
