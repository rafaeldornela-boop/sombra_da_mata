extends Node

const KIT_DIR: String = "res://assets/sprites/ui/kit_ui/"
const ICONES_DIR: String = "res://assets/sprites/ui/icones_aldeia/"
const LOGO_PATH: String = "res://assets/sprites/ui/logo_sombra_da_mata.png"

const FONT_TITULO_PATH: String = "res://assets/fonts/Cinzel-Bold.ttf"
const FONT_CORPO_PATH: String = "res://assets/fonts/Alegreya-Regular.ttf"
const FONT_BOLD_PATH: String = "res://assets/fonts/Alegreya-Bold.ttf"

const ICONES_MAP: Dictionary = {
	"mantimentos": ICONES_DIR + "icone_mantimentos.png",
	"botanica": ICONES_DIR + "icone_botanica.png",
	"espolio": ICONES_DIR + "icone_espolio.png",
	"harmonia": ICONES_DIR + "icone_harmonia.png",
	"fogueira_conselho": ICONES_DIR + "icone_fogueira_conselho.png",
	"oca_paje": ICONES_DIR + "icone_oca_paje.png",
	"casa_ervas": ICONES_DIR + "icone_casa_ervas.png",
	"oficina_guerrilha": ICONES_DIR + "icone_oficina_guerrilha.png",
	"terreiro_treino": ICONES_DIR + "icone_terreiro_treino.png",
	"cais_canoa": ICONES_DIR + "icone_cais_canoa.png",
	"alerta_trauma": ICONES_DIR + "icone_alerta_trauma.png",
	"pesquisa_ancestral": ICONES_DIR + "icone_pesquisa_ancestral.png",
}

const CLASSES_EXIBICAO: Dictionary = {
	"lanceiro": "Guarini",
	"arqueiro": "Flecheiro",
	"curandeiro": "Raizeiro",
	"paje": "Pajé",
	"batedor": "Mateiro",
}

const BANDOS_EXIBICAO: Dictionary = {
	"A": "Bando Onça",
	"B": "Bando Harpia",
	"C": "Bando Jiboia",
}

const BANDOS_SIGLA: Dictionary = {
	"A": "Onça",
	"B": "Harpia",
	"C": "Jiboia",
}

const TRIBOS_EXIBICAO: Dictionary = {
	"tribo_cachoeiras": "Povo das Cachoeiras",
	"tribo_ilha": "Povo da Ilha",
	"tribo_sul": "Povo do Litoral Sul",
	"tribo_norte": "Povo do Norte",
}

const ESTRUTURAS_EXIBICAO: Dictionary = {
	"paje": "Oca do Pajé",
	"ervas": "Casa de Ervas",
	"conselho": "Fogueira do Conselho",
	"oficina": "Oca das Armas",
	"treino": "Terreiro de Rito",
	"canoa": "Cais · Mapa Regional",
}

const TERMOS_INDIGENAS: Dictionary = {
	"esquadrao": "Bando",
	"oficina_guerrilha": "Oca das Armas",
	"terreiro_treino": "Terreiro de Rito",
	"mochila": "Aió (Bornal)",
	"recrutar": "Consagrar",
	"incursao": "Travessia",
	"hp": "Vitalidade",
	"estresse": "Abalo Espiritual",
	"fadiga": "Cansaço",
}

var tema_global: Theme = null
var _cache_tex: Dictionary = {}
var _fonte_titulo: Font = null
var _fonte_corpo: Font = null
var _fonte_bold: Font = null


func _ready() -> void:
	_carregar_fontes()
	tema_global = construir_tema()


