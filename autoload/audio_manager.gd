extends Node

const BUS_MUSICA: String = "Musica"
const BUS_AMBIENTE: String = "Ambiente"
const BUS_SFX: String = "SFX"
const MAX_SFX_CANAIS: int = 10

const MUSICAS: Dictionary = {
	"menu": "res://assets/audio/musica/menu_flautas_indigenas",
	"combate": "res://assets/audio/musica/combate_tensao_mata",
	"aldeia": "res://assets/audio/musica/aldeia_calma",
}

const AMBIENTES: Dictionary = {
	"mata_noturna": "res://assets/audio/ambiente/mata_noturna_passaros",
	"chuva": "res://assets/audio/ambiente/chuva_mata",
}

const SFX: Dictionary = {
	"tiro_arcabuz": "res://assets/audio/sfx/tiro_arcabuz",
	"falha_polvora": "res://assets/audio/sfx/falha_polvora",
	"tiro_canhao": "res://assets/audio/sfx/tiro_canhao",
	"flecha_disparo": "res://assets/audio/sfx/flecha_disparo",
	"flecha_impacto": "res://assets/audio/sfx/flecha_impacto",
	"zarabatana_dardo": "res://assets/audio/sfx/zarabatana_dardo",
	"lanca_golpe": "res://assets/audio/sfx/lanca_golpe",
	"alabarda_golpe": "res://assets/audio/sfx/alabarda_golpe",
	"passos_mata": "res://assets/audio/sfx/passos_mata",
	"passaros_alerta": "res://assets/audio/sfx/passaros_alerta",
	"fogo_boitata": "res://assets/audio/sfx/fogo_boitata",
	"rugido_mapinguari": "res://assets/audio/sfx/rugido_mapinguari",
	"assobio_curupira": "res://assets/audio/sfx/assobio_curupira",
	"grito_harpia": "res://assets/audio/sfx/grito_harpia",
	"rosnado_onca": "res://assets/audio/sfx/rosnado_onca",
	"canto_paje": "res://assets/audio/sfx/canto_paje",
	"cura_ervas": "res://assets/audio/sfx/cura_ervas",
	"isca_sonora": "res://assets/audio/sfx/isca_sonora",
	"ui_clique": "res://assets/audio/sfx/ui_clique",
	"ui_hover": "res://assets/audio/sfx/ui_hover",
}

var _player_musica: AudioStreamPlayer = null
var _player_ambiente: AudioStreamPlayer = null
var _pool_sfx: Array[AudioStreamPlayer] = []
var _pool_sfx_2d: Array[AudioStreamPlayer2D] = []
var _cache_streams: Dictionary = {}
var _musica_atual: String = ""
var _ambiente_atual: String = ""
var _sfx_idx: int = 0
var _sfx_2d_idx: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_garantir_barramentos()

	_player_musica = AudioStreamPlayer.new()
	_player_musica.bus = BUS_MUSICA
	_player_musica.volume_db = -4.0
	add_child(_player_musica)

	_player_ambiente = AudioStreamPlayer.new()
	_player_ambiente.bus = BUS_AMBIENTE
	_player_ambiente.volume_db = -6.0
	add_child(_player_ambiente)

	for i: int in range(MAX_SFX_CANAIS):
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.bus = BUS_SFX
		add_child(p)
		_pool_sfx.append(p)

		var p2d: AudioStreamPlayer2D = AudioStreamPlayer2D.new()
		p2d.bus = BUS_SFX
		p2d.max_distance = 1400.0
		add_child(p2d)
		_pool_sfx_2d.append(p2d)


func _garantir_barramentos() -> void:
	for nome_bus: String in [BUS_MUSICA, BUS_AMBIENTE, BUS_SFX]:
		if AudioServer.get_bus_index(nome_bus) == -1:
			var idx: int = AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, nome_bus)
			AudioServer.set_bus_send(idx, "Master")


func _resolver_caminho(base_path: String) -> String:
	for ext: String in [".ogg", ".mp3", ".wav"]:
		var completo: String = base_path + ext
		if ResourceLoader.exists(completo):
			return completo
	return ""


