extends Node2D

const BARRA_EXPANDIDA_SCENE: String = "res://scenes/ui/barra_tatica_expandida.tscn"
const PAUSA_SCENE: String = "res://scenes/ui/menu_pausa.tscn"
const LEGENDA_VOZES_SCENE: String = "res://scenes/ui/legenda_vozes.tscn"
const CAIXA_DIALOGO_SCENE: String = "res://scenes/ui/caixa_dialogo.tscn"
const TUTORIAL_SCENE: String = "res://scenes/ui/overlay_tutorial_tatico.tscn"

@onready var nav_region: NavigationRegion2D = $NavigationRegion2D
@onready var esquadrao: Node2D = $MundoYSort/Esquadrao
@onready var camera: Camera2D = $Camera2D
@onready var hud: CanvasLayer = $HUDTatico
@onready var objetivo_pos: Vector2 = $MundoYSort/ZonaObjetivo.global_position
@onready var extracao_pos: Vector2 = $MundoYSort/ZonaExtracao.global_position
@onready var tocaia_pos: Vector2 = $MundoYSort/ZonaTocaia.global_position
@onready var ervas_node: Sprite2D = $MundoYSort/Decoracao/ErvasColetaveis
@onready var armadilha_node: Sprite2D = $MundoYSort/Decoracao/ArmadilhaEstacas

var sabotage_progress: float = 0.0
var herbs_collected: bool = false
var trap_armed: bool = true
var _copas_arvores: Array[Node2D] = []
var _barra_inst: CanvasLayer = null
var _menu_pausa: CanvasLayer = null
var _tutorial_inst: CanvasLayer = null
var _encerrando_missao: bool = false


func _ready() -> void:
	hud.set("squad_ref", esquadrao)
	var bp: Node = hud.get_node_or_null("BottomPanel")
	if bp is CanvasItem:
		(bp as CanvasItem).visible = false

	_bake_navmesh()
	CamadasYSortCopa.equalizar_arvore_mapa(self)
	_coletar_copas_arvores()
	_inicializar_camera_clima_audio()
	_inicializar_overlays_e_narrativa()

	TacticalManager.mission_state_changed.connect(_on_mission_state_changed)
	TacticalManager.push_log("Incursão iniciada! Use postura Furtiva [Shift], Pausa Tática [Espaço] e sabote os barris.")


func _coletar_copas_arvores() -> void:
	_copas_arvores.clear()
	var obs: Node = get_node_or_null("NavigationRegion2D/Obstaculos")
	if obs == null:
		return
	for filho: Node in obs.get_children():
		if filho.name.begins_with("Arvore"):
			var spr: Node = filho.get_node_or_null("Sprite2D")
			if spr is Node2D:
				_copas_arvores.append(spr as Node2D)


func _inicializar_camera_clima_audio() -> void:
	if is_instance_valid(camera):
		var juice: CameraJuice = CameraJuice.new()
		juice.name = "CameraJuice"
		juice.camera_alvo = camera
		camera.add_child(juice)

	var clima_node: ClimaTatico = ClimaTatico.new()
	clima_node.name = "ClimaTatico"
	add_child(clima_node)

	AudioManager.tocar_musica("combate")
	AudioManager.tocar_ambiente("mata_noturna")