func _carregar_fontes() -> void:
	if _fonte_titulo == null and ResourceLoader.exists(FONT_TITULO_PATH):
		_fonte_titulo = load(FONT_TITULO_PATH) as Font
	if _fonte_corpo == null and ResourceLoader.exists(FONT_CORPO_PATH):
		_fonte_corpo = load(FONT_CORPO_PATH) as Font
	if _fonte_bold == null and ResourceLoader.exists(FONT_BOLD_PATH):
		_fonte_bold = load(FONT_BOLD_PATH) as Font

	if _fonte_corpo == null:
		var sys_corpo: SystemFont = SystemFont.new()
		sys_corpo.font_names = PackedStringArray(["Georgia", "Palatino Linotype", "Times New Roman", "serif"])
		_fonte_corpo = sys_corpo
	if _fonte_bold == null:
		var sys_bold: SystemFont = SystemFont.new()
		sys_bold.font_names = PackedStringArray(["Georgia", "Palatino Linotype", "Times New Roman", "serif"])
		sys_bold.font_weight = 700
		_fonte_bold = sys_bold
	if _fonte_titulo == null:
		var sys_tit: SystemFont = SystemFont.new()
		sys_tit.font_names = PackedStringArray(["Palatino Linotype", "Georgia", "Times New Roman", "serif"])
		sys_tit.font_weight = 700
		_fonte_titulo = sys_tit


func obter_fonte_titulo() -> Font:
	if _fonte_titulo == null:
		_carregar_fontes()
	return _fonte_titulo


func obter_fonte_corpo() -> Font:
	if _fonte_corpo == null:
		_carregar_fontes()
	return _fonte_corpo


func obter_fonte_bold() -> Font:
	if _fonte_bold == null:
		_carregar_fontes()
	return _fonte_bold


func aplicar_fonte_titulo(ctrl: Control, tamanho: int = 20) -> void:
	if ctrl == null:
		return
	var f: Font = obter_fonte_titulo()
	if f != null:
		ctrl.add_theme_font_override("font", f)
	ctrl.add_theme_font_size_override("font_size", tamanho)
	ctrl.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.02, 0.94))
	ctrl.add_theme_constant_override("outline_size", 2)


func nome_classe(classe_id: String) -> String:
	var chave: String = classe_id.to_lower().strip_edges()
	chave = chave.replace("é", "e").replace("á", "a")
	if CLASSES_EXIBICAO.has(chave):
		return String(CLASSES_EXIBICAO[chave])
	return classe_id.capitalize()


func nome_bando(chave_esq: String) -> String:
	var chave: String = chave_esq.to_upper().strip_edges()
	if BANDOS_EXIBICAO.has(chave):
		return String(BANDOS_EXIBICAO[chave])
	return "Bando " + chave


func sigla_bando(chave_esq: String) -> String:
	var chave: String = chave_esq.to_upper().strip_edges()
	if BANDOS_SIGLA.has(chave):
		return String(BANDOS_SIGLA[chave])
	return chave


func nome_tribo(tribo_id: String) -> String:
	if TRIBOS_EXIBICAO.has(tribo_id):
		return String(TRIBOS_EXIBICAO[tribo_id])
	return tribo_id.capitalize()


func nome_estrutura(zona_id: String) -> String:
	if ESTRUTURAS_EXIBICAO.has(zona_id):
		return String(ESTRUTURAS_EXIBICAO[zona_id])
	return zona_id.capitalize()


func traduzir_termo(termo: String) -> String:
	var chave: String = termo.to_lower().strip_edges()
	if TERMOS_INDIGENAS.has(chave):
		return String(TERMOS_INDIGENAS[chave])
	return termo


func _carregar_tex(caminho: String) -> Texture2D:
	if _cache_tex.has(caminho):
		return _cache_tex[caminho] as Texture2D
	if ResourceLoader.exists(caminho):
		var t: Texture2D = load(caminho) as Texture2D
		_cache_tex[caminho] = t
		return t
	return null


func obter_icone(chave: String) -> Texture2D:
	if not ICONES_MAP.has(chave):
		return null
	return _carregar_tex(String(ICONES_MAP[chave]))


func obter_logo() -> Texture2D:
	return _carregar_tex(LOGO_PATH)


