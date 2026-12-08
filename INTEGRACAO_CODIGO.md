# Integração dos Blocos 1, 2 e 3 — Sombra da Mata (Godot 4.3+ / Antigravity)

Todos os scripts deste pacote usam **tipagem estrita (zero `:=`)** e funcionam de forma desacoplada para mesclar sem conflito sobre a `v6_final` + `Geoscape/Biomas` + `Aldeia`.

## 1. Autoloads no `project.godot` Principal
Registre (mantendo o `TacticalManager` da v6):
```ini
[autoload]
TacticalManager="*res://autoload/tactical_manager.gd"
CampaignState="*res://autoload/campaign_state.gd"
MissionBridge="*res://autoload/mission_bridge.gd"
AudioManager="*res://autoload/audio_manager.gd"
```

## 2. Conexões Rápidas (5 pontos de plug)
1. **No Mapa Regional (`scenes/geoscape/mapa_regional.gd`):** ao clicar no botão de lançar missão de um pino, chame:
   ```gdscript
   MissionBridge.abrir_preparacao_para_missao(mission_data)
   ```
2. **Na Cena Tática (`maps/mapa_tatico_01.tscn` e próximos mapas):**
   - Adicione um nó filho `ClimaTatico` (`res://systems/clima_tatico.gd`).
   - Adicione um nó filho `CameraJuice` (`res://systems/camera_juice.gd`) dentro da `Camera2D`.
   - Ao entrar na cena, leia `var ctx: Dictionary = MissionBridge.obter_contexto_tatico()` para aplicar clima, consumíveis e `nivel_reforco_inimigo`.
   - Ao vencer ou extrair pela canoa antes da hora, chame `MissionBridge.concluir_missao("vitoria" ou "recuo_tatico", estados_esquadrao, objetivos_feitos, recompensas)`.
3. **No Arcabuzeiro (`entities/enemies/inimigo_base.gd`):** antes de efetuar disparo, consulte o `ClimaTatico`:
   ```gdscript
   var clima: ClimaTatico = get_tree().current_scene.get_node_or_null("ClimaTatico") as ClimaTatico
   if clima != null and clima.testar_falha_polvora(self):
       return # Polvora umida falhou
   CameraJuice.solicitar_tremor(7.0, 0.2)
   AudioManager.tocar_sfx("tiro_arcabuz", global_position)
   ```
4. **Nos 3 Prefabs do Folclore da v6 (`entities/enemies/`):**
   - `curupira.tscn` → anexar `res://entities/enemies/curupira_ai.gd` (gera `PegadaFalsa` e `ArmadilhaEspinhos`; chamar `revelar_pelo_paje(8.0)` na habilidade do Pajé/Harpia).
   - `corpo_seco.tscn` → anexar `res://entities/enemies/corpo_seco_ai.gd` (embosca o último guerreiro da fila; passar `"fogo"` em `receber_dano(dano, "fogo")` aplica 2x dano + estado em chamas).
   - `mapinguari.tscn` → anexar `res://entities/enemies/mapinguari_ai.gd` (couraça frontal 80% de redução, rugido em área dispara estresse + `TacticalManager.emit_noise` + janela crítica de ponto fraco).
5. **Áudio (`res://assets/audio/`):** basta soltar os arquivos `.ogg` nos caminhos listados em `autoload/audio_manager.gd` (`sfx/`, `ambiente/`, `musica/`). Enquanto não existirem, o `AudioManager` roda em modo silencioso seguro sem gerar erros.
