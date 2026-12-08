# EXPANSAO_ARTE_MANIFESTO — Sombra da Mata (ZIP 10 · Godot 4.3+)

Fecha **100% do banco visual, prefabs de unidades dos Atos 2 e 3 e botões/ícones do HUD Tático**:

## 1. Autoload Adicional
```ini
IconesTaticos="*res://autoload/icones_taticos.gd"
```

## 2. O que foi adicionado
- **4 Novas Unidades com Prefab + IA (`entities/squad/` e `entities/enemies/`):**
  - `batedor.tscn` + `batedor.gd` (`batedor_sheet.png` + `retrato_batedor.png`)
  - `capitao_mato.tscn` + `capitao_mato_ai.gd` (quebra moral de soldados próximos ao cair)
  - `cao_caca.tscn` + `cao_caca_ai.gd` (olfato farejador quebra ocultação na Mata Densa)
  - `jurupari.tscn` + `jurupari_ai.gd` (imune a físico enquanto incorpóreo; exige Pajé para materializar)
- **3 Espíritos-Guia Extras (`assets/sprites/vfx/`):** `espirito_tamandua_bandeira.png`, `espirito_lobo_guara.png`, `espirito_tatu_canastra.png`.
- **36 Ícones e Botões Táticos mapeados em `IconesTaticos`:**
  - 12 Ícones de Habilidades e Espíritos (`assets/sprites/ui/icones_habilidades/`)
  - 12 Ícones de Itens da Mochila e Status Clínicos (`assets/sprites/ui/icones_itens_status/`)
  - 12 Botões de Postura, Divisão de Grupo e Ações (`assets/sprites/ui/botoes_taticos/`)
- **HUD Tático Expandido (`scenes/ui/barra_tatica_expandida.tscn` + `.gd`):** já conectado a `TaticaEsquadrao` e `LoadoutManager`.
- **Fatiador Automático (`ferramentas/fatiar_expansao_arte.py`):** remove o fundo branco `#FFFFFF` e recorta todas as 9 artes geradas direto nos caminhos `res://assets/sprites/`.
