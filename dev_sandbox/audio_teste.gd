extends Control

@onready var grid_musica: GridContainer = $Margem/VBox/GridMusica
@onready var grid_sfx: GridContainer = $Margem/VBox/ScrollSFX/GridSFX
@onready var lbl_status: Label = $Margem/VBox/LblStatus


func _ready() -> void:
	_adicionar_botao(grid_musica, "Menu (Flautas Indigenas)", func() -> void:
		AudioManager.tocar_musica("menu")
		lbl_status.text = "Tocando musica: Menu (Flautas Indigenas)"
	)
	_adicionar_botao(grid_musica, "Combate (Tensao na Mata)", func() -> void:
		AudioManager.tocar_musica("combate")
		lbl_status.text = "Tocando musica: Combate / Tensao"
	)
	_adicionar_botao(grid_musica, "Aldeia (Base Calma)", func() -> void:
		AudioManager.tocar_musica("aldeia")
		lbl_status.text = "Tocando musica: Aldeia"
	)
	_adicionar_botao(grid_musica, "Ambiente: Mata & Passaros", func() -> void:
		AudioManager.tocar_ambiente("mata_noturna")
		lbl_status.text = "Tocando ambiente: Mata Noturna e Passaros"
	)
	_adicionar_botao(grid_musica, "Ambiente: Chuva & Trovoada", func() -> void:
		AudioManager.tocar_ambiente("chuva")
		lbl_status.text = "Tocando ambiente: Chuva na Mata"
	)
	_adicionar_botao(grid_musica, "Parar Musica + Ambiente", func() -> void:
		AudioManager.parar_musica(0.2)
		AudioManager.parar_ambiente()
		lbl_status.text = "Silencio."
	)

	var chaves_sfx: Array = AudioManager.SFX.keys()
	chaves_sfx.sort()
	for chave_var: Variant in chaves_sfx:
		var chave: String = String(chave_var)
		_adicionar_botao(grid_sfx, chave, func() -> void:
			AudioManager.tocar_sfx(chave)
			lbl_status.text = "SFX disparado: " + chave
		)


func _adicionar_botao(container: Control, texto: String, acao: Callable) -> void:
	var btn: Button = Button.new()
	btn.text = texto
	btn.custom_minimum_size = Vector2(210, 40)
	btn.pressed.connect(acao)
	container.add_child(btn)
