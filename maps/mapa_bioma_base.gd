extends Node2D

signal objetivo_concluido(objetivo_id: String)
signal todos_objetivos_concluidos()
signal extracao_solicitada(parcial: bool)

@export var mapa_id: String = "mapa_margem_rio"
@export var titulo_mapa: String = "Mapa Tático"
@export var bioma_id: String = "margem_rio"
@export var tileset_path: String = "res://assets/tilesets/tileset_margem_rio.tres"
@export var cor_noite: Color = Color(0.22, 0.28, 0.34, 1.0)
@export var cor_chao_fallback: Color = Color(0.14, 0.21, 0.16, 1.0)
@export var tamanho_mapa_px: Vector2 = Vector2(2560.0, 1536.0)
@export var musica_chave: String = "combate"
@export var ambiente_chave: String = "mata_noturna"

const PROP_BASE: String = "res://assets/sprites/props/"
const PROP_ALIASES: Dictionary = {
	"bandeira_portugal.png": "bandeira_portuguesa.png",
	"barricada_madeira.png": "barricada_palicada.png",
	"barril_polvora.png": "barris_polvora.png",
	"bote_portugues.png": "bote_colonial.png",
	"cogumelos_brilhantes.png": "cogumelos.png",
	"erva_medicinal.png": "ervas_medicinais.png",
	"moita_mata_densa.png": "mata_densa.png",
	"rocha_musgo.png": "rocha_1.png",
	"samauma_grande.png": "arvore.png",
	"tocaia_camuflada.png": "tocaia_abrigo.png",
}

const ENEMY_SCENES: Dictionary = {
	"arcabuzeiro": "res://entities/enemies/inimigo_base.tscn",
	"couraceiro": "res://entities/enemies/inimigo_base.tscn",
	"boitata": "res://entities/enemies/inimigo_base.tscn",
	"curupira": "res://entities/enemies/curupira.tscn",
	"corpo_seco": "res://entities/enemies/corpo_seco.tscn",
	"mapinguari": "res://entities/enemies/mapinguari.tscn",
	"capitao_mato": "res://entities/enemies/capitao_mato.tscn",
	"cao_caca": "res://entities/enemies/cao_caca.tscn",
	"jurupari": "res://entities/enemies/jurupari.tscn",
}

const SQUAD_SCENE: String = "res://entities/squad/esquadrao.tscn"
const HUD_SCENE: String = "res://ui/hud_tatico.tscn"
const BARRA_EXPANDIDA_SCENE: String = "res://scenes/ui/barra_tatica_expandida.tscn"
const PAUSA_SCENE: String = "res://scenes/ui/menu_pausa.tscn"
const LEGENDA_VOZES_SCENE: String = "res://scenes/ui/legenda_vozes.tscn"
const CAIXA_DIALOGO_SCENE: String = "res://scenes/ui/caixa_dialogo.tscn"
const TUTORIAL_SCENE: String = "res://scenes/ui/overlay_tutorial_tatico.tscn"

var objetivos_restantes: Array[String] = []
var objetivos_concluidos: Array[String] = []
var _arrastando_cam: bool = false
var _copas_arvores: Array[Node2D] = []
var _esquadrao_inst: Node2D = null
var _hud_inst: CanvasLayer = null
var _barra_inst: CanvasLayer = null
var _menu_pausa: CanvasLayer = null
var _tutorial_inst: CanvasLayer = null
var _encerrando_missao: bool = false
var _ervas_coletadas_missao: int = 0

@onready var chao_layer: TileMapLayer = $NavigationRegion2D/Chao
@onready var nav_region: NavigationRegion2D = $NavigationRegion2D
@onready var obstaculos_root: Node2D = $Obstaculos
@onready var mata_densa_root: Node2D = $ZonasMataDensa
@onready var objetivos_root: Node2D = $Objetivos
@onready var tocaias_root: Node2D = $PontosTocaia
@onready var extracao_area: Area2D = $PontoExtracao
@onready var spawns_inimigos_root: Node2D = $SpawnsInimigos
@onready var spawn_esquadrao: Marker2D = $SpawnEsquadrao
@onready var noite_modulate: CanvasModulate = $CanvasModulate
@onready var cam: Camera2D = $Camera2D


