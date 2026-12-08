# MAPAS_MANIFESTO — Sombra da Mata (ZIP 8 · Godot 4.3+)

Conjunto completo de **6 Mapas Táticos Jogáveis** cobrindo todos os biomas e todas as **15 missões principais** da campanha (Atos 1, 2 e 3).

## 1. Cenas de Mapas (`res://maps/`)
Todas herdam a lógica unificada de `maps/mapa_bioma_base.gd` com:
- `NavigationRegion2D` + `TileMapLayer` pintado automaticamente com os `TileSet` `.tres` do pacote de Biomas (`res://assets/tilesets/tileset_*.tres`).
- `Obstaculos` (Camada Física 1) com props reais da v6 (`res://assets/sprites/props/*.png`).
- `ZonasMataDensa` (Camada Física 6, grupo `mata_densa`).
- `Objetivos` persistentes (grupo `objetivos_missao`) que leem `CampaignState.obter_objetivos_feitos(mission_id)` para manter o progresso parcial ao recuar pela canoa.
- `PontosTocaia` (grupo `ponto_tocaia`) e `PontoExtracao` (grupo `ponto_extracao`).
- `SpawnsInimigos` instanciando automaticamente Arcabuzeiros, Couraceiros, Boitatá, Curupira, Corpo-Seco e Mapinguari quando unificado à v6.

| Arquivo | Bioma | Inimigos e Destaques |
| :--- | :--- | :--- |
| `maps/mapa_margem_rio.tscn` | `margem_rio` | Acampamento bandeirante, canhão de bronze, gaiola de cativos, 2 paióis de pólvora, chuva e extração pela canoa |
| `maps/mapa_ruinas_serra.tscn` | `ruinas_serra` | Petróglifos, coleta de Raízes-de-Sombra, altar ritual e patrulha do **Curupira** |
| `maps/mapa_pantano_seco.tscn` | `pantano_seco` | Ponte afundada, raízes secas, 2 **Corpos-Secos** camuflados + Boitatá ao sul |
| `maps/mapa_charco_fogo.tscn` | `charco_fogo` | Arena clássica de **Fogo Cruzado**: **Boitatá** ao lado de cerco de Arcabuzeiros e Couraceiros |
| `maps/mapa_covil_mapinguari.tscn` | `ruinas_serra` | Arena do Chefe **Mapinguari** com 4 pilares rochosos de cobertura para flanqueamento |
| `maps/mapa_forte_colonial.tscn` | `forte_colonial` | Bastião de pedra, baterias de canhões, paiol central e cais das caravelas (Ato 3) |

## 2. Roteamento de Missões (`data/mapas/registro_mapas.json`)
O campo `mapa_por_missao` liga cada uma das 15 missões de `campanha_missoes.json` (`m01_sabotagem_polvora` a `m15_fogo_nas_caravelas`) diretamente ao `.tscn` correspondente para o `MissionBridge` carregar automaticamente ao iniciar a incursão.