func _carregar_stream(base_path: String, ativar_loop: bool) -> AudioStream:
	var chave_cache: String = base_path + ("_loop" if ativar_loop else "")
	if _cache_streams.has(chave_cache):
		return _cache_streams[chave_cache] as AudioStream

	var caminho: String = _resolver_caminho(base_path)
	if caminho == "":
		return null

	var stream: AudioStream = load(caminho) as AudioStream
	if stream == null:
		return null

	if ativar_loop:
		if stream is AudioStreamWAV:
			var wav: AudioStreamWAV = stream as AudioStreamWAV
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			var bytes_por_frame: int = 2
			if wav.format == AudioStreamWAV.FORMAT_16_BITS:
				bytes_por_frame = 4 if wav.stereo else 2
			elif wav.format == AudioStreamWAV.FORMAT_8_BITS:
				bytes_por_frame = 2 if wav.stereo else 1
			wav.loop_end = int(wav.data.size() / max(bytes_por_frame, 1))
		elif stream is AudioStreamOggVorbis:
			var ogg: AudioStreamOggVorbis = stream as AudioStreamOggVorbis
			ogg.loop = true
		elif stream is AudioStreamMP3:
			var mp3: AudioStreamMP3 = stream as AudioStreamMP3
			mp3.loop = true

	_cache_streams[chave_cache] = stream
	return stream


func tocar_musica(chave: String, fade_seg: float = 0.6) -> void:
	if chave == _musica_atual and _player_musica.playing:
		return
	if not MUSICAS.has(chave):
		return
	var stream: AudioStream = _carregar_stream(String(MUSICAS[chave]), true)
	if stream == null:
		return
	_musica_atual = chave
	_player_musica.stream = stream
	if fade_seg > 0.05:
		_player_musica.volume_db = -30.0
		_player_musica.play()
		var tw: Tween = create_tween()
		tw.tween_property(_player_musica, "volume_db", -4.0, fade_seg)
	else:
		_player_musica.volume_db = -4.0
		_player_musica.play()


func parar_musica(fade_seg: float = 0.4) -> void:
	_musica_atual = ""
	if not _player_musica.playing:
		return
	if fade_seg > 0.05:
		var tw: Tween = create_tween()
		tw.tween_property(_player_musica, "volume_db", -40.0, fade_seg)
		tw.tween_callback(_player_musica.stop)
	else:
		_player_musica.stop()


func tocar_ambiente(chave: String, fade_seg: float = 0.8) -> void:
	if chave == _ambiente_atual and _player_ambiente.playing:
		return
	if not AMBIENTES.has(chave):
		return
	var stream: AudioStream = _carregar_stream(String(AMBIENTES[chave]), true)
	if stream == null:
		return
	_ambiente_atual = chave
	_player_ambiente.stream = stream
	if fade_seg > 0.05:
		_player_ambiente.volume_db = -32.0
		_player_ambiente.play()
		var tw: Tween = create_tween()
		tw.tween_property(_player_ambiente, "volume_db", -6.0, fade_seg)
	else:
		_player_ambiente.volume_db = -6.0
		_player_ambiente.play()


func parar_ambiente() -> void:
	_ambiente_atual = ""
	_player_ambiente.stop()


func tocar_sfx(chave: String, pos_global: Vector2 = Vector2.ZERO, volume_db: float = 0.0, variacao_pitch: float = 0.06) -> void:
	if not SFX.has(chave):
		return
	var stream: AudioStream = _carregar_stream(String(SFX[chave]), false)
	if stream == null:
		return

	var pitch: float = 1.0
	if variacao_pitch > 0.0:
		pitch = randf_range(1.0 - variacao_pitch, 1.0 + variacao_pitch)

	if pos_global != Vector2.ZERO:
		var p2d: AudioStreamPlayer2D = _pool_sfx_2d[_sfx_2d_idx]
		_sfx_2d_idx = (_sfx_2d_idx + 1) % _pool_sfx_2d.size()
		p2d.global_position = pos_global
		p2d.stream = stream
		p2d.volume_db = volume_db
		p2d.pitch_scale = pitch
		p2d.play()
	else:
		var p: AudioStreamPlayer = _pool_sfx[_sfx_idx]
		_sfx_idx = (_sfx_idx + 1) % _pool_sfx.size()
		p.stream = stream
		p.volume_db = volume_db
		p.pitch_scale = pitch
		p.play()


func definir_ambiente(chave: String, fade_seg: float = 0.8) -> void:
	var mapa_alias: Dictionary = {
		"chuva_mata": "chuva",
		"noite_mata": "mata_noturna",
		"aldeia_fogueira": "mata_noturna",
	}
	var chave_real: String = String(mapa_alias.get(chave, chave))
	tocar_ambiente(chave_real, fade_seg)


func definir_volume_bus(nome_bus: String, linear_0_a_1: float) -> void:
	var idx: int = AudioServer.get_bus_index(nome_bus)
	if idx == -1:
		return
	var clamped: float = clampf(linear_0_a_1, 0.0001, 1.0)
	AudioServer.set_bus_mute(idx, linear_0_a_1 <= 0.005)
	AudioServer.set_bus_volume_db(idx, linear_to_db(clamped))
