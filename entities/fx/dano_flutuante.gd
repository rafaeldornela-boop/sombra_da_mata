extends Node2D
class_name DanoFlutuante

const SCENE_PATH: String = "res://entities/fx/dano_flutuante.tscn"

@export var deslocamento_y: float = -44.0
@export var duracao: float = 0.95

@onready var lbl: Label = $Label


static func criar(pai: Node, pos_mundo: Vector2, texto: String, cor: Color = Color.WHITE) -> void:
	if pai == null:
		return
	var instancia: DanoFlutuante = null
	if ResourceLoader.exists(SCENE_PATH):
		var packed: PackedScene = load(SCENE_PATH) as PackedScene
		if packed != null:
			instancia = packed.instantiate() as DanoFlutuante
	if instancia == null:
		instancia = DanoFlutuante.new()
		var l: Label = Label.new()
		l.name = "Label"
		instancia.add_child(l)
	instancia.global_position = pos_mundo
	pai.add_child(instancia)
	instancia.configurar(texto, cor)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 100


func configurar(texto: String, cor: Color) -> void:
	if lbl == null:
		lbl = get_node_or_null("Label") as Label
	if lbl != null:
		lbl.text = texto
		lbl.modulate = cor

	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "position:y", position.y + deslocamento_y, duracao).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "modulate:a", 0.0, duracao).set_delay(duracao * 0.35)
	tw.chain().tween_callback(queue_free)
