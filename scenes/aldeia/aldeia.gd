extends Control

signal open_geoscape_requested()

const GEOSCAPE_SCENE_PATH: String = "res://scenes/geoscape/mapa_regional.tscn"
const MENU_SCENE_PATH: String = "res://scenes/menu/menu_principal.tscn"
const PAJE_PORTRAIT_PATH: String = "res://assets/sprites/portraits/retrato_paje.png"

const ZONES: Array[Dictionary] = [
	{"id": "paje", "pos": Vector2(0.14, 0.54), "icon": "oca_paje", "sub": "Purificar Abalo Espiritual, Espíritos-Guia e Ramo Ancestral"},
	{"id": "ervas", "pos": Vector2(0.34, 0.52), "icon": "casa_ervas", "sub": "Curar feridos, preparar suprimentos e Ramo Botânico"},
	{"id": "conselho", "pos": Vector2(0.51, 0.64), "icon": "fogueira_conselho", "sub": "Firmar alianças com povos vizinhos e expandir o Bando"},
	{"id": "oficina", "pos": Vector2(0.70, 0.51), "icon": "oficina_guerrilha", "sub": "Forjar armas, munições e Ramo Contra-Colonial"},
	{"id": "treino", "pos": Vector2(0.87, 0.58), "icon": "terreiro_treino", "sub": "Consagrar guerreiros e rotacionar os Bandos Onça, Harpia e Jiboia"},
]

const OBJETIVOS_ESTRUTURAS: Dictionary = {
	"paje": "Purifique o Abalo Espiritual e traumas, vincule Espíritos-Guia (Nv.2+) e estude fraquezas do folclore.",
	"ervas": "Cure ferimentos com cataplasmas, fabrique suprimentos botânicos e avance o Ramo Botânico.",
	"conselho": "Expanda o limite do Bando e firme alianças com os povos vizinhos que você socorreu na mata.",
	"oficina": "Forje munições especiais e armadilhas de guerrilha, e pesquise táticas contra-coloniais.",
	"treino": "Consagre novos guerreiros no Rito e organize a rotação de Cansaço entre os Bandos Onça, Harpia e Jiboia.",
}

var current_zone_id: String = ""
var zone_nodes: Dictionary = {}
var _bar_colonial: PanelContainer = null
var _bar_furia: PanelContainer = null

@onready var hud_bar: PanelContainer = $TopHUD
@onready var lbl_mantimentos: Label = $TopHUD/HBox/ResMantimentos/LblVal
@onready var lbl_botanica: Label = $TopHUD/HBox/ResBotanica/LblVal
@onready var lbl_espolio: Label = $TopHUD/HBox/ResEspolio/LblVal
@onready var lbl_harmonia: Label = $TopHUD/HBox/ResHarmonia/LblVal
@onready var lbl_clocks: Label = $TopHUD/HBox/LblClocks
@onready var btn_descansar: Button = $TopHUD/HBox/BtnDescansar
@onready var btn_salvar: Button = $TopHUD/HBox/BtnSalvar
@onready var btn_menu: Button = $TopHUD/HBox/BtnMenu
@onready var clocks_bar: HBoxContainer = $ClocksBar
@onready var hotspots_layer: Control = $HotspotsLayer
@onready var paje_banner: PanelContainer = $PajeGuideBanner
@onready var paje_portrait_slot: Control = $PajeGuideBanner/HBox/PortraitSlot
@onready var lbl_paje_speaker: Label = $PajeGuideBanner/HBox/VBox/LblSpeaker
@onready var lbl_paje_texto: Label = $PajeGuideBanner/HBox/VBox/LblTexto
@onready var btn_partir_canoa: Button = $BtnPartirCanoa
@onready var modal_dim: ColorRect = $ModalDim
@onready var modal_panel: PanelContainer = $ModalDim/ModalPanel
@onready var modal_icon: TextureRect = $ModalDim/ModalPanel/Margin/VBox/Header/ModalIcon
@onready var modal_title: Label = $ModalDim/ModalPanel/Margin/VBox/Header/ModalTitle
@onready var btn_fechar: Button = $ModalDim/ModalPanel/Margin/VBox/Header/BtnFechar
@onready var objective_bar: PanelContainer = $ModalDim/ModalPanel/Margin/VBox/ObjectiveBar
@onready var lbl_modal_objective: Label = $ModalDim/ModalPanel/Margin/VBox/ObjectiveBar/LblObjective
@onready var modal_scroll: ScrollContainer = $ModalDim/ModalPanel/Margin/VBox/Scroll
@onready var modal_body: VBoxContainer = $ModalDim/ModalPanel/Margin/VBox/Scroll/ModalBody
@onready var toast_label: Label = $ToastLabel


