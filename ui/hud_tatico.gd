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
var _painel_objetivos: PanelContainer = null
var _lista_objetivos_vbox: VBoxContainer = null
var _titulo_missao_atual: String = ""
var _objetivos_atuais: Array = []


func atualizar_objetivos_missao(titulo_missao: String, objetivos: Array) -> void:
	_titulo_missao_atual = titulo_missao
	_objetivos_atuais = objetivos.duplicate(true)
	_garantir_painel_objetivos()

	for child: Node in _lista_objetivos_vbox.get_children():
		child.queue_free()

	var lbl_cab: Label = Label.new()
	lbl_cab.text = titulo_missao if titulo_missao != "" else "Objetivos da Travessia"
	lbl_cab.add_theme_font_size_override("font_size", 14)
	lbl_cab.add_theme_color_override("font_color", Color(0.96, 0.85, 0.52, 1.0))
	_lista_objetivos_vbox.add_child(lbl_cab)

	var total: int = objetivos.size()
	var feitos: int = 0
	for item_var: Variant in objetivos:
		if not (item_var is Dictionary):
			continue
		var obj: Dictionary = item_var as Dictionary
		var done: bool = bool(obj.get("concluido", false))
		if done:
			feitos += 1
		var rotulo: String = String(obj.get("rotulo", obj.get("id", "Objetivo")))
		var lbl_item: Label = Label.new()
		lbl_item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl_item.add_theme_font_size_override("font_size", 12)
		lbl_item.text = ("%s %s" % ["[✓]" if done else "[ ]", rotulo])
		lbl_item.add_theme_color_override("font_color", Color(0.55, 0.94, 0.62, 0.95) if done else Color(0.93, 0.92, 0.88, 0.98))
		_lista_objetivos_vbox.add_child(lbl_item)

	if is_instance_valid(lbl_obj):
		if total > 0 and feitos >= total:
			lbl_obj.text = "%s (%d/%d) — Recue até a Canoa de Extração!" % [titulo_missao, feitos, total]
		elif total > 0:
			lbl_obj.text = "%s (%d/%d objetivos)" % [titulo_missao, feitos, total]


func _garantir_painel_objetivos() -> void:
	if is_instance_valid(_painel_objetivos):
		return
	_painel_objetivos = PanelContainer.new()
	_painel_objetivos.name = "PainelObjetivosMissao"
	_painel_objetivos.anchor_left = 1.0
	_painel_objetivos.anchor_right = 1.0
	_painel_objetivos.anchor_top = 0.0
	_painel_objetivos.anchor_bottom = 0.0
	_painel_objetivos.offset_left = -360.0
	_painel_objetivos.offset_right = -14.0
	_painel_objetivos.offset_top = 56.0
	_painel_objetivos.offset_bottom = 210.0
	_painel_objetivos.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.08, 0.07, 0.82)
	sb.border_color = Color(0.68, 0.56, 0.30, 0.75)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	_painel_objetivos.add_theme_stylebox_override("panel", sb)

	_lista_objetivos_vbox = VBoxContainer.new()
	_lista_objetivos_vbox.add_theme_constant_override("separation", 4)
	_lista_objetivos_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_painel_objetivos.add_child(_lista_objetivos_vbox)
	add_child(_painel_objetivos)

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
	var tempo: String = " || PAUSA TÁTICA (Espaço)" if TacticalManager.is_tactical_pause else ""
	lbl_status.text = postura + tempo

func _on_mission_state(st: String) -> void:
	if st == "objective_done":
		lbl_obj.text = "OBJETIVO: Volte para a Canoa de Extração (canto inferior esquerdo)!"
	elif st == "victory":
		lbl_obj.text = "VITÓRIA! Bando extraído com sucesso. [R] Reiniciar"
	elif st == "defeat":
		lbl_obj.text = "DERROTA! Bando abatido. [R] Reiniciar"
