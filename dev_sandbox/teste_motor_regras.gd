extends Control

var guerreiro_demo: Dictionary = {
	"id": "g1",
	"nome": "Kauã",
	"classe": "lanceiro",
	"nivel": 1,
	"xp": 0,
	"espirito": "",
	"vivo": true,
	"hp": 125,
	"hp_max": 125,
	"estresse": 15,
	"fadiga": 0,
	"ferimento": "saudavel",
	"dias_recuperacao": 0,
	"hemorragia": false,
	"traumas": [],
	"cicatrizes": [],
	"oculto": true
}

var chovendo: bool = false
var _pos_demo_guerreiro: Vector2 = Vector2(90.0, 95.0)
var _dir_demo: float = 1.0

@onready var lbl_ficha: RichTextLabel = $RootMargin/VBox/Split/ColEsq/PainelFicha/VBox/LblFicha
@onready var rtl_log: RichTextLabel = $RootMargin/VBox/Split/ColDir/PainelLog/VBox/RtlLog
@onready var opt_classe: OptionButton = $RootMargin/VBox/Split/ColEsq/PainelAcoes/VBox/RowClasse/OptClasse
@onready var opt_postura: OptionButton = $RootMargin/VBox/Split/ColEsq/PainelAcoes/VBox/RowPostura/OptPostura
@onready var chk_chuva: CheckButton = $RootMargin/VBox/Split/ColEsq/PainelAcoes/VBox/ChkChuva
@onready var demo_area: Control = $RootMargin/VBox/Split/ColDir/PainelCamadas/VBox/DemoCamadas
@onready var demo_guerreiro: Node2D = $RootMargin/VBox/Split/ColDir/PainelCamadas/VBox/DemoCamadas/GuerreiroDemo
@onready var demo_copa: Node2D = $RootMargin/VBox/Split/ColDir/PainelCamadas/VBox/DemoCamadas/CopaArvoreDemo


func _ready() -> void:
	for cls: String in ["lanceiro", "arqueiro", "curandeiro", "paje", "batedor"]:
		opt_classe.add_item(cls)
	for post: String in ["AGRESSIVO", "DEFENSIVO", "FURTIVO_SEGURAR_FOGO", "FOCO_DE_FOGO"]:
		opt_postura.add_item(post)

	opt_classe.item_selected.connect(_on_trocar_classe)
	opt_postura.item_selected.connect(_on_trocar_postura)
	chk_chuva.toggled.connect(func(v: bool) -> void:
		chovendo = v
		_log("Clima alterado: " + ("CHUVA (35% falha de pólvora)" if v else "TEMPO SECO"))
	)

	$RootMargin/VBox/Split/ColEsq/PainelAcoes/VBox/GridTestes/BtnAtacarDistancia.pressed.connect(_testar_ataque_distancia)
	$RootMargin/VBox/Split/ColEsq/PainelAcoes/VBox/GridTestes/BtnArcabuzInimigo.pressed.connect(_testar_tiro_arcabuz)
	$RootMargin/VBox/Split/ColEsq/PainelAcoes/VBox/GridTestes/BtnDividirGrupo.pressed.connect(_testar_divisao_grupo)
	$RootMargin/VBox/Split/ColEsq/PainelAcoes/VBox/GridTestes/BtnGanharXP.pressed.connect(_testar_xp_espirito)
	$RootMargin/VBox/Split/ColEsq/PainelAcoes/VBox/GridTestes/BtnMochila.pressed.connect(_testar_mochila)
	$RootMargin/VBox/Split/ColEsq/PainelAcoes/VBox/GridTestes/BtnEstresseTrauma.pressed.connect(_testar_estresse_cicatriz)
	$RootMargin/VBox/Split/ColEsq/PainelAcoes/VBox/GridTestes/BtnDiaDescanso.pressed.connect(_testar_descanso_aldeia)
	$RootMargin/VBox/Split/ColEsq/PainelAcoes/VBox/GridTestes/BtnIAFogoCruzado.pressed.connect(_testar_ia_fogo_cruzado)

	CamadasYSortCopa.anexar_marcador_silhueta(demo_guerreiro, Color(0.28, 0.96, 0.65, 0.95))
	EstadoGuerreiro.garantir_campos_clinicos(guerreiro_demo)
	_atualizar_ficha()
	_log("Motor Completo de Regras (ZIP 9) carregado! Teste cada botão à esquerda.")


func _process(delta: float) -> void:
	# Mini-simulacao visual do Y-Sort + Fade de Copa da Arvore
	_pos_demo_guerreiro.x += _dir_demo * 90.0 * delta
	if _pos_demo_guerreiro.x > 360.0:
		_dir_demo = -1.0
	elif _pos_demo_guerreiro.x < 70.0:
		_dir_demo = 1.0
	demo_guerreiro.position = _pos_demo_guerreiro
	var lista_copas: Array[Node2D] = [demo_copa]
	var lista_pos: Array[Vector2] = [demo_guerreiro.global_position]
	CamadasYSortCopa.atualizar_fade_copas(lista_copas, lista_pos, delta)


