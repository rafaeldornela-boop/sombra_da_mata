extends Control

var ids_selecionados: Array[String] = []
var selecao_pendente: Dictionary = {}

@onready var lbl_missao_titulo: Label = $Margin/VBox/Header/VBox/LblMissaoTitulo
@onready var lbl_missao_meta: Label = $Margin/VBox/Header/VBox/LblMissaoMeta
@onready var lbl_contador: Label = $Margin/VBox/Body/ColEsquadrao/VBox/LblContador
@onready var lista_guerreiros: VBoxContainer = $Margin/VBox/Body/ColEsquadrao/VBox/Scroll/ListaGuerreiros
@onready var lbl_equip_titulo: Label = $Margin/VBox/Body/ColEquip/VBox/LblEquipTitulo
@onready var lista_consumiveis: VBoxContainer = $Margin/VBox/Body/ColEquip/VBox/Scroll/ListaConsumiveis
@onready var lbl_aviso: Label = $Margin/VBox/Footer/LblAviso
@onready var btn_voltar: Button = $Margin/VBox/Footer/BtnVoltar
@onready var btn_lancar: Button = $Margin/VBox/Footer/BtnLancar


func _ready() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	UIThemeManager.aplicar_tema(self)
	UIThemeManager.aplicar_fonte_titulo(lbl_missao_titulo, 22)
	UIThemeManager.aplicar_fonte_titulo(lbl_contador, 17)
	UIThemeManager.aplicar_fonte_titulo(lbl_equip_titulo, 17)
	UIThemeManager.aplicar_estilo_botao_destaque(btn_lancar)
	LoadoutManager.limpar_mochila()

	btn_voltar.pressed.connect(_on_voltar_pressed)
	btn_lancar.pressed.connect(_on_lancar_pressed)
	_preencher_cabecalho()
	_selecionar_esquadrao_padrao()
	_construir_lista_guerreiros()
	_construir_lista_consumiveis()
	_atualizar_status_botao()


func _preencher_cabecalho() -> void:
	var m: Dictionary = MissionBridge.missao_atual
	var titulo: String = String(m.get("titulo", "Travessia Tática na Mata"))
	var bioma: String = String(m.get("bioma", "mata_densa"))
	var clima: String = String(m.get("clima", CampaignState.estacao_atual))
	var mission_id: String = MissionBridge.missao_atual_id if MissionBridge.missao_atual_id != "" else String(m.get("id", "m01_sabotagem_polvora"))
	var prog: Dictionary = CampaignState.obter_progresso_missao(mission_id)
	var reforco: int = int(prog.get("nivel_reforco", 0))
	var mapa_alvo: String = MissionBridge.resolver_cena_mapa(mission_id, bioma, String(m.get("cena_tatica", "")))

	lbl_missao_titulo.text = "PREPARAÇÃO DA TRAVESSIA — %s" % titulo.to_upper()
	var clima_txt: String = "Chuva (Pólvora falha +35%)" if clima == "chuva" else "Seca (Visibilidade alta)"
	var pers_txt: String = " | Persistência: Reforço Inimigo +%d" % reforco if reforco > 0 else " | Primeira Travessia"
	lbl_missao_meta.text = "Bioma: %s  |  Clima: %s%s  |  Mapa: %s" % [bioma, clima_txt, pers_txt, mapa_alvo.get_file()]


func _selecionar_esquadrao_padrao() -> void:
	ids_selecionados.clear()
	var vivos: Array[Dictionary] = CampaignState.obter_guerreiros_vivos()
	var esq_ativo: String = CampaignState.esquadrao_ativo_campanha
	for g: Dictionary in vivos:
		if ids_selecionados.size() >= CampaignState.limite_esquadrao:
			break
		if bool(g.get("ativo_esquadrao", false)) or String(g.get("esquadrao_campanha", "A")) == esq_ativo:
			ids_selecionados.append(String(g["id"]))
	if ids_selecionados.is_empty():
		for g: Dictionary in vivos:
			if ids_selecionados.size() >= CampaignState.limite_esquadrao:
				break
			ids_selecionados.append(String(g["id"]))