func _ready() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	UIThemeManager.aplicar_tema(self)
	UIThemeManager.aplicar_estilo_topbar(hud_bar)
	UIThemeManager.aplicar_fonte_titulo(modal_title, 19)
	UIThemeManager.aplicar_estilo_botao_destaque(btn_partir_canoa)

	var sb_obj: StyleBoxFlat = UIThemeManager.criar_card_interno()
	sb_obj.bg_color = Color(0.11, 0.09, 0.06, 0.92)
	sb_obj.border_color = Color(0.72, 0.56, 0.28, 0.85)
	sb_obj.content_margin_top = 6.0
	sb_obj.content_margin_bottom = 6.0
	objective_bar.add_theme_stylebox_override("panel", sb_obj)

	var sb_banner: StyleBoxFlat = UIThemeManager.criar_placa_estrutura(false)
	sb_banner.bg_color = Color(0.07, 0.09, 0.07, 0.92)
	paje_banner.add_theme_stylebox_override("panel", sb_banner)
	UIThemeManager.aplicar_fonte_titulo(lbl_paje_speaker, 14)

	if ResourceLoader.exists(PAJE_PORTRAIT_PATH):
		var p_tex: Texture2D = load(PAJE_PORTRAIT_PATH) as Texture2D
		var mold: Control = UIThemeManager.criar_moldura_retrato(p_tex, 64.0)
		paje_portrait_slot.add_child(mold)

	modal_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	modal_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	modal_dim.visible = false
	toast_label.visible = false

	btn_descansar.pressed.connect(func() -> void: CampaignState.descansar_dia_aldeia())
	btn_salvar.pressed.connect(func() -> void: CampaignState.salvar_campanha())
	btn_menu.pressed.connect(func() -> void: get_tree().change_scene_to_file(MENU_SCENE_PATH))
	btn_fechar.pressed.connect(_close_modal)
	btn_partir_canoa.pressed.connect(func() -> void: _on_zone_clicked("canoa"))

	CampaignState.state_changed.connect(_refresh_all)
	CampaignState.resources_changed.connect(_refresh_all)
	CampaignState.roster_changed.connect(_refresh_all)
	CampaignState.research_changed.connect(_refresh_all)
	CampaignState.alliances_changed.connect(_refresh_all)
	CampaignState.state_message.connect(_show_toast)

	AudioManager.tocar_musica("aldeia")
	AudioManager.tocar_ambiente("mata_noturna")

	_build_clocks()
	_build_hotspots()
	_refresh_hud()
	_refresh_paje_banner()
	_refresh_alert_badges()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and modal_dim.visible:
		_close_modal()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and not ke.echo and ke.keycode == KEY_F9:
			CampaignState.modo_dev_desbloqueio = not CampaignState.modo_dev_desbloqueio
			var estado_txt: String = "ATIVADO (todas as estruturas e tribos liberadas)" if CampaignState.modo_dev_desbloqueio else "DESATIVADO (progressão normal)"
			_show_toast("Modo Desenvolvedor [F9]: %s" % estado_txt)
			_build_hotspots()
			_refresh_all()
			get_viewport().set_input_as_handled()


func _build_clocks() -> void:
	for c: Node in clocks_bar.get_children():
		c.queue_free()
	_bar_colonial = UIThemeManager.criar_barra_avanco_colonial(
		CampaignState.avanco_colonial,
		10,
		"Mede o cerco português sobre o território. Se chegar a 10/10, a Aldeia é cercada."
	)
	clocks_bar.add_child(_bar_colonial)

	_bar_furia = UIThemeManager.criar_barra_relogio_segmentada(
		"Fúria da Mata",
		CampaignState.furia_da_mata,
		10,
		Color(0.20, 0.80, 0.72, 1.0),
		"Fúria da Mata: mede o desequilíbrio dos espíritos do folclore. Se chegar a 10/10, a floresta se volta contra a Aldeia."
	)
	clocks_bar.add_child(_bar_furia)
	_bar_furia.visible = CampaignState.relogio_furia_visivel()


