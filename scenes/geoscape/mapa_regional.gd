extends Node2D

signal mission_launch_requested(mission_data: Dictionary)

const ALDEIA_SCENE_PATH: String = "res://scenes/aldeia/aldeia.tscn"
const DILEMA_SCENE_PATH: String = "res://scenes/ui/modal_dilema_geoscape.tscn"
const DESFECHO_SCENE_PATH: String = "res://scenes/ui/tela_desfecho_campanha.tscn"

@export var avanco_colonial: int = 2
@export var furia_da_mata: int = 1
@export var clima_atual: String = "chuva"
@export var ato_filtro: int = 0
@export var min_zoom: float = 0.85
@export var max_zoom: float = 2.10

var dragging: bool = false
var map_size: Vector2 = Vector2(1584.0, 672.0)
var campanha_db: CampanhaDB = CampanhaDB.new()
var selected_pin: PinoMapa = null
var selected_mission: Dictionary = {}
var _modal_dilema: CanvasLayer = null

@onready var map_sprite: Sprite2D = $MapaFundo
@onready var camera: Camera2D = $Camera2D
@onready var pins_root: Node2D = $Pinos
@onready var top_bar: PanelContainer = $HUD/TopBar
@onready var lbl_clocks: Label = $HUD/TopBar/HBox/LblClocks
@onready var weather_icon: TextureRect = $HUD/TopBar/HBox/WeatherIcon
@onready var btn_weather: Button = $HUD/TopBar/HBox/BtnWeather
@onready var btn_act: Button = $HUD/TopBar/HBox/BtnAct
@onready var btn_aldeia: Button = $HUD/TopBar/HBox/BtnAldeia
@onready var panel_info: PanelContainer = $HUD/InfoPanel
@onready var lbl_title: Label = $HUD/InfoPanel/Margin/VBox/LblTitle
@onready var lbl_meta: Label = $HUD/InfoPanel/Margin/VBox/LblMeta
@onready var lbl_desc: Label = $HUD/InfoPanel/Margin/VBox/LblDesc
@onready var lbl_mission: Label = $HUD/InfoPanel/Margin/VBox/LblMission
@onready var btn_launch: Button = $HUD/InfoPanel/Margin/VBox/BtnLaunch


func _ready() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	UIThemeManager.aplicar_tema(self)
	UIThemeManager.aplicar_estilo_topbar(top_bar)

	avanco_colonial = CampaignState.avanco_colonial
	furia_da_mata = CampaignState.furia_da_mata
	clima_atual = CampaignState.estacao_atual

	campanha_db.load_database()
	if map_sprite.texture != null:
		map_size = map_sprite.texture.get_size()

	camera.position = map_size * 0.5
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(map_size.x)
	camera.limit_bottom = int(map_size.y)
	camera.zoom = Vector2(1.08, 1.08)

	for child: Node in pins_root.get_children():
		if child is PinoMapa:
			(child as PinoMapa).pin_selected.connect(_on_pin_selected)

	btn_weather.pressed.connect(_on_toggle_weather)
	btn_act.pressed.connect(_on_cycle_act_filter)
	btn_aldeia.pressed.connect(_on_voltar_aldeia)
	btn_launch.pressed.connect(_on_launch_pressed)

	panel_info.visible = false
	_update_top_bar()
	_apply_act_filter()
	_preparar_dilema_geoscape()

	AudioManager.tocar_musica("aldeia")
	AudioManager.tocar_ambiente("mata_noturna")


func _preparar_dilema_geoscape() -> void:
	if not ResourceLoader.exists(DILEMA_SCENE_PATH):
		return
	var packed: PackedScene = load(DILEMA_SCENE_PATH) as PackedScene
	if packed == null:
		return
	_modal_dilema = packed.instantiate() as CanvasLayer
	add_child(_modal_dilema)
	if _modal_dilema.has_signal("dilema_resolvido"):
		_modal_dilema.connect("dilema_resolvido", _on_dilema_resolvido)
	if CampaignState.dilema_pendente_geoscape:
		CampaignState.dilema_pendente_geoscape = false
		_modal_dilema.call("abrir_dilema_aleatorio")


func _on_dilema_resolvido(_dilema_id: String, _escolha: String) -> void:
	avanco_colonial = CampaignState.avanco_colonial
	furia_da_mata = CampaignState.furia_da_mata
	_update_top_bar()
	var cond_fim: String = NarrativaDB.verificar_condicao_fim_campanha()
	if cond_fim != "":
		CampaignState.desfecho_campanha = cond_fim
		if ResourceLoader.exists(DESFECHO_SCENE_PATH):
			get_tree().change_scene_to_file(DESFECHO_SCENE_PATH)


