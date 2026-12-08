extends Control

signal open_geoscape_requested()

const GEOSCAPE_SCENE_PATH: String = "res://scenes/geoscape/mapa_regional.tscn"
const MENU_SCENE_PATH: String = "res://scenes/menu/menu_principal.tscn"

const ZONES: Array[Dictionary] = [
	{"id": "paje", "nome": "Oca do Pajé", "pos": Vector2(0.13, 0.56), "icon": "oca_paje", "sub": "Purificar traumas & Espíritos-Guia"},
	{"id": "ervas", "nome": "Casa de Ervas", "pos": Vector2(0.34, 0.54), "icon": "casa_ervas", "sub": "Curar feridos & Ramo Botânico"},
	{"id": "conselho", "nome": "Fogueira do Conselho", "pos": Vector2(0.51, 0.67), "icon": "fogueira_conselho", "sub": "Alianças & Expandir Esquadrão"},
	{"id": "oficina", "nome": "Oficina de Guerrilha", "pos": Vector2(0.71, 0.53), "icon": "oficina_guerrilha", "sub": "Forjar armas & Ramo Contra-Colonial"},
	{"id": "treino", "nome": "Terreiro de Treino", "pos": Vector2(0.90, 0.60), "icon": "terreiro_treino", "sub": "Elenco, Esquadrões A/B/C & Rito"},
	{"id": "canoa", "nome": "Cais · Mapa Regional", "pos": Vector2(0.80, 0.87), "icon": "cais_canoa", "sub": "Embarcar para o Geoscape"},
]

var current_zone_id: String = ""
var zone_nodes: Dictionary = {}

@onready var hud_bar: PanelContainer = $TopHUD
@onready var lbl_mantimentos: Label = $TopHUD/HBox/ResMantimentos/LblVal
@onready var lbl_botanica: Label = $TopHUD/HBox/ResBotanica/LblVal
@onready var lbl_espolio: Label = $TopHUD/HBox/ResEspolio/LblVal
@onready var lbl_harmonia: Label = $TopHUD/HBox/ResHarmonia/LblVal
@onready var lbl_clocks: Label = $TopHUD/HBox/LblClocks
@onready var btn_descansar: Button = $TopHUD/HBox/BtnDescansar
@onready var btn_salvar: Button = $TopHUD/HBox/BtnSalvar
@onready var btn_menu: Button = $TopHUD/HBox/BtnMenu
@onready var hotspots_layer: Control = $HotspotsLayer
@onready var modal_dim: ColorRect = $ModalDim
@onready var modal_panel: PanelContainer = $ModalDim/ModalPanel
@onready var modal_icon: TextureRect = $ModalDim/ModalPanel/Margin/VBox/Header/ModalIcon
@onready var modal_title: Label = $ModalDim/ModalPanel/Margin/VBox/Header/ModalTitle
@onready var btn_fechar: Button = $ModalDim/ModalPanel/Margin/VBox/Header/BtnFechar
@onready var modal_body: VBoxContainer = $ModalDim/ModalPanel/Margin/VBox/Scroll/ModalBody
@onready var toast_label: Label = $ToastLabel


func _ready() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	UIThemeManager.aplicar_tema(self)
	UIThemeManager.aplicar_estilo_topbar(hud_bar)

	modal_dim.visible = false
	toast_label.visible = false

	btn_descansar.pressed.connect(func() -> void: CampaignState.descansar_dia_aldeia())
	btn_salvar.pressed.connect(func() -> void: CampaignState.salvar_campanha())
	btn_menu.pressed.connect(func() -> void: get_tree().change_scene_to_file(MENU_SCENE_PATH))
	btn_fechar.pressed.connect(_close_modal)

	CampaignState.state_changed.connect(_refresh_all)
	CampaignState.resources_changed.connect(_refresh_all)
	CampaignState.roster_changed.connect(_refresh_all)
	CampaignState.research_changed.connect(_refresh_all)
	CampaignState.alliances_changed.connect(_refresh_all)
	CampaignState.state_message.connect(_show_toast)

	AudioManager.tocar_musica("aldeia")
	AudioManager.tocar_ambiente("mata_noturna")

	_build_hotspots()
	_refresh_hud()
	_refresh_alert_badges()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and modal_dim.visible:
		_close_modal()
		get_viewport().set_input_as_handled()


