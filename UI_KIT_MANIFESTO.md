# UI_KIT_MANIFESTO — Sombra da Mata (Godot 4.3+)

Sistema completo de **StyleBoxTexture + NinePatchRect** em madeira entalhada e pedra, com tema global (`UIThemeManager`), cenas de Menu/Aldeia atualizadas e script fatiador automático (`ferramentas/fatiar_ui_pack.py`).

## 1. Estrutura do Pacote
- `autoload/ui_theme_manager.gd`: Singleton global (tipagem estrita, zero `:=`) que carrega as texturas 9-slice, monta o `Theme` completo da Godot 4, aplica molduras 1:1 aos retratos e dispara automaticamente `ui_hover` / `ui_clique` quando `AudioManager` estiver ativo.
- `assets/sprites/ui/kit_ui/`:
  - `painel_modal.png` (margens 9-slice: 38px)
  - `moldura_retrato.png` (margens 9-slice: 26px)
  - `btn_normal.png`, `btn_hover.png`, `btn_pressed.png`, `btn_disabled.png` (margens: 26×16px)
  - `barra_hud.png` (margens: 30×12px)
  - `barra_progresso_bg.png`, `barra_progresso_fill.png`, `medalhao_relogio.png`
- `assets/sprites/ui/icones_aldeia/`: os 12 ícones individuais (`icone_mantimentos.png` até `icone_pesquisa_ancestral.png`).
- `scenes/menu/menu_principal.tscn` + `.gd`: já carrega `logo_sombra_da_mata.png` no lugar do título em texto e aplica o tema 9-slice.
- `scenes/aldeia/aldeia.tscn` + `.gd`: barra superior em `barra_hud.png` com os 4 ícones de recursos, 6 hotspots com ícones e modal 9-slice.
- `ferramentas/fatiar_ui_pack.py`: fatia automaticamente as 4 imagens originais da outra conversa + logotipo + ícone do executável (`icon.png` e `icon.ico` multi-resolução para Windows).

## 2. Como Aplicar Suas 4 Artes da Outra Conversa + Logo e Ícone Novos
1. Salve as imagens na pasta `raw_ui/` usando os nomes listados em `raw_ui/LEIA_ME.txt` (incluindo o **Logo PNG transparente** e o **Ícone da Onça/Lança** gerados no chat).
2. Rode `python ferramentas/fatiar_ui_pack.py` na raiz do projeto (ou envie as 4 artes aqui no chat para eu fatiar e devolver tudo já dentro do ZIP).
3. Na Godot 4, adicione `UIThemeManager="*res://autoload/ui_theme_manager.gd"` em `[autoload]` no `project.godot` principal e chame `UIThemeManager.aplicar_tema(self)` no `_ready()` de qualquer cena de UI (Menu, Aldeia, Geoscape, Preparação, Pós-Missão e HUD Tático).
