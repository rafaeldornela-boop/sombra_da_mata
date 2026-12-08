#!/usr/bin/env python3
"""
gerar_vozes_ptbr.py — Gerador Automatico de Dublagem Neural PT-BR e PT-PT (Sombra da Mata)

Gera arquivos .mp3 prontos para a Godot 4 usando Microsoft Edge Neural Voices (100% gratuito,
sem chave de API e sem precisar de ffmpeg!).

Como rodar (no seu PC ou pelo Antigravity):
    pip install edge-tts
    python ferramentas/gerar_vozes_ptbr.py

O que ele gera automaticamente:
1. Todas as ~60 falas de combate de data/audio/roteiro_vozes.json em:
       assets/audio/vozes/<personagem>/<fala_id>.mp3
   - Indigenas (Kaua, Jaci, Iara, Paje Arua, Raoni): vozes neurais PT-BR
   - Soldados Portugueses e Capitao-do-Mato: vozes neurais PT-PT (sotaque de Portugal!)
2. Se existir data/narrativa/briefings_e_dialogos.json (ZIP 7), tambem dubla automaticamente
   TODAS as falas de briefing das 15 missoes em:
       assets/audio/vozes/briefings/<mission_id>_<indice>.mp3
"""
import asyncio
import json
import os
import sys

try:
    import edge_tts
except ImportError:
    print("ERRO: pacote 'edge-tts' nao encontrado.")
    print("Instale com:  pip install edge-tts")
    sys.exit(1)

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ROTEIRO_PATH = os.path.join(ROOT, "data", "audio", "roteiro_vozes.json")
BRIEFINGS_PATH = os.path.join(ROOT, "data", "narrativa", "briefings_e_dialogos.json")
OUT_VOZES = os.path.join(ROOT, "assets", "audio", "vozes")


async def sintetizar_linha(texto: str, voz: str, rate: str, pitch: str, destino: str, semaforo: asyncio.Semaphore) -> None:
    if os.path.exists(destino) and os.path.getsize(destino) > 1024:
        return
    os.makedirs(os.path.dirname(destino), exist_ok=True)
    async with semaforo:
        for tentativa in range(3):
            try:
                comm = edge_tts.Communicate(text=texto, voice=voz, rate=rate, pitch=pitch)
                await comm.save(destino)
                print(f"  [OK] {os.path.relpath(destino, ROOT)}")
                return
            except Exception as exc:
                if tentativa == 2:
                    print(f"  [ERRO] {destino}: {exc}")
                else:
                    await asyncio.sleep(1.0 + tentativa)


async def main() -> None:
    if not os.path.exists(ROTEIRO_PATH):
        print(f"ERRO: roteiro nao encontrado em {ROTEIRO_PATH}")
        sys.exit(1)

    with open(ROTEIRO_PATH, "r", encoding="utf-8") as f:
        roteiro = json.load(f)

    perfis = roteiro.get("perfis_voz", {})
    falas_combate = roteiro.get("falas_combate", {})
    semaforo = asyncio.Semaphore(4)
    tarefas = []

    print("=== Gerando Vozes de Combate (PT-BR Indigenas + PT-PT Coloniais) ===")
    for personagem, linhas in falas_combate.items():
        perfil = perfis.get(personagem, {"edge_voice": "pt-BR-AntonioNeural", "rate": "+0%", "pitch": "+0Hz"})
        for fala_id, texto in linhas.items():
            dst = os.path.join(OUT_VOZES, personagem, f"{fala_id}.mp3")
            tarefas.append(
                sintetizar_linha(
                    texto,
                    perfil["edge_voice"],
                    perfil.get("rate", "+0%"),
                    perfil.get("pitch", "+0Hz"),
                    dst,
                    semaforo,
                )
            )

    # Opcional automatico: dubla tambem todos os briefings das 15 missoes se ZIP 7 estiver unificado
    if os.path.exists(BRIEFINGS_PATH):
        print("=== Briefings encontrados! Adicionando dublagem das 15 missoes ===")
        with open(BRIEFINGS_PATH, "r", encoding="utf-8") as f:
            narr = json.load(f)
        briefings = narr.get("briefings_missoes", {})
        for mission_id, info in briefings.items():
            falas = info.get("falas", [])
            for idx, fala in enumerate(falas):
                chave_ret = fala.get("retrato", "paje")
                perfil = perfis.get(chave_ret, perfis.get("paje"))
                texto = fala.get("texto", "")
                if not texto:
                    continue
                dst = os.path.join(OUT_VOZES, "briefings", f"{mission_id}_{idx:02d}.mp3")
                tarefas.append(
                    sintetizar_linha(
                        texto,
                        perfil["edge_voice"],
                        perfil.get("rate", "+0%"),
                        perfil.get("pitch", "+0Hz"),
                        dst,
                        semaforo,
                    )
                )

    print(f"Total de falas agendadas: {len(tarefas)}")
    await asyncio.gather(*tarefas)
    print("Concluido! Todos os arquivos .mp3 foram salvos em assets/audio/vozes/.")


if __name__ == "__main__":
    asyncio.run(main())