func _inicializar_overlays_e_narrativa() -> void:
	if ResourceLoader.exists(BARRA_EXPANDIDA_SCENE):
		var bar_p: PackedScene = load(BARRA_EXPANDIDA_SCENE) as PackedScene
		if bar_p != null:
			_barra_inst = bar_p.instantiate() as CanvasLayer
			add_child(_barra_inst)
			_conectar_barra_expandida(_barra_inst)
			TacticalManager.log_message.connect(_on_tactical_log_para_barra)

	if ResourceLoader.exists(PAUSA_SCENE):
		var pausa_p: PackedScene = load(PAUSA_SCENE) as PackedScene
		if pausa_p != null:
			_menu_pausa = pausa_p.instantiate() as CanvasLayer
			add_child(_menu_pausa)
			if _menu_pausa.has_signal("recuo_solicitado"):
				_menu_pausa.connect("recuo_solicitado", Callable(self, "_on_recuo_solicitado"))

	if ResourceLoader.exists(LEGENDA_VOZES_SCENE):
		var leg_p: PackedScene = load(LEGENDA_VOZES_SCENE) as PackedScene
		if leg_p != null:
			add_child(leg_p.instantiate())

	var mid: String = MissionBridge.missao_atual_id if MissionBridge.missao_atual_id != "" else "m01_sabotagem_polvora"
	if ResourceLoader.exists(CAIXA_DIALOGO_SCENE):
		var dlg_p: PackedScene = load(CAIXA_DIALOGO_SCENE) as PackedScene
		if dlg_p != null:
			var dlg: CanvasLayer = dlg_p.instantiate() as CanvasLayer
			add_child(dlg)
			if dlg.has_method("iniciar_briefing_missao"):
				dlg.call("iniciar_briefing_missao", mid)

	if mid == "m01_sabotagem_polvora" and ResourceLoader.exists(TUTORIAL_SCENE):
		var tut_p: PackedScene = load(TUTORIAL_SCENE) as PackedScene
		if tut_p != null:
			_tutorial_inst = tut_p.instantiate() as CanvasLayer
			add_child(_tutorial_inst)
			if _tutorial_inst.has_method("iniciar_se_habilitado"):
				_tutorial_inst.call("iniciar_se_habilitado")


func _on_tactical_log_para_barra(msg: String) -> void:
	if is_instance_valid(_barra_inst) and _barra_inst.has_method("definir_info_texto"):
		_barra_inst.call("definir_info_texto", msg)


func _conectar_barra_expandida(barra: CanvasLayer) -> void:
	if barra.has_signal("habilidade_clicada"):
		barra.connect("habilidade_clicada", Callable(self, "_on_barra_habilidade"))
	if barra.has_signal("item_clicado"):
		barra.connect("item_clicado", Callable(self, "_on_barra_item"))
	if barra.has_signal("acao_tatica_clicada"):
		barra.connect("acao_tatica_clicada", Callable(self, "_on_barra_acao"))


func _on_barra_habilidade(chave: String) -> void:
	if not is_instance_valid(esquadrao):
		return
	match chave:
		"hab_lanceiro", "esp_jiboia":
			esquadrao.call("activate_ability", 2)
		"hab_arqueiro", "hab_isca_sonora", "esp_harpia":
			esquadrao.call("activate_ability", 1)
		"hab_curandeiro":
			esquadrao.call("activate_ability", 3)
		"hab_paje", "esp_onca_pintada":
			esquadrao.call("activate_ability", 4)
		"hab_batedor":
			esquadrao.call("usar_item_mochila", "armadilhas_estaca")
		"esp_tamandua_bandeira", "esp_lobo_guara", "esp_tatu_canastra":
			var vivos: Array = esquadrao.call("get_alive_members") as Array
			for m_var: Variant in vivos:
				if m_var is Guerreiro:
					(m_var as Guerreiro).bonus_vel_timer = 8.0
			TacticalManager.push_log("Espírito invocado: " + chave + ".")


func _on_barra_item(item_id: String) -> void:
	var efeito: Dictionary = LoadoutManager.consumir_item_em_combate(item_id)
	if efeito.is_empty():
		TacticalManager.push_log("Sem cargas disponíveis na mochila para: " + item_id)
		return
	if is_instance_valid(esquadrao) and esquadrao.has_method("usar_item_mochila"):
		esquadrao.call("usar_item_mochila", item_id)


