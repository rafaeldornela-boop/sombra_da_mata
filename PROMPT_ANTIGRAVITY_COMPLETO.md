# Prompt Final para o Antigravity (Unificacao Total + GitHub)

Extraia na mesma pasta raiz:
1. `sombra_da_mata_godot4_v6_final.zip` (base principal)
2. `sombra_da_mata_expansao_geoscape_biomas_github.zip` (Geoscape v2 + 5 Biomas + .gitignore)
3. `sombra_da_mata_aldeia_menu_ui_godot4.zip` (Menu Principal + Aldeia + Kit de UI + CampaignState)

Depois cole este comando no **Antigravity**:

---

> Leia `MANIFESTO_ANTIGRAVITY.md`, `GEOSCAPE_MANIFESTO.md`, `BIOMAS_MANIFESTO.md` e `ALDEIA_UI_MANIFESTO.md`.
>
> 1. Unifique todos os modulos na raiz do projeto Godot 4.3+ mantendo `run/main_scene="res://scenes/menu/menu_principal.tscn"` e registrando `CampaignState="*res://autoload/campaign_state.gd"` junto com `TacticalManager` em `[autoload]` no `project.godot`.
> 2. Conecte o fluxo completo da campanha:
>    - `menu_principal.tscn` -> `aldeia.tscn`
>    - `aldeia.tscn` (Cais/Canoa) -> `mapa_regional.tscn` (com botao "Voltar a Aldeia")
>    - `mapa_regional.tscn` (`mission_launch_requested`) -> carrega o mapa tatico com o `TileSet` do bioma correspondente (`assets/tilesets/tileset_<bioma>.tres`) e os guerreiros ativos de `CampaignState.guerreiros`.
>    - Ao extrair ou concluir a missao tatica, atualize vida, trauma, recursos e relogios em `CampaignState` e retorne para `aldeia.tscn`.
> 3. Aplique `UIThemeBuilder.TEX_PORTRAIT_FRAME` nos retratos do HUD tatico (`ui/hud_tatico.tscn`).
> 4. Valide que nao ha referencias `res://` quebradas nem `:=` inferido de `Variant` em nenhum `.gd`.
> 5. Inicialize o Git com o `.gitignore` de Godot 4, faca o commit inicial limpo e envie para o meu repositorio no GitHub.
