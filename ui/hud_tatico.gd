extends CanvasLayer

@onready var lbl_status: Label = $TopBar/HBox/LblStatus
@onready var bar_alerta: ProgressBar = $TopBar/HBox/BarAlerta
@onready var bar_estresse: ProgressBar = $TopBar/HBox/BarEstresse
@onready var lbl_ervas: Label = $TopBar/HBox/LblErvas
@onready var lbl_log: Label = $BottomPanel/HBoxRoot/VBoxRight/LblLog
@onready var lbl_obj: Label = $TopBar/HBox/LblObjetivo
@onready var btn_1: Button = $BottomPanel/HBoxRoot/VBoxRight/Buttons/Btn1
@onready var btn_2: Button = $BottomPanel/HBoxRoot/VBoxRight/Buttons/Btn2
@onready var btn_3: Button = $BottomPanel/HBoxRoot/VBoxRight/Buttons/Btn3
@onready var btn_4: Button = $BottomPanel/HBoxRoot/VBoxRight/Buttons/Btn4

@onready var card_portraits: Array[TextureRect] = [
	$BottomPanel/HBoxRoot/PortraitsBox/CardLanceiro/VBox/Portrait,
	$BottomPanel/HBoxRoot/PortraitsBox/CardArqueiro/VBox/Portrait,
	$BottomPanel/HBoxRoot/PortraitsBox/CardCurandeiro/VBox/Portrait,
	$BottomPanel/HBoxRoot/PortraitsBox/CardPaje/VBox/Portrait
]
@onready var card_bars: Array[ProgressBar] = [
	$BottomPanel/HBoxRoot/PortraitsBox/CardLanceiro/VBox/HpBar,
	$BottomPanel/HBoxRoot/PortraitsBox/CardArqueiro/VBox/HpBar,
	$BottomPanel/HBoxRoot/PortraitsBox/CardCurandeiro/VBox/HpBar,
	$BottomPanel/HBoxRoot/PortraitsBox/CardPaje/VBox/HpBar
]

var squad_ref: Node = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	TacticalManager.tactical_pause_changed.connect(_on_status_changed)
	TacticalManager.stealth_changed.connect(_on_status_changed)
	TacticalManager.alert_changed.connect(_on_alert_changed)
	TacticalManager.stress_changed.connect(_on_stress_changed)
	TacticalManager.herbs_changed.connect(_on_herbs_changed)
	TacticalManager.log_message.connect(_on_log_message)
	TacticalManager.mission_state_changed.connect(_on_mission_state)

	btn_1.pressed.connect(func() -> void: _trigger(1))
	btn_2.pressed.connect(func() -> void: _trigger(2))
	btn_3.pressed.connect(func() -> void: _trigger(3))
	btn_4.pressed.connect(func() -> void: _trigger(4))

	_on_status_changed(false)

func _process(_delta: float) -> void:
	if squad_ref == null:
		return
	var idx: int = 0
	for child: Node in squad_ref.get_children():
		if child is Guerreiro and idx < card_bars.size():
			var g: Guerreiro = child as Guerreiro
			card_bars[idx].max_value = g.max_hp
			card_bars[idx].value = g.hp
			if not g.alive:
				card_portraits[idx].modulate = Color(0.28, 0.22, 0.22, 0.65)
			elif g.hp < g.max_hp * 0.45:
				card_portraits[idx].modulate = Color(1.0, 0.58, 0.58, 1.0)
			else:
				card_portraits[idx].modulate = Color(1.0, 1.0, 1.0, 1.0)
			idx += 1

func _trigger(id: int) -> void:
	if squad_ref and squad_ref.has_method("activate_ability"):
		squad_ref.call("activate_ability", id)

func _on_alert_changed(v: float) -> void:
	bar_alerta.value = v

func _on_stress_changed(v: float) -> void:
	bar_estresse.value = v

func _on_herbs_changed(v: int) -> void:
	lbl_ervas.text = "Ervas: %d" % v

func _on_log_message(m: String) -> void:
	lbl_log.text = "> " + m

func _on_status_changed(_unused: bool) -> void:
	var postura: String = "FURTIVO (Shift)" if TacticalManager.is_stealth_mode else "CORRIDA (Barulho!)"
	var tempo: String = " || PAUSA TATICA (Espaco)" if TacticalManager.is_tactical_pause else ""
	lbl_status.text = postura + tempo

func _on_mission_state(st: String) -> void:
	if st == "objective_done":
		lbl_obj.text = "OBJETIVO: Volte para a Canoa de Extracao (canto inferior esquerdo)!"
	elif st == "victory":
		lbl_obj.text = "VITORIA! Esquadrao extraido com sucesso. [R] Reiniciar"
	elif st == "defeat":
		lbl_obj.text = "DERROTA! Esquadrao abatido. [R] Reiniciar"
