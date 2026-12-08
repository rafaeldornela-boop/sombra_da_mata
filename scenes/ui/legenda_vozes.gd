extends CanvasLayer

@onready var painel: PanelContainer = $PanelLegenda
@onready var lbl_orador: Label = $PanelLegenda/Margin/VBox/LblOrador
@onready var lbl_texto: Label = $PanelLegenda/Margin/VBox/LblTexto


func _ready() -> void:
	layer = 22
	var ui_mgr: Node = get_node_or_null("/root/UIThemeManager")
	if ui_mgr != null and ui_mgr.has_method("aplicar_tema"):
		ui_mgr.call("aplicar_tema", painel)

	painel.visible = false
	VoiceManager.fala_iniciada.connect(_on_fala_iniciada)
	VoiceManager.fala_encerrada.connect(_on_fala_encerrada)


func _on_fala_iniciada(orador: String, texto: String, personagem_id: String) -> void:
	lbl_orador.text = orador
	if personagem_id in ["soldado_portugues", "capitao_mato"]:
		lbl_orador.modulate = Color(1.0, 0.48, 0.42, 1.0)
	else:
		lbl_orador.modulate = Color(0.58, 0.96, 0.78, 1.0)
	lbl_texto.text = "“%s”" % texto
	painel.visible = true


func _on_fala_encerrada() -> void:
	painel.visible = false