func _build_hotspots() -> void:
	for child: Node in hotspots_layer.get_children():
		child.queue_free()
	zone_nodes.clear()

	for z: Dictionary in ZONES:
		var zid: String = String(z["id"])
		var pos_norm: Vector2 = z["pos"] as Vector2
		var holder: Control = Control.new()
		holder.anchor_left = pos_norm.x
		holder.anchor_right = pos_norm.x
		holder.anchor_top = pos_norm.y
		holder.anchor_bottom = pos_norm.y
		holder.offset_left = -86.0
		holder.offset_right = 86.0
		holder.offset_top = -54.0
		holder.offset_bottom = 54.0
		hotspots_layer.add_child(holder)

		var vbox: VBoxContainer = VBoxContainer.new()
		vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
		vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		vbox.add_theme_constant_override("separation", 4)
		holder.add_child(vbox)

		var icon_btn: TextureButton = TextureButton.new()
		icon_btn.custom_minimum_size = Vector2(58, 58)
		icon_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		icon_btn.ignore_texture_size = true
		icon_btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		icon_btn.texture_normal = UIThemeManager.obter_icone(String(z["icon"]))
		icon_btn.tooltip_text = "%s\n%s" % [String(z["nome"]), String(z["sub"])]
		icon_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		icon_btn.pivot_offset = Vector2(29, 29)
		vbox.add_child(icon_btn)

		var badge: TextureRect = TextureRect.new()
		badge.name = "AlertBadge"
		badge.texture = UIThemeManager.obter_icone("alerta_trauma")
		badge.custom_minimum_size = Vector2(26, 26)
		badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		badge.position = Vector2(36, -6)
		badge.visible = false
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon_btn.add_child(badge)

		var pill: PanelContainer = PanelContainer.new()
		pill.add_theme_stylebox_override("panel", UIThemeManager.criar_card_interno())
		pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_child(pill)

		var lbl: Label = Label.new()
		lbl.text = String(z["nome"])
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.add_theme_color_override("font_color", Color(0.96, 0.90, 0.76, 1.0))
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pill.add_child(lbl)

		icon_btn.mouse_entered.connect(func() -> void:
			AudioManager.tocar_sfx("ui_hover")
			var tw: Tween = create_tween()
			tw.tween_property(icon_btn, "scale", Vector2(1.16, 1.16), 0.12)
			icon_btn.modulate = Color(1.18, 1.12, 0.95, 1.0)
		)
		icon_btn.mouse_exited.connect(func() -> void:
			var tw: Tween = create_tween()
			tw.tween_property(icon_btn, "scale", Vector2(1.0, 1.0), 0.12)
			icon_btn.modulate = Color(1.0, 1.0, 1.0, 1.0)
		)
		icon_btn.pressed.connect(func() -> void:
			AudioManager.tocar_sfx("ui_clique")
			_on_zone_clicked(zid)
		)

		zone_nodes[zid] = {"holder": holder, "btn": icon_btn, "badge": badge}


func _refresh_all() -> void:
	_refresh_hud()
	_refresh_alert_badges()
	if modal_dim.visible and current_zone_id != "":
		_populate_modal(current_zone_id)


func _refresh_hud() -> void:
	lbl_mantimentos.text = str(CampaignState.mantimentos)
	lbl_botanica.text = str(CampaignState.botanica)
	lbl_espolio.text = str(CampaignState.espolio_colonial)
	lbl_harmonia.text = str(CampaignState.harmonia)
	var est_txt: String = "Seca" if CampaignState.estacao_atual == "seca" else "Chuvas"
	lbl_clocks.text = "Dia %d (%s)  |  Colonial: %d/10  |  Fúria: %d/10" % [
		CampaignState.dia_atual, est_txt, CampaignState.avanco_colonial, CampaignState.furia_da_mata
	]