func criar_stylebox_9slice(tex_path: String, ml: float, mt: float, mr: float, mb: float, pad_x: float = 14.0, pad_y: float = 10.0) -> StyleBox:
	var tex: Texture2D = _carregar_tex(tex_path)
	if tex != null:
		var sb: StyleBoxTexture = StyleBoxTexture.new()
		sb.texture = tex
		sb.texture_margin_left = ml
		sb.texture_margin_top = mt
		sb.texture_margin_right = mr
		sb.texture_margin_bottom = mb
		sb.content_margin_left = pad_x
		sb.content_margin_top = pad_y
		sb.content_margin_right = pad_x
		sb.content_margin_bottom = pad_y
		sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
		sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
		return sb

	var flat: StyleBoxFlat = StyleBoxFlat.new()
	flat.bg_color = Color(0.11, 0.13, 0.11, 0.92)
	flat.border_color = Color(0.58, 0.44, 0.25, 1.0)
	flat.set_border_width_all(2)
	flat.set_corner_radius_all(8)
	flat.content_margin_left = pad_x
	flat.content_margin_top = pad_y
	flat.content_margin_right = pad_x
	flat.content_margin_bottom = pad_y
	return flat


func construir_tema() -> Theme:
	_carregar_fontes()
	var th: Theme = Theme.new()
	th.default_font = _fonte_corpo
	th.default_font_size = 15

	# Painel Modal (9-slice madeira entalhada e cantos de pedra)
	var sb_panel: StyleBox = criar_stylebox_9slice(KIT_DIR + "painel_modal.png", 64.0, 56.0, 64.0, 56.0, 22.0, 18.0)
	th.set_stylebox("panel", "PanelContainer", sb_panel)

	# 4 estados de Botao (Normal, Hover dourado, Pressed pedra, Disabled) com miolo limpo
	var sb_btn_n: StyleBox = criar_stylebox_9slice(KIT_DIR + "btn_normal.png", 44.0, 16.0, 44.0, 16.0, 16.0, 8.0)
	var sb_btn_h: StyleBox = criar_stylebox_9slice(KIT_DIR + "btn_hover.png", 44.0, 16.0, 44.0, 16.0, 16.0, 8.0)
	var sb_btn_p: StyleBox = criar_stylebox_9slice(KIT_DIR + "btn_pressed.png", 44.0, 16.0, 44.0, 16.0, 16.0, 8.0)
	var sb_btn_d: StyleBox = criar_stylebox_9slice(KIT_DIR + "btn_disabled.png", 44.0, 16.0, 44.0, 16.0, 16.0, 8.0)

	th.set_stylebox("normal", "Button", sb_btn_n)
	th.set_stylebox("hover", "Button", sb_btn_h)
	th.set_stylebox("pressed", "Button", sb_btn_p)
	th.set_stylebox("disabled", "Button", sb_btn_d)
	th.set_stylebox("focus", "Button", sb_btn_h)

	th.set_stylebox("normal", "OptionButton", sb_btn_n)
	th.set_stylebox("hover", "OptionButton", sb_btn_h)
	th.set_stylebox("pressed", "OptionButton", sb_btn_p)
	th.set_stylebox("disabled", "OptionButton", sb_btn_d)
	th.set_stylebox("focus", "OptionButton", sb_btn_h)

	# Tipografia quente e legivel sobre madeira escura com contorno escuro
	th.set_font("font", "Button", _fonte_bold)
	th.set_font_size("font_size", "Button", 15)
	th.set_color("font_color", "Button", Color(0.97, 0.93, 0.84, 1.0))
	th.set_color("font_hover_color", "Button", Color(1.0, 0.90, 0.56, 1.0))
	th.set_color("font_pressed_color", "Button", Color(0.78, 0.96, 0.90, 1.0))
	th.set_color("font_disabled_color", "Button", Color(0.60, 0.58, 0.53, 0.78))
	th.set_color("font_outline_color", "Button", Color(0.04, 0.03, 0.02, 0.94))
	th.set_constant("outline_size", "Button", 2)

	th.set_font("font", "OptionButton", _fonte_corpo)
	th.set_color("font_color", "OptionButton", Color(0.96, 0.92, 0.82, 1.0))
	th.set_color("font_outline_color", "OptionButton", Color(0.04, 0.03, 0.02, 0.92))
	th.set_constant("outline_size", "OptionButton", 2)

	th.set_font("font", "Label", _fonte_corpo)
	th.set_color("font_color", "Label", Color(0.95, 0.91, 0.83, 1.0))
	th.set_color("font_outline_color", "Label", Color(0.04, 0.03, 0.02, 0.92))
	th.set_constant("outline_size", "Label", 2)
	th.set_color("font_shadow_color", "Label", Color(0.02, 0.02, 0.02, 0.65))
	th.set_constant("shadow_offset_x", "Label", 1)
	th.set_constant("shadow_offset_y", "Label", 1)

	th.set_font("normal_font", "RichTextLabel", _fonte_corpo)
	th.set_font("bold_font", "RichTextLabel", _fonte_bold)
	th.set_color("default_color", "RichTextLabel", Color(0.95, 0.91, 0.83, 1.0))
	th.set_color("font_outline_color", "RichTextLabel", Color(0.04, 0.03, 0.02, 0.90))
	th.set_constant("outline_size", "RichTextLabel", 2)

	# Tooltip legivel
	var sb_tip: StyleBoxFlat = StyleBoxFlat.new()
	sb_tip.bg_color = Color(0.07, 0.08, 0.07, 0.96)
	sb_tip.border_color = Color(0.76, 0.60, 0.30, 0.95)
	sb_tip.set_border_width_all(2)
	sb_tip.set_corner_radius_all(6)
	sb_tip.content_margin_left = 10.0
	sb_tip.content_margin_right = 10.0
	sb_tip.content_margin_top = 6.0
	sb_tip.content_margin_bottom = 6.0
	th.set_stylebox("panel", "TooltipPanel", sb_tip)
	th.set_font("font", "TooltipLabel", _fonte_corpo)
	th.set_font_size("font_size", "TooltipLabel", 14)
	th.set_color("font_color", "TooltipLabel", Color(0.96, 0.92, 0.82, 1.0))

	# ProgressBar (Vitalidade / Relogios / Abalo Espiritual)
	var sb_pb_bg: StyleBox = criar_stylebox_9slice(KIT_DIR + "barra_progresso_bg.png", 10.0, 8.0, 10.0, 8.0, 4.0, 2.0)
	var sb_pb_fill: StyleBox = criar_stylebox_9slice(KIT_DIR + "barra_progresso_fill.png", 8.0, 6.0, 8.0, 6.0, 0.0, 0.0)
	if sb_pb_fill is StyleBoxTexture:
		(sb_pb_fill as StyleBoxTexture).modulate_color = Color(0.28, 0.76, 0.62, 1.0)
	th.set_stylebox("background", "ProgressBar", sb_pb_bg)
	th.set_stylebox("fill", "ProgressBar", sb_pb_fill)

	return th


