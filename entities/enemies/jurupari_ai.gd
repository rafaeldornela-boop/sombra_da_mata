extends CharacterBody2D

signal onda_pesadelo_emitida(pos: Vector2, raio: float, estresse_aplicado: int)

@export var tipo_id: String = "jurupari"
@export var enemy_name: String = "Jurupari"
@export var faction: String = "folclore"
@export var hp_max: int = 140
@export var armadura: int = 10
@export var raio_terror_px: float = 280.0
@export var move_speed: float = 95.0

var hp_atual: int = 140
var incorporeo: bool = true
var tempo_materializado: float = 0.0
var cooldown_grito: float = 0.0
var rooted_timer: float = 0.0
var _anim_t: float = 0.0
var _col: int = 0

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	hp_atual = hp_max
	add_to_group("inimigos")
	add_to_group("folclore")
	collision_layer = 8
	collision_mask = 1
	modulate = Color(0.85, 0.78, 1.0, 0.65)


func _physics_process(delta: float) -> void:
	if rooted_timer > 0.0:
		rooted_timer = maxf(0.0, rooted_timer - delta)
	if tempo_materializado > 0.0:
		tempo_materializado -= delta
		if tempo_materializado <= 0.0:
			incorporeo = true
			modulate = Color(0.85, 0.78, 1.0, 0.65)

	if cooldown_grito > 0.0:
		cooldown_grito -= delta
	else:
		_tentar_onda_terror()

	var alvo: Node2D = _buscar_alvo()
	if rooted_timer <= 0.0 and alvo != null and global_position.distance_to(alvo.global_position) > 95.0:
		var dir: Vector2 = global_position.direction_to(alvo.global_position)
		velocity = dir * move_speed
		sprite.flip_h = dir.x < 0.0
		move_and_slide()
	else:
		velocity = Vector2.ZERO

	_anim_t += delta * 6.0
	if _anim_t >= 1.0:
		_anim_t = 0.0
		_col = (_col + 1) % 4
		var linha: int = 2 if cooldown_grito > 5.2 else (1 if velocity.length() > 10.0 else 0)
		sprite.frame = linha * 4 + _col


func _buscar_alvo() -> Node2D:
	var best: Node2D = null
	var best_d: float = 340.0
	for fac: String in ["guerreiros", "portugueses"]:
		for n: Node in get_tree().get_nodes_in_group(fac):
			if not is_instance_valid(n) or not (n is Node2D):
				continue
			var n2d: Node2D = n as Node2D
			var d: float = global_position.distance_to(n2d.global_position)
			if d < best_d:
				best_d = d
				best = n2d
	return best


func materializar_pelo_paje(duracao_seg: float = 8.0) -> void:
	incorporeo = false
	tempo_materializado = duracao_seg
	modulate = Color(0.65, 1.0, 0.98, 1.0)
	var sc: Node = get_tree().current_scene
	if sc != null:
		DanoFlutuante.criar(sc, global_position + Vector2(0, -34), "MATERIALIZADO!", Color(0.45, 0.95, 0.95))


func apply_jiboia_root(dur: float) -> void:
	rooted_timer = maxf(rooted_timer, dur)


func repel_from(origin: Vector2) -> void:
	velocity = origin.direction_to(global_position) * (move_speed * 1.4)


func _tentar_onda_terror() -> void:
	for fac: String in ["guerreiros", "portugueses"]:
		for g_node: Node in get_tree().get_nodes_in_group(fac):
			if g_node is Node2D and (g_node as Node2D).global_position.distance_to(global_position) <= raio_terror_px:
				cooldown_grito = 6.5
				onda_pesadelo_emitida.emit(global_position, raio_terror_px, 24)
				if g_node.has_method("adicionar_estresse"):
					g_node.call("adicionar_estresse", 16.0)
				if g_node.has_method("reduzir_moral"):
					g_node.call("reduzir_moral", 35.0)
				VoiceManager.falar_combate("paje", "alerta_folclore", 1)
				return


func take_damage(amount: float, _is_arrow: bool = false, _attacker: Node2D = null) -> void:
	receber_dano(amount, "fisico", Vector2.ZERO)


func receber_dano(valor: float, origem: String = "fisico", _direcao: Vector2 = Vector2.ZERO, _ja_mitigado: bool = false) -> void:
	var sc: Node = get_tree().current_scene
	if incorporeo and origem != "espiritual":
		if sc != null:
			DanoFlutuante.criar(sc, global_position + Vector2(0, -30), "INCORPÓREO (Use Pajé!)", Color(0.75, 0.72, 1.0))
		return
	var dano_final: int = int(roundf(valor * (1.75 if origem == "espiritual" else 1.0)))
	hp_atual = maxi(0, hp_atual - dano_final)
	sprite.frame = 3 * 4 + 1
	if sc != null:
		DanoFlutuante.criar(sc, global_position + Vector2(0, -30), "-%d" % dano_final, Color(0.75, 0.95, 1.0))
	if hp_atual <= 0:
		queue_free()
