extends CanvasLayer

signal postura_clicada(postura_id: String)
signal modo_grupo_clicado(modo_id: String)
signal habilidade_clicada(chave: String)
signal item_clicado(item_id: String)
signal acao_tatica_clicada(acao_id: String)

@onready var root_ctrl: Control = $Root
@onready var bottom_bar: PanelContainer = $Root/BottomBar
@onready var box_retratos: HBoxContainer = $Root/BottomBar/HBoxFaixa/RowRetratos
@onready var box_posturas: HBoxContainer = $Root/BottomBar/HBoxFaixa/RowPosturas
@onready var box_grupos: HBoxContainer = $Root/BottomBar/HBoxFaixa/RowGrupos
@onready var box_itens: HBoxContainer = $Root/BottomBar/HBoxFaixa/RowItens

var _botoes_postura: Dictionary = {}
var _botoes_grupo: Dictionary = {}
var _botoes_item: Dictionary = {}
var _labels_item: Dictionary = {}
var _cards_retrato: Array[Dictionary] = []

const PORTRAIT_MAP: Dictionary = {
	"lanceiro": "res://assets/sprites/portraits/retrato_lanceiro.png",
	"arqueiro": "res://assets/sprites/portraits/retrato_arqueiro.png",
	"curandeiro": "res://assets/sprites/portraits/retrato_curandeiro.png",
	"paje": "res://assets/sprites/portraits/retrato_paje.png",
	"batedor": "res://assets/sprites/portraits/retrato_batedor.png",
}


func _ready() -> void:
	layer = 15
	var ui_mgr: Node = get_node_or_null("/root/UIThemeManager")
	if ui_mgr != null:
		if ui_mgr.has_method("aplicar_tema"):
			ui_mgr.call("aplicar_tema", root_ctrl)
		if ui_mgr.has_method("aplicar_estilo_topbar"):
			ui_mgr.call("aplicar_estilo_topbar", bottom_bar)

	_montar_retratos_bando()
	_montar_posturas()
	_montar_grupos()
	_montar_itens_mochila()
	_destacar_postura("DEFENSIVO")
	_destacar_grupo("COESO")

	var lm: Node = get_node_or_null("/root/LoadoutManager")
	if lm != null and lm.has_signal("mochila_alterada"):
		lm.connect("mochila_alterada", Callable(self, "_on_mochila_alterada"))
	_atualizar_contadores_mochila()


func _process(_delta: float) -> void:
	_atualizar_retratos_bando()


func _criar_btn_icone(chave_icone: String, tooltip: String, tam: Vector2 = Vector2(52.0, 52.0)) -> Button:
	var btn: Button = Button.new()
	btn.custom_minimum_size = tam
	btn.tooltip_text = tooltip
	btn.icon = IconesTaticos.obter(chave_icone)
	btn.expand_icon = true
	btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn.focus_mode = Control.FOCUS_NONE
	btn.flat = true
	var sb_empty: StyleBoxEmpty = StyleBoxEmpty.new()
	btn.add_theme_stylebox_override("normal", sb_empty)
	btn.add_theme_stylebox_override("hover", sb_empty)
	btn.add_theme_stylebox_override("pressed", sb_empty)
	btn.add_theme_stylebox_override("focus", sb_empty)
	btn.add_theme_stylebox_override("disabled", sb_empty)
	return btn