func _obter_esquadrao_selecionado_dicts() -> Array[Dictionary]:
	var res: Array[Dictionary] = []
	for gid: String in ids_selecionados:
		var g: Dictionary = CampaignState.obter_guerreiro_por_id(gid)
		if not g.is_empty():
			res.append(g)
	return res


func _construir_lista_guerreiros() -> void:
	for c: Node in lista_guerreiros.get_children():
		c.queue_free()

	var vivos: Array[Dictionary] = CampaignState.obter_guerreiros_vivos()
	for g: Dictionary in vivos:
		CampaignState.sincronizar_guerreiro(g)
		var gid: String = String(g["id"])
		var card: PanelContainer = PanelContainer.new()
		card.add_theme_stylebox_override("panel", UIThemeManager.criar_card_interno())
		lista_guerreiros.add_child(card)

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var chk: CheckBox = CheckBox.new()
		chk.button_pressed = ids_selecionados.has(gid)
		chk.toggled.connect(_on_guerreiro_toggled.bind(gid, chk))
		row.add_child(chk)

		var retrato_path: String = String(g.get("retrato", ""))
		var ret_tex: Texture2D = load(retrato_path) as Texture2D if ResourceLoader.exists(retrato_path) else null
		row.add_child(UIThemeManager.criar_moldura_retrato(ret_tex, 76.0))

		var stats: Dictionary = ProgressaoManager.calcular_atributos_totais(g)
		var arma_m: Dictionary = CombateRegras.obter_arma(String(stats.get("arma_melee", "")))
		var arma_d: Dictionary = CombateRegras.obter_arma(String(stats.get("arma_distancia", "")))
		var faixa_est: Dictionary = EstadoGuerreiro.obter_faixa_desequilibrio(int(g.get("estresse", 0)))
		var faixa_fad: Dictionary = EstadoGuerreiro.obter_faixa_fadiga(int(g.get("fadiga", 0)))
		var tr_arr: Array = g.get("traumas", []) as Array
		var cic_arr: Array = g.get("cicatrizes", []) as Array

		var info: Label = Label.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var extras: PackedStringArray = PackedStringArray()
		if String(g.get("ferimento", "saudavel")) != "saudavel":
			extras.append("Ferido(%s, %dd)" % [String(g.get("ferimento", "")), int(g.get("dias_recuperacao", 0))])
		if not tr_arr.is_empty():
			extras.append("Traumas: " + ", ".join(tr_arr))
		if not cic_arr.is_empty():
			extras.append("Cicatrizes: " + ", ".join(cic_arr))
		var extra_linha: String = ("\n" + " | ".join(extras)) if not extras.is_empty() else ""

		info.text = "%s (%s · Nv.%d · %d XP)  [%s]\nVitalidade %d/%d | Abalo Espiritual %d%% (%s) | Cansaço %d%% (%s)\nArmas: %s + %s%s" % [
			String(g["nome"]),
			UIThemeManager.nome_classe(String(g["classe"])),
			int(g.get("nivel", 1)),
			int(g.get("xp", 0)),
			UIThemeManager.nome_bando(String(g.get("esquadrao_campanha", "A"))),
			int(g.get("hp", 100)),
			int(g.get("hp_max", 100)),
			int(g.get("estresse", 0)),
			String(faixa_est.get("nome", "Calmo")),
			int(g.get("fadiga", 0)),
			String(faixa_fad.get("nome", "Descansado")),
			String(arma_m.get("nome", "Lança")),
			String(arma_d.get("nome", "Arco")),
			extra_linha
		]
		row.add_child(info)

		var esp_col: VBoxContainer = VBoxContainer.new()
		esp_col.alignment = BoxContainer.ALIGNMENT_CENTER
		esp_col.custom_minimum_size = Vector2(215, 0)
		var esp_atual: String = String(g.get("espirito", ""))
		if esp_atual != "" and ProgressaoManager.espiritos.has(esp_atual):
			var e_def: Dictionary = ProgressaoManager.espiritos[esp_atual] as Dictionary
			var ic_esp: TextureRect = TextureRect.new()
			ic_esp.custom_minimum_size = Vector2(32, 32)
			ic_esp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic_esp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ic_esp.texture = IconesTaticos.obter("esp_" + esp_atual)
			esp_col.add_child(ic_esp)

			var lbl_esp_nome: Label = Label.new()
			lbl_esp_nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lbl_esp_nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lbl_esp_nome.text = String(e_def.get("nome", esp_atual))
			lbl_esp_nome.add_theme_color_override("font_color", Color(0.95, 0.86, 0.56, 1.0))
			esp_col.add_child(lbl_esp_nome)

			var lbl_esp_foco: Label = Label.new()
			lbl_esp_foco.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lbl_esp_foco.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lbl_esp_foco.add_theme_font_size_override("font_size", 11)
			lbl_esp_foco.add_theme_color_override("font_color", Color(0.76, 0.80, 0.74, 0.90))
			lbl_esp_foco.text = String(e_def.get("foco", ""))
			esp_col.add_child(lbl_esp_foco)
		else:
			var lbl_sem_esp: Label = Label.new()
			lbl_sem_esp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lbl_sem_esp.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lbl_sem_esp.add_theme_font_size_override("font_size", 12)
			lbl_sem_esp.add_theme_color_override("font_color", Color(0.68, 0.68, 0.62, 0.82))
			lbl_sem_esp.text = "Sem vínculo — consagre na Oca do Pajé"
			esp_col.add_child(lbl_sem_esp)
		row.add_child(esp_col)

	UIThemeManager.conectar_sons_recursivo(lista_guerreiros)


