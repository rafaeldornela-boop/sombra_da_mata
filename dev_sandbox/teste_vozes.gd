extends Control

@onready var grid: GridContainer = $Panel/Margin/VBox/Scroll/GridBtns
@onready var lbl_info: Label = $Panel/Margin/VBox/LblInfo


func _ready() -> void:
	var botoes: Array[Array] = [
		["Kauã (Lanceiro) — Ataque", "lanceiro", "ataque"],
		["Kauã (Lanceiro) — Pânico", "lanceiro", "panico"],
		["Jaci (Arqueiro) — Fogo Cruzado", "arqueiro", "fogo_cruzado"],
		["Jaci (Arqueiro) — Emboscada", "arqueiro", "emboscada"],
		["Iara (Curandeira) — Curar", "curandeiro", "curar"],
		["Iara (Curandeira) — Tocaia", "curandeiro", "tocaia"],
		["Pajé Aruã — Calmaria", "paje", "calmaria"],
		["Pajé Aruã — Revelar Ilusão", "paje", "revelar"],
		["Raoni (Batedor) — Cães!", "batedor", "alerta_cao"],
		["Soldado PT-PT — Pólvora Úmida!", "soldado_portugues", "falha_polvora"],
		["Soldado PT-PT — Fogo Arcabuz!", "soldado_portugues", "disparo"],
		["Capitão-do-Mato PT-PT — Soltem Cães!", "capitao_mato", "caes"],
	]
	for item: Array in botoes:
		var btn: Button = Button.new()
		btn.text = String(item[0])
		btn.custom_minimum_size = Vector2(280, 42)
		var pid: String = String(item[1])
		var ev: String = String(item[2])
		btn.pressed.connect(func() -> void:
			var txt: String = VoiceManager.falar_combate(pid, ev, 2)
			lbl_info.text = "Fala disparada: " + txt
		)
		grid.add_child(btn)
