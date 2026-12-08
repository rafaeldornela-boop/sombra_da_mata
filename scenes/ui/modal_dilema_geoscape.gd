extends CanvasLayer

signal dilema_resolvido(dilema_id: String, escolha: String)

var _dilema_atual: Dictionary = {}
var _escolha_feita: String = ""

@onready var root: Control = $Root
@onready var lbl_titulo: Label = $Root/Panel/Margin/VBox/LblTitulo
@onready var lbl_desc: Label = $Root/Panel/Margin/VBox/LblDesc
@onready var btn_a: Button = $Root/Panel/Margin/VBox/BoxEscolhas/BtnOpcaoA
@onready var btn_b: Button = $Root/Panel/Margin/VBox/BoxEscolhas/BtnOpcaoB
@onready var box_escolhas: VBoxContainer = $Root/Panel/Margin/VBox/BoxEscolhas
@onready var lbl_resultado: Label = $Root/Panel/Margin/VBox/LblResultado
@onready var btn_fechar: Button = $Root/Panel/Margin/VBox/BtnFechar


func _ready() -> void:
	layer = 28
	process_mode = Node.PROCESS_MODE_ALWAYS
	var ui_mgr: Node = get_node_or_null("/root/UIThemeManager")
	if ui_mgr != null and ui_mgr.has_method("aplicar_tema"):
		ui_mgr.call("aplicar_tema", root)

	root.visible = false
	btn_a.pressed.connect(_aplicar_escolha.bind("opcao_a"))
	btn_b.pressed.connect(_aplicar_escolha.bind("opcao_b"))
	btn_fechar.pressed.connect(_on_fechar)


func abrir_dilema_aleatorio() -> void:
	var dil: Dictionary = NarrativaDB.obter_dilema_aleatorio()
	if not dil.is_empty():
		abrir_dilema(dil)


func abrir_dilema(dilema: Dictionary) -> void:
	_dilema_atual = dilema.duplicate(true)
	_escolha_feita = ""
	lbl_titulo.text = "DILEMA NA MATA — " + String(_dilema_atual.get("titulo", "Evento"))
	lbl_desc.text = String(_dilema_atual.get("descricao", ""))

	var op_a: Dictionary = _dilema_atual.get("opcao_a", {}) as Dictionary
	var op_b: Dictionary = _dilema_atual.get("opcao_b", {}) as Dictionary
	btn_a.text = String(op_a.get("rotulo", "Opção A"))
	btn_b.text = String(op_b.get("rotulo", "Opção B"))

	box_escolhas.visible = true
	lbl_resultado.visible = false
	btn_fechar.visible = false
	root.visible = true


func _aplicar_escolha(chave_opcao: String) -> void:
	_escolha_feita = chave_opcao
	var op: Dictionary = _dilema_atual.get(chave_opcao, {}) as Dictionary
	var rec: Dictionary = op.get("recursos", {}) as Dictionary
	var rel: Dictionary = op.get("relogios", {}) as Dictionary

	var camp: Node = get_node_or_null("/root/CampaignState")
	if camp != null:
		if camp.has_method("adicionar_recursos"):
			camp.call(
				"adicionar_recursos",
				int(rec.get("mantimentos", 0)),
				int(rec.get("botanica", 0)),
				int(rec.get("espolio_colonial", 0)),
				int(rec.get("harmonia", 0))
			)
		if camp.has_method("alterar_relogios"):
			camp.call(
				"alterar_relogios",
				int(rel.get("avanco_colonial", 0)),
				int(rel.get("furia_da_mata", 0))
			)
		if camp.has_method("salvar_campanha"):
			camp.call("salvar_campanha")

	box_escolhas.visible = false
	lbl_resultado.text = String(op.get("resultado", "Decisão registrada."))
	lbl_resultado.visible = true
	btn_fechar.visible = true


func _on_fechar() -> void:
	root.visible = false
	dilema_resolvido.emit(String(_dilema_atual.get("id", "")), _escolha_feita)
