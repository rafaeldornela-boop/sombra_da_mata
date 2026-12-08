extends CharacterBody2D

signal capitao_abatido(pos: Vector2)

@export var tipo_id: String = "capitao_mato"
@export var enemy_name: String = "Capitão-do-Mato"
@export var faction: String = "portugueses"
@export var hp_max: int = 165
@export var armadura: int = 24
@export var raio_aura_moral: float = 320.0
@export var move_speed: float = 82.0

var hp_atual: int = 165
var cooldown_tiro: float = 0.0
var rooted_timer: float = 0.0
var _anim_t: float = 0.0
var _col: int = 0

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	hp_atual = hp_max
	add_to_group("inimigos")
	add_to_group("portugueses")
	add_to_group("lider_colonial")
	collision_layer = 4
	collision_mask = 1


func _physics_process(delta: float) -> void:
	if rooted_timer > 0.0:
		rooted_timer = maxf(0.0, rooted_timer - delta)
	if cooldown_tiro > 0.0:
		cooldown_tiro = maxf(0.0, cooldown_tiro - delta)

	var alvo: Node2D = _buscar_alvo_hostil()
	if rooted_timer <= 0.0 and alvo != null:
		var dist: float = global_position.distance_to(alvo.global_position)
		if dist > 220.0:
			var dir: Vector2 = global_position.direction_to(alvo.global_position)
			velocity = dir * move_speed
			sprite.flip_h = dir.x < 0.0
			move_and_slide()
		else:
			velocity = Vector2.ZERO
			if cooldown_tiro <= 0.0:
				cooldown_tiro = 2.6
				_disparar_pistola(alvo)
	else:
		velocity = Vector2.ZERO

	_anim_t += delta * 6.0
	if _anim_t >= 1.0:
		_anim_t = 0.0
		_col = (_col + 1) % 4
		var linha: int = 2 if cooldown_tiro > 2.1 else (1 if velocity.length() > 10.0 else 0)
		sprite.frame = linha * 4 + _col


func _buscar_alvo_hostil() -> Node2D:
	var best: Node2D = null
	var best_d: float = 340.0
	for fac: String in ["esquadrao", "folclore"]:
		for n: Node in get_tree().get_nodes_in_group(fac):
			if not is_instance_valid(n) or not (n is Node2D):
				continue
			var n2d: Node2D = n as Node2D
			var d: float = global_position.distance_to(n2d.global_position)
			if d < best_d:
				best_d = d
				best = n2d
	return best


func _disparar_pistola(alvo: Node2D) -> void:
	VoiceManager.falar_combate("capitao_mato", "disparo", 1)
	AudioManager.tocar_sfx("tiro_arcabuz", global_position)
	TacticalManager.emit_noise(global_position, 420.0, "portugueses")
	var atk: Dictionary = {"nome": enemy_name, "tipo_id": tipo_id, "faccao": faction}
	var def: Dictionary = {"nome": String(alvo.name), "faccao": "esquadrao" if alvo.is_in_group("esquadrao") else "folclore"}
	var res: Dictionary = CombateRegras.calcular_ataque(atk, def, "pistola_bandeirante", {})
	if bool(res.get("acertou", true)):
		var dmg: float = float(res.get("dano_final", 24))
		if alvo.has_method("receber_dano"):
			alvo.call("receber_dano", dmg, "fisico", global_position.direction_to(alvo.global_position))
		elif alvo.has_method("take_damage"):
			alvo.call("take_damage", dmg)


func apply_jiboia_root(dur: float) -> void:
	rooted_timer = maxf(rooted_timer, dur)
	armadura = 0


func repel_from(_origin: Vector2) -> void:
	pass


func take_damage(amount: float, _is_arrow: bool = false, _attacker: Node2D = null) -> void:
	receber_dano(amount, "fisico", Vector2.ZERO)


func receber_dano(valor: float, _origem: String = "fisico", _direcao: Vector2 = Vector2.ZERO) -> void:
	hp_atual = maxi(0, hp_atual - int(roundf(valor)))
	sprite.frame = 3 * 4 + 2
	var sc: Node = get_tree().current_scene
	if sc != null:
		DanoFlutuante.criar(sc, global_position + Vector2(0, -30), "-%d" % int(roundf(valor)), Color(1.0, 0.85, 0.35))
	if hp_atual > 0 and hp_atual < hp_max * 0.5:
		VoiceManager.falar_combate("capitao_mato", "ferido", 1)
	if hp_atual <= 0:
		VoiceManager.falar_combate("capitao_mato", "derrota", 2)
		_quebrar_moral_soldados_proximos()
		capitao_abatido.emit(global_position)
		queue_free()


func _quebrar_moral_soldados_proximos() -> void:
	for aliado: Node in get_tree().get_nodes_in_group("portugueses"):
		if aliado == self or not (aliado is Node2D):
			continue
		if (aliado as Node2D).global_position.distance_to(global_position) <= raio_aura_moral:
			if aliado.has_method("reduzir_moral"):
				aliado.call("reduzir_moral", 80.0)
