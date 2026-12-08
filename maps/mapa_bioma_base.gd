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

const COR_POR_TIPO_OBJETIVO: Dictionary = {
	"sabotagem": Color(0.96, 0.42, 0.16, 0.92),
	"resgate": Color(0.32, 0.88, 0.48, 0.92),
	"embarcacao": Color(0.28, 0.72, 0.96, 0.92),
	"defesa": Color(0.95, 0.82, 0.28, 0.92),
	"coleta": Color(0.45, 0.92, 0.62, 0.92),
	"ritual": Color(0.36, 0.84, 0.88, 0.92),
	"canhao": Color(0.88, 0.34, 0.28, 0.92),
	"caravela": Color(1.0, 0.48, 0.18, 0.92),
	"chefe": Color(0.92, 0.22, 0.38, 0.92),
	"interceptacao": Color(0.96, 0.68, 0.22, 0.92),
}

const PROP_POR_TIPO_OBJETIVO: Dictionary = {
	"sabotagem": "barris_polvora.png",
	"resgate": "gaiola_prisioneiros.png",
	"embarcacao": "bote_colonial.png",
	"defesa": "oca_aldeia.png",
	"coleta": "ervas_medicinais.png",
	"ritual": "fogueira_ritual.png",
	"canhao": "canhao_bronze.png",
	"caravela": "bote_colonial.png",
	"chefe": "rocha_2.png",
	"interceptacao": "bandeira_portuguesa.png",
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
var objetivos_instanciados: Array[Dictionary] = []
var condicao_vitoria: String = "todos_objetivos_e_extracao"
var missao_ativa_id: String = ""
var _ancoras_objetivo: Array[Dictionary] = []
var _ancoras_legadas: Array[Dictionary] = []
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
	noite_modulate.color = cor_noite if cor_noite.v < 0.72 else Color(0.56, 0.64, 0.76, 1.0)
	_pintar_chao_bioma()
	_construir_corredores_taticos()
	_popular_visuais_props()
	_preparar_zonas_mata_densa()
	_configurar_navegacao()
	_preparar_objetivos()
	_preparar_tocaias_e_extracao()
	_adicionar_iluminacao_atmosferica()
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


func _escolher_tile_bioma(x: int, y: int, cols: int, rows: int, _rng: RandomNumberGenerator) -> Vector2i:
	if bioma_id == "margem_rio":
		if y >= rows - 2:
			return Vector2i(0, 1)
		if y == rows - 3:
			return Vector2i(2, 0)
	elif bioma_id == "forte_colonial":
		if y >= rows - 2:
			return Vector2i(1, 1)
		if x >= 3 and x <= cols - 3 and y >= 1 and y <= rows - 3:
			return Vector2i(1, 0)
	elif bioma_id == "charco_fogo":
		if x >= 4 and x <= 6 and y >= 2 and y <= 3:
			return Vector2i(2, 0)
	return Vector2i(0, 0)


func _desenhar_grade_tatica_fallback(cols: int, rows: int) -> void:
	for y: int in range(rows):
		for x: int in range(cols):
			var cell: ColorRect = ColorRect.new()
			cell.position = Vector2(float(x) * 256.0, float(y) * 256.0)
			cell.size = Vector2(256.0, 256.0)
			cell.color = cor_chao_fallback
			cell.z_index = -19
			add_child(cell)


func _construir_corredores_taticos() -> void:
	var w: float = tamanho_mapa_px.x
	var h: float = tamanho_mapa_px.y
	# Paredoes naturais criando 3 rotas taticas:
	# - Norte: Picada de Mata Densa (flanco furtivo)
	# - Centro: Trilha Principal (mais curta, ponto de estrangulamento)
	# - Sul: Passagem de Risco / Rastro Espiritual (atalho com armadilha/folclore)
	var muros: Array[Dictionary] = [
		{"pos": Vector2(w * 0.34, h * 0.24), "half": Vector2(56.0, 88.0), "prop": "samauma_grande.png"},
		{"pos": Vector2(w * 0.34, h * 0.56), "half": Vector2(56.0, 82.0), "prop": "rocha_musgo.png"},
		{"pos": Vector2(w * 0.62, h * 0.30), "half": Vector2(58.0, 92.0), "prop": "samauma_grande.png"},
		{"pos": Vector2(w * 0.62, h * 0.64), "half": Vector2(56.0, 86.0), "prop": "rocha_musgo.png"},
	]
	for idx: int in range(muros.size()):
		var cfg: Dictionary = muros[idx]
		var p: Vector2 = cfg["pos"] as Vector2
		if _pos_livre_de_ancoras(p, 120.0):
			_criar_paredao_natural(p, cfg["half"] as Vector2, String(cfg["prop"]), "ParedaoCorredor_%d" % idx)

	# Garante moitas de furtividade extras na rota de flanco norte
	var flancos: Array[Vector2] = [
		Vector2(w * 0.28, h * 0.12),
		Vector2(w * 0.48, h * 0.14),
		Vector2(w * 0.74, h * 0.16),
	]
	for idx_f: int in range(flancos.size()):
		var fp: Vector2 = flancos[idx_f]
		if _pos_livre_de_ancoras(fp, 95.0):
			var area: Area2D = Area2D.new()
			area.name = "MataFlanco_%d" % idx_f
			area.position = fp
			var col_poly: CollisionPolygon2D = CollisionPolygon2D.new()
			col_poly.polygon = PackedVector2Array([
				Vector2(-75.0, -45.0), Vector2(75.0, -45.0),
				Vector2(82.0, 45.0), Vector2(-82.0, 45.0),
			])
			area.add_child(col_poly)
			area.set_meta("prop_png", "moita_mata_densa.png")
			mata_densa_root.add_child(area)


func _pos_livre_de_ancoras(pos: Vector2, raio: float) -> bool:
	if is_instance_valid(spawn_esquadrao) and pos.distance_to(spawn_esquadrao.position) < raio:
		return false
	if is_instance_valid(extracao_area) and pos.distance_to(extracao_area.position) < raio:
		return false
	for obs: Node in obstaculos_root.get_children():
		if obs is Node2D and pos.distance_to((obs as Node2D).position) < raio * 0.85:
			return false
	return true


func _criar_paredao_natural(pos: Vector2, half_size: Vector2, prop_file: String, nome_no: String) -> void:
	var sb: StaticBody2D = StaticBody2D.new()
	sb.name = nome_no
	sb.position = pos
	sb.collision_layer = 1
	sb.collision_mask = 0
	sb.set_meta("prop_png", prop_file)
	sb.set_meta("prop_scale", 0.78)
	sb.set_meta("rotulo", "Paredão da Mata")
	sb.set_meta("raio_cobertura", maxf(half_size.x, half_size.y) + 28.0)
	sb.add_to_group("cobertura_tatica")

	var poly: PackedVector2Array = PackedVector2Array([
		Vector2(-half_size.x * 0.82, -half_size.y),
		Vector2(half_size.x * 0.82, -half_size.y),
		Vector2(half_size.x, -half_size.y * 0.65),
		Vector2(half_size.x, half_size.y * 0.65),
		Vector2(half_size.x * 0.82, half_size.y),
		Vector2(-half_size.x * 0.82, half_size.y),
		Vector2(-half_size.x, half_size.y * 0.65),
		Vector2(-half_size.x, -half_size.y * 0.65),
	])
	var col: CollisionPolygon2D = CollisionPolygon2D.new()
	col.polygon = poly
	sb.add_child(col)

	var nav_obs: NavigationObstacle2D = NavigationObstacle2D.new()
	nav_obs.vertices = poly
	nav_obs.avoidance_enabled = true
	sb.add_child(nav_obs)

	obstaculos_root.add_child(sb)


func _adicionar_iluminacao_atmosferica() -> void:
	var tex_luz_path: String = "res://assets/sprites/light_radial.png"
	if not ResourceLoader.exists(tex_luz_path):
		return
	var tex_luz: Texture2D = load(tex_luz_path) as Texture2D
	if tex_luz == null:
		return

	# Luz quente em tochas, fogueiras e paióis
	for obs: Node in obstaculos_root.get_children():
		if obs is Node2D:
			var rot: String = String(obs.get_meta("prop_png", "")).to_lower()
			if "tocha" in rot or "fogueira" in rot or "polvora" in rot or "tenda" in rot:
				_anexar_point_light(obs as Node2D, tex_luz, Color(1.0, 0.68, 0.30, 1.0), 1.15, 2.2)

	for toc: Node in tocaias_root.get_children():
		if toc is Node2D:
			_anexar_point_light(toc as Node2D, tex_luz, Color(0.95, 0.72, 0.34, 1.0), 1.0, 2.0)

	# Vaga-lumes suaves nas rotas de flanco e rastro espiritual
	var vagalumes: Array[Vector2] = [
		Vector2(tamanho_mapa_px.x * 0.28, tamanho_mapa_px.y * 0.14),
		Vector2(tamanho_mapa_px.x * 0.56, tamanho_mapa_px.y * 0.16),
		Vector2(tamanho_mapa_px.x * 0.45, tamanho_mapa_px.y * 0.78),
	]
	for i: int in range(vagalumes.size()):
		var vl: Node2D = Node2D.new()
		vl.name = "Vagalume_%d" % i
		vl.position = vagalumes[i]
		add_child(vl)
		_anexar_point_light(vl, tex_luz, Color(0.55, 0.95, 0.58, 1.0), 0.75, 1.45)


func _anexar_point_light(alvo: Node2D, tex: Texture2D, cor: Color, energia: float, escala: float) -> void:
	if alvo.get_node_or_null("PointLight2D") != null:
		return
	var pl: PointLight2D = PointLight2D.new()
	pl.name = "PointLight2D"
	pl.texture = tex
	pl.color = cor
	pl.energy = energia
	pl.texture_scale = escala
	alvo.add_child(pl)


func _popular_visuais_props() -> void:
	_copas_arvores.clear()
	for obs: Node in obstaculos_root.get_children():
		if obs is StaticBody2D:
			var sb: StaticBody2D = obs as StaticBody2D
			sb.collision_layer = 1
			sb.collision_mask = 0
			sb.add_to_group("cobertura_tatica")
			if not sb.has_meta("raio_cobertura"):
				sb.set_meta("raio_cobertura", 58.0)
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
			area.add_to_group("cobertura_tatica")
			if not area.has_meta("raio_cobertura"):
				area.set_meta("raio_cobertura", 64.0)
			var prop_file: String = String(area.get_meta("prop_png", "moita_mata_densa.png"))
			_aplicar_sprite_ou_marcador(area, prop_file, 0.72, Color(0.10, 0.36, 0.18, 0.55), Vector2(140.0, 100.0), "Mata Densa")


func _coletar_ancoras_objetivo() -> void:
	_ancoras_objetivo.clear()
	_ancoras_legadas.clear()

	var pontos_node: Node = get_node_or_null("PontosObjetivo")
	if pontos_node != null:
		for child: Node in pontos_node.get_children():
			if child is Marker2D:
				var mk: Marker2D = child as Marker2D
				_ancoras_objetivo.append({
					"pos": mk.position,
					"tag": String(mk.get_meta("ancora_tag", mk.name)),
				})

	var filhos_legados: Array[Node] = []
	for obj: Node in objetivos_root.get_children():
		filhos_legados.append(obj)
		if obj is Node2D:
			var n2d: Node2D = obj as Node2D
			var oid_leg: String = String(n2d.get_meta("objetivo_id", n2d.name))
			_ancoras_legadas.append({
				"id": oid_leg,
				"tipo": "sabotagem",
				"rotulo": String(n2d.get_meta("rotulo", oid_leg)),
				"visual": String(n2d.get_meta("prop_png", "barris_polvora.png")),
				"interacao": "interagir",
				"pos": n2d.position,
				"tag": String(n2d.get_meta("ancora_tag", n2d.name)),
			})
			if pontos_node == null or _ancoras_objetivo.is_empty():
				_ancoras_objetivo.append({
					"pos": n2d.position,
					"tag": String(n2d.get_meta("ancora_tag", n2d.name)),
				})

	for legado: Node in filhos_legados:
		objetivos_root.remove_child(legado)
		legado.queue_free()


func _obter_definicao_missao_atual(ctx: Dictionary) -> Dictionary:
	var m_ctx: Variant = ctx.get("missao", {})
	var missao_def: Dictionary = m_ctx as Dictionary if m_ctx is Dictionary else {}
	var objs_ctx: Variant = missao_def.get("objetivos_taticos", [])
	if objs_ctx is Array and not (objs_ctx as Array).is_empty():
		return missao_def
	var mb: Node = get_node_or_null("/root/MissionBridge")
	if mb != null and mb.has_method("obter_campanha_db"):
		var db_var: Variant = mb.call("obter_campanha_db")
		if db_var != null and db_var.has_method("get_mission_by_id"):
			var from_db: Variant = db_var.call("get_mission_by_id", missao_ativa_id)
			if from_db is Dictionary and not (from_db as Dictionary).is_empty():
				return from_db as Dictionary
	return missao_def


func _resolver_posicao_ancora(obj_def: Dictionary, idx_fallback: int) -> Vector2:
	if _ancoras_objetivo.is_empty():
		return Vector2(1360.0 + float(idx_fallback) * 260.0, 680.0)
	var tag: String = String(obj_def.get("ancora_tag", ""))
	if tag != "":
		for anc: Dictionary in _ancoras_objetivo:
			if String(anc.get("tag", "")) == tag:
				return anc.get("pos", Vector2.ZERO) as Vector2
	var a_idx: int = int(obj_def.get("ancora_idx", idx_fallback))
	var safe_idx: int = posmod(a_idx, _ancoras_objetivo.size())
	var base_pos: Vector2 = _ancoras_objetivo[safe_idx].get("pos", Vector2.ZERO) as Vector2
	if a_idx >= _ancoras_objetivo.size():
		var volta: int = a_idx / _ancoras_objetivo.size()
		base_pos += Vector2(110.0 * float(volta), 70.0 * float(volta))
	return base_pos


func _criar_rotulo_objetivo(area: Area2D, texto: String, concluido: bool) -> void:
	var lbl: Label = Label.new()
	lbl.name = "LblObjetivoMundo"
	lbl.text = ("[✓] " if concluido else "") + texto
	lbl.position = Vector2(-95.0, -68.0)
	lbl.custom_minimum_size = Vector2(190.0, 0.0)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", Color(0.55, 0.96, 0.65, 0.95) if concluido else Color(0.98, 0.90, 0.62, 0.98))
	area.add_child(lbl)


func _preparar_objetivos() -> void:
	objetivos_restantes.clear()
	objetivos_concluidos.clear()
	objetivos_instanciados.clear()
	_coletar_ancoras_objetivo()

	var ctx: Dictionary = {}
	var mb: Node = get_node_or_null("/root/MissionBridge")
	if mb != null and mb.has_method("obter_contexto_tatico"):
		var ctx_var: Variant = mb.call("obter_contexto_tatico")
		if ctx_var is Dictionary:
			ctx = ctx_var as Dictionary

	missao_ativa_id = String(ctx.get("mission_id", ""))
	if missao_ativa_id == "" and mb != null:
		missao_ativa_id = String(mb.get("missao_atual_id"))

	var missao_def: Dictionary = _obter_definicao_missao_atual(ctx)
	condicao_vitoria = String(missao_def.get("condicao_vitoria", "todos_objetivos_e_extracao"))

	var ja_feitos: Array[String] = []
	var ctx_feitos: Variant = ctx.get("objetivos_ja_concluidos", [])
	if ctx_feitos is Array:
		for item: Variant in (ctx_feitos as Array):
			var sid: String = String(item)
			if not ja_feitos.has(sid):
				ja_feitos.append(sid)

	var camp: Node = get_node_or_null("/root/CampaignState")
	if camp != null and camp.has_method("obter_objetivos_feitos") and missao_ativa_id != "":
		var res_camp: Variant = camp.call("obter_objetivos_feitos", missao_ativa_id)
		if res_camp is Array:
			for item2: Variant in (res_camp as Array):
				var sid2: String = String(item2)
				if not ja_feitos.has(sid2):
					ja_feitos.append(sid2)

	var specs: Array = []
	var raw_specs: Variant = missao_def.get("objetivos_taticos", [])
	if raw_specs is Array and not (raw_specs as Array).is_empty():
		specs = raw_specs as Array
	else:
		specs = _ancoras_legadas

	for i: int in range(specs.size()):
		var spec_var: Variant = specs[i]
		if not (spec_var is Dictionary):
			continue
		var obj_def: Dictionary = spec_var as Dictionary
		var oid: String = String(obj_def.get("id", "obj_%d" % i))
		var tipo: String = String(obj_def.get("tipo", "sabotagem"))
		var rotulo: String = String(obj_def.get("rotulo", oid))
		var interacao: String = String(obj_def.get("interacao", "interagir"))
		var visual: String = String(obj_def.get("visual", PROP_POR_TIPO_OBJETIVO.get(tipo, "barris_polvora.png")))
		var pos: Vector2 = obj_def.get("pos", _resolver_posicao_ancora(obj_def, i)) as Vector2

		var area: Area2D = Area2D.new()
		area.name = "Obj_%s" % oid
		area.position = pos
		area.collision_layer = 0
		area.collision_mask = 2
		area.add_to_group("objetivos_missao")
		area.set_meta("objetivo_id", oid)
		area.set_meta("tipo_objetivo", tipo)
		area.set_meta("rotulo", rotulo)
		area.set_meta("interacao", interacao)
		area.set_meta("prop_png", visual)

		var col: CollisionShape2D = CollisionShape2D.new()
		var shape: CircleShape2D = CircleShape2D.new()
		shape.radius = 52.0
		col.shape = shape
		area.add_child(col)

		var cor_fallback: Color = COR_POR_TIPO_OBJETIVO.get(tipo, Color(0.95, 0.62, 0.16, 0.92)) as Color
		_aplicar_sprite_ou_marcador(area, visual, 0.52, cor_fallback, Vector2(56.0, 56.0), rotulo)

		var ja_concluido: bool = ja_feitos.has(oid)
		_criar_rotulo_objetivo(area, rotulo, ja_concluido)
		objetivos_root.add_child(area)

		if ja_concluido:
			objetivos_concluidos.append(oid)
			area.modulate = Color(0.45, 0.45, 0.45, 0.55)
			area.monitoring = false
			area.set_meta("concluido", true)
		else:
			objetivos_restantes.append(oid)
			area.set_meta("concluido", false)
			area.body_entered.connect(_on_objetivo_body_entered.bind(area, oid))

		objetivos_instanciados.append({
			"id": oid,
			"tipo": tipo,
			"rotulo": rotulo,
			"interacao": interacao,
			"visual": visual,
			"concluido": ja_concluido,
			"node": area,
		})

	if objetivos_restantes.is_empty() and not objetivos_concluidos.is_empty():
		TacticalManager.complete_objective()


func obter_objetivos_instanciados() -> Array[Dictionary]:
	return objetivos_instanciados.duplicate(true)


func _atualizar_hud_objetivos() -> void:
	if not is_instance_valid(_hud_inst):
		return
	var titulo_m: String = String(MissionBridge.missao_atual.get("titulo", titulo_mapa))
	if _hud_inst.has_method("atualizar_objetivos_missao"):
		_hud_inst.call("atualizar_objetivos_missao", titulo_m, objetivos_instanciados)
	else:
		var lbl_obj: Node = _hud_inst.get_node_or_null("TopBar/HBox/LblObjetivo")
		if lbl_obj is Label:
			(lbl_obj as Label).text = "%s (%d restante(s))" % [titulo_m, objetivos_restantes.size()]


func _on_objetivo_body_entered(body: Node2D, area: Area2D, oid: String) -> void:
	if bool(area.get_meta("concluido", false)):
		return
	if not (body.is_in_group("esquadrao") or body.is_in_group("guerreiros")):
		return
	marcar_objetivo_concluido(area, oid)


func marcar_objetivo_concluido(area: Area2D, oid: String) -> void:
	area.set_meta("concluido", true)
	area.modulate = Color(0.35, 0.95, 0.55, 0.65)
	area.monitoring = false
	objetivos_restantes.erase(oid)
	if not objetivos_concluidos.has(oid):
		objetivos_concluidos.append(oid)
	for entry: Dictionary in objetivos_instanciados:
		if String(entry.get("id", "")) == oid:
			entry["concluido"] = true
			break
	var lbl_w: Node = area.get_node_or_null("LblObjetivoMundo")
	if lbl_w is Label:
		var rotulo: String = String(area.get_meta("rotulo", oid))
		(lbl_w as Label).text = "[✓] " + rotulo
		(lbl_w as Label).add_theme_color_override("font_color", Color(0.55, 0.96, 0.65, 0.95))
	objetivo_concluido.emit(oid)

	var oid_low: String = oid.to_lower()
	if "erva" in oid_low or "botan" in oid_low or "raiz" in oid_low or "muda" in oid_low:
		_ervas_coletadas_missao += 2
		TacticalManager.add_herbs(2)

	var audio_mgr: Node = get_node_or_null("/root/AudioManager")
	if audio_mgr != null and audio_mgr.has_method("tocar_sfx"):
		audio_mgr.call("tocar_sfx", "canto_paje", area.global_position)

	var rotulo_log: String = String(area.get_meta("rotulo", oid))
	TacticalManager.push_log("Objetivo concluído: %s (%d restante(s))." % [rotulo_log, objetivos_restantes.size()])
	_atualizar_hud_objetivos()
	if _tutorial_inst != null and _tutorial_inst.has_method("concluir_passo_por_id"):
		_tutorial_inst.call("concluir_passo_por_id", "sabotagem")

	if objetivos_restantes.is_empty():
		TacticalManager.complete_objective()
		todos_objetivos_concluidos.emit()
		if condicao_vitoria == "todos_objetivos" and not _encerrando_missao:
			TacticalManager.trigger_victory()
			_concluir_incursao("vitoria")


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
	var spawn_markers: Array[Marker2D] = []

	for mk: Node in spawns_inimigos_root.get_children():
		if mk is Marker2D:
			var m2d: Marker2D = mk as Marker2D
			spawn_markers.append(m2d)
			if not achou_primeiro_spawn:
				primeiro_spawn_pos = m2d.global_position
				achou_primeiro_spawn = true

	var ctx: Dictionary = MissionBridge.obter_contexto_tatico()
	var missao_def: Dictionary = _obter_definicao_missao_atual(ctx)
	var comp_var: Variant = missao_def.get("composicao_inimigos", [])
	var comp: Array = comp_var as Array if comp_var is Array else []

	if not comp.is_empty() and not spawn_markers.is_empty():
		var cursor_spawn: int = 0
		for entry_var: Variant in comp:
			if not (entry_var is Dictionary):
				continue
			var entry: Dictionary = entry_var as Dictionary
			var tipo_e: String = String(entry.get("tipo", "arcabuzeiro"))
			var qtd_e: int = maxi(1, int(entry.get("quantidade", 1)))
			for _q: int in range(qtd_e):
				var mk_alvo: Marker2D = spawn_markers[cursor_spawn % spawn_markers.size()]
				var volta: int = cursor_spawn / spawn_markers.size()
				var desloc: Vector2 = Vector2(float(volta) * 58.0, float((volta % 2) * 2 - 1) * 34.0 * float(volta))
				var dx_m: float = float(mk_alvo.get_meta("patrulha_dx", 0.0))
				var dy_m: float = float(mk_alvo.get_meta("patrulha_dy", 0.0))
				var pat_m: Array[Vector2] = []
				if absf(dx_m) > 4.0 or absf(dy_m) > 4.0:
					pat_m.append(mk_alvo.global_position + desloc)
					pat_m.append(mk_alvo.global_position + desloc + Vector2(dx_m, dy_m))
				_spawnar_inimigo(inimigos_container, tipo_e, mk_alvo.global_position + desloc, pat_m, mk_alvo)
				cursor_spawn += 1
	else:
		for m2d: Marker2D in spawn_markers:
			var tipo: String = String(m2d.get_meta("tipo_inimigo", "arcabuzeiro"))
			var dx: float = float(m2d.get_meta("patrulha_dx", 0.0))
			var dy: float = float(m2d.get_meta("patrulha_dy", 0.0))
			var patrulha: Array[Vector2] = []
			if absf(dx) > 4.0 or absf(dy) > 4.0:
				patrulha.append(m2d.global_position)
				patrulha.append(m2d.global_position + Vector2(dx, dy))
			_spawnar_inimigo(inimigos_container, tipo, m2d.global_position, patrulha, m2d)

	# Escalonamento dinamico da campanha com os novos prefabs do ZIP 10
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
			_atualizar_hud_objetivos()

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