func _build_hotspots() -> void:
	for child: Node in hotspots_layer.get_children():
		child.queue_free()
	zone_nodes.clear()

	for z: Dictionary in ZONES:
		var zid: String = String(z["id"])
		var nome_exib: String = UIThemeManager.nome_estrutura(zid)
		var sub_txt: String = String(z["sub"])
		var desbloqueada: bool = CampaignState.estrutura_desbloqueada(zid)
		var pos_norm: Vector2 = z["pos"] as Vector2

		var holder: Control = Control.new()
		holder.anchor_left = pos_norm.x
		holder.anchor_right = pos_norm.x
		holder.anchor_top = pos_norm.y
		holder.anchor_bottom = pos_norm.y
		holder.offset_left = -104.0
		holder.offset_right = 104.0
		holder.offset_top = -34.0
		holder.offset_bottom = 34.0
		hotspots_layer.add_child(holder)

		var placa: PanelContainer = PanelContainer.new()
		placa.set_anchors_preset(Control.PRESET_FULL_RECT)
		placa.add_theme_stylebox_override("panel", UIThemeManager.criar_placa_estrutura(false))
		placa.mouse_filter = Control.MOUSE_FILTER_PASS
		placa.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if desbloqueada else Control.CURSOR_FORBIDDEN
		placa.tooltip_text = ("%s\n%s" % [nome_exib, sub_txt]) if desbloqueada else "Será liberado no decorrer da campanha"
		holder.add_child(placa)

		var hbox: HBoxContainer = HBoxContainer.new()
		hbox.alignment = BoxContainer.ALIGNMENT_CENTER
		hbox.add_theme_constant_override("separation", 8)
		hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		placa.add_child(hbox)

		var icon_holder: Control = Control.new()
		icon_holder.custom_minimum_size = Vector2(40, 40)
		icon_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hbox.add_child(icon_holder)

		var icon_rect: TextureRect = TextureRect.new()
		icon_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.texture = UIThemeManager.obter_icone(String(z["icon"]))
		icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon_holder.add_child(icon_rect)

		var badge: TextureRect = TextureRect.new()
		badge.name = "AlertBadge"
		badge.texture = UIThemeManager.obter_icone("alerta_trauma")
		badge.custom_minimum_size = Vector2(22, 22)
		badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		badge.position = Vector2(22, -6)
		badge.visible = false
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon_holder.add_child(badge)

		var lbl: Label = Label.new()
		lbl.text = nome_exib if desbloqueada else ("🔒 " + nome_exib)
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIThemeManager.aplicar_fonte_titulo(lbl, 13)
		lbl.add_theme_color_override("font_color", Color(0.98, 0.91, 0.72, 1.0) if desbloqueada else Color(0.62, 0.60, 0.55, 0.85))
		hbox.add_child(lbl)

		if not desbloqueada:
			placa.modulate = Color(0.65, 0.65, 0.65, 0.52)

		var click_btn: Button = Button.new()
		click_btn.set_anchors_preset(Control.PRESET_FULL_RECT)
		click_btn.flat = true
		click_btn.focus_mode = Control.FOCUS_NONE
		click_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if desbloqueada else Control.CURSOR_FORBIDDEN
		click_btn.tooltip_text = placa.tooltip_text
		var sb_empty: StyleBoxEmpty = StyleBoxEmpty.new()
		click_btn.add_theme_stylebox_override("normal", sb_empty)
		click_btn.add_theme_stylebox_override("hover", sb_empty)
		click_btn.add_theme_stylebox_override("pressed", sb_empty)
		click_btn.add_theme_stylebox_override("focus", sb_empty)
		holder.add_child(click_btn)

		click_btn.mouse_entered.connect(func() -> void:
			if not desbloqueada:
				return
			AudioManager.tocar_sfx("ui_hover")
			placa.add_theme_stylebox_override("panel", UIThemeManager.criar_placa_estrutura(true))
			var tw: Tween = create_tween()
			tw.tween_property(placa, "scale", Vector2(1.04, 1.04), 0.10)
		)
		click_btn.mouse_exited.connect(func() -> void:
			if not desbloqueada:
				return
			placa.add_theme_stylebox_override("panel", UIThemeManager.criar_placa_estrutura(false))
			var tw: Tween = create_tween()
			tw.tween_property(placa, "scale", Vector2(1.0, 1.0), 0.10)
		)
		click_btn.pressed.connect(func() -> void:
			AudioManager.tocar_sfx("ui_clique")
			_on_zone_clicked(zid)
		)

		zone_nodes[zid] = {"holder": holder, "placa": placa, "btn": click_btn, "badge": badge}


func _refresh_all() -> void:
	_refresh_hud()
	_refresh_paje_banner()
	_refresh_alert_badges()
	if modal_dim.visible and current_zone_id != "":
		_populate_modal(current_zone_id)


func _refresh_hud() -> void:
	lbl_mantimentos.text = str(CampaignState.mantimentos)
	lbl_botanica.text = str(CampaignState.botanica)
	lbl_espolio.text = str(CampaignState.espolio_colonial)
	lbl_harmonia.text = str(CampaignState.harmonia)
	var est_txt: String = "Seca" if CampaignState.estacao_atual == "seca" else "Chuvas"
	var dev_tag: String = "  [DEV F9]" if CampaignState.modo_dev_desbloqueio else ""
	lbl_clocks.text = "Dia %d (%s)  ·  Travessias: %d/15%s" % [
		CampaignState.dia_atual, est_txt, CampaignState.missoes_concluidas.size(), dev_tag
	]

	if _bar_colonial != null:
		UIThemeManager.atualizar_barra_avanco_colonial(
			_bar_colonial, CampaignState.avanco_colonial, 10
		)
	if _bar_furia != null:
		_bar_furia.visible = CampaignState.relogio_furia_visivel()
		UIThemeManager.atualizar_barra_relogio_segmentada(
			_bar_furia, "Fúria da Mata", CampaignState.furia_da_mata, 10, Color(0.20, 0.80, 0.72, 1.0)
		)


