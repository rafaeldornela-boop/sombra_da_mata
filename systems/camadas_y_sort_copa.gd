extends Node
class_name CamadasYSortCopa

## Equalizador oficial de profundidade 2D para Sombra da Mata (Godot 4.3+):
## Garante que o esquadrao NUNCA fique perdido atras das copas das arvores.
##
## Hierarquia padrao de Z-Index:
##   -10 : Chao (TileMapLayer)
##    -5 : Sombras, Ondas Sonoras, Rasteiras de Mata Densa
##     0 : Entidades, Inimigos e Troncos/Obstaculos (dentro de no com y_sort_enabled = true)
##   +10 : Copas Altas de Arvores (com transparencia automatica ao passar por tras)
##   +15 : Marcadores/Silhuetas taticas do Esquadrao (sempre visiveis mesmo sob copas)
##   +20 : Projeteis, VFX e Numeros de Dano Flutuante

const Z_CHAO: int = -10
const Z_SOLO_DECOR: int = -5
const Z_ENTIDADES_YSORT: int = 0
const Z_COPA_ALTA: int = 10
const Z_SILHUETA_ESQUADRAO: int = 15
const Z_VFX: int = 20

const ALPHA_COPA_NORMAL: float = 1.0
const ALPHA_COPA_ATRAS: float = 0.34
const RAIO_FADE_COPA_PX: float = 135.0


static func equalizar_arvore_mapa(mapa_root: Node2D) -> void:
	if mapa_root == null:
		return

	# 1. Chao sempre no fundo
	var chao: Node = mapa_root.get_node_or_null("NavigationRegion2D/Chao")
	if chao is CanvasItem:
		(chao as CanvasItem).z_index = Z_CHAO

	# 2. Mata Densa rasteira abaixo das copas, mas visivel com semi-transparencia
	var mata: Node = mapa_root.get_node_or_null("ZonasMataDensa")
	if mata is CanvasItem:
		(mata as CanvasItem).z_index = Z_SOLO_DECOR

	# 3. Ativa Y-Sort no mapa e nos grupos de entidades/obstaculos
	mapa_root.y_sort_enabled = true
	for nome_grupo: String in ["Obstaculos", "Objetivos", "Inimigos", "InimigosInstanciados", "Esquadrao"]:
		var no: Node = mapa_root.get_node_or_null(nome_grupo)
		if no is Node2D:
			var n2d: Node2D = no as Node2D
			n2d.y_sort_enabled = true
			n2d.z_index = Z_ENTIDADES_YSORT


static func atualizar_fade_copas(copas: Array[Node2D], posicoes_guerreiros: Array[Vector2], delta: float) -> void:
	for copa: Node2D in copas:
		if not is_instance_valid(copa):
			continue
		copa.z_index = Z_COPA_ALTA
		var guerreiro_atras: bool = false
		for pos_g: Vector2 in posicoes_guerreiros:
			if pos_g.distance_to(copa.global_position) <= RAIO_FADE_COPA_PX:
				guerreiro_atras = true
				break
		var alpha_alvo: float = ALPHA_COPA_ATRAS if guerreiro_atras else ALPHA_COPA_NORMAL
		copa.modulate.a = lerpf(copa.modulate.a, alpha_alvo, clampf(delta * 9.0, 0.0, 1.0))


static func anexar_marcador_silhueta(guerreiro_node: Node2D, cor_classe: Color = Color(0.32, 0.96, 0.64, 0.85)) -> Node2D:
	if guerreiro_node.has_node("MarcadorSilhuetaTatica"):
		return guerreiro_node.get_node("MarcadorSilhuetaTatica") as Node2D

	var marcador: Node2D = Node2D.new()
	marcador.name = "MarcadorSilhuetaTatica"
	marcador.z_index = Z_SILHUETA_ESQUADRAO

	var anel: Line2D = Line2D.new()
	anel.width = 1.4
	anel.default_color = Color(cor_classe.r, cor_classe.g, cor_classe.b, 0.35)
	anel.closed = true
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in range(16):
		var ang: float = float(i) * TAU / 16.0
		pts.append(Vector2(cos(ang) * 20.0, sin(ang) * 12.0 + 14.0))
	anel.points = pts
	marcador.add_child(anel)

	guerreiro_node.add_child(marcador)
	return marcador
