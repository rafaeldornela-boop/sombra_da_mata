extends CanvasLayer

signal tutorial_finalizado()

var _passos: Array[Dictionary] = []
var _idx: int = 0
var _ativo: bool = false

@onready var painel: PanelContainer = $PanelTutorial
@onready var lbl_titulo: Label = $PanelTutorial/Margin/VBox/Header/LblTitulo
@onready var lbl_texto: Label = $PanelTutorial/Margin/VBox/LblTexto
@onready var btn_proximo: Button = $PanelTutorial/Margin/VBox/Footer/BtnProximo
@onready var btn_pular: Button = $PanelTutorial/Margin/VBox/Footer/BtnPular


func _ready() -> void:
	layer = 20
	var ui_mgr: Node = get_node_or_null("/root/UIThemeManager")
	if ui_mgr != null and ui_mgr.has_method("aplicar_tema"):
		ui_mgr.call("aplicar_tema", painel)

	painel.visible = false
	painel.offset_top = 68.0
	btn_proximo.pressed.connect(avancar_passo)
	btn_pular.pressed.connect(encerrar_tutorial)


func iniciar_se_habilitado(forcar: bool = false) -> void:
	if not forcar and not ConfigManager.tutorial_ativo:
		return
	_passos = NarrativaDB.obter_passos_tutorial()
	if _passos.is_empty():
		return
	_idx = 0
	_ativo = true
	painel.visible = true
	_atualizar_card()


func concluir_passo_por_id(passo_id: String) -> void:
	if not _ativo or _idx >= _passos.size():
		return
	if String(_passos[_idx].get("id", "")) == passo_id:
		avancar_passo()


func avancar_passo() -> void:
	_idx += 1
	if _idx >= _passos.size():
		encerrar_tutorial()
	else:
		_atualizar_card()


func encerrar_tutorial() -> void:
	_ativo = false
	painel.visible = false
	tutorial_finalizado.emit()


func _atualizar_card() -> void:
	var p: Dictionary = _passos[_idx]
	lbl_titulo.text = String(p.get("titulo", "Tutorial"))
	lbl_texto.text = String(p.get("texto", ""))
	btn_proximo.text = "Concluir" if _idx == _passos.size() - 1 else "Próxima Dica"