func aplicar_tema(raiz: Node, conectar_som_botoes: bool = true) -> void:
	if raiz == null:
		return
	if tema_global == null:
		tema_global = construir_tema()
	if raiz is Control:
		(raiz as Control).theme = tema_global
	else:
		_aplicar_tema_controles_filhos(raiz)
	if conectar_som_botoes:
		conectar_sons_recursivo(raiz)


func _aplicar_tema_controles_filhos(no: Node) -> void:
	for filho: Node in no.get_children():
		if filho is Control:
			(filho as Control).theme = tema_global
		else:
			_aplicar_tema_controles_filhos(filho)


func aplicar_estilo_topbar(painel: PanelContainer) -> void:
	var sb_bar: StyleBox = criar_stylebox_9slice(KIT_DIR + "barra_hud.png", 64.0, 20.0, 64.0, 20.0, 20.0, 8.0)
	painel.add_theme_stylebox_override("panel", sb_bar)


func aplicar_estilo_botao_destaque(btn: Button) -> void:
	var sb_n: StyleBoxFlat = StyleBoxFlat.new()
	sb_n.bg_color = Color(0.56, 0.39, 0.12, 0.96)
	sb_n.border_color = Color(0.95, 0.78, 0.34, 1.0)
	sb_n.set_border_width_all(2)
	sb_n.set_corner_radius_all(8)
	sb_n.content_margin_left = 18.0
	sb_n.content_margin_right = 18.0
	sb_n.content_margin_top = 10.0
	sb_n.content_margin_bottom = 10.0

	var sb_h: StyleBoxFlat = sb_n.duplicate() as StyleBoxFlat
	sb_h.bg_color = Color(0.72, 0.51, 0.16, 1.0)
	sb_h.border_color = Color(1.0, 0.90, 0.52, 1.0)

	var sb_p: StyleBoxFlat = sb_n.duplicate() as StyleBoxFlat
	sb_p.bg_color = Color(0.42, 0.29, 0.09, 1.0)
	sb_p.border_color = Color(0.88, 0.72, 0.30, 1.0)

	var sb_d: StyleBoxFlat = sb_n.duplicate() as StyleBoxFlat
	sb_d.bg_color = Color(0.24, 0.22, 0.18, 0.78)
	sb_d.border_color = Color(0.45, 0.40, 0.32, 0.75)

	btn.add_theme_stylebox_override("normal", sb_n)
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("pressed", sb_p)
	btn.add_theme_stylebox_override("focus", sb_h)
	btn.add_theme_stylebox_override("disabled", sb_d)
	btn.add_theme_font_override("font", obter_fonte_titulo())
	btn.add_theme_color_override("font_color", Color(1.0, 0.96, 0.84, 1.0))
	btn.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 0.92, 1.0))
	btn.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.01, 0.95))
	btn.add_theme_constant_override("outline_size", 2)