func _montar_retratos_bando() -> void:
	for c: Node in box_retratos.get_children():
		c.queue_free()
	_cards_retrato.clear()

	for i: int in range(4):
		var card: VBoxContainer = VBoxContainer.new()
		card.custom_minimum_size = Vector2(56.0, 78.0)
		card.add_theme_constant_override("separation", 2)

		var tex_rect: TextureRect = TextureRect.new()
		tex_rect.custom_minimum_size = Vector2(48.0, 48.0)
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		card.add_child(tex_rect)

		var bar_hp: ProgressBar = ProgressBar.new()
		bar_hp.custom_minimum_size = Vector2(52.0, 6.0)
		bar_hp.show_percentage = false
		bar_hp.max_value = 100.0
		bar_hp.value = 100.0
		var sb_hp_fill: StyleBoxFlat = StyleBoxFlat.new()
		sb_hp_fill.bg_color = Color(0.24, 0.84, 0.44, 0.95)
		bar_hp.add_theme_stylebox_override("fill", sb_hp_fill)
		card.add_child(bar_hp)

		var bar_abalo: ProgressBar = ProgressBar.new()
		bar_abalo.custom_minimum_size = Vector2(52.0, 5.0)
		bar_abalo.show_percentage = false
		bar_abalo.max_value = 100.0
		bar_abalo.value = 0.0
		var sb_ab_fill: StyleBoxFlat = StyleBoxFlat.new()
		sb_ab_fill.bg_color = Color(0.28, 0.78, 0.88, 0.95)
		bar_abalo.add_theme_stylebox_override("fill", sb_ab_fill)
		card.add_child(bar_abalo)

		box_retratos.add_child(card)
		_cards_retrato.append({
			"card": card,
			"tex": tex_rect,
			"hp": bar_hp,
			"abalo": bar_abalo,
			"classe": "",
		})


func _atualizar_retratos_bando() -> void:
	var guerreiros: Array[Node] = get_tree().get_nodes_in_group("guerreiros")
	if guerreiros.is_empty():
		guerreiros = get_tree().get_nodes_in_group("esquadrao")
	for i: int in range(_cards_retrato.size()):
		var entry: Dictionary = _cards_retrato[i]
		var card: VBoxContainer = entry["card"] as VBoxContainer
		if i >= guerreiros.size() or not is_instance_valid(guerreiros[i]):
			card.visible = false
			continue
		var g: Node = guerreiros[i]
		card.visible = true
		var cls: String = String(g.get("classe_id")) if g.get("classe_id") != null else "lanceiro"
		var tex_rect: TextureRect = entry["tex"] as TextureRect
		if String(entry.get("classe", "")) != cls:
			entry["classe"] = cls
			var p_path: String = String(PORTRAIT_MAP.get(cls, PORTRAIT_MAP["lanceiro"]))
			if ResourceLoader.exists(p_path):
				tex_rect.texture = load(p_path) as Texture2D

		var hp_val: float = float(g.get("hp")) if g.get("hp") != null else 100.0
		var max_hp_val: float = float(g.get("max_hp")) if g.get("max_hp") != null else 100.0
		var est_val: float = float(g.get("estresse")) if g.get("estresse") != null else 0.0
		var alive_flag: bool = bool(g.get("alive")) if g.get("alive") != null else true

		var bar_hp: ProgressBar = entry["hp"] as ProgressBar
		bar_hp.max_value = maxf(max_hp_val, 1.0)
		bar_hp.value = clampf(hp_val, 0.0, max_hp_val)

		var bar_ab: ProgressBar = entry["abalo"] as ProgressBar
		bar_ab.value = clampf(est_val, 0.0, 100.0)

		tex_rect.modulate = Color(1.0, 1.0, 1.0, 1.0) if alive_flag else Color(0.32, 0.24, 0.24, 0.55)
		card.tooltip_text = "%s — Vitalidade: %d/%d | Abalo: %d%%" % [
			String(g.get("nome_exibicao")) if g.get("nome_exibicao") != null else String(g.name),
			int(roundf(hp_val)),
			int(roundf(max_hp_val)),
			int(roundf(est_val)),
		]


func _montar_posturas() -> void:
	var specs: Array[Dictionary] = [
		{"id": "AGRESSIVO", "tip": "Postura AGRESSIVA — Fogo livre e avanço"},
		{"id": "DEFENSIVO", "tip": "Postura DEFENSIVA — Manter formação e buscar abrigo"},
		{"id": "FURTIVO_SEGURAR_FOGO", "tip": "Postura FURTIVA — Segurar fogo e manter ocultação"},
		{"id": "FOCO_DE_FOGO", "tip": "Postura FOCO DE FOGO — Concentrar disparos no alvo marcado"},
	]
	for sp: Dictionary in specs:
		var pid: String = String(sp["id"])
		var btn: Button = _criar_btn_icone(pid, String(sp["tip"]))
		btn.pressed.connect(_on_postura.bind(pid))
		box_posturas.add_child(btn)
		_botoes_postura[pid] = btn


