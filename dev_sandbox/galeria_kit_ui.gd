extends Control

@onready var top_bar: PanelContainer = $VBox/TopBar
@onready var barra_avanco: ProgressBar = $VBox/Conteudo/ColDir/PainelBarras/VBox/BarraAvanco
@onready var barra_furia: ProgressBar = $VBox/Conteudo/ColDir/PainelBarras/VBox/BarraFuria
@onready var grid_icones: GridContainer = $VBox/Conteudo/ColEsq/PainelIcones/VBox/GridIcones
@onready var retratos_row: HBoxContainer = $VBox/Conteudo/ColDir/PainelRetratos/VBox/RetratosRow
@onready var btn_ver_menu: Button = $VBox/TopBar/HBox/BtnMenu
@onready var btn_ver_aldeia: Button = $VBox/TopBar/HBox/BtnAldeia


func _ready() -> void:
	UIThemeManager.aplicar_tema(self)
	UIThemeManager.aplicar_estilo_topbar(top_bar)
	UIThemeManager.aplicar_cor_barra(barra_avanco, Color(0.84, 0.28, 0.22, 1.0))
	UIThemeManager.aplicar_cor_barra(barra_furia, Color(0.24, 0.78, 0.68, 1.0))

	btn_ver_menu.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/menu/menu_principal.tscn"))
	btn_ver_aldeia.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/aldeia/aldeia.tscn"))

	var chaves: Array = UIThemeManager.ICONES_MAP.keys()
	for k_var: Variant in chaves:
		var k: String = String(k_var)
		var slot: VBoxContainer = VBoxContainer.new()
		slot.alignment = BoxContainer.ALIGNMENT_CENTER
		var tr: TextureRect = TextureRect.new()
		tr.custom_minimum_size = Vector2(56, 56)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture = UIThemeManager.obter_icone(k)
		slot.add_child(tr)
		var lb: Label = Label.new()
		lb.text = k.replace("_", " ")
		lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lb.add_theme_font_size_override("font_size", 11)
		slot.add_child(lb)
		grid_icones.add_child(slot)

	for ic_k: String in ["terreiro_treino", "oficina_guerrilha", "casa_ervas", "oca_paje"]:
		retratos_row.add_child(UIThemeManager.criar_moldura_retrato(UIThemeManager.obter_icone(ic_k), 84.0))