func _on_barra_acao(acao_id: String) -> void:
	match acao_id:
		"alternar_furtivo":
			esquadrao.call("alternar_modo_furtivo")
			if _tutorial_inst != null and _tutorial_inst.has_method("concluir_passo_por_id"):
				_tutorial_inst.call("concluir_passo_por_id", "furtividade")
		"pausa_tatica":
			TacticalManager.toggle_tactical_pause()
			if _tutorial_inst != null and _tutorial_inst.has_method("concluir_passo_por_id"):
				_tutorial_inst.call("concluir_passo_por_id", "pausa_tatica")
		"montar_tocaia":
			_tentar_descansar_tocaia()
		"extracao_canoa":
			var squad_center: Vector2 = esquadrao.call("get_squad_center") as Vector2
			if squad_center.distance_to(extracao_pos) < 160.0:
				if TacticalManager.objective_completed:
					TacticalManager.trigger_victory()
				else:
					_encerrar_para_campanha("recuo_tatico")
			else:
				TacticalManager.push_log("Aproxime o esquadrão da Canoa de Extração (canto inferior esquerdo).")
		"opcoes":
			if is_instance_valid(_menu_pausa) and _menu_pausa.has_method("abrir_pausa"):
				_menu_pausa.call("abrir_pausa")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("use_tocaia") and not TacticalManager.mission_over and not get_tree().paused:
		_tentar_descansar_tocaia()


func _tentar_descansar_tocaia() -> void:
	var squad_center: Vector2 = esquadrao.call("get_squad_center") as Vector2
	if squad_center.distance_to(tocaia_pos) < 120.0:
		if TacticalManager.consume_herb():
			TacticalManager.add_stress(-55.0)
			var alive_members: Array = esquadrao.call("get_alive_members") as Array
			for m: Variant in alive_members:
				if m is Guerreiro:
					(m as Guerreiro).heal(45.0)
			AudioManager.tocar_sfx("cura_ervas", tocaia_pos)
			VoiceManager.falar_combate("curandeiro", "tocaia", 2)
			TacticalManager.push_log("TOCAIA CAMUFLADA: Esquadrão descansou (-55 Desequilíbrio, +45 HP, -1 Erva).")
		else:
			TacticalManager.push_log("Tocaia exige 1 Erva ritual para descansar!")
	else:
		TacticalManager.push_log("Aproxime o esquadrao da Tocaia/Fogueira Ritual (centro-oeste) e aperte [E].")


func _bake_navmesh() -> void:
	var nav_poly: NavigationPolygon = NavigationPolygon.new()
	nav_poly.parsed_geometry_type = NavigationPolygon.PARSED_GEOMETRY_STATIC_COLLIDERS
	nav_poly.parsed_collision_mask = 1
	nav_poly.agent_radius = 16.0
	nav_poly.add_outline(PackedVector2Array([
		Vector2(0, 0),
		Vector2(1600, 0),
		Vector2(1600, 1000),
		Vector2(0, 1000)
	]))
	nav_region.navigation_polygon = nav_poly
	nav_region.bake_navigation_polygon(false)


