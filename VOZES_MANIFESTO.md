# VOZES_MANIFESTO — Sombra da Mata (ZIP 11 · Dublagem PT-BR & PT-PT)

Sistema completo de dublagem, falas táticas em combate e legendas automáticas para a Godot 4.3+.

## 1. Como Gerar os ~90 Áudios Neurais em Português (Grátis, sem API Key)
Na raiz do projeto unificado (ou dentro do Antigravity), execute:
```bash
pip install edge-tts
python ferramentas/gerar_vozes_ptbr.py
```
O script gera automaticamente arquivos `.mp3` limpos (que a Godot 4 importa nativamente) em `res://assets/audio/vozes/`:
- **5 Guerreiros Indígenas (PT-BR):** Kauã (Lanceiro), Jaci (Arqueiro), Iara (Curandeira), Pajé Aruã e Raoni (Batedor) — com vozes, ritmo e entonação distintos.
- **Expedição Portuguesa (PT-PT — sotaque de Portugal!):** Soldado Português e Capitão-do-Mato gritando ordens, reclamações da pólvora úmida na chuva e pânico ao avistar o Boitatá.
- **Briefings das 15 Missões:** se `data/narrativa/briefings_e_dialogos.json` (ZIP 7) estiver na mesma pasta, o script dubla automaticamente todas as falas de briefing em `assets/audio/vozes/briefings/`.

## 2. Autoload e Chamadas na Godot 4
Registrar em `[autoload]`:
```ini
VoiceManager="*res://autoload/voice_manager.gd"
```
Uso em combate e diálogos:
- `VoiceManager.falar_combate("lanceiro", "ataque")`
- `VoiceManager.falar_combate("soldado_portugues", "falha_polvora", 2)`
- `VoiceManager.falar_briefing(mission_id, idx, orador, texto, chave_retrato)`
- Instancie `scenes/ui/legenda_vozes.tscn` nos mapas táticos para exibir automaticamente a legenda de quem está falando.
