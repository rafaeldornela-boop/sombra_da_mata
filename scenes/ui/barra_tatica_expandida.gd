extends CanvasLayer

signal postura_clicada(postura_id: String)
signal modo_grupo_clicado(modo_id: String)
signal habilidade_clicada(chave: String)
signal item_clicado(item_id: String)
signal acao_tatica_clicada(acao_id: String)

@onready var root_ctrl: Control = $Root
@onready var top_status: PanelContainer = $Root/TopStatus
@onready var box_posturas: HBoxContainer = $Root/BottomBar/VBox/Linha1/SecPosturas/RowPosturas
@onready var box_grupos: HBoxContainer = $Root/BottomBar/VBox/Linha1/SecGrupos/RowGrupos
@onready var box_acoes: HBoxContainer = $Root/BottomBar/VBox/Linha1/SecAcoes/RowAcoes
@onready var box_habs: HBoxContainer = $Root/BottomBar/VBox/Linha2/SecHabs/RowHabs
@onready var box_itens: HBoxContainer = $Root/BottomBar/VBox/Linha2/SecItens/RowItens
@onready var box_status: HBoxContainer = $Root/TopStatus/HBox/HBoxStatus
@onready var lbl_info: Label = $Root/TopStatus/HBox/LblInfoAcao

var _botoes_postura: Dictionary = {}
var _botoes_grupo: Dictionary = {}
var _botoes_item: Dictionary = {}
var _labels_item: Dictionary = {}


func _ready() -> void:
	layer = 15
	var ui_mgr: Node = get_node_or_null("/root/UIThemeManager")
	if ui_mgr != null:
		if ui_mgr.has_method("aplicar_tema"):
			ui_mgr.call("aplicar_tema", root_ctrl)
		if ui_mgr.has_method("aplicar_estilo_topbar"):
			ui_mgr.call("aplicar_estilo_topbar", top_status)

	_montar_posturas()
	_montar_grupos()
	_montar_acoes_taticas()
	_montar_habilidades()
	_montar_itens_mochila()
	_montar_badges_status()
	_destacar_postura("DEFENSIVO")
	_destacar_grupo("COESO")

	var lm: Node = get_node_or_null("/root/LoadoutManager")
	if lm != null and lm.has_signal("mochila_alterada"):
		lm.connect("mochila_alterada", Callable(self, "_on_mochila_alterada"))
	_atualizar_contadores_mochila()


func _criar_btn_icone(chave_icone: String, tooltip: String, tam: Vector2 = Vector2(52.0, 52.0)) -> Button:
	var btn: Button = Button.new()
	btn.custom_minimum_size = tam
	btn.tooltip_text = tooltip
	btn.icon = IconesTaticos.obter(chave_icone)
	btn.expand_icon = true
	btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn.focus_mode = Control.FOCUS_NONE
	return btn


func _montar_posturas() -> void:
	var specs: Array[Dictionary] = [
		{"id": "AGRESSIVO", "tip": "Postura AGRESSIVA — Fogo livre e avanço"},
		{"id": "DEFENSIVO", "tip": "Postura DEFENSIVA — Manter formação e cobertura"},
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
		{"id": "COESO", "tip": "Esquadrão Coeso (Todos juntos)"},
		{"id": "SUBGRUPOS_AB", "tip": "Dividir em Subgrupos A e B"},
		{"id": "INDIVIDUAL", "tip": "Controle Individual (Teclas 1–4)"},
	]
	for sp: Dictionary in specs:
		var mid: String = String(sp["id"])
		var btn: Button = _criar_btn_icone(mid, String(sp["tip"]))
		btn.pressed.connect(_on_modo_grupo.bind(mid))
		box_grupos.add_child(btn)
		_botoes_grupo[mid] = btn


func _montar_acoes_taticas() -> void:
	var acoes: Array[Dictionary] = [
		{"id": "alternar_furtivo", "tip": "[SHIFT] Alternar Modo Furtivo"},
		{"id": "pausa_tatica", "tip": "[ESPAÇO] Pausa Tática / Câmera Lenta"},
		{"id": "montar_tocaia", "tip": "Montar Tocaia Camuflada (Descanso / Save)"},
		{"id": "extracao_canoa", "tip": "Sinalizar Extração pela Canoa"},
		{"id": "opcoes", "tip": "[ESC] Pausa e Opções"},
	]
	for ac: Dictionary in acoes:
		var aid: String = String(ac["id"])
		var btn: Button = _criar_btn_icone(aid, String(ac["tip"]), Vector2(52.0, 52.0))
		btn.pressed.connect(func() -> void:
			acao_tatica_clicada.emit(aid)
			lbl_info.text = "Ação Tática: " + String(ac["tip"])
		)
		box_acoes.add_child(btn)


