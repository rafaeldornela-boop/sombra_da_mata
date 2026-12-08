# AUDIO_MANIFESTO — Sombra da Mata (Godot 4.3+)

Pacote completo de trilhas sonoras, ambiência da floresta e 20 efeitos sonoros (SFX) em **WAV Stereo 44.1 kHz / 16-bit**, prontos para extrair na raiz do projeto Godot 4 e usar direto via `AudioManager`.

## 1. Estrutura de Arquivos (`res://assets/audio/`)

### Trilhas Musicais (`assets/audio/musica/` — loops contínuos)
| Chave `AudioManager` | Arquivo | Uso no Jogo |
| :--- | :--- | :--- |
| `"menu"` | `menu_flautas_indigenas.wav` | Menu Principal — flautas indígenas em pentatônica menor, tambor cerimonial e maracá |
| `"combate"` | `combate_tensao_mata.wav` | Combate tático & furtividade — tensão sombria estilo *Aliens: Dark Descent* com percussão tribal |
| `"aldeia"` | `aldeia_calma.wav` | Hub da Aldeia — flauta tranquila, fogueira crepitando e drone acolhedor |

> **Dica de substituição:** O `AudioManager` procura automaticamente `.ogg`, `.mp3` e `.wav` (nessa ordem). Se quiser substituir ou alternar a trilha do menu pela versão gerada pelo Lyria no chat, basta salvar o arquivo como `assets/audio/musica/menu_flautas_indigenas.mp3` (ou `.ogg`).

### Ambiência (`assets/audio/ambiente/` — loops contínuos)
| Chave `AudioManager` | Arquivo | Uso no Jogo |
| :--- | :--- | :--- |
| `"mata_noturna"` | `mata_noturna_passaros.wav` | Floresta brasileira: vento nas copas, grilos, pererecas, bem-te-vi, sabiá e coruja |
| `"chuva"` | `chuva_mata.wav` | Estação das chuvas (`systems/clima_tatico.gd`): chuva nas folhas + trovoadas distantes |

### Efeitos Sonoros (`assets/audio/sfx/` — 20 arquivos)
* **Armas de Fogo & Coloniais:** `tiro_arcabuz.wav`, `falha_polvora.wav`, `tiro_canhao.wav`, `alabarda_golpe.wav`
* **Armas Indígenas & Furtividade:** `flecha_disparo.wav`, `flecha_impacto.wav`, `zarabatana_dardo.wav`, `lanca_golpe.wav`, `passos_mata.wav`, `passaros_alerta.wav`, `isca_sonora.wav`
* **Criaturas Folclóricas:** `fogo_boitata.wav`, `rugido_mapinguari.wav`, `assobio_curupira.wav`
* **Espíritos-Guia & Suporte:** `grito_harpia.wav`, `rosnado_onca.wav`, `canto_paje.wav`, `cura_ervas.wav`
* **Interface (UI Madeira):** `ui_clique.wav`, `ui_hover.wav`

## 2. Como Integrar no Projeto Principal (ou via Antigravity)
1. Copie a pasta `assets/audio/` e o arquivo `autoload/audio_manager.gd` para a raiz do seu projeto principal (substituindo o `audio_manager.gd` anterior).
2. Confirme que `AudioManager` está registrado em **Project Settings > Globals > Autoload**.
3. Para testar rapidamente tudo isolado, abra o `project.godot` deste pacote na Godot 4.3+ e aperte **F5**.
4. Chamadas prontas em qualquer script:
   - `AudioManager.tocar_musica("menu")`
   - `AudioManager.tocar_ambiente("mata_noturna")`
   - `AudioManager.tocar_sfx("tiro_arcabuz", global_position)`
   - `AudioManager.tocar_sfx("passaros_alerta", global_position)`