func _ready() -> void:
	noite_modulate.color = cor_noite
	_pintar_chao_bioma()
	_popular_visuais_props()
	_preparar_zonas_mata_densa()
	_configurar_navegacao()
	_preparar_objetivos()
	_preparar_tocaias_e_extracao()
	_instanciar_entidades_se_disponiveis()
	_instanciar_uis_e_narrativa()
	_iniciar_audio_e_clima()

	CamadasYSortCopa.equalizar_arvore_mapa(self)
	if is_instance_valid(spawn_esquadrao):
		cam.position = spawn_esquadrao.position + Vector2(280.0, 0.0)

	var tm: Node = get_node_or_null("/root/TacticalManager")
	if tm != null and tm.has_signal("mission_state_changed"):
		tm.connect("mission_state_changed", Callable(self, "_on_tactical_mission_state_changed"))


func _process(delta: float) -> void:
	var real_delta: float = delta / maxf(Engine.time_scale, 0.05)
	var dir: Vector2 = Input.get_vector("cam_left", "cam_right", "cam_up", "cam_down")
	if dir == Vector2.ZERO:
		if Input.is_key_pressed(KEY_UP):
			dir.y -= 1.0
		if Input.is_key_pressed(KEY_DOWN):
			dir.y += 1.0
		if Input.is_key_pressed(KEY_LEFT):
			dir.x -= 1.0
		if Input.is_key_pressed(KEY_RIGHT):
			dir.x += 1.0
	if dir != Vector2.ZERO:
		cam.position += dir.normalized() * 640.0 * real_delta / maxf(cam.zoom.x, 0.35)
		cam.position.x = clampf(cam.position.x, 0.0, tamanho_mapa_px.x)
		cam.position.y = clampf(cam.position.y, 0.0, tamanho_mapa_px.y)

	if not _copas_arvores.is_empty():
		var posicoes: Array[Vector2] = _obter_posicoes_guerreiros()
		CamadasYSortCopa.atualizar_fade_copas(_copas_arvores, posicoes, real_delta)


func _obter_posicoes_guerreiros() -> Array[Vector2]:
	var posicoes: Array[Vector2] = []
	if is_instance_valid(_esquadrao_inst) and _esquadrao_inst.has_method("get_alive_members"):
		var vivos: Variant = _esquadrao_inst.call("get_alive_members")
		if vivos is Array:
			for m_var: Variant in (vivos as Array):
				if m_var is Node2D and is_instance_valid(m_var as Node2D):
					posicoes.append((m_var as Node2D).global_position)
	return posicoes


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("use_tocaia") and not TacticalManager.mission_over and not get_tree().paused:
		_tentar_descansar_tocaia()
		return

	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_MIDDLE:
			_arrastando_cam = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			var z: float = clampf(cam.zoom.x * 1.12, 0.45, 1.8)
			cam.zoom = Vector2(z, z)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			var z2: float = clampf(cam.zoom.x * 0.89, 0.45, 1.8)
			cam.zoom = Vector2(z2, z2)
	elif event is InputEventMouseMotion and _arrastando_cam:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		cam.position -= mm.relative / maxf(cam.zoom.x, 0.35)


func _configurar_navegacao() -> void:
	var poly: NavigationPolygon = NavigationPolygon.new()
	poly.parsed_geometry_type = NavigationPolygon.PARSED_GEOMETRY_STATIC_COLLIDERS
	poly.parsed_collision_mask = 1
	poly.agent_radius = 16.0
	var outline: PackedVector2Array = PackedVector2Array([
		Vector2(32.0, 32.0),
		Vector2(tamanho_mapa_px.x - 32.0, 32.0),
		Vector2(tamanho_mapa_px.x - 32.0, tamanho_mapa_px.y - 32.0),
		Vector2(32.0, tamanho_mapa_px.y - 32.0),
	])
	poly.add_outline(outline)
	nav_region.navigation_polygon = poly
	nav_region.bake_navigation_polygon(false)