func _refresh_paje_banner() -> void:
	var n_conc: int = CampaignState.missoes_concluidas.size()
	if n_conc == 0:
		paje_banner.visible = true
		lbl_paje_texto.text = "Dia 1: Os invasores ergueram um posto na margem oeste. Clique em \"PARTIR PELA CANOA · MAPA\" para iniciar a Travessia 1 — Pólvora na Chuva."
	elif n_conc == 1:
		paje_banner.visible = true
		lbl_paje_texto.text = "Casa de Ervas e Oca das Armas liberadas! Cure ferimentos com cataplasmas e forje munições antes da próxima Travessia."
	elif n_conc == 2:
		paje_banner.visible = true
		lbl_paje_texto.text = "A Oca do Pajé despertou e o relógio de Fúria da Mata acendeu. Purifique o Abalo Espiritual e vincule Espíritos-Guia."
	elif n_conc == 3:
		paje_banner.visible = true
		lbl_paje_texto.text = "Terreiro de Rito aberto! Consagre novos guerreiros e alterne o Cansaço entre os Bandos Onça, Harpia e Jiboia."
	else:
		paje_banner.visible = false


func _refresh_alert_badges() -> void:
	if zone_nodes.has("paje"):
		var b_paje: TextureRect = (zone_nodes["paje"] as Dictionary)["badge"] as TextureRect
		b_paje.visible = CampaignState.estrutura_desbloqueada("paje") and CampaignState.has_any_trauma()
	if zone_nodes.has("ervas"):
		var b_ervas: TextureRect = (zone_nodes["ervas"] as Dictionary)["badge"] as TextureRect
		b_ervas.visible = CampaignState.estrutura_desbloqueada("ervas") and CampaignState.has_any_wounded()


func _on_zone_clicked(zone_id: String) -> void:
	if not CampaignState.estrutura_desbloqueada(zone_id):
		_show_toast("%s será liberada no decorrer da campanha." % UIThemeManager.nome_estrutura(zone_id))
		return
	if zone_id == "canoa":
		open_geoscape_requested.emit()
		if ResourceLoader.exists(GEOSCAPE_SCENE_PATH):
			get_tree().change_scene_to_file(GEOSCAPE_SCENE_PATH)
		return
	current_zone_id = zone_id
	_populate_modal(zone_id)
	modal_dim.visible = true


func _close_modal() -> void:
	modal_dim.visible = false
	current_zone_id = ""


func _populate_modal(zone_id: String) -> void:
	for child: Node in modal_body.get_children():
		child.queue_free()

	lbl_modal_objective.text = String(OBJETIVOS_ESTRUTURAS.get(zone_id, ""))

	match zone_id:
		"paje":
			modal_title.text = "OCA DO PAJÉ · PURIFICAÇÃO & ESPÍRITOS-GUIA"
			modal_icon.texture = UIThemeManager.obter_icone("oca_paje")
			_build_paje_ui()
		"ervas":
			modal_title.text = "CASA DE ERVAS · CURA & RAMO BOTÂNICO"
			modal_icon.texture = UIThemeManager.obter_icone("casa_ervas")
			_build_ervas_ui()
		"oficina":
			modal_title.text = "OCA DAS ARMAS · FORJA & RAMO CONTRA-COLONIAL"
			modal_icon.texture = UIThemeManager.obter_icone("oficina_guerrilha")
			_build_oficina_ui()
		"conselho":
			modal_title.text = "FOGUEIRA DO CONSELHO · ALIANÇAS & BANDO"
			modal_icon.texture = UIThemeManager.obter_icone("fogueira_conselho")
			_build_conselho_ui()
		"treino":
			modal_title.text = "TERREIRO DE RITO · CONSAGRAÇÃO & BANDOS"
			modal_icon.texture = UIThemeManager.obter_icone("terreiro_treino")
			_build_treino_ui()

	UIThemeManager.conectar_sons_recursivo(modal_body)


func _add_section_label(text_val: String) -> void:
	var lbl: Label = Label.new()
	lbl.text = text_val
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UIThemeManager.aplicar_fonte_titulo(lbl, 16)
	lbl.add_theme_color_override("font_color", Color(0.96, 0.85, 0.54, 1.0))
	modal_body.add_child(lbl)


func _make_card_panel() -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", UIThemeManager.criar_card_interno())
	modal_body.add_child(card)
	return card