func _construir_lista_consumiveis() -> void:
	for c: Node in lista_consumiveis.get_children():
		c.queue_free()

	var slots_max: int = LoadoutManager.calcular_slots_max(_obter_esquadrao_selecionado_dicts())
	var slots_usados: int = LoadoutManager.calcular_slots_dicionario(selecao_pendente)
	lbl_equip_titulo.text = "Aió (Bornal) da Travessia (%d / %d slots)" % [slots_usados, slots_max]

	var chaves: Array = LoadoutManager.catalogo_itens.keys()
	chaves.sort()
	for k_var: Variant in chaves:
		var item_id: String = String(k_var)
		var info: Dictionary = LoadoutManager.catalogo_itens[item_id] as Dictionary
		var estoque: int = int(CampaignState.inventario.get(item_id, 0))
		var escolhido: int = int(selecao_pendente.get(item_id, 0))
		var peso: int = int(info.get("peso_slots", 1))
		var max_p: int = int(info.get("max_pilha", 4))

		var card: PanelContainer = PanelContainer.new()
		card.add_theme_stylebox_override("panel", UIThemeManager.criar_card_interno())
		lista_consumiveis.add_child(card)

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		card.add_child(row)

		var ic: TextureRect = TextureRect.new()
		ic.custom_minimum_size = Vector2(38, 38)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture = IconesTaticos.obter(item_id)
		row.add_child(ic)

		var lbl: Label = Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.text = "%s (%d slot%s | Estoque: %d)\n%s" % [
			String(info.get("nome", item_id)),
			peso,
			"s" if peso > 1 else "",
			estoque,
			String(info.get("desc", ""))
		]
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(lbl)

		var btn_menos: Button = Button.new()
		btn_menos.text = "-"
		btn_menos.custom_minimum_size = Vector2(36, 36)
		btn_menos.disabled = escolhido <= 0
		btn_menos.pressed.connect(_ajustar_consumivel.bind(item_id, -1))
		row.add_child(btn_menos)

		var lbl_qtd: Label = Label.new()
		lbl_qtd.text = "%d/%d" % [escolhido, mini(estoque, max_p)]
		lbl_qtd.custom_minimum_size = Vector2(44, 0)
		lbl_qtd.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row.add_child(lbl_qtd)

		var btn_mais: Button = Button.new()
		btn_mais.text = "+"
		btn_mais.custom_minimum_size = Vector2(36, 36)
		btn_mais.disabled = (escolhido >= estoque) or (escolhido >= max_p) or (slots_usados + peso > slots_max)
		btn_mais.pressed.connect(_ajustar_consumivel.bind(item_id, 1))
		row.add_child(btn_mais)

	UIThemeManager.conectar_sons_recursivo(lista_consumiveis)


