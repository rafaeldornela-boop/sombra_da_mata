extends CharacterBody2D

signal furtividade_farejada(guerreiro: Node2D)

@export var tipo_id: String = "cao_caca"
@export var enemy_name: String = "Cão de Caça"
@export var faction: String = "portugueses"
@export var hp_max: int = 75
@export var armadura: int = 0
@export var velocidade_caca: float = 225.0
@export var raio_olfato_px: float = 210.0

var hp_atual: int = 75
var alvo_atual: Node2D = null
var cooldown_mordida: float = 0.0
var rooted_timer: float = 0.0
var _anim_t: float = 0.0
var _col: int = 0

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	hp_atual = hp_max
	add_to_group("inimigos")
	add_to_group("portugueses")
	add_to_group("farejadores")
	collision_layer = 4
	collision_mask = 1


func _physics_process(delta: float) -> void:
	if rooted_timer > 0.0:
		rooted_timer = maxf(0.0, rooted_timer - delta)
	if cooldown_mordida > 0.0:
		cooldown_mordida = maxf(0.0, cooldown_mordida - delta)

	_farejar_guerreiros_ocultos()
	if rooted_timer <= 0.0 and alvo_atual != null and is_instance_valid(alvo_atual):
		var dist: float = global_position.distance_to(alvo_atual.global_position)
		if dist > 42.0:
			var dir: Vector2 = (alvo_atual.global_position - global_position).normalized()
			velocity = dir * velocidade_caca
			sprite.flip_h = dir.x < 0.0
			move_and_slide()
		else:
			velocity = Vector2.ZERO
			if cooldown_mordida <= 0.0:
				cooldown_mordida = 1.15
				if alvo_atual.has_method("receber_dano"):
					alvo_atual.call("receber_dano", 16.0, "hemorragia", global_position.direction_to(alvo_atual.global_position))
				elif alvo_atual.has_method("take_damage"):
					alvo_atual.call("take_damage", 16.0)
	else:
		velocity = Vector2.ZERO

	_anim_t += delta * 8.0
	if _anim_t >= 1.0:
		_anim_t = 0.0
		_col = (_col + 1) % 4
		var linha: int = 2 if cooldown_mordida > 0.8 else (1 if velocity.length() > 15.0 else 0)
		sprite.frame = linha * 4 + _col


func _farejar_guerreiros_ocultos() -> void:
	for fac: String in ["guerreiros", "folclore"]:
		for g_node: Node in get_tree().get_nodes_in_group(fac):
			if not is_instance_valid(g_node) or not (g_node is Node2D):
				continue
			var g2d: Node2D = g_node as Node2D
			if g2d.global_position.distance_to(global_position) <= raio_olfato_px:
				alvo_atual = g2d
				if g2d.has_method("quebrar_ocultacao"):
					g2d.call("quebrar_ocultacao")
					VoiceManager.falar_combate("batedor", "alerta_cao", 1)
				furtividade_farejada.emit(g2d)
				return


func apply_jiboia_root(dur: float) -> void:
	rooted_timer = maxf(rooted_timer, dur)


func repel_from(_origin: Vector2) -> void:
	pass


func take_damage(amount: float, _is_arrow: bool = false, _attacker: Node2D = null) -> void:
	receber_dano(amount, "fisico", Vector2.ZERO)


func receber_dano(valor: float, _origem: String = "fisico", _direcao: Vector2 = Vector2.ZERO, _ja_mitigado: bool = false) -> void:
	hp_atual = maxi(0, hp_atual - int(roundf(valor)))
	sprite.frame = 3 * 4 + 1
	var sc: Node = get_tree().current_scene
	if sc != null:
		DanoFlutuante.criar(sc, global_position + Vector2(0, -24), "-%d" % int(roundf(valor)), Color(1.0, 0.78, 0.32))
	if hp_atual <= 0:
		queue_free()