func _build_paje_ui() -> void:
	_add_section_label("Purificação de Abalo Espiritual & Vínculo de Espírito-Guia (Nv.2+)")
	var esp_keys: Array = ProgressaoManager.espiritos.keys()
	esp_keys.sort()

	for i: int in range(CampaignState.elenco.size()):
		var g: Dictionary = CampaignState.elenco[i]
		if not bool(g.get("vivo", true)):
			continue
		var card: PanelContainer = _make_card_panel()
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		card.add_child(row)

		var ret_tex: Texture2D = load(String(g.get("retrato", ""))) as Texture2D if ResourceLoader.exists(String(g.get("retrato", ""))) else UIThemeManager.obter_icone("oca_paje")
		row.add_child(UIThemeManager.criar_moldura_retrato(ret_tex, 76.0))

		var col: VBoxContainer = VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 6)
		row.add_child(col)

		var tr_arr: Array = g.get("traumas", []) as Array
		var tr_txt: String = ", ".join(tr_arr) if not tr_arr.is_empty() else "Nenhum"
		var esp_id: String = String(g.get("espirito", ""))
		var esp_nome: String = String((ProgressaoManager.espiritos.get(esp_id, {}) as Dictionary).get("nome", "Sem Vínculo"))
		var info: Label = Label.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.text = "%s (%s · Nv.%d)  |  Espírito: %s\nAbalo Espiritual: %d%%  |  Traumas: %s" % [
			String(g.get("nome", "")), UIThemeManager.nome_classe(String(g.get("classe", ""))), int(g.get("nivel", 1)),
			esp_nome, int(g.get("estresse", 0)), tr_txt
		]
		col.add_child(info)

		var actions: HBoxContainer = HBoxContainer.new()
		actions.add_theme_constant_override("separation", 8)
		col.add_child(actions)

		var btn_pur: Button = Button.new()
		btn_pur.text = "Purificar (-6 Harm.)"
		btn_pur.custom_minimum_size = Vector2(170, 36)
		btn_pur.disabled = tr_arr.is_empty() and int(g.get("estresse", 0)) <= 0
		var idx_copy: int = i
		btn_pur.pressed.connect(func() -> void: CampaignState.purificar_guerreiro(idx_copy))
		actions.add_child(btn_pur)

		var ja_vinculado: bool = esp_id != ""
		var nivel_ok: bool = int(g.get("nivel", 1)) >= ProgressaoManager.nivel_ritual_espirito

		var opt_esp: OptionButton = OptionButton.new()
		opt_esp.custom_minimum_size = Vector2(180, 36)
		var sel_idx: int = 0
		for e_i: int in range(esp_keys.size()):
			var ek: String = String(esp_keys[e_i])
			var e_info: Dictionary = ProgressaoManager.espiritos[ek] as Dictionary
			opt_esp.add_item(String(e_info.get("nome", ek)))
			opt_esp.set_item_metadata(e_i, ek)
			if ek == esp_id:
				sel_idx = e_i
		opt_esp.selected = sel_idx
		opt_esp.disabled = ja_vinculado or not nivel_ok
		actions.add_child(opt_esp)

		var btn_esp: Button = Button.new()
		if ja_vinculado:
			btn_esp.text = "Consagrado"
			btn_esp.tooltip_text = "Vínculo espiritual permanente já consagrado."
			btn_esp.disabled = true
		elif not nivel_ok:
			btn_esp.text = "Requer Nv.%d" % ProgressaoManager.nivel_ritual_espirito
			btn_esp.tooltip_text = "Alcance o Nível %d para consagrar um Espírito-Guia." % ProgressaoManager.nivel_ritual_espirito
			btn_esp.disabled = true
		else:
			btn_esp.text = "Vincular (-%d Harm.)" % CampaignState.CUSTO_HARMONIA_ESPIRITO
			btn_esp.tooltip_text = "Consagra o Espírito-Guia selecionado permanentemente."
			btn_esp.disabled = false
		btn_esp.custom_minimum_size = Vector2(170, 36)
		var gid_copy: String = String(g.get("id", ""))
		btn_esp.pressed.connect(func() -> void:
			var chosen_id: String = String(opt_esp.get_item_metadata(opt_esp.selected))
			var res: Dictionary = CampaignState.vincular_espirito(gid_copy, chosen_id)
			if not bool(res.get("ok", false)):
				var mot: String = String(res.get("motivo", ""))
				if mot != "":
					_show_toast(mot)
		)
		actions.add_child(btn_esp)

	_add_section_label("Pesquisa · Ramo Ancestral (Fraquezas do Folclore)")
	_add_research_branch("ancestral")


