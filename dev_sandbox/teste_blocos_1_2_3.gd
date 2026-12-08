extends Node2D

@onready var clima: ClimaTatico = $ClimaTatico
@onready var camera_juice: CameraJuice = $Camera2D/CameraJuice
@onready var lbl_log: Label = $HUD/Panel/VBox/LblLog
@onready var btn_prep: Button = $HUD/Panel/VBox/HBox/BtnPreparacao
@onready var btn_clima: Button = $HUD/Panel/VBox/HBox/BtnClima
@onready var btn_polvora: Button = $HUD/Panel/VBox/HBox/BtnPolvora
@onready var btn_rugido: Button = $HUD/Panel/VBox/HBox/BtnRugido
@onready var btn_recuo: Button = $HUD/Panel/VBox/HBox/BtnRecuo
@onready var btn_vitoria: Button = $HUD/Panel/VBox/HBox/BtnVitoria


func _ready() -> void:
	btn_prep.pressed.connect(_on_abrir_preparacao)
	btn_clima.pressed.connect(_on_alternar_clima)
	btn_polvora.pressed.connect(_on_testar_polvora)
	btn_rugido.pressed.connect(_on_simular_rugido)
	btn_recuo.pressed.connect(_on_simular_recuo)
	btn_vitoria.pressed.connect(_on_simular_vitoria)
	_atualizar_log("Sandbox dos Blocos 1, 2 e 3 pronto. Teste cada botão abaixo.")


func _atualizar_log(msg: String) -> void:
	lbl_log.text = "[Clima: %s | Dia %d] %s" % [clima.clima_atual.to_upper(), CampaignState.dia_atual, msg]


func _on_abrir_preparacao() -> void:
	MissionBridge.abrir_preparacao_para_missao({
		"id": "ato1_ruinas_curupira",
		"titulo": "Sombra nas Ruínas (Ato 1)",
		"bioma": "ruinas_serra",
		"clima": clima.clima_atual,
		"recompensas": {"mantimentos": 2, "botanica": 4, "espolio_colonial": 2, "harmonia": 10}
	})


func _on_alternar_clima() -> void:
	var proximo: String = "seca" if clima.clima_atual == "chuva" else "chuva"
	clima.aplicar_clima(proximo)
	_atualizar_log("Clima alterado para %s." % proximo)


func _on_testar_polvora() -> void:
	var falhou: bool = clima.testar_falha_polvora(self)
	if falhou:
		_atualizar_log("Arcabuzeiro tentou atirar, mas a pólvora falhou!")
	else:
		camera_juice.tremer(9.0, 0.22)
		DanoFlutuante.criar(self, global_position + Vector2(0, -30), "TIRO DE ARCABUZ! -32", Color(1.0, 0.35, 0.25))
		_atualizar_log("Arcabuzeiro disparou com sucesso (tremor de câmera acionado).")


func _on_simular_rugido() -> void:
	camera_juice.tremer(15.0, 0.45)
	clima.disparar_relampago()
	DanoFlutuante.criar(self, global_position + Vector2(0, -50), "RUGIDO DO MAPINGUARI! +28 ESTRESSE", Color(1.0, 0.22, 0.22))
	_atualizar_log("Rugido do Mapinguari + Relâmpago + CameraJuice acionados.")


func _on_simular_recuo() -> void:
	var estados: Array[Dictionary] = [
		{"id": "g_lanceiro_01", "nome": "Kauã", "vida": 48, "estresse": 85, "morreu": false},
		{"id": "g_arqueiro_01", "nome": "Jaci", "vida": 70, "estresse": 40, "morreu": false}
	]
	MissionBridge.missao_atual = {"id": "ato1_ruinas_curupira", "titulo": "Sombra nas Ruínas (Ato 1)"}
	MissionBridge.concluir_missao("recuo_tatico", estados, ["coletar_amostra_botanica"], {"botanica": 2})


func _on_simular_vitoria() -> void:
	var estados: Array[Dictionary] = [
		{"id": "g_lanceiro_01", "nome": "Kauã", "vida": 65, "estresse": 35, "morreu": false},
		{"id": "g_arqueiro_01", "nome": "Jaci", "vida": 80, "estresse": 25, "morreu": false}
	]
	MissionBridge.missao_atual = {
		"id": "ato1_ruinas_curupira",
		"titulo": "Sombra nas Ruínas (Ato 1)",
		"recompensas": {"mantimentos": 2, "botanica": 4, "espolio_colonial": 3, "harmonia": 10}
	}
	MissionBridge.concluir_missao("vitoria", estados, ["purificar_altar", "extrair_canoa"], {"espolio_colonial": 1})
