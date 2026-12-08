extends RefCounted
class_name UIThemeBuilder

const TEX_PANEL_MODAL: String = "res://assets/sprites/ui/kit/ui_painel_modal.png"
const TEX_BARRA_HUD: String = "res://assets/sprites/ui/kit/ui_barra_hud.png"
const TEX_BTN_NORMAL: String = "res://assets/sprites/ui/kit/ui_botao_normal.png"
const TEX_BTN_HOVER: String = "res://assets/sprites/ui/kit/ui_botao_hover.png"
const TEX_BTN_PRESSED: String = "res://assets/sprites/ui/kit/ui_botao_pressed.png"
const TEX_PORTRAIT_FRAME: String = "res://assets/sprites/ui/kit/ui_moldura_retrato.png"

static func make_modal_style() -> StyleBoxTexture:
	var sb: StyleBoxTexture = StyleBoxTexture.new()
	sb.texture = load(TEX_PANEL_MODAL) as Texture2D
	sb.texture_margin_left = 72.0
	sb.texture_margin_right = 72.0
	sb.texture_margin_top = 64.0
	sb.texture_margin_bottom = 64.0
	sb.content_margin_left = 36.0
	sb.content_margin_right = 36.0
	sb.content_margin_top = 28.0
	sb.content_margin_bottom = 28.0
	sb.draw_center = true
	return sb

static func make_hud_bar_style() -> StyleBoxTexture:
	var sb: StyleBoxTexture = StyleBoxTexture.new()
	sb.texture = load(TEX_BARRA_HUD) as Texture2D
	sb.texture_margin_left = 76.0
	sb.texture_margin_right = 76.0
	sb.texture_margin_top = 24.0
	sb.texture_margin_bottom = 24.0
	sb.content_margin_left = 26.0
	sb.content_margin_right = 26.0
	sb.content_margin_top = 10.0
	sb.content_margin_bottom = 10.0
	return sb

static func style_wood_button(btn: Button, font_size: int = 16) -> void:
	var sb_n: StyleBoxTexture = StyleBoxTexture.new()
	sb_n.texture = load(TEX_BTN_NORMAL) as Texture2D
	sb_n.texture_margin_left = 48.0
	sb_n.texture_margin_right = 48.0
	sb_n.texture_margin_top = 16.0
	sb_n.texture_margin_bottom = 16.0
	sb_n.content_margin_left = 18.0
	sb_n.content_margin_right = 18.0
	sb_n.content_margin_top = 10.0
	sb_n.content_margin_bottom = 10.0

	var sb_h: StyleBoxTexture = StyleBoxTexture.new()
	sb_h.texture = load(TEX_BTN_HOVER) as Texture2D
	sb_h.texture_margin_left = 54.0
	sb_h.texture_margin_right = 54.0
	sb_h.texture_margin_top = 18.0
	sb_h.texture_margin_bottom = 18.0
	sb_h.content_margin_left = 18.0
	sb_h.content_margin_right = 18.0
	sb_h.content_margin_top = 10.0
	sb_h.content_margin_bottom = 10.0

	var sb_p: StyleBoxTexture = StyleBoxTexture.new()
	sb_p.texture = load(TEX_BTN_PRESSED) as Texture2D
	sb_p.texture_margin_left = 48.0
	sb_p.texture_margin_right = 48.0
	sb_p.texture_margin_top = 18.0
	sb_p.texture_margin_bottom = 18.0
	sb_p.content_margin_left = 18.0
	sb_p.content_margin_right = 18.0
	sb_p.content_margin_top = 10.0
	sb_p.content_margin_bottom = 10.0

	btn.add_theme_stylebox_override("normal", sb_n)
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("focus", sb_h)
	btn.add_theme_stylebox_override("pressed", sb_p)
	btn.add_theme_stylebox_override("disabled", sb_p)
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", Color(0.95, 0.90, 0.78, 1.0))
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.96, 0.80, 1.0))
	btn.add_theme_color_override("font_pressed_color", Color(0.82, 0.82, 0.80, 1.0))
	btn.add_theme_color_override("font_disabled_color", Color(0.55, 0.55, 0.53, 0.85))
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

static func make_dark_card_style() -> StyleBoxFlat:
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