func _refresh_alert_badges() -> void:
	if zone_nodes.has("paje"):
		var b_paje: TextureRect = (zone_nodes["paje"] as Dictionary)["badge"] as TextureRect
		b_paje.visible = CampaignState.has_any_trauma()
	if zone_nodes.has("ervas"):
		var b_ervas: TextureRect = (zone_nodes["ervas"] as Dictionary)["badge"] as TextureRect
		b_ervas.visible = CampaignState.has_any_wounded()


func _on_zone_clicked(zone_id: String) -> void:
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

	match zone_id:
		"paje":
			modal_title.text = "OCA DO PAJÉ · TRAUMAS, ESPÍRITOS-GUIA & RAMO ANCESTRAL"
			modal_icon.texture = UIThemeManager.obter_icone("oca_paje")
			_build_paje_ui()
		"ervas":
			modal_title.text = "CASA DE ERVAS · CURA, BOTÂNICA & SUPRIMENTOS"
			modal_icon.texture = UIThemeManager.obter_icone("casa_ervas")
			_build_ervas_ui()
		"oficina":
			modal_title.text = "OFICINA DE GUERRILHA · FORJA & RAMO CONTRA-COLONIAL"
			modal_icon.texture = UIThemeManager.obter_icone("oficina_guerrilha")
			_build_oficina_ui()
		"conselho":
			modal_title.text = "FOGUEIRA DO CONSELHO · ALIANÇAS & ESQUADRÃO"
			modal_icon.texture = UIThemeManager.obter_icone("fogueira_conselho")
			_build_conselho_ui()
		"treino":
			modal_title.text = "TERREIRO DE TREINO · ELENCO, ESQUADRÕES A/B/C & RITO"
			modal_icon.texture = UIThemeManager.obter_icone("terreiro_treino")
			_build_treino_ui()

	UIThemeManager.conectar_sons_recursivo(modal_body)


func _add_section_label(text_val: String) -> void:
	var lbl: Label = Label.new()
	lbl.text = text_val
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.add_theme_color_override("font_color", Color(0.95, 0.85, 0.58, 1.0))
	modal_body.add_child(lbl)


func _make_card_panel() -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.add_theme_stylebox_override("panel", UIThemeManager.criar_card_interno())
	modal_body.add_child(card)
	return card