func _process(delta: float) -> void:
	var real_delta: float = delta / maxf(Engine.time_scale, 0.05)
	var cam_dir: Vector2 = Input.get_vector("cam_left", "cam_right", "cam_up", "cam_down")
	var squad_center: Vector2 = esquadrao.call("get_squad_center") as Vector2
	if cam_dir != Vector2.ZERO:
		camera.global_position += cam_dir * 420.0 * real_delta
	else:
		camera.global_position = camera.global_position.lerp(squad_center, clampf(real_delta * 3.5, 0.0, 1.0))

	camera.global_position.x = clampf(camera.global_position.x, 320.0, 1280.0)
	camera.global_position.y = clampf(camera.global_position.y, 200.0, 800.0)

	var posicoes: Array[Vector2] = []
	var vivos: Array = esquadrao.call("get_alive_members") as Array
	for m_var: Variant in vivos:
		if m_var is Node2D and is_instance_valid(m_var as Node2D):
			posicoes.append((m_var as Node2D).global_position)
	CamadasYSortCopa.atualizar_fade_copas(_copas_arvores, posicoes, real_delta)

	if not herbs_collected and is_instance_valid(ervas_node):
		if squad_center.distance_to(ervas_node.global_position) < 75.0:
			herbs_collected = true
			ervas_node.visible = false
			TacticalManager.add_herbs(2)
			TacticalManager.push_log("BOTÂNICA: Ervas medicinais coletadas na mata (+2 Ervas)!")

	if trap_armed and is_instance_valid(armadilha_node):
		for node: Node in get_tree().get_nodes_in_group("inimigos"):
			if is_instance_valid(node) and node is Node2D:
				var en: Node2D = node as Node2D
				if en.global_position.distance_to(armadilha_node.global_position) < 42.0:
					trap_armed = false
					if en.has_method("receber_dano"):
						en.call("receber_dano", 55.0, false, null, "perfurante")
					elif en.has_method("take_damage"):
						en.call("take_damage", 55.0, false, null)
					if en.has_method("apply_jiboia_root"):
						en.call("apply_jiboia_root", 3.5)
					armadilha_node.modulate = Color(0.55, 0.45, 0.45, 0.8)
					TacticalManager.push_log("ARMADILHA DE ESTACAS: %s caiu no fosso (-55 HP e imobilizado)!" % String(en.name))
					break

	if not TacticalManager.mission_over:
		if not TacticalManager.objective_completed:
			if squad_center.distance_to(objetivo_pos) < 95.0:
				sabotage_progress += delta
				if sabotage_progress >= 1.5:
					TacticalManager.complete_objective()
					TacticalManager.emit_noise(objetivo_pos, 460.0, "esquadrao", Color(1.0, 0.35, 0.15, 0.95))
					if _tutorial_inst != null and _tutorial_inst.has_method("concluir_passo_por_id"):
						_tutorial_inst.call("concluir_passo_por_id", "sabotagem")
		else:
			if squad_center.distance_to(extracao_pos) < 95.0:
				TacticalManager.trigger_victory()

	queue_redraw()


func _on_recuo_solicitado() -> void:
	_encerrar_para_campanha("recuo_tatico")


func _on_mission_state_changed(st: String) -> void:
	if st == "victory":
		_encerrar_para_campanha("vitoria")
	elif st == "defeat":
		_encerrar_para_campanha("derrota")


func _encerrar_para_campanha(desfecho: String) -> void:
	if _encerrando_missao:
		return
	if MissionBridge.missao_atual_id == "" and MissionBridge.missao_atual.is_empty():
		return
	_encerrando_missao = true
	var estados: Array[Dictionary] = []
	if is_instance_valid(esquadrao) and esquadrao.has_method("coletar_estados_pos_missao"):
		var raw: Variant = esquadrao.call("coletar_estados_pos_missao")
		if raw is Array:
			for item: Variant in (raw as Array):
				if item is Dictionary:
					estados.append(item as Dictionary)
	var objs: Array[String] = ["sabotar_polvora"] if TacticalManager.objective_completed else []
	var extras: Dictionary = {
		"botanica": 2 if herbs_collected else 0,
		"espolio_colonial": 2 if TacticalManager.objective_completed else 0,
	}
	MissionBridge.call_deferred("concluir_missao", desfecho, estados, objs, extras)


func _draw() -> void:
	draw_polyline(PackedVector2Array([
		Vector2(180, 820), Vector2(520, 660), Vector2(860, 480), Vector2(1340, 240)
	]), Color(0.24, 0.19, 0.13, 0.62), 92.0, true)

	var obj_col: Color = Color(0.3, 0.9, 0.4, 0.55) if TacticalManager.objective_completed else Color(1.0, 0.4, 0.2, 0.75)
	draw_arc(objetivo_pos, 60.0, 0.0, TAU, 32, obj_col, 2.5)

	var ext_col: Color = Color(0.35, 0.95, 0.9, 0.9) if TacticalManager.objective_completed else Color(0.4, 0.65, 0.7, 0.4)
	draw_arc(extracao_pos, 62.0, 0.0, TAU, 32, ext_col, 2.5)

	draw_arc(tocaia_pos, 56.0, 0.0, TAU, 28, Color(1.0, 0.75, 0.3, 0.55), 2.0)
