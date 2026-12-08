extends Node

const DIR_HAB: String = "res://assets/sprites/ui/icones_habilidades/"
const DIR_ITEM: String = "res://assets/sprites/ui/icones_itens_status/"
const DIR_BTN: String = "res://assets/sprites/ui/botoes_taticos/"
const DIR_VFX: String = "res://assets/sprites/vfx/"

const CATALOGO: Dictionary = {
	# Habilidades de Classe e Espiritos-Guia
	"hab_lanceiro": DIR_HAB + "hab_lanceiro_lanca.png",
	"hab_arqueiro": DIR_HAB + "hab_arqueiro_arco.png",
	"hab_curandeiro": DIR_HAB + "hab_curandeiro_ervas.png",
	"hab_paje": DIR_HAB + "hab_paje_maraca.png",
	"hab_batedor": DIR_HAB + "hab_batedor_armadilha.png",
	"esp_onca_pintada": DIR_HAB + "esp_onca_pintada.png",
	"esp_jiboia": DIR_HAB + "esp_jiboia.png",
	"esp_harpia": DIR_HAB + "esp_harpia.png",
	"esp_tamandua_bandeira": DIR_HAB + "esp_tamandua_bandeira.png",
	"esp_lobo_guara": DIR_HAB + "esp_lobo_guara.png",
	"esp_tatu_canastra": DIR_HAB + "esp_tatu_canastra.png",
	"hab_isca_sonora": DIR_HAB + "hab_isca_sonora.png",

	# Itens da Mochila & Status Clinicos
	"cataplasmas": DIR_ITEM + "item_cataplasmas.png",
	"ervas_rituais": DIR_ITEM + "item_ervas_rituais.png",
	"flechas_incendiarias": DIR_ITEM + "item_flechas_incendiarias.png",
	"dardos_curare": DIR_ITEM + "item_dardos_curare.png",
	"iscas_sonoras": DIR_ITEM + "item_iscas_sonoras.png",
	"armadilhas_estaca": DIR_ITEM + "item_armadilhas_estaca.png",
	"pontas_aco": DIR_ITEM + "item_pontas_aco.png",
	"tonico_estamina": DIR_ITEM + "item_tonico_estamina.png",
	"status_hemorragia": DIR_ITEM + "status_hemorragia.png",
	"status_veneno": DIR_ITEM + "status_veneno.png",
	"status_queimadura": DIR_ITEM + "status_queimadura.png",
	"status_desequilibrio": DIR_ITEM + "status_desequilibrio.png",

	# Botoes de Postura, Divisao de Grupo e Acoes Taticas
	"AGRESSIVO": DIR_BTN + "btn_postura_agressivo.png",
	"DEFENSIVO": DIR_BTN + "btn_postura_defensivo.png",
	"FURTIVO_SEGURAR_FOGO": DIR_BTN + "btn_postura_furtivo.png",
	"FOCO_DE_FOGO": DIR_BTN + "btn_postura_foco.png",
	"COESO": DIR_BTN + "btn_grupo_coeso.png",
	"SUBGRUPOS_AB": DIR_BTN + "btn_grupo_subgrupos.png",
	"INDIVIDUAL": DIR_BTN + "btn_grupo_individual.png",
	"alternar_furtivo": DIR_BTN + "btn_alternar_furtivo.png",
	"pausa_tatica": DIR_BTN + "btn_pausa_tatica.png",
	"montar_tocaia": DIR_BTN + "btn_montar_tocaia.png",
	"extracao_canoa": DIR_BTN + "btn_extracao_canoa.png",
	"opcoes": DIR_BTN + "btn_opcoes_pedra.png",

	# Sprites de VFX dos Espiritos Extras
	"vfx_tamandua_bandeira": DIR_VFX + "espirito_tamandua_bandeira.png",
	"vfx_lobo_guara": DIR_VFX + "espirito_lobo_guara.png",
	"vfx_tatu_canastra": DIR_VFX + "espirito_tatu_canastra.png",
}

var _cache: Dictionary = {}


func obter(chave: String) -> Texture2D:
	if _cache.has(chave):
		return _cache[chave] as Texture2D
	if not CATALOGO.has(chave):
		return null
	var caminho: String = String(CATALOGO[chave])
	if ResourceLoader.exists(caminho):
		var tex: Texture2D = load(caminho) as Texture2D
		_cache[chave] = tex
		return tex
	return null