func criar_card_interno() -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.10, 0.09, 0.90)
	sb.border_color = Color(0.48, 0.38, 0.24, 0.92)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 12.0
	sb.content_margin_right = 12.0
	sb.content_margin_top = 10.0
	sb.content_margin_bottom = 10.0
	return sb


func criar_placa_estrutura(destacada: bool = false) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.13, 0.09, 0.06, 0.94) if not destacada else Color(0.20, 0.14, 0.07, 0.98)
	sb.border_color = Color(0.62, 0.46, 0.24, 0.95) if not destacada else Color(0.98, 0.82, 0.38, 1.0)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 7.0
	sb.content_margin_bottom = 7.0
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.55) if not destacada else Color(0.95, 0.75, 0.25, 0.45)
	sb.shadow_size = 5 if not destacada else 9
	return sb


func criar_barra_relogio_segmentada(titulo: String, valor: int, maximo: int, cor_ativa: Color, tooltip_txt: String) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.08, 0.07, 0.92)
	sb.border_color = Color(cor_ativa.r * 0.85, cor_ativa.g * 0.85, cor_ativa.b * 0.85, 0.92)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 5.0
	sb.content_margin_bottom = 5.0
	panel.add_theme_stylebox_override("panel", sb)
	panel.tooltip_text = tooltip_txt

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 8)
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(hbox)

	var lbl_tit: Label = Label.new()
	lbl_tit.name = "LblTitulo"
	lbl_tit.text = "%s (%d/%d)" % [titulo, valor, maximo]
	lbl_tit.add_theme_font_override("font", obter_fonte_bold())
	lbl_tit.add_theme_font_size_override("font_size", 13)
	lbl_tit.add_theme_color_override("font_color", Color(0.97, 0.92, 0.80, 1.0))
	hbox.add_child(lbl_tit)

	var seg_box: HBoxContainer = HBoxContainer.new()
	seg_box.name = "Segmentos"
	seg_box.add_theme_constant_override("separation", 3)
	hbox.add_child(seg_box)

	var v_clamped: int = clampi(valor, 0, maximo)
	for i: int in range(maximo):
		var blk: Panel = Panel.new()
		blk.custom_minimum_size = Vector2(13.0, 14.0)
		blk.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb_blk: StyleBoxFlat = StyleBoxFlat.new()
		sb_blk.set_corner_radius_all(2)
		if i < v_clamped:
			sb_blk.bg_color = cor_ativa
			sb_blk.border_color = Color(1.0, 0.94, 0.78, 0.75)
			sb_blk.set_border_width_all(1)
		else:
			sb_blk.bg_color = Color(0.14, 0.14, 0.13, 0.88)
			sb_blk.border_color = Color(0.32, 0.30, 0.26, 0.65)
			sb_blk.set_border_width_all(1)
		blk.add_theme_stylebox_override("panel", sb_blk)
		seg_box.add_child(blk)

	return panel


