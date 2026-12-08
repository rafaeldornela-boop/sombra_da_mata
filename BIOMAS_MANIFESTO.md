# Pacote de Biomas Taticos — Sombra da Mata (Godot 4.3+)

Contem os **5 novos biomas taticos 4x4** (fechando 100% dos 6 biomas de `campanha_missoes.json` junto com a Mata Densa da v6), com costuras aparadas e `TileSet` (`.tres`) prontos para pintar direto em `TileMapLayer`.

## 1. Inventario de Arquivos
- **Texturas 4x4 (`res://assets/sprites/tiles/biomas/`, `1024x1024`, celula `256x256`):**
  - `bioma_margem_rio_4x4.png` -> `res://assets/tilesets/tileset_margem_rio.tres`
  - `bioma_ruinas_serra_4x4.png` -> `res://assets/tilesets/tileset_ruinas_serra.tres`
  - `bioma_pantano_seco_4x4.png` -> `res://assets/tilesets/tileset_pantano_seco.tres`
  - `bioma_charco_fogo_4x4.png` -> `res://assets/tilesets/tileset_charco_fogo.tres`
  - `bioma_forte_colonial_4x4.png` -> `res://assets/tilesets/tileset_forte_colonial.tres`
- **Cena de Teste:** `res://scenes/biomas/galeria_biomas.tscn` (aperte **F5** e use teclas `1` a `5` para alternar os 5 biomas).
- **GitHub Ready:** `.gitignore` oficial para Godot 4 incluido na raiz.

## 2. Como Unificar Tudo no Repositorio GitHub (Instrucao para o Antigravity)
1. Extraia `sombra_da_mata_godot4_v6_final.zip` como pasta raiz do repositorio.
2. Copie para dentro dela:
   - Do **Geoscape v2**: `assets/sprites/ui/`, `data/campanha/`, `scenes/geoscape/` e `GEOSCAPE_MANIFESTO.md`.
   - Deste pacote **Biomas Taticos**: `assets/sprites/tiles/biomas/`, `assets/tilesets/`, `scenes/biomas/`, `.gitignore` e `BIOMAS_MANIFESTO.md`.
3. Rode `git init`, faca o primeiro commit e envie (`git push`) para o GitHub.
