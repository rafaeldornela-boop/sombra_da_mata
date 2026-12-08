extends Node

const KIT_DIR: String = "res://assets/sprites/ui/kit_ui/"
const ICONES_DIR: String = "res://assets/sprites/ui/icones_aldeia/"
const LOGO_PATH: String = "res://assets/sprites/ui/logo_sombra_da_mata.png"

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

var tema_global: Theme = null
var _cache_tex: Dictionary = {}


func _ready() -> void:
	tema_global = construir_tema()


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
	var th: Theme = Theme.new()

	# Painel Modal (9-slice madeira entalhada e cantos de pedra)
	var sb_panel: StyleBox = criar_stylebox_9slice(KIT_DIR + "painel_modal.png", 64.0, 56.0, 64.0, 56.0, 26.0, 20.0)
	th.set_stylebox("panel", "PanelContainer", sb_panel)

	# 4 estados de Botao (Normal, Hover dourado, Pressed pedra, Disabled)
	var sb_btn_n: StyleBox = criar_stylebox_9slice(KIT_DIR + "btn_normal.png", 44.0, 16.0, 44.0, 16.0, 18.0, 10.0)
	var sb_btn_h: StyleBox = criar_stylebox_9slice(KIT_DIR + "btn_hover.png", 44.0, 16.0, 44.0, 16.0, 18.0, 10.0)
	var sb_btn_p: StyleBox = criar_stylebox_9slice(KIT_DIR + "btn_pressed.png", 44.0, 16.0, 44.0, 16.0, 18.0, 10.0)
	var sb_btn_d: StyleBox = criar_stylebox_9slice(KIT_DIR + "btn_disabled.png", 44.0, 16.0, 44.0, 16.0, 18.0, 10.0)

	th.set_stylebox("normal", "Button", sb_btn_n)
	th.set_stylebox("hover", "Button", sb_btn_h)
	th.set_stylebox("pressed", "Button", sb_btn_p)
	th.set_stylebox("disabled", "Button", sb_btn_d)
	th.set_stylebox("focus", "Button", sb_btn_h)

	# Tipografia quente e legivel sobre madeira escura
	th.set_color("font_color", "Button", Color(0.94, 0.89, 0.78, 1.0))
	th.set_color("font_hover_color", "Button", Color(1.0, 0.88, 0.52, 1.0))
	th.set_color("font_pressed_color", "Button", Color(0.75, 0.94, 0.90, 1.0))
	th.set_color("font_disabled_color", "Button", Color(0.55, 0.53, 0.49, 0.75))
	th.set_color("font_color", "Label", Color(0.93, 0.89, 0.80, 1.0))
	th.set_color("font_outline_color", "Label", Color(0.06, 0.05, 0.04, 0.9))

	# ProgressBar (Vida / Relogios / Estresse)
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
	var sb_bar: StyleBox = criar_stylebox_9slice(KIT_DIR + "barra_hud.png", 64.0, 20.0, 64.0, 20.0, 22.0, 10.0)
	painel.add_theme_stylebox_override("panel", sb_bar)


func criar_card_interno() -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.10, 0.09, 0.88)
	sb.border_color = Color(0.45, 0.36, 0.24, 0.90)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 12.0
	sb.content_margin_right = 12.0
	sb.content_margin_top = 10.0
	sb.content_margin_bottom = 10.0
	return sb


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


func criar_moldura_retrato(tex_retrato: Texture2D, tamanho: float = 92.0) -> Control:
	var holder: Control = Control.new()
	holder.custom_minimum_size = Vector2(tamanho, tamanho)

	var fundo: ColorRect = ColorRect.new()
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.offset_left = 8.0
	fundo.offset_top = 8.0
	fundo.offset_right = -8.0
	fundo.offset_bottom = -8.0
	fundo.color = Color(0.08, 0.11, 0.10, 1.0)
	holder.add_child(fundo)

	var pic: TextureRect = TextureRect.new()
	pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	pic.offset_left = 9.0
	pic.offset_top = 9.0
	pic.offset_right = -9.0
	pic.offset_bottom = -9.0
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.texture = tex_retrato
	holder.add_child(pic)

	var moldura: NinePatchRect = NinePatchRect.new()
	moldura.set_anchors_preset(Control.PRESET_FULL_RECT)
	var m_tex: Texture2D = _carregar_tex(KIT_DIR + "moldura_retrato.png")
	if m_tex != null:
		moldura.texture = m_tex
		moldura.patch_margin_left = 48
		moldura.patch_margin_top = 48
		moldura.patch_margin_right = 48
		moldura.patch_margin_bottom = 48
	holder.add_child(moldura)
	return holder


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
