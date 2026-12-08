extends CanvasLayer
class_name ClimaTatico

signal clima_alterado(novo_clima: String)
signal relampago_disparado()
signal polvora_falhou(origem: Node2D)

@export var clima_atual: String = "chuva" # "chuva" ou "seca"
@export var chance_falha_polvora_chuva: float = 0.35
@export var chance_falha_polvora_seca: float = 0.05
@export var intervalo_min_relampago: float = 9.0
@export var intervalo_max_relampago: float = 18.0

var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var timer_relampago: float = 10.0
var flash_rect: ColorRect = null
var particulas_chuva: GPUParticles2D = null


func _ready() -> void:
	add_to_group("clima_tatico")
	rng.randomize()
	layer = 5
	if MissionBridge != null and not MissionBridge.missao_atual.is_empty():
		clima_atual = String(MissionBridge.missao_atual.get("clima", CampaignState.estacao_atual))
	elif CampaignState != null:
		clima_atual = CampaignState.estacao_atual

	_criar_camada_visual()
	aplicar_clima(clima_atual)
	_agendar_proximo_relampago()


func _process(delta: float) -> void:
	if clima_atual != "chuva":
		return
	timer_relampago -= delta
	if timer_relampago <= 0.0:
		disparar_relampago()
		_agendar_proximo_relampago()


func aplicar_clima(novo_clima: String) -> void:
	clima_atual = novo_clima
	if particulas_chuva != null:
		particulas_chuva.emitting = (clima_atual == "chuva")
		particulas_chuva.visible = (clima_atual == "chuva")
	if AudioManager != null:
		AudioManager.definir_ambiente("chuva_mata" if clima_atual == "chuva" else "noite_mata")
	clima_alterado.emit(clima_atual)


func disparar_relampago() -> void:
	relampago_disparado.emit()
	if flash_rect != null:
		flash_rect.color = Color(0.85, 0.92, 1.0, 0.45)
		var tw: Tween = create_tween()
		tw.tween_property(flash_rect, "color:a", 0.0, 0.42)
	CameraJuice.solicitar_tremor(4.5, 0.25)
	if AudioManager != null:
		AudioManager.tocar_sfx("trovao")


func testar_falha_polvora(origem: Node2D = null) -> bool:
	# Chamado pelos Arcabuzeiros portugueses antes de disparar
	var chance: float = chance_falha_polvora_chuva if clima_atual == "chuva" else chance_falha_polvora_seca
	var falhou: bool = rng.randf() < chance
	if falhou:
		polvora_falhou.emit(origem)
		if AudioManager != null:
			var pos: Vector2 = origem.global_position if origem != null else Vector2.ZERO
			AudioManager.tocar_sfx("falha_polvora", pos)
		if origem != null and get_tree().current_scene != null:
			DanoFlutuante.criar(get_tree().current_scene, origem.global_position + Vector2(0, -30), "PÓLVORA ÚMIDA!", Color(0.55, 0.82, 1.0))
	return falhou


func _agendar_proximo_relampago() -> void:
	timer_relampago = rng.randf_range(intervalo_min_relampago, intervalo_max_relampago)


func _criar_camada_visual() -> void:
	flash_rect = ColorRect.new()
	flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash_rect.color = Color(0.85, 0.92, 1.0, 0.0)
	add_child(flash_rect)

	particulas_chuva = GPUParticles2D.new()
	particulas_chuva.amount = 180
	particulas_chuva.lifetime = 0.85
	particulas_chuva.position = Vector2(640.0, -20.0)
	var mat: ParticleProcessMaterial = ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = Vector3(720.0, 10.0, 1.0)
	mat.direction = Vector3(-0.22, 1.0, 0.0)
	mat.spread = 3.0
	mat.initial_velocity_min = 620.0
	mat.initial_velocity_max = 820.0
	mat.gravity = Vector3(0.0, 120.0, 0.0)
	mat.scale_min = 1.5
	mat.scale_max = 2.8
	mat.color = Color(0.68, 0.82, 0.95, 0.45)
	particulas_chuva.process_material = mat
	add_child(particulas_chuva)
