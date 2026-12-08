extends CanvasLayer

signal retomado()
signal recuo_solicitado()

const MENU_PRINCIPAL_PATH: String = "res://scenes/menu/menu_principal.tscn"
const ALDEIA_PATH: String = "res://scenes/aldeia/aldeia.tscn"

var pausa_aberta: bool = false
var _time_scale_anterior: float = 1.0

@onready var root_control: Control = $RootControl
@onready var btn_continuar: Button = $RootControl/Panel/Margin/VBox/BtnContinuar
@onready var btn_opcoes: Button = $RootControl/Panel/Margin/VBox/BtnOpcoes
@onready var btn_recuar: Button = $RootControl/Panel/Margin/VBox/BtnRecuarAldeia
@onready var btn_menu: Button = $RootControl/Panel/Margin/VBox/BtnMenuPrincipal
@onready var tela_opcoes: Control = $TelaOpcoes


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	var ui_mgr: Node = get_node_or_null("/root/UIThemeManager")
	if ui_mgr != null and ui_mgr.has_method("aplicar_tema"):
		ui_mgr.call("aplicar_tema", root_control)

	root_control.visible = false
	tela_opcoes.visible = false

	btn_continuar.pressed.connect(fechar_pausa)
	btn_opcoes.pressed.connect(_on_abrir_opcoes)
	btn_recuar.pressed.connect(_on_recuar_aldeia)
	btn_menu.pressed.connect(_on_ir_menu_principal)
	tela_opcoes.connect("fechado", _on_opcoes_fechadas)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if tela_opcoes.visible:
			tela_opcoes.visible = false
			root_control.visible = true
		elif pausa_aberta:
			fechar_pausa()
		else:
			abrir_pausa()
		get_viewport().set_input_as_handled()


func abrir_pausa() -> void:
	if pausa_aberta:
		return
	pausa_aberta = true
	_time_scale_anterior = Engine.time_scale
	Engine.time_scale = 1.0
	get_tree().paused = true
	root_control.visible = true
	tela_opcoes.visible = false


func fechar_pausa() -> void:
	if not pausa_aberta:
		return
	pausa_aberta = false
	root_control.visible = false
	tela_opcoes.visible = false
	get_tree().paused = false
	Engine.time_scale = _time_scale_anterior
	retomado.emit()


func _on_abrir_opcoes() -> void:
	root_control.visible = false
	tela_opcoes.visible = true


func _on_opcoes_fechadas() -> void:
	tela_opcoes.visible = false
	if pausa_aberta:
		root_control.visible = true


func _on_recuar_aldeia() -> void:
	fechar_pausa()
	recuo_solicitado.emit()
	var mb: Node = get_node_or_null("/root/MissionBridge")
	if mb != null and mb.has_method("retornar_para_aldeia"):
		mb.call("retornar_para_aldeia")
	elif ResourceLoader.exists(ALDEIA_PATH):
		get_tree().change_scene_to_file(ALDEIA_PATH)


func _on_ir_menu_principal() -> void:
	fechar_pausa()
	var camp: Node = get_node_or_null("/root/CampaignState")
	if camp != null and camp.has_method("salvar_campanha"):
		camp.call("salvar_campanha")
	if ResourceLoader.exists(MENU_PRINCIPAL_PATH):
		get_tree().change_scene_to_file(MENU_PRINCIPAL_PATH)