func _build_ervas_ui() -> void:
	_add_section_label("Tratamento Físico, Ferimentos e Cicatrizes")
	for i: int in range(CampaignState.elenco.size()):
		var g: Dictionary = CampaignState.elenco[i]
		if not bool(g.get("vivo", true)):
			continue
		var card: PanelContainer = _make_card_panel()
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		card.add_child(row)

		var ret_tex: Texture2D = load(String(g.get("retrato", ""))) as Texture2D if ResourceLoader.exists(String(g.get("retrato", ""))) else UIThemeManager.obter_icone("casa_ervas")
		row.add_child(UIThemeManager.criar_moldura_retrato(ret_tex, 76.0))

		var cic_arr: Array = g.get("cicatrizes", []) as Array
		var cic_txt: String = ", ".join(cic_arr) if not cic_arr.is_empty() else "Nenhuma"
		var info: Label = Label.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.text = "%s (%s)  |  Vitalidade: %d/%d  |  Ferimento: %s (%dd)  |  Cansaço: %d%%\nCicatrizes: %s" % [
			String(g.get("nome", "")), UIThemeManager.nome_classe(String(g.get("classe", ""))),
			int(g.get("hp", 0)), int(g.get("hp_max", 100)),
			String(g.get("ferimento", "saudavel")).capitalize(), int(g.get("dias_recuperacao", 0)),
			int(g.get("fadiga", 0)), cic_txt
		]
		row.add_child(info)

		var btn_heal: Button = Button.new()
		btn_heal.text = "Cataplasma (-3 Bot.)"
		btn_heal.custom_minimum_size = Vector2(180, 38)
		btn_heal.disabled = int(g.get("hp", 0)) >= int(g.get("hp_max", 100)) and String(g.get("ferimento", "saudavel")) == "saudavel"
		var idx_copy: int = i
		btn_heal.pressed.connect(func() -> void: CampaignState.curar_guerreiro(idx_copy))
		row.add_child(btn_heal)

	_add_section_label("Fabricação de Suprimentos Botânicos")
	_add_craft_row("cataplasmas", "Cataplasma Herbal", {"botanica": 3}, "Restaura 45 de Vitalidade e estanca hemorragia/veneno.")
	_add_craft_row("ervas_rituais", "Ervas Rituais de Tocaia", {"botanica": 3}, "Permite descansar e reduzir Abalo Espiritual na Tocaia.")
	_add_craft_row("tonico_estamina", "Tônico de Guaraná", {"botanica": 4}, "Reduz Cansaço em campo e concede +25% velocidade.")

	_add_section_label("Pesquisa · Ramo Botânico")
	_add_research_branch("botanico")


func _build_oficina_ui() -> void:
	_add_section_label("Forja da Oca das Armas (Equipamentos e Munições)")
	_add_craft_row("flechas_incendiarias", "Flechas Incendiárias", {"botanica": 2, "espolio_colonial": 2}, "Dano x2 contra Corpo-Seco e explode barris.")
	_add_craft_row("dardos_curare", "Dardos de Curare", {"botanica": 3, "espolio_colonial": 1}, "Ignora 100% da armadura de Couraceiros.")
	_add_craft_row("iscas_sonoras", "Isca Sonora de Bambu", {"botanica": 2}, "Atrai patrulhas para emboscadas ou Fogo Cruzado.")
	_add_craft_row("armadilhas_estaca", "Armadilha de Estacas", {"botanica": 2, "espolio_colonial": 2}, "Fere e imobiliza Cães de Caça e perseguidores.")
	_add_craft_row("pontas_aco", "Pontas de Aço Saqueado", {"espolio_colonial": 4}, "Passivo: +35% perfuração de armadura na Travessia.")

	_add_section_label("Pesquisa · Ramo Contra-Colonial")
	_add_research_branch("contra_colonial")


func _build_conselho_ui() -> void:
	_add_section_label("Expansão do Bando em Campo")
	var exp_card: PanelContainer = _make_card_panel()
	var exp_row: HBoxContainer = HBoxContainer.new()
	exp_row.add_theme_constant_override("separation", 12)
	exp_card.add_child(exp_row)
	var exp_lbl: Label = Label.new()
	exp_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	exp_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	exp_lbl.text = "Capacidade Atual do Bando: %d Guerreiros (Máximo: 5)" % CampaignState.limite_esquadrao
	exp_row.add_child(exp_lbl)
	var btn_exp: Button = Button.new()
	btn_exp.text = "Expandir p/ 5 (-8 Mant. / -12 Harm.)"
	btn_exp.custom_minimum_size = Vector2(265, 40)
	btn_exp.disabled = CampaignState.limite_esquadrao >= 5
	btn_exp.pressed.connect(func() -> void: CampaignState.expandir_esquadrao())
	exp_row.add_child(btn_exp)

	_add_section_label("Diplomacia com Povos Vizinhos")
	var count_descobertas: int = 0
	for tid: String in CampaignState.aliancas.keys():
		var descoberta: bool = bool(CampaignState.tribos_descobertas.get(tid, false)) or CampaignState.modo_dev_desbloqueio
		if not descoberta:
			continue
		count_descobertas += 1
		var a: Dictionary = CampaignState.aliancas[tid] as Dictionary
		var card: PanelContainer = _make_card_panel()
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		card.add_child(row)
		var lbl: Label = Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.text = "%s [%s]\n%s" % [UIThemeManager.nome_tribo(tid), String(a["status"]), String(a["bonus"])]
		row.add_child(lbl)
		var btn_a: Button = Button.new()
		var is_allied: bool = String(a["status"]) == "Aliada"
		btn_a.text = "Aliada" if is_allied else "Selar Aliança (-%d Harm.)" % int(a["custo_harmonia"])
		btn_a.custom_minimum_size = Vector2(205, 38)
		btn_a.disabled = is_allied
		var tid_copy: String = tid
		btn_a.pressed.connect(func() -> void: CampaignState.selar_alianca(tid_copy))
		row.add_child(btn_a)

	if count_descobertas == 0:
		var empty_card: PanelContainer = _make_card_panel()
		var empty_lbl: Label = Label.new()
		empty_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_lbl.add_theme_color_override("font_color", Color(0.86, 0.82, 0.70, 0.95))
		empty_lbl.text = "Nenhuma taba vizinha respondeu ao chamado ainda. Socorra outros povos na mata para abrir alianças na Fogueira do Conselho."
		empty_card.add_child(empty_lbl)