func _resolver_caminho_prop(prop_png: String) -> String:
	if prop_png == "":
		return ""
	var direto: String = PROP_BASE + prop_png
	if ResourceLoader.exists(direto):
		return direto
	if PROP_ALIASES.has(prop_png):
		var alias_path: String = PROP_BASE + String(PROP_ALIASES[prop_png])
		if ResourceLoader.exists(alias_path):
			return alias_path
	return ""


func _pintar_chao_bioma() -> void:
	var cols: int = int(ceilf(tamanho_mapa_px.x / 256.0))
	var rows: int = int(ceilf(tamanho_mapa_px.y / 256.0))

	if ResourceLoader.exists(tileset_path):
		var ts: TileSet = load(tileset_path) as TileSet
		if ts != null:
			chao_layer.tile_set = ts
			var rng: RandomNumberGenerator = RandomNumberGenerator.new()
			rng.seed = hash(mapa_id)
			for y: int in range(rows):
				for x: int in range(cols):
					var tile_coord: Vector2i = _escolher_tile_bioma(x, y, cols, rows, rng)
					chao_layer.set_cell(Vector2i(x, y), 0, tile_coord)
			return

	var fundo: ColorRect = ColorRect.new()
	fundo.name = "ChaoFallback"
	fundo.position = Vector2.ZERO
	fundo.size = tamanho_mapa_px
	fundo.color = cor_chao_fallback
	fundo.z_index = -20
	add_child(fundo)
	_desenhar_grade_tatica_fallback(cols, rows)


func _escolher_tile_bioma(x: int, y: int, cols: int, rows: int, rng: RandomNumberGenerator) -> Vector2i:
	if bioma_id == "margem_rio":
		if y >= rows - 2:
			return Vector2i(rng.randi_range(0, 1), 1)
		if y == rows - 3:
			return Vector2i(2, 0)
	elif bioma_id == "forte_colonial":
		if y >= rows - 2:
			return Vector2i(1, 1)
		if x >= 3 and x <= cols - 3 and y >= 1 and y <= rows - 3:
			return Vector2i(rng.randi_range(0, 1), 0)
	elif bioma_id == "charco_fogo":
		if x >= 4 and x <= 7 and y >= 2 and y <= 4:
			return Vector2i(rng.randi_range(2, 3), 0)
	var tx: int = rng.randi_range(0, 3)
	var ty: int = 0 if rng.randf() < 0.72 else 1
	return Vector2i(tx, ty)


func _desenhar_grade_tatica_fallback(cols: int, rows: int) -> void:
	for y: int in range(rows):
		for x: int in range(cols):
			var cell: ColorRect = ColorRect.new()
			cell.position = Vector2(float(x) * 256.0 + 2.0, float(y) * 256.0 + 2.0)
			cell.size = Vector2(252.0, 252.0)
			var variacao: float = 0.03 if ((x + y) % 2 == 0) else -0.02
			cell.color = Color(
				clampf(cor_chao_fallback.r + variacao, 0.0, 1.0),
				clampf(cor_chao_fallback.g + variacao, 0.0, 1.0),
				clampf(cor_chao_fallback.b + variacao, 0.0, 1.0),
				1.0
			)
			cell.z_index = -19
			add_child(cell)


