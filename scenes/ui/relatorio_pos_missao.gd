extends Control

@onready var lbl_desfecho: Label = $Panel/Margin/VBox/LblDesfecho
@onready var lbl_missao: Label = $Panel/Margin/VBox/LblMissao
@onready var lbl_detalhes: RichTextLabel = $Panel/Margin/VBox/LblDetalhes
@onready var btn_aldeia: Button = $Panel/Margin/VBox/BtnAldeia


func _ready() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	UIThemeManager.aplicar_tema(self)
	UIThemeManager.aplicar_fonte_titulo(lbl_desfecho, 24)
	UIThemeManager.aplicar_fonte_titulo(lbl_missao, 18)
	AudioManager.parar_ambiente()
	AudioManager.tocar_musica("aldeia")
	btn_aldeia.pressed.connect(_on_aldeia_pressed)
	_renderizar_relatorio()


func _renderizar_relatorio() -> void:
	var r: Dictionary = MissionBridge.ultimo_relatorio
	var desfecho: String = String(r.get("desfecho", "vitoria"))

	if desfecho == "vitoria":
		lbl_desfecho.text = "TRAVESSIA CONCLUÍDA"
		lbl_desfecho.modulate = Color(0.55, 0.95, 0.65, 1.0)
	elif desfecho == "recuo_tatico":
		lbl_desfecho.text = "RECUO TÁTICO PELA CANOA"
		lbl_desfecho.modulate = Color(0.98, 0.82, 0.35, 1.0)
	else:
		lbl_desfecho.text = "BANDO DESBARATADO"
		lbl_desfecho.modulate = Color(0.95, 0.38, 0.35, 1.0)

	lbl_missao.text = String(r.get("titulo", "Relatório da Travessia"))

	var ganhos: Dictionary = r.get("ganhos", {}) as Dictionary
	var baixas: Array = r.get("baixas", []) as Array
	var traumas: Array = r.get("traumas", []) as Array
	var cicatrizes: Array = r.get("cicatrizes", []) as Array
	var ferimentos: Array = r.get("ferimentos", []) as Array
	var evolucoes: Array = r.get("evolucoes", []) as Array
	var descansaram: Array = r.get("descansaram_aldeia", []) as Array
	var objetivos: Array = r.get("objetivos_feitos", []) as Array
	var xp_ganho: int = int(r.get("xp_ganho", 0))
	var d_col: int = int(r.get("delta_colonial", 0))
	var d_fur: int = int(r.get("delta_furia", 0))

	var linhas: Array[String] = []
	linhas.append("[b]Recursos Obtidos:[/b]")
	linhas.append("  • Mantimentos: +%d  |  Botânica: +%d  |  Espólio Colonial: +%d  |  Harmonia: +%d" % [
		int(ganhos.get("mantimentos", 0)),
		int(ganhos.get("botanica", 0)),
		int(ganhos.get("espolio_colonial", 0)),
		int(ganhos.get("harmonia", 0))
	])
	linhas.append("")
	linhas.append("[b]Experiência (+%d XP por sobrevivente):[/b] %s" % [
		xp_ganho,
		", ".join(evolucoes) if not evolucoes.is_empty() else "Sem promoção nesta saída"
	])
	linhas.append("[b]Objetivos Registrados (Persistentes):[/b] %s" % (
		", ".join(objetivos) if not objetivos.is_empty() else "Nenhum concluído nesta saída"
	))
	linhas.append("[b]Ferimentos Pós-Missão:[/b] %s" % (
		", ".join(ferimentos) if not ferimentos.is_empty() else "Todos ilesos"
	))
	linhas.append("[b]Cicatrizes Permanentes:[/b] %s" % (
		", ".join(cicatrizes) if not cicatrizes.is_empty() else "Nenhuma"
	))
	linhas.append("[b]Traumas Adquiridos:[/b] %s" % (
		", ".join(traumas) if not traumas.is_empty() else "Nenhum trauma novo"
	))
	linhas.append("[b]Baixas Permanentes:[/b] %s" % (
		", ".join(baixas) if not baixas.is_empty() else "Nenhuma baixa"
	))
	linhas.append("[b]Descansaram na Aldeia:[/b] %s" % (
		", ".join(descansaram) if not descansaram.is_empty() else "Nenhum reserva na aldeia"
	))
	linhas.append("")
	linhas.append("[b]Relógios Regionais:[/b] Avanço Colonial %+d (%d/10)  |  Fúria da Mata %+d (%d/10)" % [
		d_col, CampaignState.avanco_colonial, d_fur, CampaignState.furia_da_mata
	])
	if desfecho == "recuo_tatico":
		linhas.append("")
		linhas.append("[i]O progresso no mapa foi preservado, mas patrulhas inimigas reforçaram a área enquanto você retorna à Aldeia.[/i]")

	lbl_detalhes.text = "\n".join(linhas)


func _on_aldeia_pressed() -> void:
	var cond_fim: String = NarrativaDB.verificar_condicao_fim_campanha()
	if cond_fim != "":
		CampaignState.desfecho_campanha = cond_fim
		get_tree().change_scene_to_file("res://scenes/ui/tela_desfecho_campanha.tscn")
	else:
		get_tree().change_scene_to_file("res://scenes/aldeia/aldeia.tscn")