func _on_trocar_classe(idx: int) -> void:
	guerreiro_demo["classe"] = opt_classe.get_item_text(idx)
	_atualizar_ficha()
	_log("Classe trocada para: " + String(guerreiro_demo["classe"]).to_upper())


func _on_trocar_postura(idx: int) -> void:
	var p: String = opt_postura.get_item_text(idx)
	TaticaEsquadrao.definir_postura(p, "TODOS")
	var cfg: Dictionary = TaticaEsquadrao.obter_config_postura(p)
	_log("Postura ativa: %s — %s" % [String(cfg.get("nome", p)), String(cfg.get("desc", ""))])
	_atualizar_ficha()


func _testar_ataque_distancia() -> void:
	var stats: Dictionary = ProgressaoManager.calcular_atributos_totais(guerreiro_demo)
	var arma_dist: String = String(stats.get("arma_distancia", "azagaia_arremesso"))
	var alvo: Dictionary = {"nome": "Couraceiro", "tipo_id": "couraceiro", "faccao": "portugueses", "armadura": 35}
	var ctx: Dictionary = {
		"chovendo": chovendo,
		"emboscada": bool(guerreiro_demo.get("oculto", false)),
		"foco_de_fogo": TaticaEsquadrao.postura_grupo_a == "FOCO_DE_FOGO",
		"perfuracao_extra": LoadoutManager.obter_bonus_passivo_perfuracao()
	}
	var res: Dictionary = CombateRegras.calcular_ataque(stats, alvo, arma_dist, ctx)
	_log("[DISTÂNCIA %s] %s" % [String(guerreiro_demo["classe"]).to_upper(), String(res.get("resumo", ""))])


func _testar_tiro_arcabuz() -> void:
	var stats: Dictionary = ProgressaoManager.calcular_atributos_totais(guerreiro_demo)
	var atacante: Dictionary = {"nome": "Arcabuzeiro", "tipo_id": "arcabuzeiro", "faccao": "portugueses"}
	var res: Dictionary = CombateRegras.calcular_ataque(atacante, stats, "arcabuz_polvora", {"chovendo": chovendo})
	_log("[ARCABUZ INIMIGO] " + String(res.get("resumo", "")))
	if int(res.get("estresse_gerado", 0)) > 0:
		var est: Dictionary = EstadoGuerreiro.aplicar_desequilibrio(guerreiro_demo, int(res["estresse_gerado"]), "tiro")
		_log("  -> Desequilíbrio Espiritual agora em %d/100 (%s)" % [int(est["estresse_atual"]), String((est["faixa"] as Dictionary).get("nome", ""))])
	_atualizar_ficha()


func _testar_divisao_grupo() -> void:
	var ids: Array[String] = ["g1", "g2", "g3", "g4"]
	TaticaEsquadrao.dividir_esquadrao_meio_a_meio(ids)
	TaticaEsquadrao.definir_postura("AGRESSIVO", "A")
	TaticaEsquadrao.definir_postura("FURTIVO_SEGURAR_FOGO", "B")
	TaticaEsquadrao.mover_guerreiro_esquadrao_campanha("g3", "B")
	TaticaEsquadrao.mover_guerreiro_esquadrao_campanha("g4", "B")
	_log("[DIVISÃO] Missão em Subgrupos A (Agressivo: g1,g2) + B (Furtivo: g3,g4). Campanha dividida em Esquadrão A e B!")
	_atualizar_ficha()


func _testar_xp_espirito() -> void:
	var r: Dictionary = ProgressaoManager.conceder_xp(guerreiro_demo, 140)
	_log("[XP] +%d XP (Total: %d, Nível %d)" % [int(r["xp_ganho"]), int(r["xp_total"]), int(r["nivel_atual"])])
	if bool(r["precisa_ritual_espirito"]):
		ProgressaoManager.vincular_espirito_guia(guerreiro_demo, "onca_pintada", true)
		_log("  -> Ritual na Oca do Pajé: vínculo selado com Espírito-Guia ONÇA-PINTADA!")
	_atualizar_ficha()


func _testar_mochila() -> void:
	var esq: Array[Dictionary] = [guerreiro_demo]
	var max_s: int = LoadoutManager.calcular_slots_max(esq)
	LoadoutManager.limpar_mochila()
	LoadoutManager.adicionar_item_mochila("cataplasmas", 2, max_s)
	LoadoutManager.adicionar_item_mochila("ervas_rituais", 2, max_s)
	LoadoutManager.adicionar_item_mochila("dardos_curare", 2, max_s)
	LoadoutManager.adicionar_item_mochila("pontas_aco", 1, max_s)
	var ef: Dictionary = LoadoutManager.consumir_item_em_combate("cataplasmas", max_s)
	_log("[MOCHILA] Slots %d/%d. Usou Cataplasma -> %s" % [LoadoutManager.calcular_slots_usados(), max_s, str(ef)])
	_atualizar_ficha()


