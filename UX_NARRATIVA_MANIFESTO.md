# UX_NARRATIVA_MANIFESTO — Sombra da Mata (ZIP 7 · Godot 4.3+)

Módulo de fechamento de experiência (UX), configurações persistentes, narrativa completa das 15 missões, dilemas do Geoscape, tutorial tático e telas de Vitória / Game Over.

## 1. Autoloads Adicionais
Registrar no `project.godot` principal junto aos demais:
```ini
ConfigManager="*res://autoload/config_manager.gd"
NarrativaDB="*res://autoload/narrativa_db.gd"
```

## 2. Componentes Incluídos
- `autoload/config_manager.gd`: salva/carrega `user://sombra_da_mata_config.cfg` (volumes `Master`, `Musica`, `Ambiente`, `SFX`, tela cheia, `screen_shake_ativo`, `tutorial_ativo` e `escala_pausa_tatica`).
- `autoload/narrativa_db.gd` + `data/narrativa/briefings_e_dialogos.json`:
  - Briefings completos das **15 missões principais** (`m01_sabotagem_polvora` a `m15_fogo_nas_caravelas`) alinhados aos IDs de `campanha_missoes.json`.
  - **6 Dilemas de Escolha Dupla** no Geoscape com consequências reais em recursos e relógios.
  - **6 passos do Tutorial Tático** para a Missão 1.
  - Função `NarrativaDB.verificar_condicao_fim_campanha()` detectando Vitória (`m15`), Derrota Colonial (10/10), Derrota Fúria da Mata (10/10) ou Elenco Dizimado.
- `scenes/ui/menu_pausa.tscn` + `.gd`: instanciar dentro das cenas táticas (ou manter ativo durante incursões) para pausa via `ESC`.
- `scenes/ui/tela_opcoes.tscn` + `.gd`: instanciar no Menu Principal (botão Opções) e já embutida no `MenuPausa`.
- `scenes/ui/caixa_dialogo.tscn` + `.gd`: chamar `iniciar_briefing_missao(mission_id)` na tela de Preparação ou ao entrar no mapa tático.
- `scenes/ui/modal_dilema_geoscape.tscn` + `.gd`: instanciar no `mapa_regional.tscn` e chamar `abrir_dilema_aleatorio()` ao retornar de missões.
- `scenes/ui/overlay_tutorial_tatico.tscn` + `.gd`: instanciar no `mapa_tatico_01.tscn` chamando `iniciar_se_habilitado()`.
- `scenes/ui/tela_desfecho_campanha.tscn` + `.gd`: abrir quando `NarrativaDB.verificar_condicao_fim_campanha() != ""` ao final da tela pós-missão.