func atualizar_barra_relogio_segmentada(panel: PanelContainer, titulo: String, valor: int, maximo: int, cor_ativa: Color) -> void:
	if panel == null:
		return
	var lbl_tit: Label = panel.get_node_or_null("HBoxContainer/LblTitulo") as Label
	if lbl_tit == null:
		for c: Node in panel.get_children():
			lbl_tit = c.get_node_or_null("LblTitulo") as Label
			if lbl_tit != null:
				break
	if lbl_tit != null:
		lbl_tit.text = "%s (%d/%d)" % [titulo, valor, maximo]

	var seg_box: HBoxContainer = null
	for c: Node in panel.get_children():
		seg_box = c.get_node_or_null("Segmentos") as HBoxContainer
		if seg_box != null:
			break
	if seg_box == null:
		return

	var v_clamped: int = clampi(valor, 0, maximo)
	var idx: int = 0
	for child: Node in seg_box.get_children():
		if child is Panel:
			var sb_blk: StyleBoxFlat = StyleBoxFlat.new()
			sb_blk.set_corner_radius_all(2)
			if idx < v_clamped:
				sb_blk.bg_color = cor_ativa
				sb_blk.border_color = Color(1.0, 0.94, 0.78, 0.75)
				sb_blk.set_border_width_all(1)
			else:
				sb_blk.bg_color = Color(0.14, 0.14, 0.13, 0.88)
				sb_blk.border_color = Color(0.32, 0.30, 0.26, 0.65)
				sb_blk.set_border_width_all(1)
			(child as Panel).add_theme_stylebox_override("panel", sb_blk)
			idx += 1


const TEXTURA_BARRA_COLONIAL: String = "res://assets/sprites/ui/barra_avanco_colonial.png"


func criar_barra_avanco_colonial(valor: int, maximo: int = 10, tooltip_extra: String = "") -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.06, 0.06, 0.92)
	sb.border_color = Color(0.76, 0.28, 0.18, 0.92)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 5.0
	sb.content_margin_bottom = 5.0
	panel.add_theme_stylebox_override("panel", sb)

	var v_clamped: int = clampi(valor, 0, maximo)
	var tip_base: String = "Avanço Colonial: %d/%d" % [v_clamped, maximo]
	panel.tooltip_text = tip_base if tooltip_extra == "" else (tip_base + " — " + tooltip_extra)
	panel.set_meta("tooltip_extra", tooltip_extra)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.name = "HBoxColonial"
	hbox.add_theme_constant_override("separation", 8)
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(hbox)

	var lbl_tit: Label = Label.new()
	lbl_tit.name = "LblTitulo"
	lbl_tit.text = tip_base
	lbl_tit.add_theme_font_override("font", obter_fonte_bold())
	lbl_tit.add_theme_font_size_override("font_size", 13)
	lbl_tit.add_theme_color_override("font_color", Color(0.98, 0.88, 0.74, 1.0))
	hbox.add_child(lbl_tit)

	var visor: Control = Control.new()
	visor.name = "VisorColonial"
	visor.custom_minimum_size = Vector2(184.0, 22.0)
	visor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(visor)

	var seg_box: HBoxContainer = HBoxContainer.new()
	seg_box.name = "Segmentos"
	seg_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	seg_box.offset_left = 4.0
	seg_box.offset_right = -4.0
	seg_box.offset_top = 3.0
	seg_box.offset_bottom = -3.0
	seg_box.add_theme_constant_override("separation", 2)
	seg_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	visor.add_child(seg_box)

	for i: int in range(maximo):
		var blk: Panel = Panel.new()
		blk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		blk.size_flags_vertical = Control.SIZE_EXPAND_FILL
		blk.mouse_filter = Control.MOUSE_FILTER_IGNORE
		seg_box.add_child(blk)

	if ResourceLoader.exists(TEXTURA_BARRA_COLONIAL):
		var moldura: TextureRect = TextureRect.new()
		moldura.name = "MolduraColonial"
		moldura.set_anchors_preset(Control.PRESET_FULL_RECT)
		moldura.texture = load(TEXTURA_BARRA_COLONIAL) as Texture2D
		moldura.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		moldura.stretch_mode = TextureRect.STRETCH_SCALE
		moldura.mouse_filter = Control.MOUSE_FILTER_IGNORE
		visor.add_child(moldura)

	atualizar_barra_avanco_colonial(panel, valor, maximo)
	return panel


