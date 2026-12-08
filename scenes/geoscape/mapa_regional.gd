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
var _dev_filter_mode: bool = false
var _bar_colonial: PanelContainer = null
var _bar_furia: PanelContainer = null

@onready var map_sprite: Sprite2D = $MapaFundo
@onready var camera: Camera2D = $Camera2D
@onready var pins_root: Node2D = $Pinos
@onready var top_bar: PanelContainer = $HUD/TopBar
@onready var lbl_clocks: Label = $HUD/TopBar/HBox/LblClocks
@onready var weather_icon: TextureRect = $HUD/TopBar/HBox/WeatherIcon
@onready var btn_weather: Button = $HUD/TopBar/HBox/BtnWeather
@onready var btn_act: Button = $HUD/TopBar/HBox/BtnAct
@onready var btn_aldeia: Button = $HUD/TopBar/HBox/BtnAldeia
@onready var clocks_bar: HBoxContainer = $HUD/ClocksBar
@onready var panel_info: PanelContainer = $HUD/InfoPanel
@onready var info_scroll: ScrollContainer = $HUD/InfoPanel/Margin/VBox/Scroll
@onready var lbl_title: Label = $HUD/InfoPanel/Margin/VBox/Scroll/TextVBox/LblTitle
@onready var lbl_meta: Label = $HUD/InfoPanel/Margin/VBox/Scroll/TextVBox/LblMeta
@onready var lbl_desc: Label = $HUD/InfoPanel/Margin/VBox/Scroll/TextVBox/LblDesc
@onready var lbl_mission: Label = $HUD/InfoPanel/Margin/VBox/Scroll/TextVBox/LblMission
@onready var btn_launch: Button = $HUD/InfoPanel/Margin/VBox/BtnLaunch


func _ready() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	UIThemeManager.aplicar_tema(self)
	UIThemeManager.aplicar_estilo_topbar(top_bar)
	UIThemeManager.aplicar_fonte_titulo(lbl_title, 18)
	UIThemeManager.aplicar_estilo_botao_destaque(btn_launch)

	info_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED

	avanco_colonial = CampaignState.avanco_colonial
	furia_da_mata = CampaignState.furia_da_mata
	clima_atual = CampaignState.estacao_atual
	_dev_filter_mode = CampaignState.modo_dev_desbloqueio
	btn_act.visible = _dev_filter_mode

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
	_build_clocks()
	_update_top_bar()
	_apply_act_filter()
	_preparar_dilema_geoscape()

	AudioManager.tocar_musica("aldeia")
	AudioManager.tocar_ambiente("mata_noturna")


func _build_clocks() -> void:
	for c: Node in clocks_bar.get_children():
		c.queue_free()
	_bar_colonial = UIThemeManager.criar_barra_avanco_colonial(
		avanco_colonial,
		10,
		"Mede a expansão portuguesa na bacia. Se atingir 10/10, a Aldeia cai em cerco."
	)
	clocks_bar.add_child(_bar_colonial)

	_bar_furia = UIThemeManager.criar_barra_relogio_segmentada(
		"Fúria da Mata",
		furia_da_mata,
		10,
		Color(0.20, 0.80, 0.72, 1.0),
		"Fúria da Mata: mede a ira dos guardiões folclóricos. Se atingir 10/10, a floresta se volta contra nós."
	)
	clocks_bar.add_child(_bar_furia)
	_bar_furia.visible = CampaignState.relogio_furia_visivel()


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
	btn_act.visible = _dev_filter_mode
	btn_act.text = "Filtro [F9]: Todos os Atos" if ato_filtro == 0 else ("Filtro [F9]: Ato %d" % ato_filtro)
	var dev_tag: String = "  [DEV F9]" if _dev_filter_mode else ""
	lbl_clocks.text = "Dia %d  ·  Travessias Concluídas: %d/15%s" % [
		CampaignState.dia_atual, CampaignState.missoes_concluidas.size(), dev_tag
	]

	if _bar_colonial != null:
		UIThemeManager.atualizar_barra_avanco_colonial(
			_bar_colonial, avanco_colonial, 10
		)
	if _bar_furia != null:
		_bar_furia.visible = CampaignState.relogio_furia_visivel()
		UIThemeManager.atualizar_barra_relogio_segmentada(
			_bar_furia, "Fúria da Mata", furia_da_mata, 10, Color(0.20, 0.80, 0.72, 1.0)
		)


