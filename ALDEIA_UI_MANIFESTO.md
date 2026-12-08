# Modulo Aldeia, Menu Principal & Kit de UI — Sombra da Mata (Godot 4.3+)

Fecha 100% da camada de interface e hub estrategico da campanha (`Menu Principal -> Aldeia -> Mapa Regional -> Combate Tatico`).

## 1. Inventario de Assets
- **Telas 16:9 (`res://assets/sprites/ui/`, `1376x768`):**
  - `tela_titulo_16x9.png`: Fundo do Menu Principal (espaco negativo a esquerda para logo e botoes).
  - `aldeia_hub_16x9.png`: Cena panoramica noturna da Aldeia sob a Samauma com as 6 areas clicaveis.
- **12 Icones da Aldeia (`res://assets/sprites/ui/icones_aldeia/`, `256x256` PNG transparente + folha `icones_aldeia_folha.png`):**
  - Recursos: `icone_mantimentos.png`, `icone_botanica.png`, `icone_espolio.png`, `icone_harmonia.png`
  - Estruturas: `icone_fogueira_conselho.png`, `icone_oca_paje.png`, `icone_casa_ervas.png`, `icone_oficina_guerrilha.png`
  - Acoes/Alertas: `icone_terreiro_treino.png`, `icone_embarcar_canoa.png`, `icone_alerta_trauma.png`, `icone_pesquisa_ancestral.png`
- **Kit Modular de UI (`res://assets/sprites/ui/kit/`, PNG transparente pronto para 9-slice):**
  - `ui_painel_modal.png` (moldura de madeira e pedra com centro vazado)
  - `ui_moldura_retrato.png` (moldura 1:1 com penas para os 4 retratos da v6)
  - `ui_botao_normal.png`, `ui_botao_hover.png`, `ui_botao_pressed.png`
  - `ui_barra_hud.png` (barra superior de recursos)
  - `ui_barra_progresso.png` (barra de progresso com medalhao)

## 2. Scripts e Cenas
- `res://autoload/campaign_state.gd` (Autoload `CampaignState`): guarda os 4 recursos, dia/estacao, 2 relogios (`avanco_colonial`, `furia_da_mata`), elenco de guerreiros (puxando retratos de `res://assets/sprites/portraits/`), pesquisas (3 ramos), fabricacao, aliancas e Save/Load JSON (`user://sombra_da_mata_save.json`).
- `res://ui/ui_theme_builder.gd` (`UIThemeBuilder`): aplica automaticamente os `StyleBoxTexture` 9-slice do Kit de UI em paineis, HUD e botoes.
- `res://scenes/menu/menu_principal.tscn` + `menu_principal.gd`: Nova Campanha, Continuar, Opcoes e Sair.
- `res://scenes/aldeia/aldeia.tscn` + `aldeia.gd`: 6 hotspots clicaveis (Oca do Paje, Casa de Ervas, Fogueira do Conselho, Oficina de Guerrilha, Terreiro de Treino e Cais/Canoa), particulas de brasas/vaga-lumes, badges de alerta e transicao automatica para `res://scenes/geoscape/mapa_regional.tscn`.