func _popular_visuais_props() -> void:
	_copas_arvores.clear()
	for obs: Node in obstaculos_root.get_children():
		if obs is StaticBody2D:
			var sb: StaticBody2D = obs as StaticBody2D
			sb.collision_layer = 1
			sb.collision_mask = 0
			var prop_file: String = String(sb.get_meta("prop_png", ""))
			var escala: float = float(sb.get_meta("prop_scale", 0.55))
			var resolved: String = _resolver_caminho_prop(prop_file)
			var spr: Sprite2D = _aplicar_sprite_ou_marcador(sb, prop_file, escala, Color(0.32, 0.24, 0.16, 0.92), Vector2(68.0, 56.0), String(sb.get_meta("rotulo", sb.name)))
			if spr != null and (resolved.ends_with("arvore.png") or resolved.ends_with("arvore_2.png")):
				_copas_arvores.append(spr)


func _preparar_zonas_mata_densa() -> void:
	for zona: Node in mata_densa_root.get_children():
		if zona is Area2D:
			var area: Area2D = zona as Area2D
			area.collision_layer = 32
			area.collision_mask = 2
			area.monitoring = false
			area.monitorable = true
			area.add_to_group("mata_densa")
			var prop_file: String = String(area.get_meta("prop_png", "moita_mata_densa.png"))
			_aplicar_sprite_ou_marcador(area, prop_file, 0.72, Color(0.10, 0.36, 0.18, 0.55), Vector2(140.0, 100.0), "Mata Densa")


func _preparar_objetivos() -> void:
	var ja_feitos: Array = []
	var camp: Node = get_node_or_null("/root/CampaignState")
	var mb: Node = get_node_or_null("/root/MissionBridge")
	if camp != null and mb != null and camp.has_method("obter_objetivos_feitos"):
		var mid: String = String(mb.get("missao_atual_id"))
		if mid != "":
			var res: Variant = camp.call("obter_objetivos_feitos", mid)
			if res is Array:
				ja_feitos = res as Array

	for obj: Node in objetivos_root.get_children():
		if obj is Area2D:
			var area: Area2D = obj as Area2D
			var oid: String = String(area.get_meta("objetivo_id", area.name))
			area.collision_layer = 0
			area.collision_mask = 2
			area.add_to_group("objetivos_missao")
			var prop_file: String = String(area.get_meta("prop_png", "barril_polvora.png"))
			_aplicar_sprite_ou_marcador(area, prop_file, 0.52, Color(0.95, 0.62, 0.16, 0.92), Vector2(56.0, 56.0), String(area.get_meta("rotulo", oid)))

			if ja_feitos.has(oid):
				objetivos_concluidos.append(oid)
				area.modulate = Color(0.45, 0.45, 0.45, 0.55)
				area.set_meta("concluido", true)
			else:
				objetivos_restantes.append(oid)
				area.set_meta("concluido", false)
				area.body_entered.connect(_on_objetivo_body_entered.bind(area, oid))


func _on_objetivo_body_entered(body: Node2D, area: Area2D, oid: String) -> void:
	if bool(area.get_meta("concluido", false)):
		return
	if not (body.is_in_group("esquadrao") or body.is_in_group("guerreiros")):
		return
	marcar_objetivo_concluido(area, oid)


func marcar_objetivo_concluido(area: Area2D, oid: String) -> void:
	area.set_meta("concluido", true)
	area.modulate = Color(0.35, 0.95, 0.55, 0.65)
	objetivos_restantes.erase(oid)
	if not objetivos_concluidos.has(oid):
		objetivos_concluidos.append(oid)
	objetivo_concluido.emit(oid)

	var oid_low: String = oid.to_lower()
	if "erva" in oid_low or "botan" in oid_low:
		_ervas_coletadas_missao += 2
		TacticalManager.add_herbs(2)

	var audio_mgr: Node = get_node_or_null("/root/AudioManager")
	if audio_mgr != null and audio_mgr.has_method("tocar_sfx"):
		audio_mgr.call("tocar_sfx", "canto_paje", area.global_position)

	TacticalManager.push_log("Objetivo concluído: %s (%d restante(s))." % [oid, objetivos_restantes.size()])
	if _tutorial_inst != null and _tutorial_inst.has_method("concluir_passo_por_id"):
		_tutorial_inst.call("concluir_passo_por_id", "sabotagem")

	if objetivos_restantes.is_empty():
		TacticalManager.complete_objective()
		todos_objetivos_concluidos.emit()


