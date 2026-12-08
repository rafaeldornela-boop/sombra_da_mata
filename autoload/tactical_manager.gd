extends Node

signal tactical_pause_changed(is_paused: bool)
signal alert_changed(level: float)
signal stress_changed(level: float)
signal herbs_changed(amount: int)
signal stealth_changed(is_stealth: bool)
signal ability_mode_changed(ability_id: int)
signal log_message(msg: String)
signal mission_state_changed(state: String)

const OndaSonoraScene: PackedScene = preload("res://entities/fx/onda_sonora.tscn")
const EfeitoSpriteScene: PackedScene = preload("res://entities/fx/efeito_sprite.tscn")

const TexFlecha: Texture2D = preload("res://assets/sprites/vfx/flecha_comum.png")
const TexFlechaFogo: Texture2D = preload("res://assets/sprites/vfx/flecha_fogo.png")
const TexDardo: Texture2D = preload("res://assets/sprites/vfx/dardo_curare.png")
const TexClarao: Texture2D = preload("res://assets/sprites/vfx/clarao_arcabuz.png")
const TexHarpia: Texture2D = preload("res://assets/sprites/vfx/espirito_harpia.png")
const TexJiboia: Texture2D = preload("res://assets/sprites/vfx/espirito_jiboia.png")
const TexOnca: Texture2D = preload("res://assets/sprites/vfx/espirito_onca.png")
const TexTamandua: Texture2D = preload("res://assets/sprites/vfx/espirito_tamandua_bandeira.png")
const TexLoboGuara: Texture2D = preload("res://assets/sprites/vfx/espirito_lobo_guara.png")
const TexTatuCanastra: Texture2D = preload("res://assets/sprites/vfx/espirito_tatu_canastra.png")

var is_tactical_pause: bool = false
var alert_level: float = 0.0
var squad_stress: float = 0.0
var herbs: int = 4
var is_stealth_mode: bool = true
var active_ability_mode: int = 0
var objective_completed: bool = false
var mission_over: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_register_default_inputs()


func _register_default_inputs() -> void:
	_ensure_key_action("toggle_stealth", KEY_SHIFT)
	_ensure_key_action("tactical_pause", KEY_SPACE)
	_ensure_key_action("ui_accept", KEY_SPACE)
	_ensure_key_action("ui_cancel", KEY_ESCAPE)
	_ensure_key_action("ability_1", KEY_1)
	_ensure_key_action("ability_2", KEY_2)
	_ensure_key_action("ability_3", KEY_3)
	_ensure_key_action("ability_4", KEY_4)
	_ensure_key_action("use_tocaia", KEY_E)
	_ensure_key_action("cam_up", KEY_W)
	_ensure_key_action("cam_down", KEY_S)
	_ensure_key_action("cam_left", KEY_A)
	_ensure_key_action("cam_right", KEY_D)
	_ensure_key_action("restart_mission", KEY_R)


func _ensure_key_action(action_name: String, keycode: Key) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	for existing: InputEvent in InputMap.action_get_events(action_name):
		if existing is InputEventKey:
			var ek: InputEventKey = existing as InputEventKey
			if ek.physical_keycode == keycode or ek.keycode == keycode:
				return
	var ev: InputEventKey = InputEventKey.new()
	ev.physical_keycode = keycode
	InputMap.action_add_event(action_name, ev)


func _esta_em_cena_tatica() -> bool:
	var sc: Node = get_tree().current_scene
	if sc == null:
		return false
	return sc.has_node("Esquadrao") or sc.has_node("MundoYSort/Esquadrao") or sc.has_node("SpawnsInimigos")


func _unhandled_input(event: InputEvent) -> void:
	if not _esta_em_cena_tatica():
		return
	if get_tree().paused:
		return
	if event.is_action_pressed("tactical_pause") and not mission_over:
		toggle_tactical_pause()
	elif event.is_action_pressed("restart_mission"):
		reset_state()
		get_tree().reload_current_scene()


func reset_state() -> void:
	is_tactical_pause = false
	Engine.time_scale = 1.0
	alert_level = 0.0
	squad_stress = 0.0
	herbs = 4
	is_stealth_mode = true
	active_ability_mode = 0
	objective_completed = false
	mission_over = false


func toggle_tactical_pause() -> void:
	is_tactical_pause = not is_tactical_pause
	var escala_cfg: float = 0.12
	var cfg: Node = get_node_or_null("/root/ConfigManager")
	if cfg != null:
		escala_cfg = float(cfg.get("escala_pausa_tatica"))
	if is_tactical_pause:
		Engine.time_scale = maxf(escala_cfg, 0.005)
	else:
		Engine.time_scale = 1.0
	tactical_pause_changed.emit(is_tactical_pause)
	push_log("PAUSA TÁTICA (Câmera Lenta)" if is_tactical_pause else "Tempo real retomado.")


func set_ability_mode(mode: int) -> void:
	active_ability_mode = mode
	ability_mode_changed.emit(mode)


func emit_noise(pos: Vector2, radius: float, faction_origin: String, ring_color: Color = Color(1.0, 0.85, 0.35, 0.85)) -> void:
	var sc: Node = get_tree().current_scene
	if sc == null:
		return
	var wave: Node = OndaSonoraScene.instantiate()
	if wave is Area2D:
		(wave as Area2D).global_position = pos
		(wave as Area2D).z_index = CamadasYSortCopa.Z_SOLO_DECOR
	wave.set("max_radius", radius)
	wave.set("faction_origin", faction_origin)
	wave.set("ring_color", ring_color)
	sc.add_child(wave)


func spawn_vfx(tex: Texture2D, from_pos: Vector2, to_pos: Vector2, dur: float, s0: float, s1: float, projectile: bool = false, spin: float = 0.0, additive: bool = true) -> void:
	var sc: Node = get_tree().current_scene
	if sc == null:
		return
	var fx: Node = EfeitoSpriteScene.instantiate()
	fx.set("tex", tex)
	fx.set("start_pos", from_pos)
	fx.set("end_pos", to_pos)
	fx.set("duration", dur)
	fx.set("start_scale", s0)
	fx.set("end_scale", s1)
	fx.set("is_projectile", projectile)
	fx.set("spin_speed", spin)
	fx.set("additive", additive)
	if fx is Node2D:
		(fx as Node2D).z_index = CamadasYSortCopa.Z_VFX
	sc.add_child(fx)


func add_alert(amount: float) -> void:
	alert_level = clampf(alert_level + amount, 0.0, 100.0)
	alert_changed.emit(alert_level)


func add_stress(amount: float) -> void:
	squad_stress = clampf(squad_stress + amount, 0.0, 100.0)
	stress_changed.emit(squad_stress)


func add_herbs(amount: int) -> void:
	herbs += amount
	herbs_changed.emit(herbs)


func consume_herb() -> bool:
	if herbs <= 0:
		return false
	herbs -= 1
	herbs_changed.emit(herbs)
	return true


func complete_objective() -> void:
	if objective_completed:
		return
	objective_completed = true
	push_log("OBJETIVO CONCLUÍDO! Recue até a Canoa de Extração!")
	mission_state_changed.emit("objective_done")


func trigger_victory() -> void:
	if mission_over:
		return
	mission_over = true
	push_log("EXTRAÇÃO BEM-SUCEDIDA!")
	mission_state_changed.emit("victory")


func trigger_defeat() -> void:
	if mission_over:
		return
	mission_over = true
	push_log("ESQUADRÃO CAÍDO NA MATA.")
	mission_state_changed.emit("defeat")


func push_log(msg: String) -> void:
	log_message.emit(msg)
