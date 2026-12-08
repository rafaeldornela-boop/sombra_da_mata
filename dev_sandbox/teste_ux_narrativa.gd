extends Control

@onready var menu_pausa: CanvasLayer = $MenuPausa
@onready var caixa_dialogo: CanvasLayer = $CaixaDialogo
@onready var modal_dilema: CanvasLayer = $ModalDilemaGeoscape
@onready var tutorial: CanvasLayer = $OverlayTutorialTatico
@onready var opt_missao: OptionButton = $Panel/Margin/VBox/RowBriefing/OptMissao
@onready var lbl_status: Label = $Panel/Margin/VBox/LblStatus

@onready var btn_pausa: Button = $Panel/Margin/VBox/GridBtns/BtnPausa
@onready var btn_opcoes: Button = $Panel/Margin/VBox/GridBtns/BtnOpcoes
@onready var btn_briefing: Button = $Panel/Margin/VBox/RowBriefing/BtnBriefing
@onready var btn_dilema: Button = $Panel/Margin/VBox/GridBtns/BtnDilema
@onready var btn_tutorial: Button = $Panel/Margin/VBox/GridBtns/BtnTutorial
@onready var btn_vitoria: Button = $Panel/Margin/VBox/GridFinais/BtnVitoria
@onready var btn_derrota_col: Button = $Panel/Margin/VBox/GridFinais/BtnDerrotaCol
@onready var btn_derrota_fur: Button = $Panel/Margin/VBox/GridFinais/BtnDerrotaFur


func _ready() -> void:
	for mid: String in NarrativaDB.listar_ids_briefings():
		opt_missao.add_item(mid)

	btn_pausa.pressed.connect(func() -> void:
		menu_pausa.call("abrir_pausa")
		lbl_status.text = "Menu de Pausa aberto (também funciona com ESC)."
	)
	btn_opcoes.pressed.connect(func() -> void:
		var tela_opt: Control = menu_pausa.get_node("TelaOpcoes") as Control
		tela_opt.visible = true
		lbl_status.text = "Tela de Opções aberta (sliders salvam em user://sombra_da_mata_config.cfg)."
	)
	btn_briefing.pressed.connect(_on_testar_briefing)
	btn_dilema.pressed.connect(func() -> void:
		modal_dilema.call("abrir_dilema_aleatorio")
		lbl_status.text = "Dilema aleatório do Geoscape sorteado."
	)
	btn_tutorial.pressed.connect(func() -> void:
		tutorial.call("iniciar_se_habilitado", true)
		lbl_status.text = "Tutorial tático da Missão 1 iniciado."
	)
	btn_vitoria.pressed.connect(_abrir_final.bind("vitoria"))
	btn_derrota_col.pressed.connect(_abrir_final.bind("derrota_colonial"))
	btn_derrota_fur.pressed.connect(_abrir_final.bind("derrota_furia"))


func _on_testar_briefing() -> void:
	if opt_missao.item_count == 0:
		return
	var mid: String = opt_missao.get_item_text(opt_missao.selected)
	caixa_dialogo.call("iniciar_briefing_missao", mid)
	lbl_status.text = "Briefing carregado: " + mid


func _abrir_final(tipo: String) -> void:
	var packed: PackedScene = load("res://scenes/ui/tela_desfecho_campanha.tscn") as PackedScene
	if packed == null:
		return
	var inst: Control = packed.instantiate() as Control
	inst.set("tipo_desfecho", tipo)
	get_tree().root.add_child(inst)
	inst.call("exibir_desfecho", tipo)
	var btn_voltar: Button = Button.new()
	btn_voltar.text = "Fechar Pré-visualização"
	btn_voltar.position = Vector2(20, 20)
	btn_voltar.pressed.connect(func() -> void: inst.queue_free())
	inst.add_child(btn_voltar)