func _build_paje_ui() -> void:
	_add_section_label("Purificação de Desequilíbrio Espiritual & Vínculo de Espírito-Guia (Nv.2+)")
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
		row.add_child(UIThemeManager.criar_moldura_retrato(ret_tex, 58.0))

		var tr_arr: Array = g.get("traumas", []) as Array
		var tr_txt: String = ", ".join(tr_arr) if not tr_arr.is_empty() else "Nenhum"
		var esp_id: String = String(g.get("espirito", ""))
		var esp_nome: String = String((ProgressaoManager.espiritos.get(esp_id, {}) as Dictionary).get("nome", "Sem Vínculo"))
		var info: Label = Label.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.text = "%s (%s · Nv.%d)  |  Espírito: %s\nEstresse: %d%%  |  Traumas: %s" % [
			String(g.get("nome", "")), String(g.get("classe", "")).capitalize(), int(g.get("nivel", 1)),
			esp_nome, int(g.get("estresse", 0)), tr_txt
		]
		row.add_child(info)

		var btn_pur: Button = Button.new()
		btn_pur.text = "Purificar (-6 Harm.)"
		btn_pur.disabled = tr_arr.is_empty() and int(g.get("estresse", 0)) <= 0
		var idx_copy: int = i
		btn_pur.pressed.connect(func() -> void: CampaignState.purificar_guerreiro(idx_copy))
		row.add_child(btn_pur)

		var opt_esp: OptionButton = OptionButton.new()
		var sel_idx: int = 0
		for e_i: int in range(esp_keys.size()):
			var ek: String = String(esp_keys[e_i])
			var e_info: Dictionary = ProgressaoManager.espiritos[ek] as Dictionary
			opt_esp.add_item(String(e_info.get("nome", ek)))
			opt_esp.set_item_metadata(e_i, ek)
			if ek == esp_id:
				sel_idx = e_i
		opt_esp.selected = sel_idx
		row.add_child(opt_esp)

		var btn_esp: Button = Button.new()
		btn_esp.text = "Vincular (-8 Harm.)"
		btn_esp.disabled = int(g.get("nivel", 1)) < ProgressaoManager.nivel_ritual_espirito
		btn_esp.pressed.connect(func() -> void:
			var chosen_id: String = String(opt_esp.get_item_metadata(opt_esp.selected))
			CampaignState.vincular_espirito(idx_copy, chosen_id)
		)
		row.add_child(btn_esp)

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
		row.add_child(UIThemeManager.criar_moldura_retrato(ret_tex, 54.0))

		var cic_arr: Array = g.get("cicatrizes", []) as Array
		var cic_txt: String = ", ".join(cic_arr) if not cic_arr.is_empty() else "Nenhuma"
		var info: Label = Label.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.text = "%s (%s)  |  HP: %d/%d  |  Ferimento: %s (%dd)  |  Fadiga: %d%%\nCicatrizes: %s" % [
			String(g.get("nome", "")), String(g.get("classe", "")).capitalize(),
			int(g.get("hp", 0)), int(g.get("hp_max", 100)),
			String(g.get("ferimento", "saudavel")).capitalize(), int(g.get("dias_recuperacao", 0)),
			int(g.get("fadiga", 0)), cic_txt
		]
		row.add_child(info)

		var btn_heal: Button = Button.new()
		btn_heal.text = "Aplicar Cataplasma (-3 Bot.)"
		btn_heal.disabled = int(g.get("hp", 0)) >= int(g.get("hp_max", 100)) and String(g.get("ferimento", "saudavel")) == "saudavel"
		var idx_copy: int = i
		btn_heal.pressed.connect(func() -> void: CampaignState.curar_guerreiro(idx_copy))
		row.add_child(btn_heal)

	_add_section_label("Fabricação de Suprimentos Botânicos")
	_add_craft_row("cataplasmas", "Cataplasma Herbal", {"botanica": 3}, "Restaura 45 HP e estanca hemorragia/veneno.")
	_add_craft_row("ervas_rituais", "Ervas Rituais de Tocaia", {"botanica": 3}, "Permite descansar e reduzir estresse na Tocaia.")
	_add_craft_row("tonico_estamina", "Tônico de Guaraná", {"botanica": 4}, "Reduz fadiga em campo e concede +25% velocidade.")

	_add_section_label("Pesquisa · Ramo Botânico")
	_add_research_branch("botanico")


func _build_oficina_ui() -> void:
	_add_section_label("Forja de Guerrilha (Equipamentos e Munições)")
	_add_craft_row("flechas_incendiarias", "Flechas Incendiárias", {"botanica": 2, "espolio_colonial": 2}, "Dano x2 contra Corpo-Seco e explode barris.")
	_add_craft_row("dardos_curare", "Dardos de Curare", {"botanica": 3, "espolio_colonial": 1}, "Ignora 100% da armadura de Couraceiros.")
	_add_craft_row("iscas_sonoras", "Isca Sonora de Bambu", {"botanica": 2}, "Atrai patrulhas para emboscadas ou Fogo Cruzado.")
	_add_craft_row("armadilhas_estaca", "Armadilha de Estacas", {"botanica": 2, "espolio_colonial": 2}, "Fere e imobiliza Cães de Caça e perseguidores.")
	_add_craft_row("pontas_aco", "Pontas de Aço Saqueado", {"espolio_colonial": 4}, "Passivo: +35% perfuração de armadura na incursão.")

	_add_section_label("Pesquisa · Ramo Contra-Colonial")
	_add_research_branch("contra_colonial")


