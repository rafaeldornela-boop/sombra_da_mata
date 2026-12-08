extends Control

const BG_TEX_PATH: String = "res://assets/sprites/ui/tela_titulo_16x9.png"
const LOGO_PATH: String = "res://assets/sprites/ui/logo_sombra_da_mata.png"
const ALDEIA_SCENE_PATH: String = "res://scenes/aldeia/aldeia.tscn"

@onready var bg_tex: TextureRect = $BgTexture
@onready var left_column: PanelContainer = $LeftColumn
@onready var logo_rect: TextureRect = $LeftColumn/VBox/LogoTexture
@onready var lbl_titulo_fallback: Label = $LeftColumn/VBox/LblTitulo
@onready var lbl_sub: Label = $LeftColumn/VBox/LblSub
@onready var btn_nova: Button = $LeftColumn/VBox/BtnNovaCampanha
@onready var btn_continuar: Button = $LeftColumn/VBox/BtnContinuar
@onready var btn_opcoes: Button = $LeftColumn/VBox/BtnOpcoes
@onready var btn_sair: Button = $LeftColumn/VBox/BtnSair
@onready var lbl_status: Label = $LeftColumn/VBox/LblStatus
@onready var tela_opcoes: Control = $TelaOpcoes


func _ready() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	UIThemeManager.aplicar_tema(self)
	_estilizar_coluna_esquerda()

	if bg_tex.texture == null and ResourceLoader.exists(BG_TEX_PATH):
		bg_tex.texture = load(BG_TEX_PATH) as Texture2D
	bg_tex.visible = true

	var logo_tex: Texture2D = logo_rect.texture
	if logo_tex == null:
		logo_tex = UIThemeManager.obter_logo()
	if logo_tex == null and ResourceLoader.exists(LOGO_PATH):
		logo_tex = load(LOGO_PATH) as Texture2D
	if logo_tex != null:
		logo_rect.texture = logo_tex
		logo_rect.visible = true
		lbl_titulo_fallback.visible = false
	else:
		logo_rect.visible = false
		lbl_titulo_fallback.visible = true
		UIThemeManager.aplicar_fonte_titulo(lbl_titulo_fallback, 30)

	UIThemeManager.aplicar_fonte_titulo(btn_nova, 17)
	UIThemeManager.aplicar_fonte_titulo(btn_continuar, 17)
	UIThemeManager.aplicar_fonte_titulo(btn_opcoes, 16)
	UIThemeManager.aplicar_fonte_titulo(btn_sair, 16)
	UIThemeManager.aplicar_estilo_botao_destaque(btn_nova)

	btn_continuar.disabled = not CampaignState.existe_save()
	tela_opcoes.visible = false

	AudioManager.parar_ambiente()
	AudioManager.tocar_musica("menu")

	btn_nova.pressed.connect(_on_nova_campanha)
	btn_continuar.pressed.connect(_on_continuar)
	btn_opcoes.pressed.connect(_on_opcoes)
	btn_sair.pressed.connect(_on_sair)
	if tela_opcoes.has_signal("fechado"):
		tela_opcoes.connect("fechado", func() -> void: tela_opcoes.visible = false)


func _estilizar_coluna_esquerda() -> void:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.07, 0.06, 0.84)
	sb.border_color = Color(0.68, 0.52, 0.26, 0.88)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 24.0
	sb.content_margin_right = 24.0
	sb.content_margin_top = 22.0
	sb.content_margin_bottom = 22.0
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.65)
	sb.shadow_size = 14
	left_column.add_theme_stylebox_override("panel", sb)


func _on_nova_campanha() -> void:
	CampaignState.iniciar_nova_campanha()
	CampaignState.salvar_campanha()
	get_tree().change_scene_to_file(ALDEIA_SCENE_PATH)


func _on_continuar() -> void:
	if CampaignState.carregar_campanha():
		get_tree().change_scene_to_file(ALDEIA_SCENE_PATH)
	else:
		lbl_status.text = "Nenhum registro de campanha encontrado."


func _on_opcoes() -> void:
	tela_opcoes.visible = true


func _on_sair() -> void:
	get_tree().quit()