func _testar_estresse_cicatriz() -> void:
	var est: Dictionary = EstadoGuerreiro.aplicar_desequilibrio(guerreiro_demo, 45, "folclore")
	var pos: Dictionary = EstadoGuerreiro.avaliar_ferimento_e_cicatriz_pos_missao(guerreiro_demo, 22, 125)
	_log("[ESTADOS] Estresse=%d | Ferimento=%s (%d dias) | Fadiga=%d" % [
		int(est["estresse_atual"]), String(pos["ferimento"]), int(pos["dias_recuperacao"]), int(pos["fadiga_atual"])
	])
	if not (est["novo_trauma"] as Dictionary).is_empty():
		_log("  -> TRAUMA ADQUIRIDO: " + String((est["novo_trauma"] as Dictionary).get("nome", "")))
	if not (pos["cicatriz"] as Dictionary).is_empty():
		_log("  -> CICATRIZ PERMANENTE: " + String((pos["cicatriz"] as Dictionary).get("nome", "")))
	_atualizar_ficha()


func _testar_descanso_aldeia() -> void:
	EstadoGuerreiro.processar_dia_descanso_aldeia(guerreiro_demo, true, true)
	var tr_rem: String = EstadoGuerreiro.purificar_trauma_oca_paje(guerreiro_demo)
	_log("[ALDEIA] +1 Dia de descanso (Casa de Ervas + Oca do Pajé)." + (" Trauma purificado: " + tr_rem if tr_rem != "" else ""))
	_atualizar_ficha()


func _testar_ia_fogo_cruzado() -> void:
	var arcabuz_en: Dictionary = {"id": "p1", "nome": "Arcabuzeiro", "tipo_id": "arcabuzeiro", "faccao": "portugueses", "moral": 80.0, "recarga_restante": 0.0}
	var alvos: Array[Dictionary] = [
		{"id": "f1", "nome": "Boitatá", "tipo_id": "boitata", "faccao": "folclore", "vivo": true, "oculto": false, "distancia": 190.0},
		{"id": "g1", "nome": "Kauã", "tipo_id": "lanceiro", "faccao": "esquadrao", "vivo": true, "oculto": true, "distancia": 150.0}
	]
	var dec_en: Dictionary = IATaticaInimigo.decidir_acao(arcabuz_en, alvos, [], {})
	var dec_ind: Dictionary = IAGuerreiro.decidir_acao(guerreiro_demo, [guerreiro_demo], [
		{"id": "p1", "nome": "Arcabuzeiro", "tipo_id": "arcabuzeiro", "faccao": "portugueses", "vivo": true, "distancia": 210.0}
	], {"postura": TaticaEsquadrao.postura_grupo_a})
	_log("[IA INIMIGA] " + String(dec_en.get("motivo", "")))
	_log("[IA ÍNDIO] " + String(dec_ind.get("motivo", "")))


func _atualizar_ficha() -> void:
	var stats: Dictionary = ProgressaoManager.calcular_atributos_totais(guerreiro_demo)
	var faixa_est: Dictionary = EstadoGuerreiro.obter_faixa_desequilibrio(int(guerreiro_demo["estresse"]))
	var faixa_fad: Dictionary = EstadoGuerreiro.obter_faixa_fadiga(int(guerreiro_demo["fadiga"]))
	lbl_ficha.text = "[b]%s[/b] — Classe: %s (Nível %d | XP: %d)
Espírito-Guia: %s
Armas: %s (Melee) / [b]%s (Distância)[/b]
HP Máx: %d | Armadura: %d | Vel: %.0f | Perfuração: +%d%%
Estresse: %d/100 (%s) | Fadiga: %d/100 (%s)
Ferimento: %s (%d dias) | Traumas: %s | Cicatrizes: %s
Postura Atual: %s | Modo Grupo: %s" % [
		String(guerreiro_demo["nome"]),
		String(guerreiro_demo["classe"]).to_upper(),
		int(guerreiro_demo["nivel"]),
		int(guerreiro_demo["xp"]),
		String(guerreiro_demo["espirito"]) if String(guerreiro_demo["espirito"]) != "" else "Sem vínculo (Nível 2)",
		String(stats["arma_melee"]),
		String(stats["arma_distancia"]),
		int(stats["hp_max"]),
		int(stats["armadura"]),
		float(stats["velocidade"]),
		int(float(stats["perfuracao_bonus"]) * 100.0),
		int(guerreiro_demo["estresse"]),
		String(faixa_est.get("nome", "Calmo")),
		int(guerreiro_demo["fadiga"]),
		String(faixa_fad.get("nome", "Descansado")),
		String(guerreiro_demo["ferimento"]),
		int(guerreiro_demo["dias_recuperacao"]),
		str(guerreiro_demo["traumas"]),
		str(guerreiro_demo["cicatrizes"]),
		TaticaEsquadrao.postura_grupo_a,
		TaticaEsquadrao.modo_controle
	]


func _log(msg: String) -> void:
	rtl_log.append_text("• " + msg + "
")