func _build_treino_ui() -> void:
	_add_section_label("Consagração de Novos Guerreiros & Bando Ativo (%s)" % UIThemeManager.nome_bando(CampaignState.esquadrao_ativo_campanha))
	var rec_card: PanelContainer = _make_card_panel()
	var rec_vbox: VBoxContainer = VBoxContainer.new()
	rec_vbox.add_theme_constant_override("separation", 8)
	rec_card.add_child(rec_vbox)

	var rec_lbl: Label = Label.new()
	rec_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rec_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rec_lbl.text = "Consagre novos guerreiros para rotacionar o Cansaço entre os Bandos Onça, Harpia e Jiboia."
	rec_vbox.add_child(rec_lbl)

	var rec_row: HBoxContainer = HBoxContainer.new()
	rec_row.add_theme_constant_override("separation", 10)
	rec_vbox.add_child(rec_row)

	var opt_cls: OptionButton = OptionButton.new()
	opt_cls.custom_minimum_size = Vector2(180, 40)
	for cls_id: String in ["lanceiro", "arqueiro", "curandeiro", "paje", "batedor"]:
		opt_cls.add_item(UIThemeManager.nome_classe(cls_id))
		opt_cls.set_item_metadata(opt_cls.item_count - 1, cls_id)
	rec_row.add_child(opt_cls)

	var btn_rec: Button = Button.new()
	btn_rec.text = "Consagrar (-6 Mant. / -6 Harm.)"
	btn_rec.custom_minimum_size = Vector2(255, 40)
	btn_rec.pressed.connect(func() -> void:
		var c_id: String = String(opt_cls.get_item_metadata(opt_cls.selected))
		CampaignState.recrutar_rito_passagem(c_id)
	)
	rec_row.add_child(btn_rec)

	var sq_row: HBoxContainer = HBoxContainer.new()
	sq_row.add_theme_constant_override("separation", 10)
	modal_body.add_child(sq_row)
	var lbl_sq: Label = Label.new()
	lbl_sq.text = "Bando Ativo para a Travessia:"
	sq_row.add_child(lbl_sq)
	for chave_esq: String in ["A", "B", "C"]:
		var sq_info: Dictionary = TaticaEsquadrao.esquadroes_campanha.get(chave_esq, {}) as Dictionary
		var membros: Array = sq_info.get("membros", []) as Array
		var btn_esq: Button = Button.new()
		btn_esq.text = "%s (%d)" % [UIThemeManager.nome_bando(chave_esq), membros.size()]
		btn_esq.custom_minimum_size = Vector2(150, 38)
		if CampaignState.esquadrao_ativo_campanha == chave_esq:
			btn_esq.modulate = Color(0.75, 1.0, 0.84, 1.0)
		var ch_copy: String = chave_esq
		btn_esq.pressed.connect(func() -> void: CampaignState.definir_esquadrao_ativo(ch_copy))
		sq_row.add_child(btn_esq)

	_add_section_label("Elenco da Aldeia & Rotação entre Bandos (Onça / Harpia / Jiboia)")
	for i: int in range(CampaignState.elenco.size()):
		var g: Dictionary = CampaignState.elenco[i]
		var card: PanelContainer = _make_card_panel()
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		card.add_child(row)

		var p_path: String = String(g.get("retrato", ""))
		var p_tex: Texture2D = load(p_path) as Texture2D if ResourceLoader.exists(p_path) else UIThemeManager.obter_icone("terreiro_treino")
		row.add_child(UIThemeManager.criar_moldura_retrato(p_tex, 76.0))

		var col: VBoxContainer = VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 6)
		row.add_child(col)

		var vivo: bool = bool(g.get("vivo", true))
		var esp_id: String = String(g.get("espirito", ""))
		var esp_nome: String = String((ProgressaoManager.espiritos.get(esp_id, {}) as Dictionary).get("nome", "Sem Vínculo"))
		var fad_faixa: Dictionary = EstadoGuerreiro.obter_faixa_fadiga(int(g.get("fadiga", 0)))
		var ch_atual: String = String(g.get("esquadrao_campanha", "A"))
		var info: Label = Label.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if vivo:
			info.text = "%s · %s (Nv.%d | %d XP) · Espírito: %s\nVitalidade: %d/%d | Abalo Espiritual: %d%% | Cansaço: %d%% (%s) | %s" % [
				String(g["nome"]), UIThemeManager.nome_classe(String(g["classe"])), int(g.get("nivel", 1)), int(g.get("xp", 0)),
				esp_nome, int(g.get("hp", 0)), int(g.get("hp_max", 100)), int(g.get("estresse", 0)),
				int(g.get("fadiga", 0)), String(fad_faixa.get("nome", "Descansado")), UIThemeManager.nome_bando(ch_atual)
			]
		else:
			info.text = "%s · %s [CAÍDO EM COMBATE — MEMORIAL DA ALDEIA]" % [String(g["nome"]), UIThemeManager.nome_classe(String(g["classe"]))]
			info.modulate = Color(0.76, 0.44, 0.44, 1.0)
		col.add_child(info)

		if vivo:
			var act_row: HBoxContainer = HBoxContainer.new()
			act_row.add_theme_constant_override("separation", 8)
			col.add_child(act_row)

			var gid: String = String(g["id"])
			for ch: String in ["A", "B", "C"]:
				var btn_mv: Button = Button.new()
				btn_mv.text = UIThemeManager.sigla_bando(ch)
				btn_mv.tooltip_text = "Alocar guerreiro no %s" % UIThemeManager.nome_bando(ch)
				btn_mv.custom_minimum_size = Vector2(82, 34)
				btn_mv.disabled = (ch_atual == ch)
				var ch_c: String = ch
				btn_mv.pressed.connect(func() -> void: CampaignState.mover_guerreiro_esquadrao(gid, ch_c))
				act_row.add_child(btn_mv)

			var spacer: Control = Control.new()
			spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			act_row.add_child(spacer)

			var btn_tog: Button = Button.new()
			var ativo: bool = bool(g.get("ativo_esquadrao", false))
			btn_tog.text = "Escalado" if ativo else "Reserva"
			btn_tog.custom_minimum_size = Vector2(110, 34)
			var idx_copy: int = i
			btn_tog.pressed.connect(func() -> void: CampaignState.alternar_ativo_esquadrao(idx_copy))
			act_row.add_child(btn_tog)


