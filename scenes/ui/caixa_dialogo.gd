extends CanvasLayer

signal dialogo_concluido(mission_id: String)

@export var velocidade_caracteres_seg: float = 48.0

var _mission_id_atual: String = ""
var _falas: Array[Dictionary] = []
var _dica_tatica: String = ""
var _idx_fala: int = 0
var _chars_visiveis: float = 0.0
var _terminou_linha: bool = true

@onready var root: Control = $Root
@onready var tex_retrato: TextureRect = $Root/Panel/Margin/HBox/RetratoBox/TexRetrato
@onready var lbl_orador: Label = $Root/Panel/Margin/HBox/VBox/LblOrador
@onready var lbl_texto: RichTextLabel = $Root/Panel/Margin/HBox/VBox/LblTexto
@onready var lbl_dica: Label = $Root/Panel/Margin/HBox/VBox/LblDica
@onready var btn_proximo: Button = $Root/Panel/Margin/HBox/VBox/Footer/BtnProximo
@onready var btn_pular: Button = $Root/Panel/Margin/HBox/VBox/Footer/BtnPular


func _ready() -> void:
	layer = 25
	process_mode = Node.PROCESS_MODE_ALWAYS
	var ui_mgr: Node = get_node_or_null("/root/UIThemeManager")
	if ui_mgr != null and ui_mgr.has_method("aplicar_tema"):
		ui_mgr.call("aplicar_tema", root)

	root.visible = false
	btn_proximo.pressed.connect(_on_avancar_pressed)
	btn_pular.pressed.connect(_finalizar)


func iniciar_briefing_missao(mission_id: String) -> bool:
	var briefing: Dictionary = NarrativaDB.obter_briefing(mission_id)
	if briefing.is_empty():
		return false
	_mission_id_atual = mission_id
	_dica_tatica = String(briefing.get("dica_tatica", ""))
	_falas.clear()
	var raw_falas: Variant = briefing.get("falas", [])
	if raw_falas is Array:
		for f_var: Variant in (raw_falas as Array):
			if f_var is Dictionary:
				_falas.append(f_var as Dictionary)
	if _falas.is_empty():
		return false
	_idx_fala = 0
	root.visible = true
	_exibir_fala_atual()
	return true


func iniciar_falas_customizadas(falas: Array[Dictionary], dica: String = "") -> void:
	_mission_id_atual = "custom"
	_falas = falas.duplicate(true)
	_dica_tatica = dica
	_idx_fala = 0
	if _falas.is_empty():
		return
	root.visible = true
	_exibir_fala_atual()


func _process(delta: float) -> void:
	if not root.visible or _terminou_linha:
		return
	_chars_visiveis += velocidade_caracteres_seg * delta
	var total: int = lbl_texto.get_total_character_count()
	if int(_chars_visiveis) >= total:
		lbl_texto.visible_characters = -1
		_terminou_linha = true
		_atualizar_texto_botao()
	else:
		lbl_texto.visible_characters = int(_chars_visiveis)


func _exibir_fala_atual() -> void:
	var f: Dictionary = _falas[_idx_fala]
	lbl_orador.text = String(f.get("orador", "Conselho da Aldeia"))
	lbl_texto.text = String(f.get("texto", ""))
	lbl_texto.visible_characters = 0
	_chars_visiveis = 0.0
	_terminou_linha = false

	var chave_ret: String = String(f.get("retrato", "paje"))
	var caminho_ret: String = NarrativaDB.obter_caminho_retrato(chave_ret)
	if caminho_ret != "" and ResourceLoader.exists(caminho_ret):
		tex_retrato.texture = load(caminho_ret) as Texture2D
		tex_retrato.visible = true
	else:
		tex_retrato.visible = false

	var ultima: bool = (_idx_fala == _falas.size() - 1)
	lbl_dica.visible = ultima and _dica_tatica != ""
	lbl_dica.text = "Dica Tática: " + _dica_tatica
	_atualizar_texto_botao()

	if _mission_id_atual != "" and _mission_id_atual != "custom":
		VoiceManager.falar_briefing(
			_mission_id_atual,
			_idx_fala,
			String(f.get("orador", "Conselho da Aldeia")),
			String(f.get("texto", "")),
			chave_ret
		)


func _atualizar_texto_botao() -> void:
	if not _terminou_linha:
		btn_proximo.text = "Mostrar Tudo"
	elif _idx_fala < _falas.size() - 1:
		btn_proximo.text = "Continuar (%d/%d)" % [_idx_fala + 1, _falas.size()]
	else:
		btn_proximo.text = "Iniciar Missão"


func _on_avancar_pressed() -> void:
	if not _terminou_linha:
		lbl_texto.visible_characters = -1
		_terminou_linha = true
		_atualizar_texto_botao()
		return
	_idx_fala += 1
	if _idx_fala >= _falas.size():
		_finalizar()
	else:
		_exibir_fala_atual()


func _finalizar() -> void:
	root.visible = false
	VoiceManager.parar_voz()
	dialogo_concluido.emit(_mission_id_atual)