func _preparar_tocaias_e_extracao() -> void:
	for toc: Node in tocaias_root.get_children():
		if toc is Area2D:
			var area: Area2D = toc as Area2D
			area.collision_layer = 0
			area.collision_mask = 2
			area.add_to_group("ponto_tocaia")
			_aplicar_sprite_ou_marcador(area, "tocaia_camuflada.png", 0.55, Color(0.24, 0.72, 0.64, 0.85), Vector2(80.0, 64.0), "Tocaia (Descanso/Save)")

	if extracao_area != null:
		extracao_area.collision_layer = 0
		extracao_area.collision_mask = 2
		extracao_area.add_to_group("ponto_extracao")
		_aplicar_sprite_ou_marcador(extracao_area, "canoa_extracao.png", 0.62, Color(0.28, 0.74, 0.96, 0.90), Vector2(110.0, 62.0), "Canoa (Extração)")
		extracao_area.body_entered.connect(_on_extracao_body_entered)


func _on_extracao_body_entered(body: Node2D) -> void:
	if _encerrando_missao:
		return
	if not (body.is_in_group("esquadrao") or body.is_in_group("guerreiros")):
		return
	if objetivos_restantes.is_empty():
		extracao_solicitada.emit(false)
		TacticalManager.trigger_victory()
		_concluir_incursao("vitoria")
	elif not objetivos_concluidos.is_empty():
		extracao_solicitada.emit(true)
		_concluir_incursao("recuo_tatico")
	else:
		TacticalManager.push_log("Canoa de Extração pronta! Conclua ao menos 1 objetivo ou clique no ícone Canoa para recuar.")


func _tentar_descansar_tocaia() -> void:
	if not is_instance_valid(_esquadrao_inst):
		return
	var centro: Vector2 = _esquadrao_inst.call("get_squad_center") as Vector2
	var perto: bool = false
	for toc: Node in tocaias_root.get_children():
		if toc is Node2D and centro.distance_to((toc as Node2D).global_position) <= 145.0:
			perto = true
			break
	if not perto:
		TacticalManager.push_log("Aproxime o esquadrão de um Abrigo/Tocaia para descansar ([E]).")
		return
	if not TacticalManager.consume_herb():
		TacticalManager.push_log("Tocaia exige 1 Erva para descansar e recuperar o grupo!")
		return
	TacticalManager.add_stress(-55.0)
	if _esquadrao_inst.has_method("get_alive_members"):
		var vivos: Array = _esquadrao_inst.call("get_alive_members") as Array
		for m_var: Variant in vivos:
			if m_var is Guerreiro:
				var g: Guerreiro = m_var as Guerreiro
				g.heal(45.0)
				g.estresse = maxi(0, g.estresse - 40)
				g.dados_campanha["estresse"] = g.estresse
	AudioManager.tocar_sfx("cura_ervas", centro)
	VoiceManager.falar_combate("curandeiro", "tocaia", 2)
	TacticalManager.push_log("TOCAIA CAMUFLADA: Esquadrão descansou (-55 Desequilíbrio, +45 HP, -1 Erva).")


