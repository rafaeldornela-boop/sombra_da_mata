# Manifesto Tecnico & Inventario Completo — Sombra da Mata (v6 Final)

Guia oficial de arquitetura e inventario de assets para expansao automatizada no **Antigravity** / **Godot 4.3+**.

## 1. Pilares do Jogo
- **Combate Tatico em Tempo Real (DNA Aliens: Dark Descent):** Esquadrao de 4 guerreiros controlado como unidade coesa, pausa tatica em camera lenta (`Engine.time_scale = 0.15`), furtividade em Mata Densa, propagacao de som (`Area2D` na Camada 5), *Desequilibrio Espiritual* (estresse), Tocaia Camuflada com custo de ervas e **Fogo Cruzado** entre faccoes rivais (`portugueses` vs `folclore`).
- **Camada Estrategica (DNA XCOM):** Tela da Aldeia (Oca do Paje, Casa de Ervas, Oficina de Guerrilha, Fogueira do Conselho, Terreiro de Treino), Mapa Regional (*Geoscape* 21:9 — disponivel no pacote complementar `sombra_da_mata_mapa_regional_geoscape.zip`), 2 relogios de pressao (Avanco Colonial e Furia da Mata) e morte permanente.

## 2. 18 Spritesheets Direcionais (`res://assets/sprites/sheets_dir/`)
Padrao universal em PNG transparente (RGBA), **3 linhas**:
- **Linha 0:** Virado para **BAIXO** (frente 3/4 isometrica)
- **Linha 1:** Virado para **DIREITA** (espelhar com `flip_h = true` para **ESQUERDA**)
- **Linha 2:** Virado para **CIMA** (costas 3/4 isometrica)

| Arquivo | Colunas (`hframes`) | Linhas (`vframes`) | Celula (px) | Unidade & Acao |
| :--- | :---: | :---: | :---: | :--- |
| `lanceiro_walk_dir.png` | 7 | 3 | 256x256 | Lanceiro andando |
| `lanceiro_attack_dir.png` | 6 | 3 | 352x256 | Lanceiro ataque de lanca |
| `lanceiro_stealth_dir.png` | 6 | 3 | 256x256 | Lanceiro furtivo agachado |
| `arqueiro_walk_dir.png` | 8 | 3 | 256x256 | Arqueiro andando |
| `arqueiro_attack_dir.png` | 6 | 3 | 256x256 | Arqueiro disparo de arco |
| `arqueiro_stealth_dir.png` | 6 | 3 | 256x256 | Arqueiro furtivo agachado |
| `curandeiro_walk_dir.png` | 6 | 3 | 256x256 | Curandeiro andando |
| `curandeiro_attack_dir.png` | 6 | 3 | 288x256 | Curandeiro cura com ervas |
| `curandeiro_stealth_dir.png` | 6 | 3 | 256x256 | Curandeiro furtivo agachado |
| `paje_walk_dir.png` | 8 | 3 | 256x256 | Paje andando |
| `paje_attack_dir.png` | 6 | 3 | 288x256 | Paje canto ritual turquesa |
| `paje_stealth_dir.png` | 6 | 3 | 256x256 | Paje furtivo agachado |
| `arcabuzeiro_walk_dir.png` | 8 | 3 | 256x256 | Arcabuzeiro marchando |
| `arcabuzeiro_attack_dir.png` | 6 | 3 | 288x256 | Arcabuzeiro disparo de arcabuz |
| `couraceiro_walk_dir.png` | 6 | 3 | 256x256 | Couraceiro marchando |
| `couraceiro_attack_dir.png` | 6 | 3 | 288x256 | Couraceiro golpe de alabarda |
| `boitata_walk_dir.png` | 6 | 3 | 320x256 | Boitata deslizando em chamas |
| `boitata_attack_dir.png` | 6 | 3 | 288x256 | Boitata jato de fogo |

