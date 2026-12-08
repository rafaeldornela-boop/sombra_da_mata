# Prompt Pronto para o Antigravity (Unificacao + GitHub)

Cole o texto abaixo diretamente no **Antigravity** depois de extrair a v6 e esta expansao na mesma pasta raiz:

---

> Leia `MANIFESTO_ANTIGRAVITY.md`, `GEOSCAPE_MANIFESTO.md` e `BIOMAS_MANIFESTO.md`.
>
> 1. Unifique a estrutura do projeto Godot 4.3+ mantendo `sombra_da_mata_godot4_v6` como raiz e preservando todas as pastas de `assets/`, `data/campanha/`, `scenes/geoscape/` e `scenes/biomas/`.
> 2. Mantenha o `.gitignore` de Godot 4 na raiz (ignorando `.godot/`).
> 3. Conecte o sinal `mission_launch_requested(mission_data)` de `scenes/geoscape/mapa_regional.gd` para carregar a cena tatica correspondente passando bioma, clima e objetivo para o `TacticalManager`.
> 4. Valide que nao ha referencias `res://` quebradas nem `:=` inferido de `Variant` nos scripts `.gd`.
> 5. Inicialize o repositorio Git (`git init`), crie o primeiro commit organizado e faca o push para o meu repositorio no GitHub.