func _instanciar_entidades_se_disponiveis() -> void:
	if ResourceLoader.exists(SQUAD_SCENE):
		var sq_packed: PackedScene = load(SQUAD_SCENE) as PackedScene
		if sq_packed != null:
			var sq: Node2D = sq_packed.instantiate() as Node2D
			sq.name = "Esquadrao"
			sq.global_position = spawn_esquadrao.global_position
			add_child(sq)
			_esquadrao_inst = sq
	else:
		_criar_marcador_spawn(spawn_esquadrao, Color(0.25, 0.92, 0.45, 0.95), "SPAWN ESQUADRÃO")

	var inimigos_container: Node2D = Node2D.new()
	inimigos_container.name = "InimigosInstanciados"
	inimigos_container.y_sort_enabled = true
	add_child(inimigos_container)

	var primeiro_spawn_pos: Vector2 = Vector2(1040.0, 780.0)
	var achou_primeiro_spawn: bool = false

	for mk: Node in spawns_inimigos_root.get_children():
		if mk is Marker2D:
			var m2d: Marker2D = mk as Marker2D
			if not achou_primeiro_spawn:
				primeiro_spawn_pos = m2d.global_position
				achou_primeiro_spawn = true
			var tipo: String = String(m2d.get_meta("tipo_inimigo", "arcabuzeiro"))
			var dx: float = float(m2d.get_meta("patrulha_dx", 0.0))
			var dy: float = float(m2d.get_meta("patrulha_dy", 0.0))
			var patrulha: Array[Vector2] = []
			if absf(dx) > 4.0 or absf(dy) > 4.0:
				patrulha.append(m2d.global_position)
				patrulha.append(m2d.global_position + Vector2(dx, dy))
			_spawnar_inimigo(inimigos_container, tipo, m2d.global_position, patrulha, m2d)

	# Escalonamento dinamico da campanha com os novos prefabs do ZIP 10
	var ctx: Dictionary = MissionBridge.obter_contexto_tatico()
	var nivel_reforco: int = int(ctx.get("nivel_reforco_inimigo", 0))
	if nivel_reforco > 0 or CampaignState.avanco_colonial >= 5:
		_spawnar_inimigo(inimigos_container, "capitao_mato", primeiro_spawn_pos + Vector2(90.0, -45.0), [], null)
		_spawnar_inimigo(inimigos_container, "cao_caca", primeiro_spawn_pos + Vector2(55.0, 45.0), [], null)
	if CampaignState.furia_da_mata >= 5:
		_spawnar_inimigo(inimigos_container, "jurupari", primeiro_spawn_pos + Vector2(-120.0, -140.0), [], null)


func _spawnar_inimigo(container: Node2D, tipo: String, pos: Vector2, patrulha: Array[Vector2], marker_fallback: Marker2D) -> void:
	var cena_path: String = String(ENEMY_SCENES.get(tipo, ""))
	if cena_path != "" and ResourceLoader.exists(cena_path):
		var packed: PackedScene = load(cena_path) as PackedScene
		if packed != null:
			var en: Node2D = packed.instantiate() as Node2D
			en.global_position = pos
			if en.has_method("configurar_tipo"):
				en.call("configurar_tipo", tipo)
			if not patrulha.is_empty() and "patrol_points" in en:
				en.set("patrol_points", patrulha)
			container.add_child(en)
			return
	if marker_fallback != null:
		var cor_en: Color = Color(0.92, 0.28, 0.24, 0.95) if tipo in ["arcabuzeiro", "couraceiro", "capitao_mato"] else Color(0.95, 0.56, 0.16, 0.95)
		if tipo in ["curupira", "corpo_seco", "mapinguari", "jurupari"]:
			cor_en = Color(0.32, 0.88, 0.82, 0.95)
		_criar_marcador_spawn(marker_fallback, cor_en, tipo.to_upper())


