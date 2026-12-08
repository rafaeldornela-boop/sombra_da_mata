# MOTOR_REGRAS_MANIFESTO — Sombra da Mata (ZIP 9 · Godot 4.3+)

Cérebro completo das regras táticas, RPG, IA de ambos os lados, divisão de esquadrão, mochila de missão, estados clínicos/psicológicos e equalização de camadas 2D (Y-Sort + Fade de Copas + Silhueta).

## 1. Autoloads deste Módulo
Registrar no `project.godot` unificado:
```ini
CombateRegras="*res://systems/combate_regras.gd"
TaticaEsquadrao="*res://systems/tatica_esquadrao.gd"
ProgressaoManager="*res://systems/progressao_manager.gd"
LoadoutManager="*res://systems/loadout_manager.gd"
EstadoGuerreiro="*res://systems/estado_guerreiro.gd"
```

## 2. Resumo dos Sistemas
- **Combate e Armas (`systems/combate_regras.gd` + `data/regras/tabela_combate.json`):**
  - **Todas as 5 classes indígenas têm ataque à distância balanceado** (Lanceiro: Azagaia 225px; Arqueiro: Arco Longo 430px; Curandeiro: Zarabatana de Dardos 265px; Pajé: Chama do Maracá 290px eficaz vs Folclore; Batedor: Boleadeira 255px).
  - Fórmula com Armadura, Perfuração, Falha de Pólvora na Chuva (35%), Emboscada Crítica, Flanco, Cobertura, Fogo x2 vs Corpo-Seco e Couraça Frontal/Ponto Fraco do Mapinguari.
- **Posturas e Divisão de Grupo (`systems/tatica_esquadrao.gd`):**
  - 4 Posturas em tempo real: `AGRESSIVO`, `DEFENSIVO`, `FURTIVO_SEGURAR_FOGO`, `FOCO_DE_FOGO`.
  - Divisão na missão (`COESO`, `SUBGRUPOS_AB`, `INDIVIDUAL`) e na campanha (Esquadrões `A`, `B` e `C` para rodízio de fadiga e missões paralelas).
- **IA dos Índios e IA dos Inimigos (`entities/squad/ia_guerreiro.gd` + `entities/enemies/ia_tatica_inimigo.gd`):**
  - Autonomia por classe/postura (Curandeiro cura hemorragia, Pajé acalma estresse, Lanceiro intercepta, Paranoia quebra furtivo).
  - Inimigos com Fogo Cruzado automático (Portugueses vs Folclore), recarga lenta de arcabuz em cobertura e quebra de moral sem Capitão-do-Mato.
- **Evolução (`systems/progressao_manager.gd` + `data/regras/evolucao_classes_espiritos.json`):**
  - Níveis 1–5 para 5 Classes × 6 Espíritos-Guia (Onça-Pintada, Jiboia, Harpia, Tamanduá-Bandeira, Lobo-Guará, Tatu-Canastra).
- **Mochila de Missão (`systems/loadout_manager.gd` + `data/regras/itens_missao.json`):**
  - 8 slots base (+2 com Curandeiro Nv.2), 8 itens equipáveis/consumíveis (Cataplasma, Erva Ritual de Tocaia, Flecha Incendiária, Dardo de Curare, Isca Sonora, Estacas, Pontas de Aço e Tônico).
- **Estados Clínicos e Psicológicos (`systems/estado_guerreiro.gd` + `data/regras/estados_traumas_cicatrizes.json`):**
  - Desequilíbrio Espiritual (0–100 + 6 Traumas Permanentes), 6 Cicatrizes Permanentes (bônus + penalidade ao sobreviver por um triz), Ferimentos com dias de recuperação e Fadiga/Cansaço.
- **Equalização de Camadas (`systems/camadas_y_sort_copa.gd`):**
  - Z-Index padronizado (`-10` Chão, `-5` Mata Densa rasteira, `0` Y-Sort Entidades/Troncos, `+10` Copas Altas com fade automático para `alpha = 0.34`, `+15` Marcador/Silhueta do Esquadrão, `+20` VFX).