func _montar_habilidades() -> void:
	var habs: Array[Dictionary] = [
		{"k": "hab_lanceiro", "tip": "Lanceiro — Lança / Azagaia (Tecla Q/1)"},
		{"k": "hab_arqueiro", "tip": "Arqueiro — Flecha Silenciosa (Tecla W/2)"},
		{"k": "hab_curandeiro", "tip": "Curandeiro — Cataplasma / Zarabatana (Tecla E/3)"},
		{"k": "hab_paje", "tip": "Pajé — Canto de Calmaria / Visão (Tecla R/4)"},
		{"k": "hab_batedor", "tip": "Batedor — Armadilha / Boleadeira (Tecla T)"},
		{"k": "esp_onca_pintada", "tip": "Espírito: Onça-Pintada"},
		{"k": "esp_jiboia", "tip": "Espírito: Jiboia"},
		{"k": "esp_harpia", "tip": "Espírito: Harpia"},
		{"k": "esp_tamandua_bandeira", "tip": "Espírito: Tamanduá-Bandeira"},
		{"k": "esp_lobo_guara", "tip": "Espírito: Lobo-Guará"},
		{"k": "esp_tatu_canastra", "tip": "Espírito: Tatu-Canastra"},
		{"k": "hab_isca_sonora", "tip": "Isca Sonora de Bambu"},
	]
	for h: Dictionary in habs:
		var hk: String = String(h["k"])
		var btn: Button = _criar_btn_icone(hk, String(h["tip"]), Vector2(46.0, 46.0))
		btn.pressed.connect(func() -> void:
			habilidade_clicada.emit(hk)
			lbl_info.text = "Habilidade / Espírito: " + String(h["tip"])
		)
		box_habs.add_child(btn)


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
			lbl_info.text = "Item da Mochila: " + String(it["tip"])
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
		btn.disabled = (qtd <= 0)
		btn.modulate = Color(1.0, 1.0, 1.0, 1.0) if qtd > 0 else Color(0.55, 0.55, 0.55, 0.65)


func _montar_badges_status() -> void:
	for st: Dictionary in [
		{"k": "status_hemorragia", "tip": "Hemorragia"},
		{"k": "status_veneno", "tip": "Veneno / Curare"},
		{"k": "status_queimadura", "tip": "Queimadura"},
		{"k": "status_desequilibrio", "tip": "Desequilíbrio Espiritual / Trauma"},
	]:
		var tr: TextureRect = TextureRect.new()
		tr.custom_minimum_size = Vector2(34.0, 34.0)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture = IconesTaticos.obter(String(st["k"]))
		tr.tooltip_text = String(st["tip"])
		box_status.add_child(tr)


func definir_info_texto(texto: String) -> void:
	if is_instance_valid(lbl_info):
		lbl_info.text = texto


func _on_postura(pid: String) -> void:
	var tat: Node = get_node_or_null("/root/TaticaEsquadrao")
	if tat != null and tat.has_method("definir_postura"):
		tat.call("definir_postura", pid, "TODOS")
	_destacar_postura(pid)
	postura_clicada.emit(pid)
	lbl_info.text = "Postura Tática ativa: " + pid


func _on_modo_grupo(mid: String) -> void:
	var tat: Node = get_node_or_null("/root/TaticaEsquadrao")
	if tat != null and tat.has_method("definir_modo_controle"):
		tat.call("definir_modo_controle", mid)
	_destacar_grupo(mid)
	modo_grupo_clicado.emit(mid)
	lbl_info.text = "Controle de Grupo: " + mid


func _destacar_postura(pid: String) -> void:
	for k_var: Variant in _botoes_postura.keys():
		var k: String = String(k_var)
		var b: Button = _botoes_postura[k] as Button
		b.modulate = Color(1.2, 1.08, 0.72, 1.0) if k == pid else Color(0.76, 0.76, 0.76, 0.92)


func _destacar_grupo(mid: String) -> void:
	for k_var: Variant in _botoes_grupo.keys():
		var k: String = String(k_var)
		var b: Button = _botoes_grupo[k] as Button
		b.modulate = Color(0.75, 1.2, 1.15, 1.0) if k == mid else Color(0.76, 0.76, 0.76, 0.92)