func _instanciar_uis_e_narrativa() -> void:
	if ResourceLoader.exists(HUD_SCENE):
		var hud_p: PackedScene = load(HUD_SCENE) as PackedScene
		if hud_p != null:
			_hud_inst = hud_p.instantiate() as CanvasLayer
			_hud_inst.set("squad_ref", _esquadrao_inst)
			add_child(_hud_inst)
			var bp: Node = _hud_inst.get_node_or_null("BottomPanel")
			if bp is CanvasItem:
				(bp as CanvasItem).visible = false
			var lbl_obj: Node = _hud_inst.get_node_or_null("TopBar/HBox/LblObjetivo")
			if lbl_obj is Label:
				var titulo_m: String = String(MissionBridge.missao_atual.get("titulo", titulo_mapa))
				(lbl_obj as Label).text = "%s (%d objetivo(s))" % [titulo_m, objetivos_restantes.size()]

	if ResourceLoader.exists(BARRA_EXPANDIDA_SCENE):
		var bar_p: PackedScene = load(BARRA_EXPANDIDA_SCENE) as PackedScene
		if bar_p != null:
			_barra_inst = bar_p.instantiate() as CanvasLayer
			add_child(_barra_inst)
			_conectar_barra_expandida(_barra_inst)
			TacticalManager.log_message.connect(Callable(self, "_on_tactical_log_para_barra"))

	if ResourceLoader.exists(PAUSA_SCENE):
		var pausa_p: PackedScene = load(PAUSA_SCENE) as PackedScene
		if pausa_p != null:
			_menu_pausa = pausa_p.instantiate() as CanvasLayer
			add_child(_menu_pausa)
			if _menu_pausa.has_signal("recuo_solicitado"):
				_menu_pausa.connect("recuo_solicitado", Callable(self, "_on_recuo_pausa_solicitado"))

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
	if not is_instance_valid(_esquadrao_inst):
		return
	match chave:
		"hab_lanceiro", "esp_jiboia":
			_esquadrao_inst.call("activate_ability", 2)
		"hab_arqueiro", "hab_isca_sonora", "esp_harpia":
			_esquadrao_inst.call("activate_ability", 1)
		"hab_curandeiro":
			_esquadrao_inst.call("activate_ability", 3)
		"hab_paje", "esp_onca_pintada":
			_esquadrao_inst.call("activate_ability", 4)
		"hab_batedor":
			_esquadrao_inst.call("usar_item_mochila", "armadilhas_estaca")
		"esp_tamandua_bandeira", "esp_lobo_guara", "esp_tatu_canastra":
			if _esquadrao_inst.has_method("get_alive_members"):
				for m_var: Variant in (_esquadrao_inst.call("get_alive_members") as Array):
					if m_var is Guerreiro:
						(m_var as Guerreiro).bonus_vel_timer = 8.0
				TacticalManager.push_log("Espírito invocado: " + chave + " (+agilidade e vigor tático).")


func _on_barra_item(item_id: String) -> void:
	var efeito: Dictionary = LoadoutManager.consumir_item_em_combate(item_id)
	if efeito.is_empty():
		TacticalManager.push_log("Sem cargas disponíveis na mochila para: " + item_id)
		return
	if is_instance_valid(_esquadrao_inst) and _esquadrao_inst.has_method("usar_item_mochila"):
		_esquadrao_inst.call("usar_item_mochila", item_id)


func _on_barra_acao(acao_id: String) -> void:
	match acao_id:
		"alternar_furtivo":
			if is_instance_valid(_esquadrao_inst) and _esquadrao_inst.has_method("alternar_modo_furtivo"):
				_esquadrao_inst.call("alternar_modo_furtivo")
				if _tutorial_inst != null and _tutorial_inst.has_method("concluir_passo_por_id"):
					_tutorial_inst.call("concluir_passo_por_id", "furtividade")
		"pausa_tatica":
			TacticalManager.toggle_tactical_pause()
			if _tutorial_inst != null and _tutorial_inst.has_method("concluir_passo_por_id"):
				_tutorial_inst.call("concluir_passo_por_id", "pausa_tatica")
		"montar_tocaia":
			_tentar_descansar_tocaia()
		"extracao_canoa":
			if is_instance_valid(_esquadrao_inst) and extracao_area != null:
				var centro: Vector2 = _esquadrao_inst.call("get_squad_center") as Vector2
				if centro.distance_to(extracao_area.global_position) <= 180.0:
					_concluir_incursao("vitoria" if objetivos_restantes.is_empty() else "recuo_tatico")
				else:
					TacticalManager.push_log("Leve o esquadrão até a Canoa no cais para extrair!")
		"opcoes":
			if is_instance_valid(_menu_pausa) and _menu_pausa.has_method("abrir_pausa"):
				_menu_pausa.call("abrir_pausa")