func _add_craft_row(item_id: String, nome_item: String, custo: Dictionary, desc: String) -> void:
	var card: PanelContainer = _make_card_panel()
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)

	var ic_tex: Texture2D = IconesTaticos.obter(item_id)
	if ic_tex != null:
		var tr: TextureRect = TextureRect.new()
		tr.texture = ic_tex
		tr.custom_minimum_size = Vector2(40, 40)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(tr)

	var qtd: int = int(CampaignState.inventario.get(item_id, 0))
	var lbl: Label = Label.new()
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.text = "%s (Estoque: %d)\n%s" % [nome_item, qtd, desc]
	row.add_child(lbl)

	var cost_parts: PackedStringArray = PackedStringArray()
	for k: String in custo.keys():
		var rotulo_res: String = "Espólio" if k == "espolio_colonial" else ("Botânica" if k == "botanica" else k.capitalize())
		cost_parts.append("-%d %s" % [int(custo[k]), rotulo_res])
	var btn: Button = Button.new()
	btn.text = "Forjar (%s)" % " / ".join(cost_parts)
	btn.custom_minimum_size = Vector2(195, 38)
	btn.pressed.connect(func() -> void: CampaignState.fabricar_item(item_id, nome_item, custo))
	row.add_child(btn)


func _add_research_branch(ramo: String) -> void:
	for pid: String in CampaignState.pesquisas.keys():
		var p: Dictionary = CampaignState.pesquisas[pid] as Dictionary
		if String(p.get("ramo", "")) != ramo:
			continue
		var card: PanelContainer = _make_card_panel()
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)
		var done: bool = bool(p.get("concluida", false))
		var lbl: Label = Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.text = "%s%s\n%s" % [String(p["nome"]), " [CONCLUÍDA]" if done else "", String(p["desc"])]
		row.add_child(lbl)

		var custos: PackedStringArray = PackedStringArray()
		if int(p.get("custo_botanica", 0)) > 0:
			custos.append("-%d Bot." % int(p["custo_botanica"]))
		if int(p.get("custo_espolio", 0)) > 0:
			custos.append("-%d Esp." % int(p["custo_espolio"]))
		if int(p.get("custo_harmonia", 0)) > 0:
			custos.append("-%d Harm." % int(p["custo_harmonia"]))

		var btn: Button = Button.new()
		btn.text = "Concluída" if done else "Pesquisar (%s)" % " ".join(custos)
		btn.custom_minimum_size = Vector2(195, 38)
		btn.disabled = done
		var pid_copy: String = pid
		btn.pressed.connect(func() -> void: CampaignState.pesquisar(pid_copy))
		row.add_child(btn)


func _show_toast(msg: String) -> void:
	toast_label.text = "  %s  " % msg
	toast_label.visible = true
	toast_label.modulate = Color(1.0, 1.0, 1.0, 1.0)
	var tw: Tween = create_tween()
	tw.tween_interval(2.6)
	tw.tween_property(toast_label, "modulate:a", 0.0, 0.45)
	tw.tween_callback(func() -> void: toast_label.visible = false)
