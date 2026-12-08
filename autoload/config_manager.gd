extends Node

signal config_alterada()

const CONFIG_PATH: String = "user://sombra_da_mata_config.cfg"

var volume_master: float = 0.90
var volume_musica: float = 0.75
var volume_ambiente: float = 0.80
var volume_sfx: float = 0.90
var tela_cheia: bool = false
var screen_shake_ativo: bool = true
var tutorial_ativo: bool = true
var escala_pausa_tatica: float = 0.08 # 0.08 = camera lenta dramatica; 0.0 = pausa total


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	carregar_config()
	aplicar_tudo()


func _garantir_bus(nome_bus: String) -> int:
	var idx: int = AudioServer.get_bus_index(nome_bus)
	if idx == -1:
		idx = AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, nome_bus)
		AudioServer.set_bus_send(idx, "Master")
	return idx


func aplicar_volume_bus(nome_bus: String, linear_valor: float) -> void:
	var idx: int = AudioServer.get_bus_index(nome_bus)
	if idx == -1 and nome_bus != "Master":
		idx = _garantir_bus(nome_bus)
	if idx == -1:
		return
	var clamped: float = clampf(linear_valor, 0.0, 1.0)
	AudioServer.set_bus_mute(idx, clamped <= 0.005)
	if clamped > 0.005:
		AudioServer.set_bus_volume_db(idx, linear_to_db(clamped))


func aplicar_tudo() -> void:
	aplicar_volume_bus("Master", volume_master)
	aplicar_volume_bus("Musica", volume_musica)
	aplicar_volume_bus("Ambiente", volume_ambiente)
	aplicar_volume_bus("SFX", volume_sfx)
	aplicar_volume_bus("Vozes", volume_sfx)
	if DisplayServer.get_name() != "headless":
		var modo_alvo: int = DisplayServer.WINDOW_MODE_FULLSCREEN if tela_cheia else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != modo_alvo:
			DisplayServer.window_set_mode(modo_alvo)
	config_alterada.emit()


func definir_volume(chave: String, valor: float) -> void:
	var v: float = clampf(valor, 0.0, 1.0)
	match chave:
		"Master":
			volume_master = v
		"Musica":
			volume_musica = v
		"Ambiente":
			volume_ambiente = v
		"SFX":
			volume_sfx = v
	aplicar_volume_bus(chave, v)
	config_alterada.emit()


func salvar_config() -> bool:
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("audio", "master", volume_master)
	cfg.set_value("audio", "musica", volume_musica)
	cfg.set_value("audio", "ambiente", volume_ambiente)
	cfg.set_value("audio", "sfx", volume_sfx)
	cfg.set_value("video", "tela_cheia", tela_cheia)
	cfg.set_value("jogabilidade", "screen_shake", screen_shake_ativo)
	cfg.set_value("jogabilidade", "tutorial_ativo", tutorial_ativo)
	cfg.set_value("jogabilidade", "escala_pausa_tatica", escala_pausa_tatica)
	var err: Error = cfg.save(CONFIG_PATH)
	return err == OK


func carregar_config() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(CONFIG_PATH) != OK:
		return
	volume_master = float(cfg.get_value("audio", "master", 0.90))
	volume_musica = float(cfg.get_value("audio", "musica", 0.75))
	volume_ambiente = float(cfg.get_value("audio", "ambiente", 0.80))
	volume_sfx = float(cfg.get_value("audio", "sfx", 0.90))
	tela_cheia = bool(cfg.get_value("video", "tela_cheia", false))
	screen_shake_ativo = bool(cfg.get_value("jogabilidade", "screen_shake", true))
	tutorial_ativo = bool(cfg.get_value("jogabilidade", "tutorial_ativo", true))
	escala_pausa_tatica = float(cfg.get_value("jogabilidade", "escala_pausa_tatica", 0.08))