func _build_conselho_ui() -> void:
	_add_section_label("Expansão do Esquadrão em Campo")
	var exp_card: PanelContainer = _make_card_panel()
	var exp_row: HBoxContainer = HBoxContainer.new()
	exp_card.add_child(exp_row)
	var exp_lbl: Label = Label.new()
	exp_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	exp_lbl.text = "Capacidade Atual do Esquadrão: %d Guerreiros (Máximo: 5)" % CampaignState.limite_esquadrao
	exp_row.add_child(exp_lbl)
	var btn_exp: Button = Button.new()
	btn_exp.text = "Expandir para 5 (-8 Mant. / -12 Harm.)"
	btn_exp.disabled = CampaignState.limite_esquadrao >= 5
	btn_exp.pressed.connect(func() -> void: CampaignState.expandir_esquadrao())
	exp_row.add_child(btn_exp)

	_add_section_label("Diplomacia com Tribos Vizinhas")
	for tid: String in CampaignState.aliancas.keys():
		var a: Dictionary = CampaignState.aliancas[tid] as Dictionary
		var card: PanelContainer = _make_card_panel()
		var row: HBoxContainer = HBoxContainer.new()
		card.add_child(row)
		var lbl: Label = Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.text = "%s [%s]\n%s" % [String(a["nome"]), String(a["status"]), String(a["bonus"])]
		row.add_child(lbl)
		var btn_a: Button = Button.new()
		var is_allied: bool = String(a["status"]) == "Aliada"
		btn_a.text = "Aliada" if is_allied else "Selar Aliança (-%d Harm.)" % int(a["custo_harmonia"])
		btn_a.disabled = is_allied
		var tid_copy: String = tid
		btn_a.pressed.connect(func() -> void: CampaignState.selar_alianca(tid_copy))
		row.add_child(btn_a)


