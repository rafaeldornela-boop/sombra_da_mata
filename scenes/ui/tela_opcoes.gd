extends Control

signal fechado()

@onready var sld_master: HSlider = $Panel/Margin/VBox/Tabs/Áudio/GridAudio/SldMaster
@onready var lbl_master: Label = $Panel/Margin/VBox/Tabs/Áudio/GridAudio/LblMasterVal
@onready var sld_musica: HSlider = $Panel/Margin/VBox/Tabs/Áudio/GridAudio/SldMusica
@onready var lbl_musica: Label = $Panel/Margin/VBox/Tabs/Áudio/GridAudio/LblMusicaVal
@onready var sld_ambiente: HSlider = $Panel/Margin/VBox/Tabs/Áudio/GridAudio/SldAmbiente
@onready var lbl_ambiente: Label = $Panel/Margin/VBox/Tabs/Áudio/GridAudio/LblAmbienteVal
@onready var sld_sfx: HSlider = $Panel/Margin/VBox/Tabs/Áudio/GridAudio/SldSFX
@onready var lbl_sfx: Label = $Panel/Margin/VBox/Tabs/Áudio/GridAudio/LblSFXVal
@onready var btn_testar_som: Button = $Panel/Margin/VBox/Tabs/Áudio/BtnTestarSom

@onready var chk_fullscreen: CheckButton = $Panel/Margin/VBox/Tabs/Jogabilidade/ChkFullscreen
@onready var chk_shake: CheckButton = $Panel/Margin/VBox/Tabs/Jogabilidade/ChkScreenShake
@onready var chk_tutorial: CheckButton = $Panel/Margin/VBox/Tabs/Jogabilidade/ChkTutorial
@onready var opt_pausa: OptionButton = $Panel/Margin/VBox/Tabs/Jogabilidade/RowPausa/OptPausa

@onready var btn_salvar_fechar: Button = $Panel/Margin/VBox/Footer/BtnSalvarFechar


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var ui_mgr: Node = get_node_or_null("/root/UIThemeManager")
	if ui_mgr != null and ui_mgr.has_method("aplicar_tema"):
		ui_mgr.call("aplicar_tema", self)

	opt_pausa.clear()
	opt_pausa.add_item("Câmera Lenta Tática (0.08x — estilo Dark Descent)")
	opt_pausa.add_item("Pausa Total Congelada (0.0x)")

	_carregar_valores_ui()

	sld_master.value_changed.connect(_on_vol_changed.bind("Master", lbl_master))
	sld_musica.value_changed.connect(_on_vol_changed.bind("Musica", lbl_musica))
	sld_ambiente.value_changed.connect(_on_vol_changed.bind("Ambiente", lbl_ambiente))
	sld_sfx.value_changed.connect(_on_vol_changed.bind("SFX", lbl_sfx))
	btn_testar_som.pressed.connect(_on_testar_som)

	chk_fullscreen.toggled.connect(_on_fullscreen_toggled)
	chk_shake.toggled.connect(func(v: bool) -> void: ConfigManager.screen_shake_ativo = v)
	chk_tutorial.toggled.connect(func(v: bool) -> void: ConfigManager.tutorial_ativo = v)
	opt_pausa.item_selected.connect(_on_pausa_mode_selected)
	btn_salvar_fechar.pressed.connect(_on_salvar_fechar)


func _carregar_valores_ui() -> void:
	sld_master.set_value_no_signal(ConfigManager.volume_master * 100.0)
	sld_musica.set_value_no_signal(ConfigManager.volume_musica * 100.0)
	sld_ambiente.set_value_no_signal(ConfigManager.volume_ambiente * 100.0)
	sld_sfx.set_value_no_signal(ConfigManager.volume_sfx * 100.0)
	_atualizar_label_pct(lbl_master, sld_master.value)
	_atualizar_label_pct(lbl_musica, sld_musica.value)
	_atualizar_label_pct(lbl_ambiente, sld_ambiente.value)
	_atualizar_label_pct(lbl_sfx, sld_sfx.value)

	chk_fullscreen.set_pressed_no_signal(ConfigManager.tela_cheia)
	chk_shake.set_pressed_no_signal(ConfigManager.screen_shake_ativo)
	chk_tutorial.set_pressed_no_signal(ConfigManager.tutorial_ativo)
	opt_pausa.selected = 1 if ConfigManager.escala_pausa_tatica <= 0.001 else 0


func _atualizar_label_pct(lbl: Label, pct: float) -> void:
	lbl.text = "%d%%" % int(roundf(pct))


func _on_vol_changed(novo_pct: float, bus_nome: String, lbl: Label) -> void:
	_atualizar_label_pct(lbl, novo_pct)
	ConfigManager.definir_volume(bus_nome, novo_pct / 100.0)


func _on_testar_som() -> void:
	var audio_mgr: Node = get_node_or_null("/root/AudioManager")
	if audio_mgr != null and audio_mgr.has_method("tocar_sfx"):
		audio_mgr.call("tocar_sfx", "tiro_arcabuz")


func _on_fullscreen_toggled(ativo: bool) -> void:
	ConfigManager.tela_cheia = ativo
	ConfigManager.aplicar_tudo()


func _on_pausa_mode_selected(idx: int) -> void:
	ConfigManager.escala_pausa_tatica = 0.0 if idx == 1 else 0.08


func _on_salvar_fechar() -> void:
	ConfigManager.salvar_config()
	fechado.emit()
	visible = false