func _on_recuo_pausa_solicitado() -> void:
	_concluir_incursao("recuo_tatico")


func _on_tactical_mission_state_changed(st: String) -> void:
	if st == "defeat":
		_concluir_incursao("derrota")
	elif st == "victory" and not _encerrando_missao:
		_concluir_incursao("vitoria")


func _concluir_incursao(desfecho: String) -> void:
	if _encerrando_missao:
		return
	_encerrando_missao = true
	var estados: Array[Dictionary] = []
	if is_instance_valid(_esquadrao_inst) and _esquadrao_inst.has_method("coletar_estados_pos_missao"):
		var raw: Variant = _esquadrao_inst.call("coletar_estados_pos_missao")
		if raw is Array:
			for item: Variant in (raw as Array):
				if item is Dictionary:
					estados.append(item as Dictionary)
	var extras: Dictionary = {
		"botanica": _ervas_coletadas_missao,
		"espolio_colonial": objetivos_concluidos.size(),
	}
	if MissionBridge.missao_atual_id != "" or not MissionBridge.missao_atual.is_empty():
		MissionBridge.call_deferred("concluir_missao", desfecho, estados, objetivos_concluidos, extras)
	else:
		TacticalManager.push_log("Fim de incursão (%s)." % desfecho)


func _iniciar_audio_e_clima() -> void:
	var audio_mgr: Node = get_node_or_null("/root/AudioManager")
	if audio_mgr != null:
		if audio_mgr.has_method("tocar_musica"):
			audio_mgr.call("tocar_musica", musica_chave)
		if audio_mgr.has_method("tocar_ambiente"):
			audio_mgr.call("tocar_ambiente", ambiente_chave)

	if is_instance_valid(cam):
		var juice: CameraJuice = CameraJuice.new()
		juice.name = "CameraJuice"
		juice.camera_alvo = cam
		cam.add_child(juice)

	var clima_node: ClimaTatico = ClimaTatico.new()
	clima_node.name = "ClimaTatico"
	add_child(clima_node)


func _aplicar_sprite_ou_marcador(pai: Node2D, prop_png: String, escala: float, cor: Color, tam: Vector2, rotulo: String) -> Sprite2D:
	var full: String = _resolver_caminho_prop(prop_png)
	if full != "" and ResourceLoader.exists(full):
		var spr: Sprite2D = Sprite2D.new()
		spr.texture = load(full) as Texture2D
		spr.scale = Vector2(escala, escala)
		pai.add_child(spr)
		return spr

	var box: Polygon2D = Polygon2D.new()
	var hw: float = tam.x * 0.5
	var hh: float = tam.y * 0.5
	box.polygon = PackedVector2Array([Vector2(-hw, -hh), Vector2(hw, -hh), Vector2(hw, hh), Vector2(-hw, hh)])
	box.color = cor
	pai.add_child(box)

	var lbl: Label = Label.new()
	lbl.text = rotulo
	lbl.position = Vector2(-hw, -hh - 20.0)
	lbl.add_theme_font_size_override("font_size", 12)
	pai.add_child(lbl)
	return null


func _criar_marcador_spawn(mk: Marker2D, cor: Color, texto: String) -> void:
	var dot: Polygon2D = Polygon2D.new()
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in range(12):
		var ang: float = float(i) * TAU / 12.0
		pts.append(Vector2(cos(ang), sin(ang)) * 18.0)
	dot.polygon = pts
	dot.color = cor
	mk.add_child(dot)

	var lbl: Label = Label.new()
	lbl.text = texto
	lbl.position = Vector2(-52.0, -34.0)
	lbl.add_theme_font_size_override("font_size", 12)
	mk.add_child(lbl)