func atualizar_barra_avanco_colonial(panel: PanelContainer, valor: int, maximo: int = 10) -> void:
	if panel == null:
		return
	var v_clamped: int = clampi(valor, 0, maximo)
	var tip_base: String = "Avanço Colonial: %d/%d" % [v_clamped, maximo]
	var extra: String = String(panel.get_meta("tooltip_extra", ""))
	panel.tooltip_text = tip_base if extra == "" else (tip_base + " — " + extra)

	var hbox: HBoxContainer = panel.get_node_or_null("HBoxColonial") as HBoxContainer
	if hbox == null:
		return
	var lbl_tit: Label = hbox.get_node_or_null("LblTitulo") as Label
	if lbl_tit != null:
		lbl_tit.text = tip_base

	var seg_box: HBoxContainer = hbox.get_node_or_null("VisorColonial/Segmentos") as HBoxContainer
	if seg_box == null:
		return

	var idx: int = 0
	for child: Node in seg_box.get_children():
		if child is Panel:
			var sb_blk: StyleBoxFlat = StyleBoxFlat.new()
			sb_blk.set_corner_radius_all(2)
			if idx < v_clamped:
				var frac: float = float(idx) / maxf(float(maximo - 1), 1.0)
				sb_blk.bg_color = Color(0.78 + frac * 0.18, 0.16 + frac * 0.14, 0.10, 0.96)
				sb_blk.border_color = Color(1.0, 0.72, 0.36, 0.85)
				sb_blk.set_border_width_all(1)
			else:
				sb_blk.bg_color = Color(0.12, 0.10, 0.10, 0.85)
				sb_blk.border_color = Color(0.32, 0.26, 0.22, 0.55)
				sb_blk.set_border_width_all(1)
			(child as Panel).add_theme_stylebox_override("panel", sb_blk)
			idx += 1


func aplicar_cor_barra(barra: ProgressBar, cor: Color) -> void:
	var sb_fill: StyleBox = criar_stylebox_9slice(KIT_DIR + "barra_progresso_fill.png", 8.0, 6.0, 8.0, 6.0, 0.0, 0.0)
	if sb_fill is StyleBoxTexture:
		(sb_fill as StyleBoxTexture).modulate_color = cor
	barra.add_theme_stylebox_override("fill", sb_fill)


func criar_painel_ninepatch(tamanho: Vector2) -> NinePatchRect:
	var np: NinePatchRect = NinePatchRect.new()
	np.custom_minimum_size = tamanho
	var tex: Texture2D = _carregar_tex(KIT_DIR + "painel_modal.png")
	if tex != null:
		np.texture = tex
		np.patch_margin_left = 38
		np.patch_margin_top = 38
		np.patch_margin_right = 38
		np.patch_margin_bottom = 38
	return np


func criar_moldura_retrato(tex_retrato: Texture2D, tamanho: float = 76.0) -> Control:
	var frame: PanelContainer = PanelContainer.new()
	frame.custom_minimum_size = Vector2(tamanho, tamanho)
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.11, 0.10, 1.0)
	sb.border_color = Color(0.78, 0.60, 0.28, 1.0)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 2.0
	sb.content_margin_top = 2.0
	sb.content_margin_right = 2.0
	sb.content_margin_bottom = 2.0
	frame.add_theme_stylebox_override("panel", sb)

	var pic: TextureRect = TextureRect.new()
	pic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pic.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.texture = tex_retrato
	frame.add_child(pic)

	return frame


func conectar_sons_recursivo(no: Node) -> void:
	if no is BaseButton:
		var btn: BaseButton = no as BaseButton
		if not btn.has_meta("_ui_sfx_ok"):
			btn.set_meta("_ui_sfx_ok", true)
			btn.mouse_entered.connect(_tocar_som_ui.bind("ui_hover"))
			btn.pressed.connect(_tocar_som_ui.bind("ui_clique"))
	for filho: Node in no.get_children():
		conectar_sons_recursivo(filho)


func _tocar_som_ui(chave: String) -> void:
	var audio_mgr: Node = get_node_or_null("/root/AudioManager")
	if audio_mgr != null and audio_mgr.has_method("tocar_sfx"):
		audio_mgr.call("tocar_sfx", chave)