func _on_toggle_weather() -> void:
	clima_atual = "seca" if clima_atual == "chuva" else "chuva"
	_update_top_bar()


func _on_cycle_act_filter() -> void:
	ato_filtro = (ato_filtro + 1) % 4
	_update_top_bar()
	_apply_act_filter()


func _on_voltar_aldeia() -> void:
	get_tree().change_scene_to_file(ALDEIA_SCENE_PATH)


func _obter_missoes_disponiveis_ids() -> Array[String]:
	var disp: Array[Dictionary] = campanha_db.get_available_missions(CampaignState.missoes_concluidas)
	var ids: Array[String] = []
	for m: Dictionary in disp:
		ids.append(String(m.get("id", "")))
	return ids


func _apply_act_filter() -> void:
	for child: Node in pins_root.get_children():
		if not (child is PinoMapa):
			continue
		var pin: PinoMapa = child as PinoMapa
		if pin.pin_id == "aldeia_base":
			pin.visible = true
			pin.configurar_estado_missao(false, false)
			continue

		var disp_pin: Array[Dictionary] = campanha_db.get_available_missions_for_pin(pin.pin_id, CampaignState.missoes_concluidas)
		var tem_disponivel: bool = not disp_pin.is_empty()
		var linked: Array[Dictionary] = campanha_db.get_missions_for_pin(pin.pin_id)
		var tem_concluida: bool = false
		var matches_act: bool = false

		for m: Dictionary in linked:
			var mid: String = String(m.get("id", ""))
			if CampaignState.missoes_concluidas.has(mid):
				tem_concluida = true
			if ato_filtro == 0 or int(m.get("ato", 0)) == ato_filtro:
				matches_act = true

		if _dev_filter_mode:
			pin.visible = matches_act
			pin.configurar_estado_missao(tem_disponivel or (ato_filtro > 0 and matches_act), tem_concluida and not tem_disponivel)
		else:
			# Progressao estrita da historia: mostra apenas pinos com missoes disponiveis ou ja concluidas
			pin.visible = tem_disponivel or tem_concluida
			pin.configurar_estado_missao(tem_disponivel, tem_concluida and not tem_disponivel)