func _ajustar_consumivel(item_id: String, delta: int) -> void:
	var slots_max: int = LoadoutManager.calcular_slots_max(_obter_esquadrao_selecionado_dicts())
	var atual: int = int(selecao_pendente.get(item_id, 0))
	var proximo: int = maxi(0, atual + delta)
	var candidato: Dictionary = selecao_pendente.duplicate(true)
	if proximo == 0:
		candidato.erase(item_id)
	else:
		candidato[item_id] = proximo

	if delta > 0:
		var estoque: int = int(CampaignState.inventario.get(item_id, 0))
		if proximo > estoque:
			lbl_aviso.text = "Estoque insuficiente na Aldeia para este item."
			return
		var val: Dictionary = LoadoutManager.validar_lote_mochila(candidato, slots_max)
		if not bool(val.get("ok", false)):
			lbl_aviso.text = String(val.get("motivo", "Capacidade do Aió excedida."))
			return

	selecao_pendente = candidato
	_atualizar_status_botao()
	_construir_lista_consumiveis()


func _on_guerreiro_toggled(ativado: bool, gid: String, chk: CheckBox) -> void:
	if ativado:
		if ids_selecionados.size() >= CampaignState.limite_esquadrao:
			chk.set_pressed_no_signal(false)
			lbl_aviso.text = "Limite atual do Bando: %d guerreiros." % CampaignState.limite_esquadrao
			return
		if not ids_selecionados.has(gid):
			ids_selecionados.append(gid)
	else:
		ids_selecionados.erase(gid)
	_atualizar_status_botao()
	_construir_lista_consumiveis()


func _atualizar_status_botao() -> void:
	lbl_contador.text = "Bando Selecionado (%d / %d)" % [ids_selecionados.size(), CampaignState.limite_esquadrao]
	if ids_selecionados.is_empty():
		btn_lancar.disabled = true
		lbl_aviso.text = "Selecione ao menos 1 guerreiro para iniciar a Travessia."
		return
	var tx_val: Dictionary = MissionBridge.validar_transacao_inventario(ids_selecionados, selecao_pendente)
	if not bool(tx_val.get("ok", false)):
		btn_lancar.disabled = true
		lbl_aviso.text = String(tx_val.get("motivo", "Ajuste os itens do Aió (Bornal) antes de partir."))
		return
	btn_lancar.disabled = false
	lbl_aviso.text = ""


func _on_voltar_pressed() -> void:
	selecao_pendente.clear()
	LoadoutManager.limpar_mochila()
	if ResourceLoader.exists(MissionBridge.GEOSCAPE_SCENE_PATH):
		get_tree().change_scene_to_file(MissionBridge.GEOSCAPE_SCENE_PATH)
	else:
		MissionBridge.retornar_para_aldeia()


func _on_lancar_pressed() -> void:
	var ok: bool = MissionBridge.iniciar_incursao(ids_selecionados, selecao_pendente.duplicate(true))
	if not ok:
		lbl_aviso.text = MissionBridge.ultimo_erro_lancamento if MissionBridge.ultimo_erro_lancamento != "" else "Não foi possível iniciar a Travessia."
