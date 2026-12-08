extends Control

const MENU_PATH: String = "res://scenes/menu/menu_principal.tscn"
const ALDEIA_PATH: String = "res://scenes/aldeia/aldeia.tscn"

@export var tipo_desfecho: String = "vitoria" # "vitoria", "derrota_colonial", "derrota_furia", "derrota_elenco"

@onready var lbl_titulo: Label = $Panel/Margin/VBox/LblTitulo
@onready var lbl_subtitulo: Label = $Panel/Margin/VBox/LblSubtitulo
@onready var rtl_epilogo: RichTextLabel = $Panel/Margin/VBox/RtlEpilogo
@onready var btn_nova: Button = $Panel/Margin/VBox/Footer/BtnNovaCampanha
@onready var btn_menu: Button = $Panel/Margin/VBox/Footer/BtnMenu


func _ready() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	var ui_mgr: Node = get_node_or_null("/root/UIThemeManager")
	if ui_mgr != null and ui_mgr.has_method("aplicar_tema"):
		ui_mgr.call("aplicar_tema", self)

	var detectado: String = NarrativaDB.verificar_condicao_fim_campanha()
	if detectado != "":
		tipo_desfecho = detectado
	elif CampaignState.desfecho_campanha != "":
		tipo_desfecho = CampaignState.desfecho_campanha

	btn_nova.pressed.connect(_on_nova_campanha)
	btn_menu.pressed.connect(_on_ir_menu)
	exibir_desfecho(tipo_desfecho)


func exibir_desfecho(desfecho: String) -> void:
	tipo_desfecho = desfecho
	var titulo_txt: String = ""
	var sub_txt: String = ""
	var cor: Color = Color.WHITE
	var texto_narrativo: String = ""

	match desfecho:
		"vitoria":
			titulo_txt = "VITÓRIA — A MATA RESISTE"
			sub_txt = "As caravelas ardem no horizonte e a invasão foi quebrada."
			cor = Color(0.45, 0.95, 0.65, 1.0)
			texto_narrativo = "Quando a última embarcação desapareceu entre fumaça e brasas na foz, o silêncio retornou às copas. As tribos da bacia celebram em torno da Grande Samaúma: a floresta permanece livre e os espíritos-guia descansam em equilíbrio."
		"derrota_colonial":
			titulo_txt = "DERROTA — CERCO COLONIAL COMPLETO"
			sub_txt = "O relógio de Avanço Colonial atingiu 10/10."
			cor = Color(0.95, 0.36, 0.30, 1.0)
			texto_narrativo = "Os fortes de pedra fecharam todos os rios e trilhas da região. Sem suprimentos nem rotas de canoa, a aldeia foi forçada a abandonar as terras ancestrais rumo ao interior profundo."
		"derrota_furia":
			titulo_txt = "DERROTA — A FÚRIA DA MATA CONSUMIU TUDO"
			sub_txt = "O relógio de Fúria da Mata atingiu 10/10."
			cor = Color(0.32, 0.88, 0.86, 1.0)
			texto_narrativo = "A destruição descontrolada corrompeu a floresta inteira. Boitatás, Corpos-Secos e Mapinguaris tomaram cada clareira sem distinguir invasores de defensores."
		_:
			titulo_txt = "DERROTA — SILÊNCIO NA ALDEIA"
			sub_txt = "Todos os guerreiros do esquadrão tombaram em combate."
			cor = Color(0.88, 0.45, 0.35, 1.0)
			texto_narrativo = "A fogueira do conselho arde pela última vez. Sem guerreiros para guiar as canoas sob a neblina, as histórias da resistência ecoam apenas nos cantos antigos."

	lbl_titulo.text = titulo_txt
	lbl_titulo.modulate = cor
	lbl_subtitulo.text = sub_txt

	var stats: String = _montar_estatisticas()
	rtl_epilogo.text = "%s

[b]Resumo da Campanha:[/b]
%s" % [texto_narrativo, stats]


func _montar_estatisticas() -> String:
	var camp: Node = get_node_or_null("/root/CampaignState")
	if camp == null:
		return "• Modo de pré-visualização (CampaignState não carregado nesta cena isolada)."

	var dia: int = int(camp.get("dia_atual"))
	var avanco: int = int(camp.get("avanco_colonial"))
	var furia: int = int(camp.get("furia_da_mata"))
	var concluidas: int = 0
	var raw_c: Variant = camp.get("missoes_concluidas")
	if raw_c is Array:
		concluidas = (raw_c as Array).size()

	var vivos: Array[String] = []
	var caidos: Array[String] = []
	var raw_el: Variant = camp.get("elenco")
	if raw_el is Array:
		for g_var: Variant in (raw_el as Array):
			if g_var is Dictionary:
				var g: Dictionary = g_var as Dictionary
				var rotulo: String = "%s (%s)" % [String(g.get("nome", "?")), String(g.get("classe", "?"))]
				if bool(g.get("vivo", true)):
					vivos.append(rotulo)
				else:
					caidos.append(rotulo)

	return "• Dias sobrevividos: %d  |  Missões concluídas: %d / 15
• Relógios finais: Avanço Colonial %d/10  |  Fúria da Mata %d/10
• Sobreviventes: %s
• Memorial dos Caídos: %s" % [
		dia,
		concluidas,
		avanco,
		furia,
		", ".join(vivos) if not vivos.is_empty() else "Nenhum",
		", ".join(caidos) if not caidos.is_empty() else "Nenhuma baixa!"
	]


func _on_nova_campanha() -> void:
	var camp: Node = get_node_or_null("/root/CampaignState")
	if camp != null:
		if camp.has_method("iniciar_nova_campanha"):
			camp.call("iniciar_nova_campanha")
		if camp.has_method("salvar_campanha"):
			camp.call("salvar_campanha")
	if ResourceLoader.exists(ALDEIA_PATH):
		get_tree().change_scene_to_file(ALDEIA_PATH)


func _on_ir_menu() -> void:
	if ResourceLoader.exists(MENU_PATH):
		get_tree().change_scene_to_file(MENU_PATH)