func _on_pin_selected(pin: PinoMapa) -> void:
	selected_pin = pin
	lbl_title.text = pin.title
	lbl_meta.text = "%s  •  Ameaça: %s" % [pin.category, pin.threat_level]
	lbl_desc.text = pin.description

	var next_avail: Dictionary = campanha_db.get_next_available_mission_for_pin(pin.pin_id, CampaignState.missoes_concluidas)
	var linked: Array[Dictionary] = campanha_db.get_missions_for_pin(pin.pin_id)

	if not next_avail.is_empty():
		selected_mission = next_avail
		var ato: int = int(selected_mission.get("ato", 1))
		var m_title: String = String(selected_mission.get("titulo", ""))
		var m_obj: String = String(selected_mission.get("objetivo", ""))
		var m_bioma: String = String(selected_mission.get("bioma", ""))
		var m_inc: int = int(selected_mission.get("persistencia_incursoes", 1))
		var trav_lbl: String = "travessia" if m_inc == 1 else "travessias"
		lbl_mission.text = "[ATO %d] %s (%s • %d %s)\nObjetivo: %s" % [
			ato, m_title, m_bioma, m_inc, trav_lbl, m_obj
		]
		btn_launch.visible = true
		btn_launch.disabled = false
		btn_launch.text = "PREPARAR TRAVESSIA"
	elif linked.is_empty():
		selected_mission = {}
		lbl_mission.text = "Taba central de apoio. Retorne à Aldeia para gerir seu Bando e estruturas."
		btn_launch.visible = false
	else:
		var locked_future: Dictionary = {}
		var last_completed: Dictionary = {}
		for m_cand: Dictionary in linked:
			var cid: String = String(m_cand.get("id", ""))
			if CampaignState.missoes_concluidas.has(cid):
				last_completed = m_cand
			elif locked_future.is_empty():
				locked_future = m_cand

		if not locked_future.is_empty():
			var locked_id: String = String(locked_future.get("id", ""))
			var missing_titles: Array[String] = campanha_db.get_missing_prerequisite_titles(locked_id, CampaignState.missoes_concluidas)
			var req_txt: String = ", ".join(missing_titles) if not missing_titles.is_empty() else "Missões anteriores"
			var ato_l: int = int(locked_future.get("ato", 1))
			var title_l: String = String(locked_future.get("titulo", locked_id))
			var obj_l: String = String(locked_future.get("objetivo", ""))
			var bioma_l: String = String(locked_future.get("bioma", ""))
			var inc_l: int = int(locked_future.get("persistencia_incursoes", 1))
			var trav_l: String = "travessia" if inc_l == 1 else "travessias"

			if _dev_filter_mode:
				selected_mission = locked_future
				lbl_mission.text = "[ATO %d] %s [DEV F9 - BLOQUEADA] (%s • %d %s)\nObjetivo: %s\nPré-requisitos pendentes: %s" % [
					ato_l, title_l, bioma_l, inc_l, trav_l, obj_l, req_txt
				]
				btn_launch.visible = true
				btn_launch.disabled = false
				btn_launch.text = "PREPARAR TRAVESSIA [DEV]"
			else:
				selected_mission = {}
				var prefixo_done: String = ""
				if not last_completed.is_empty():
					prefixo_done = "[CONCLUÍDA] %s\n\n" % String(last_completed.get("titulo", ""))
				lbl_mission.text = "%s[ATO %d] %s [BLOQUEADA]\nPré-requisitos pendentes: %s" % [
					prefixo_done, ato_l, title_l, req_txt
				]
				btn_launch.visible = true
				btn_launch.disabled = true
				btn_launch.text = "PREPARAR TRAVESSIA"
		elif not last_completed.is_empty():
			selected_mission = last_completed
			var ato_c: int = int(last_completed.get("ato", 1))
			var title_c: String = String(last_completed.get("titulo", ""))
			var obj_c: String = String(last_completed.get("objetivo", ""))
			var bioma_c: String = String(last_completed.get("bioma", ""))
			var inc_c: int = int(last_completed.get("persistencia_incursoes", 1))
			var trav_c: String = "travessia" if inc_c == 1 else "travessias"
			lbl_mission.text = "[ATO %d] %s [CONCLUÍDA] (%s • %d %s)\nObjetivo: %s" % [
				ato_c, title_c, bioma_c, inc_c, trav_c, obj_c
			]
			btn_launch.visible = true
			btn_launch.disabled = false
			btn_launch.text = "REVISITAR TRAVESSIA"

	panel_info.visible = true
	info_scroll.scroll_vertical = 0


func _on_launch_pressed() -> void:
	if selected_mission.is_empty():
		return
	var mid: String = String(selected_mission.get("id", ""))
	if not campanha_db.is_mission_unlocked(mid, CampaignState.missoes_concluidas) and not _dev_filter_mode:
		return
	var payload: Dictionary = selected_mission.duplicate(true)
	payload["clima"] = clima_atual
	mission_launch_requested.emit(payload)
	MissionBridge.abrir_preparacao_para_missao(payload)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and not ke.echo and ke.keycode == KEY_F9:
			_dev_filter_mode = not _dev_filter_mode
			CampaignState.modo_dev_desbloqueio = _dev_filter_mode
			if not _dev_filter_mode:
				ato_filtro = 0
			_update_top_bar()
			_apply_act_filter()
			if panel_info.visible and selected_pin != null:
				_on_pin_selected(selected_pin)
			get_viewport().set_input_as_handled()
			return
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
