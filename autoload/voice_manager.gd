extends Node

signal fala_iniciada(orador: String, texto: String, personagem_id: String)
signal fala_encerrada()

const ROTEIRO_PATH: String = "res://data/audio/roteiro_vozes.json"
const VOZES_DIR: String = "res://assets/audio/vozes/"
const BUS_VOZ: String = "Vozes"

@export var cooldown_combate_seg: float = 2.6

var perfis: Dictionary = {}
var falas_combate: Dictionary = {}
var _player_voz: AudioStreamPlayer = null
var _ultimo_tempo_combate: float = -10.0
var _prioridade_atual: int = 0
var _cache_streams: Dictionary = {}
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	_garantir_bus_voz()
	carregar_roteiro()

	_player_voz = AudioStreamPlayer.new()
	_player_voz.bus = BUS_VOZ
	_player_voz.volume_db = 1.0
	_player_voz.finished.connect(_on_voz_finished)
	add_child(_player_voz)


func _garantir_bus_voz() -> void:
	if AudioServer.get_bus_index(BUS_VOZ) == -1:
		var idx: int = AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, BUS_VOZ)
		var sfx_idx: int = AudioServer.get_bus_index("SFX")
		AudioServer.set_bus_send(idx, "SFX" if sfx_idx != -1 else "Master")


func carregar_roteiro() -> void:
	if not FileAccess.file_exists(ROTEIRO_PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(ROTEIRO_PATH))
	if parsed is Dictionary:
		var d: Dictionary = parsed as Dictionary
		perfis = d.get("perfis_voz", {}) as Dictionary
		falas_combate = d.get("falas_combate", {}) as Dictionary


func _resolver_stream(base_path: String) -> AudioStream:
	if _cache_streams.has(base_path):
		return _cache_streams[base_path] as AudioStream
	for ext: String in [".mp3", ".ogg", ".wav"]:
		var full: String = base_path + ext
		if ResourceLoader.exists(full):
			var st: AudioStream = load(full) as AudioStream
			_cache_streams[base_path] = st
			return st
	return null


func falar_combate(personagem_id: String, prefixo_evento: String, prioridade: int = 1) -> String:
	var agora: float = float(Time.get_ticks_msec()) / 1000.0
	if prioridade <= 1 and (agora - _ultimo_tempo_combate) < cooldown_combate_seg:
		return ""
	if _player_voz.playing and prioridade < _prioridade_atual:
		return ""

	var linhas_p: Dictionary = falas_combate.get(personagem_id, {}) as Dictionary
	var candidatas: Array[String] = []
	for k_var: Variant in linhas_p.keys():
		var k: String = String(k_var)
		if k == prefixo_evento or k.begins_with(prefixo_evento + "_"):
			candidatas.append(k)
	if candidatas.is_empty():
		return ""

	var escolhida: String = candidatas[_rng.randi_range(0, candidatas.size() - 1)]
	var texto: String = String(linhas_p[escolhida])
	var perfil: Dictionary = perfis.get(personagem_id, {}) as Dictionary
	var orador: String = String(perfil.get("nome_exibicao", personagem_id))

	var base_path: String = "%s%s/%s" % [VOZES_DIR, personagem_id, escolhida]
	var stream: AudioStream = _resolver_stream(base_path)

	_ultimo_tempo_combate = agora
	_prioridade_atual = prioridade
	fala_iniciada.emit(orador, texto, personagem_id)

	if stream != null:
		_player_voz.stream = stream
		_player_voz.play()
	else:
		_agendar_fim_legenda(texto)

	return texto


func falar_briefing(mission_id: String, indice_fala: int, orador: String, texto: String, personagem_id: String = "paje") -> void:
	var base_path: String = "%sbriefings/%s_%02d" % [VOZES_DIR, mission_id, indice_fala]
	var stream: AudioStream = _resolver_stream(base_path)
	_prioridade_atual = 3
	fala_iniciada.emit(orador, texto, personagem_id)
	if stream != null:
		_player_voz.stream = stream
		_player_voz.play()


func parar_voz() -> void:
	_prioridade_atual = 0
	if _player_voz != null and _player_voz.playing:
		_player_voz.stop()
	fala_encerrada.emit()


func _agendar_fim_legenda(texto: String) -> void:
	var dur: float = clampf(float(texto.length()) * 0.06, 2.0, 5.5)
	var timer: SceneTreeTimer = get_tree().create_timer(dur)
	timer.timeout.connect(_on_voz_finished)


func _on_voz_finished() -> void:
	_prioridade_atual = 0
	fala_encerrada.emit()
