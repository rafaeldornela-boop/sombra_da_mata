extends Control

const BG_TEX_PATH: String = "res://assets/sprites/ui/tela_titulo_16x9.png"
const LOGO_PATH: String = "res://assets/sprites/ui/logo_sombra_da_mata.png"
const ALDEIA_SCENE_PATH: String = "res://scenes/aldeia/aldeia.tscn"

@onready var bg_tex: TextureRect = $BgTexture
@onready var logo_rect: TextureRect = $LeftColumn/VBox/LogoTexture
@onready var lbl_titulo_fallback: Label = $LeftColumn/VBox/LblTitulo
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

	if ResourceLoader.exists(BG_TEX_PATH):
		bg_tex.texture = load(BG_TEX_PATH) as Texture2D

	var logo_tex: Texture2D = UIThemeManager.obter_logo()
	if logo_tex == null and ResourceLoader.exists(LOGO_PATH):
		logo_tex = load(LOGO_PATH) as Texture2D
	if logo_tex != null:
		logo_rect.texture = logo_tex
		logo_rect.visible = true
		lbl_titulo_fallback.visible = false
	else:
		logo_rect.visible = false
		lbl_titulo_fallback.visible = true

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


func _on_nova_campanha() -> void:
	CampaignState.iniciar_nova_campanha()
	CampaignState.salvar_campanha()
	get_tree().change_scene_to_file(ALDEIA_SCENE_PATH)


func _on_continuar() -> void:
	if CampaignState.carregar_campanha():
		get_tree().change_scene_to_file(ALDEIA_SCENE_PATH)
	else:
		lbl_status.text = "Nenhum save encontrado."


func _on_opcoes() -> void:
	tela_opcoes.visible = true


func _on_sair() -> void:
	get_tree().quit()