func _montar_grupos() -> void:
	var specs: Array[Dictionary] = [
		{"id": "COESO", "tip": "Bando Coeso (Todos juntos)"},
		{"id": "SUBGRUPOS_AB", "tip": "Subgrupos A/B ([TAB] alterna)"},
		{"id": "INDIVIDUAL", "tip": "Controle Individual ([TAB] alterna)"},
	]
	for sp: Dictionary in specs:
		var mid: String = String(sp["id"])
		var btn: Button = _criar_btn_icone(mid, String(sp["tip"]))
		btn.pressed.connect(_on_modo_grupo.bind(mid))
		box_grupos.add_child(btn)
		_botoes_grupo[mid] = btn


func _montar_itens_mochila() -> void:
	var itens: Array[Dictionary] = [
		{"id": "cataplasmas", "tip": "Cataplasma Herbal"},
		{"id": "ervas_rituais", "tip": "Ervas Rituais (Tocaia)"},
		{"id": "flechas_incendiarias", "tip": "Flechas Incendiárias"},
		{"id": "dardos_curare", "tip": "Dardos de Curare"},
		{"id": "iscas_sonoras", "tip": "Isca Sonora"},
		{"id": "armadilhas_estaca", "tip": "Armadilha de Estacas"},
		{"id": "pontas_aco", "tip": "Pontas de Aço"},
		{"id": "tonico_estamina", "tip": "Tônico de Guaraná"},
	]
	for it: Dictionary in itens:
		var iid: String = String(it["id"])
		var btn: Button = _criar_btn_icone(iid, String(it["tip"]), Vector2(46.0, 46.0))
		var badge: Label = Label.new()
		badge.text = "0"
		badge.add_theme_font_size_override("font_size", 11)
		badge.add_theme_color_override("font_color", Color(1.0, 0.92, 0.62, 1.0))
		badge.position = Vector2(30.0, 28.0)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(badge)

		btn.pressed.connect(func() -> void:
			item_clicado.emit(iid)
		)
		box_itens.add_child(btn)
		_botoes_item[iid] = btn
		_labels_item[iid] = badge


func _on_mochila_alterada(_mochila: Dictionary, _usados: int, _max_slots: int) -> void:
	_atualizar_contadores_mochila()


func _atualizar_contadores_mochila() -> void:
	var lm: Node = get_node_or_null("/root/LoadoutManager")
	var mochila: Dictionary = {}
	if lm != null and "mochila_atual" in lm:
		mochila = lm.get("mochila_atual") as Dictionary
	for k_var: Variant in _botoes_item.keys():
		var iid: String = String(k_var)
		var qtd: int = int(mochila.get(iid, 0))
		var btn: Button = _botoes_item[iid] as Button
		var lbl: Label = _labels_item[iid] as Label
		lbl.text = str(qtd)
		btn.visible = (qtd > 0)
		btn.disabled = (qtd <= 0)


func definir_info_texto(_texto: String) -> void:
	pass


func _on_postura(pid: String) -> void:
	var tat: Node = get_node_or_null("/root/TaticaEsquadrao")
	if tat != null and tat.has_method("definir_postura"):
		tat.call("definir_postura", pid, "TODOS")
	_destacar_postura(pid)
	postura_clicada.emit(pid)


func _on_modo_grupo(mid: String) -> void:
	var tat: Node = get_node_or_null("/root/TaticaEsquadrao")
	if tat != null and tat.has_method("definir_modo_controle"):
		tat.call("definir_modo_controle", mid)
	_destacar_grupo(mid)
	modo_grupo_clicado.emit(mid)


func _destacar_postura(pid: String) -> void:
	for k_var: Variant in _botoes_postura.keys():
		var k: String = String(k_var)
		var b: Button = _botoes_postura[k] as Button
		b.modulate = Color(1.22, 1.08, 0.72, 1.0) if k == pid else Color(0.70, 0.70, 0.70, 0.85)


func _destacar_grupo(mid: String) -> void:
	for k_var: Variant in _botoes_grupo.keys():
		var k: String = String(k_var)
		var b: Button = _botoes_grupo[k] as Button
		b.modulate = Color(0.75, 1.22, 1.15, 1.0) if k == mid else Color(0.70, 0.70, 0.70, 0.85)
