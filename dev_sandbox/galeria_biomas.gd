extends Node2D

const BIOME_LIST: Array[Dictionary] = [
	{"id": "margem_rio", "nome": "[1] Margem e Foz do Rio", "ts": "res://assets/tilesets/tileset_margem_rio.tres"},
	{"id": "ruinas_serra", "nome": "[2] Planalto das Ruinas e Serra", "ts": "res://assets/tilesets/tileset_ruinas_serra.tres"},
	{"id": "pantano_seco", "nome": "[3] Pantano Seco (Corpo-Seco)", "ts": "res://assets/tilesets/tileset_pantano_seco.tres"},
	{"id": "charco_fogo", "nome": "[4] Charco em Chamas (Boitata)", "ts": "res://assets/tilesets/tileset_charco_fogo.tres"},
	{"id": "forte_colonial", "nome": "[5] Forte Colonial e Cais", "ts": "res://assets/tilesets/tileset_forte_colonial.tres"}
]

var current_idx: int = 0

@onready var tile_layer: TileMapLayer = $TileMapLayer
@onready var lbl_info: Label = $HUD/TopBar/LblInfo

func _ready() -> void:
	_load_biome(0)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var k: InputEventKey = event as InputEventKey
		if not k.pressed:
			return
		if k.keycode == KEY_1:
			_load_biome(0)
		elif k.keycode == KEY_2:
			_load_biome(1)
		elif k.keycode == KEY_3:
			_load_biome(2)
		elif k.keycode == KEY_4:
			_load_biome(3)
		elif k.keycode == KEY_5:
			_load_biome(4)

func _load_biome(idx: int) -> void:
	current_idx = clampi(idx, 0, BIOME_LIST.size() - 1)
	var item: Dictionary = BIOME_LIST[current_idx]
	var ts_path: String = String(item.get("ts", ""))
	if ResourceLoader.exists(ts_path):
		tile_layer.tile_set = load(ts_path) as TileSet
	tile_layer.clear()
	for r: int in range(4):
		for c: int in range(4):
			tile_layer.set_cell(Vector2i(c, r), 0, Vector2i(c, r))
	lbl_info.text = "Bioma Atual: %s   |   Teclas [1]-[5] trocam de bioma (grade 4x4 de 256px)" % String(item.get("nome", ""))