func _update_top_bar() -> void:
	var w_info: Dictionary = campanha_db.get_weather_info(clima_atual)
	var w_name: String = String(w_info.get("nome", "Clima"))
	var w_tex_path: String = String(w_info.get("icone", ""))
	if w_tex_path != "" and ResourceLoader.exists(w_tex_path):
		weather_icon.texture = load(w_tex_path) as Texture2D

	btn_weather.text = "Clima: %s" % w_name
	btn_act.text = "Filtro: Todos os Atos" if ato_filtro == 0 else ("Filtro: Ato %d" % ato_filtro)
	lbl_clocks.text = "Dia %d | AVANÇO COLONIAL: %d/10  |  FÚRIA DA MATA: %d/10  |  Missões: %d/15" % [
		CampaignState.dia_atual, avanco_colonial, furia_da_mata, CampaignState.missoes_concluidas.size()
	]


func _on_toggle_weather() -> void:
	clima_atual = "seca" if clima_atual == "chuva" else "chuva"
	_update_top_bar()


func _on_cycle_act_filter() -> void:
	ato_filtro = (ato_filtro + 1) % 4
	_update_top_bar()
	_apply_act_filter()


func _on_voltar_aldeia() -> void:
	get_tree().change_scene_to_file(ALDEIA_SCENE_PATH)


func _apply_act_filter() -> void:
	for child: Node in pins_root.get_children():
		if not (child is PinoMapa):
			continue
		var pin: PinoMapa = child as PinoMapa
		if ato_filtro == 0 or pin.pin_id in ["aldeia_base", "conselho_tribal", "canoa_rio"]:
			pin.visible = true
			continue
		var linked: Array[Dictionary] = campanha_db.get_missions_for_pin(pin.pin_id)
		var matches_act: bool = false
		for m: Dictionary in linked:
			if int(m.get("ato", 0)) == ato_filtro:
				matches_act = true
				break
		pin.visible = matches_act


func _on_pin_selected(pin: PinoMapa) -> void:
	selected_pin = pin
	lbl_title.text = pin.title
	lbl_meta.text = "%s  •  Ameaça: %s" % [pin.category, pin.threat_level]
	lbl_desc.text = pin.description

	var linked: Array[Dictionary] = campanha_db.get_missions_for_pin(pin.pin_id)
	if linked.size() > 0:
		selected_mission = linked[0]
		for m_cand: Dictionary in linked:
			var cid: String = String(m_cand.get("id", ""))
			if not CampaignState.missoes_concluidas.has(cid):
				selected_mission = m_cand
				break

		var mid: String = String(selected_mission.get("id", ""))
		var ja_feita: bool = CampaignState.missoes_concluidas.has(mid)
		var ato: int = int(selected_mission.get("ato", 1))
		var m_title: String = String(selected_mission.get("titulo", ""))
		var m_obj: String = String(selected_mission.get("objetivo", ""))
		var m_bioma: String = String(selected_mission.get("bioma", ""))
		var m_inc: int = int(selected_mission.get("persistencia_incursoes", 1))
		var tag_feita: String = " [CONCLUÍDA]" if ja_feita else ""
		lbl_mission.text = "[ATO %d] %s%s (%s • %d incursão/ões)\nObjetivo: %s" % [
			ato, m_title, tag_feita, m_bioma, m_inc, m_obj
		]
		btn_launch.visible = true
		btn_launch.text = "Preparar Esquadrão: %s" % m_title
	else:
		selected_mission = {}
		lbl_mission.text = "Base estratégica / ponto de apoio da campanha."
		btn_launch.visible = false

	panel_info.visible = true


func _on_launch_pressed() -> void:
	if selected_mission.is_empty():
		return
	var payload: Dictionary = selected_mission.duplicate(true)
	payload["clima"] = clima_atual
	mission_launch_requested.emit(payload)
	MissionBridge.abrir_preparacao_para_missao(payload)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT or mb.button_index == MOUSE_BUTTON_MIDDLE:
			dragging = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			var z_up: float = clampf(camera.zoom.x + 0.12, min_zoom, max_zoom)
			camera.zoom = Vector2(z_up, z_up)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			var z_dn: float = clampf(camera.zoom.x - 0.12, min_zoom, max_zoom)
			camera.zoom = Vector2(z_dn, z_dn)
	elif event is InputEventMouseMotion and dragging:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		camera.position -= mm.relative / camera.zoom
		_clamp_camera()


func _process(delta: float) -> void:
	var dir: Vector2 = Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		dir.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		dir.y += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		dir.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		dir.x += 1.0
	if dir != Vector2.ZERO:
		camera.position += dir.normalized() * 480.0 * delta / camera.zoom.x
		_clamp_camera()


func _clamp_camera() -> void:
	camera.position.x = clampf(camera.position.x, 120.0, map_size.x - 120.0)
	camera.position.y = clampf(camera.position.y, 120.0, map_size.y - 120.0)