func _build_treino_ui() -> void:
	_add_section_label("Rito de Passagem (Recrutamento) & Esquadrão Ativo (%s)" % CampaignState.esquadrao_ativo_campanha)
	var rec_card: PanelContainer = _make_card_panel()
	var rec_row: HBoxContainer = HBoxContainer.new()
	rec_row.add_theme_constant_override("separation", 10)
	rec_card.add_child(rec_row)
	var rec_lbl: Label = Label.new()
	rec_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rec_lbl.text = "Treine novos guerreiros para rotacionar a fadiga entre os Esquadrões A, B e C."
	rec_row.add_child(rec_lbl)

	var opt_cls: OptionButton = OptionButton.new()
	for cls_id: String in ["lanceiro", "arqueiro", "curandeiro", "paje", "batedor"]:
		opt_cls.add_item(cls_id.capitalize())
		opt_cls.set_item_metadata(opt_cls.item_count - 1, cls_id)
	rec_row.add_child(opt_cls)

	var btn_rec: Button = Button.new()
	btn_rec.text = "Recrutar (-6 Mant. / -6 Harm.)"
	btn_rec.pressed.connect(func() -> void:
		var c_id: String = String(opt_cls.get_item_metadata(opt_cls.selected))
		CampaignState.recrutar_rito_passagem(c_id)
	)
	rec_row.add_child(btn_rec)

	var sq_row: HBoxContainer = HBoxContainer.new()
	sq_row.add_theme_constant_override("separation", 8)
	modal_body.add_child(sq_row)
	var lbl_sq: Label = Label.new()
	lbl_sq.text = "Esquadrão Ativo para Incursão:"
	sq_row.add_child(lbl_sq)
	for chave_esq: String in ["A", "B", "C"]:
		var sq_info: Dictionary = TaticaEsquadrao.esquadroes_campanha.get(chave_esq, {}) as Dictionary
		var membros: Array = sq_info.get("membros", []) as Array
		var btn_esq: Button = Button.new()
		btn_esq.text = "Esquadrão %s (%d)" % [chave_esq, membros.size()]
		if CampaignState.esquadrao_ativo_campanha == chave_esq:
			btn_esq.modulate = Color(0.65, 1.0, 0.82, 1.0)
		var ch_copy: String = chave_esq
		btn_esq.pressed.connect(func() -> void: CampaignState.definir_esquadrao_ativo(ch_copy))
		sq_row.add_child(btn_esq)

	_add_section_label("Elenco da Aldeia & Rotação entre Esquadrões A / B / C")
	for i: int in range(CampaignState.elenco.size()):
		var g: Dictionary = CampaignState.elenco[i]
		var card: PanelContainer = _make_card_panel()
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		card.add_child(row)

		var p_path: String = String(g.get("retrato", ""))
		var p_tex: Texture2D = load(p_path) as Texture2D if ResourceLoader.exists(p_path) else UIThemeManager.obter_icone("terreiro_treino")
		row.add_child(UIThemeManager.criar_moldura_retrato(p_tex, 60.0))

		var vivo: bool = bool(g.get("vivo", true))
		var esp_id: String = String(g.get("espirito", ""))
		var esp_nome: String = String((ProgressaoManager.espiritos.get(esp_id, {}) as Dictionary).get("nome", "Sem Vínculo"))
		var fad_faixa: Dictionary = EstadoGuerreiro.obter_faixa_fadiga(int(g.get("fadiga", 0)))
		var info: Label = Label.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if vivo:
			info.text = "%s · %s (Nv.%d | %d XP) · Espírito: %s\nHP: %d/%d | Estresse: %d%% | Fadiga: %d%% (%s) | Esquadrão: %s" % [
				String(g["nome"]), String(g["classe"]).capitalize(), int(g.get("nivel", 1)), int(g.get("xp", 0)),
				esp_nome, int(g.get("hp", 0)), int(g.get("hp_max", 100)), int(g.get("estresse", 0)),
				int(g.get("fadiga", 0)), String(fad_faixa.get("nome", "Descansado")), String(g.get("esquadrao_campanha", "A"))
			]
		else:
			info.text = "%s · %s [CAÍDO EM COMBATE — MEMORIAL DA ALDEIA]" % [String(g["nome"]), String(g["classe"]).capitalize()]
			info.modulate = Color(0.72, 0.42, 0.42, 1.0)
		row.add_child(info)

		if vivo:
			var gid: String = String(g["id"])
			for ch: String in ["A", "B", "C"]:
				var btn_mv: Button = Button.new()
				btn_mv.text = ch
				btn_mv.custom_minimum_size = Vector2(36, 36)
				btn_mv.disabled = String(g.get("esquadrao_campanha", "A")) == ch
				var ch_c: String = ch
				btn_mv.pressed.connect(func() -> void: CampaignState.mover_guerreiro_esquadrao(gid, ch_c))
				row.add_child(btn_mv)

			var btn_tog: Button = Button.new()
			var ativo: bool = bool(g.get("ativo_esquadrao", false))
			btn_tog.text = "Escalado" if ativo else "Reserva"
			var idx_copy: int = i
			btn_tog.pressed.connect(func() -> void: CampaignState.alternar_ativo_esquadrao(idx_copy))
			row.add_child(btn_tog)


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
	lbl.text = "%s (Estoque: %d)\n%s" % [nome_item, qtd, desc]
	row.add_child(lbl)

	var cost_parts: PackedStringArray = PackedStringArray()
	for k: String in custo.keys():
		var rotulo_res: String = "Espólio" if k == "espolio_colonial" else k.capitalize()
		cost_parts.append("-%d %s" % [int(custo[k]), rotulo_res])
	var btn: Button = Button.new()
	btn.text = "Fabricar (%s)" % " / ".join(cost_parts)
	btn.pressed.connect(func() -> void: CampaignState.fabricar_item(item_id, nome_item, custo))
	row.add_child(btn)


func _add_research_branch(ramo: String) -> void:
	for pid: String in CampaignState.pesquisas.keys():
		var p: Dictionary = CampaignState.pesquisas[pid] as Dictionary
		if String(p.get("ramo", "")) != ramo:
			continue
		var card: PanelContainer = _make_card_panel()
		var row: HBoxContainer = HBoxContainer.new()
		card.add_child(row)
		var done: bool = bool(p.get("concluida", false))
		var lbl: Label = Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
