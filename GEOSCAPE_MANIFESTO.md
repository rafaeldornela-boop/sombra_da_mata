# Modulo Mapa Regional (Geoscape v2 Completo) — Sombra da Mata

Pacote unificado pronto para abrir direto na **Godot 4.3+** (F5) ou mesclar dentro do projeto principal (`sombra_da_mata_godot4_v6`) pelo **Antigravity**.

## 1. Inventario de Arte (`assets/sprites/ui/`)
- `mapa_regional_21x9.png` (`1584x672`): Mapa regional panoramico limpo (sem textos fixos).
- `pinos_ui_folha_1.png` (`1024x768`) e `pinos_ui_folha_2.png` (`1024x512`): Folhas completas em PNG transparente.
- **`assets/sprites/ui/pinos/` — 20 Pinos Individuais (`256x256` RGBA, ponta inferior em `y=248`):**
  - **Folha 1 (12):** `pino_aldeia_base.png`, `pino_tribo_aliada.png`, `pino_bandeira_colonial.png`, `pino_caravela.png`, `pino_forte_colonial.png`, `pino_missao_resgate.png`, `pino_boitata.png`, `pino_pantano_corpo_seco.png`, `pino_samauma_santuario.png`, `pino_coleta_ervas.png`, `pino_emboscada_combate.png`, `pino_extracao_canoa.png`.
  - **Folha 2 (8):** `pino_mapinguari.png`, `pino_curupira.png`, `pino_clima_chuva.png`, `pino_clima_seca.png`, `pino_ruinas_ancestrais.png`, `pino_acampamento_bandeirante.png`, `pino_furia_mata.png`, `pino_conselho_tribal.png`.

## 2. Banco de Dados da Campanha (`data/campanha/`)
- `campanha_missoes.json`: Estrutura completa com **15 Missoes Principais (Ato 1: 5 | Ato 2: 6 | Ato 3: 4)**, **6 Eventos Dinamicos**, **6 Biomas Taticos** e **2 Climas (`chuva` e `seca`)** ligados diretamente aos `pin_id` de `mapa_regional.tscn`.
- `campanha_db.gd` (`class_name CampanhaDB`): Loader em GDScript com tipagem estrita (`get_missions_for_pin`, `get_missions_by_act`, `get_available_missions`, `get_weather_info`).

## 3. Cena Interativa (`scenes/geoscape/`)
- `mapa_regional.tscn` + `mapa_regional.gd`: 17 pinos posicionados sobre os marcos do mapa, filtro por Ato (Todos / Ato 1 / Ato 2 / Ato 3), alternancia de clima com icone no HUD, camera panoramica (arrastar botao direito/meio, WASD, roda do mouse) e botao **"Iniciar Incursao"** conectado ao sinal `mission_launch_requested(mission_data)`.
- `pino_mapa.tscn` + `pino_mapa.gd`: Pino clicavel com hover e pulso animado.

## 4. Integracao Rapida no Projeto Principal (v6 / Antigravity)
1. Copie `assets/sprites/ui/`, `data/campanha/` e `scenes/geoscape/` para a raiz do seu projeto `sombra_da_mata_godot4_v6`.
2. Defina `scenes/geoscape/mapa_regional.tscn` como cena de transicao entre a Aldeia e os mapas taticos (`mapa_tatico_01.tscn`, `mapa_tatico_02.tscn`, `mapa_tatico_03.tscn`).
3. Escute o sinal `mission_launch_requested(mission_data)` para passar o bioma, faccoes, clima e objetivo ativo para o `TacticalManager`.