## 3. 10 Spritesheets 4x4 (`res://assets/sprites/sheets/` — todos `1024x1024`, 256x256/celula)
- **Auxiliares / Estados Especiais:** `lanceiro_sheet.png`, `arqueiro_sheet.png`, `curandeiro_sheet.png`, `paje_sheet.png`, `arcabuzeiro_sheet.png`, `couraceiro_sheet.png` (Linha 3 = Enredado pela Jiboia), `boitata_sheet.png` (Linha 3 = Repelido).
- **Novas Criaturas Folcloricas (com prefabs prontos em `res://entities/enemies/`):**
  - `curupira_sheet.png` -> `curupira.tscn` (L0: alerta, L1: correndo pes invertidos, L2: lanca/armadilha espinhos, L3: nevoa/revelado)
  - `corpo_seco_sheet.png` -> `corpo_seco.tscn` (L0: camuflado em tronco seco, L1: rastejando, L2: bote emboscada, L3: queimando em chamas)
  - `mapinguari_sheet.png` -> `mapinguari.tscn` (L0: chefe idle, L1: pisada pesada, L2: rugido boca abdominal + garra, L3: vulneravel/dano)

## 4. 4 Retratos HUD / Aldeia (`res://assets/sprites/portraits/` — `512x512`)
`retrato_lanceiro.png`, `retrato_arqueiro.png`, `retrato_curandeiro.png`, `retrato_paje.png` (ja integrados em `res://ui/hud_tatico.tscn`).

## 5. 28 Props Recortados (`res://assets/sprites/props/`), 9 VFX (`res://assets/sprites/vfx/`) e Terreno (`res://assets/sprites/tiles/`)
- **Floresta:** `arvore.png`, `arvore_2.png`, `mata_densa.png`..`mata_densa_4.png`, `tronco_caido.png`, `ponte_tronco.png`, `rocha_1.png`, `rocha_2.png`, `cogumelos.png`, `ervas_medicinais.png`.
- **Aldeia / Guerrilha:** `oca_aldeia.png`, `oca_paje.png`, `tocaia_abrigo.png`, `fogueira_ritual.png`, `fogueira_apagada.png`, `canoa_extracao.png`, `armadilha_estacas.png`.
- **Colonial:** `barris_polvora.png`, `tenda_colonial.png`, `tocha.png`, `canhao_bronze.png`, `gaiola_prisioneiros.png`, `barricada_palicada.png`, `bandeira_portuguesa.png`, `bote_colonial.png`, `caixas_municao.png`.
- **VFX & Espiritos:** `espirito_onca.png`, `espirito_harpia.png`, `espirito_jiboia.png`, `flecha_comum.png`, `flecha_brasa.png`, `flecha_fogo.png`, `dardo_curare.png`, `nuvem_toxica.png`, `clarao_arcabuz.png`.
- **Terreno:** `terreno_mata_4x4.png`, `chao_floresta.png`, `chao_samambaias.png`.

## 6. Regras de Codigo e Camadas Fisicas
- **Camadas 2D:** 1=`Obstaculos`, 2=`Esquadrao`, 3=`Portugueses`, 4=`Folclore`, 5=`Som`, 6=`MataDensa`.
- **Tipagem Estrita:** Todos os scripts `.gd` usam tipagem explicita (sem `:=` inferido de Variant).
- **Proximos Modulos Sugeridos para o Antigravity:**
  1. Integrar `sombra_da_mata_mapa_regional_geoscape.zip` em `scenes/geoscape/` e criar transicao entre Geoscape -> Aldeia -> Mapa Tatico.
  2. Construir a cena interativa `scenes/aldeia/aldeia.tscn` usando `oca_aldeia.png`, `oca_paje.png`, `fogueira_ritual.png` e os 4 retratos.
  3. Criar `maps/mapa_tatico_02.tscn` (Resgate de Prisioneiros + Artilharia + Curupira / Corpo-Seco / Chefe Mapinguari) com sistema de IA especifica para cada monstro (rastros invertidos do Curupira, emboscada no ultimo da fila do Corpo-Seco, janela de dano na boca abdominal do Mapinguari).
