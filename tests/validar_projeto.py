#!/usr/bin/env python3
"""Validador estrutural de integridade do projeto Sombra da Mata."""

from __future__ import annotations

import json
import pathlib
import re
import sys


ROOT: pathlib.Path = pathlib.Path(__file__).resolve().parent.parent

ESPERADAS_MISSOES: list[str] = [
    "m01_sabotagem_polvora",
    "m02_alianca_cachoeiras",
    "m03_ervas_ruinas",
    "m04_rastros_curupira",
    "m05_ponte_ilha",
    "m06_fogo_cruzado_boitata",
    "m07_emboscada_foz",
    "m08_defesa_litoral_sul",
    "m09_pantano_corpo_seco",
    "m10_bloqueio_bandeira_norte",
    "m11_resgate_gaiolas",
    "m12_ritual_samauma",
    "m13_covil_mapinguari",
    "m14_assalto_forte",
    "m15_fogo_nas_caravelas",
]

TIPOS_OBJETIVO_VALIDOS: set[str] = {
    "sabotagem",
    "resgate",
    "embarcacao",
    "defesa",
    "coleta",
    "ritual",
    "canhao",
    "caravela",
    "chefe",
    "interceptacao",
}

INTERACOES_VALIDAS: set[str] = {"destruir", "interagir", "defender", "abater"}
CONDICOES_VITORIA_VALIDAS: set[str] = {"todos_objetivos_e_extracao", "todos_objetivos"}


def _iter_arquivos(suffixes: tuple[str, ...]) -> list[pathlib.Path]:
    out: list[pathlib.Path] = []
    for path in ROOT.rglob("*"):
        if not path.is_file():
            continue
        parts = set(path.relative_to(ROOT).parts)
        if ".git" in parts or ".godot" in parts:
            continue
        if path.suffix.lower() in suffixes:
            out.append(path)
    return sorted(out)


def _remover_strings_e_comentarios_gd(texto: str) -> list[tuple[int, str]]:
    """Retorna linhas de codigo GDScript sem literais de string nem comentarios."""
    linhas_limpas: list[tuple[int, str]] = []
    in_multiline: str = ""
    for idx, linha in enumerate(texto.splitlines(), start=1):
        out_chars: list[str] = []
        i = 0
        n = len(linha)
        in_str: str = ""
        while i < n:
            ch = linha[i]
            if in_multiline:
                if linha[i : i + 3] == in_multiline:
                    in_multiline = ""
                    i += 3
                    continue
                i += 1
                continue
            if in_str:
                if ch == "\\" and i + 1 < n:
                    i += 2
                    continue
                if ch == in_str:
                    in_str = ""
                i += 1
                continue
            if ch == "#":
                break
            if linha[i : i + 3] in ('"""', "'''"):
                in_multiline = linha[i : i + 3]
                i += 3
                continue
            if ch in ('"', "'"):
                in_str = ch
                i += 1
                continue
            out_chars.append(ch)
            i += 1
        linhas_limpas.append((idx, "".join(out_chars)))
    return linhas_limpas


def validar_jsons() -> list[str]:
    erros: list[str] = []
    arquivos = _iter_arquivos((".json",))
    for path in arquivos:
        try:
            json.loads(path.read_text(encoding="utf-8"))
        except Exception as exc:
            erros.append(f"JSON invalido em {path.relative_to(ROOT)}: {exc}")
    print(f"[OK] {len(arquivos)} arquivo(s) JSON verificados.")
    return erros


def validar_referencias_res() -> list[str]:
    erros: list[str] = []
    pat = re.compile(r'"(res://[^"\r\n]+)"')
    arquivos = _iter_arquivos((".gd", ".tscn"))
    total_refs = 0
    for path in arquivos:
        texto = path.read_text(encoding="utf-8", errors="ignore")
        for m in pat.finditer(texto):
            ref = m.group(1)
            rel = ref[len("res://") :]
            if rel == "" or rel.endswith("/"):
                target = ROOT / rel.rstrip("/")
                if not target.exists():
                    erros.append(f"Diretorio res:// ausente em {path.relative_to(ROOT)}: {ref}")
                total_refs += 1
                continue
            target = ROOT / rel
            if target.exists():
                total_refs += 1
                continue
            # Suporta caminhos-base de audio sem extensao usados por audio_manager.gd
            if path.name == "audio_manager.gd":
                if any((ROOT / f"{rel}{ext}").exists() for ext in (".ogg", ".wav", ".mp3")):
                    total_refs += 1
                    continue
            # Suporta referencias opcionais explicitamente protegidas por ResourceLoader.exists / FileAccess.file_exists
            if path.suffix.lower() == ".gd":
                const_match = re.search(
                    rf"(?:const|var)\s+([A-Za-z0-9_]+)\s*:\s*String\s*=\s*\"{re.escape(ref)}\"",
                    texto,
                )
                if const_match:
                    sym = const_match.group(1)
                    if (
                        f"ResourceLoader.exists({sym})" in texto
                        or f"FileAccess.file_exists({sym})" in texto
                    ):
                        total_refs += 1
                        continue
            erros.append(f"Referencia res:// ausente em {path.relative_to(ROOT)}: {ref}")
            total_refs += 1
    print(f"[OK] {total_refs} referencias res:// em {len(arquivos)} arquivo(s) .gd/.tscn verificadas.")
    return erros


def validar_zero_inferencia_gd() -> list[str]:
    erros: list[str] = []
    arquivos = _iter_arquivos((".gd",))
    for path in arquivos:
        texto = path.read_text(encoding="utf-8", errors="ignore")
        for num_linha, codigo in _remover_strings_e_comentarios_gd(texto):
            if ":=" in codigo:
                erros.append(f"Operador ':=' proibido em {path.relative_to(ROOT)}:{num_linha}: {codigo.strip()}")
    print(f"[OK] {len(arquivos)} script(s) .gd verificados para zero ':='.")
    return erros


def validar_consistencia_missoes() -> list[str]:
    erros: list[str] = []
    camp_path = ROOT / "data" / "campanha" / "campanha_missoes.json"
    reg_path = ROOT / "data" / "mapas" / "registro_mapas.json"
    if not camp_path.exists():
        return [f"Arquivo ausente: {camp_path}"]
    if not reg_path.exists():
        return [f"Arquivo ausente: {reg_path}"]

    camp_data = json.loads(camp_path.read_text(encoding="utf-8"))
    reg_data = json.loads(reg_path.read_text(encoding="utf-8"))
    missoes = camp_data.get("missoes_principais", [])
    mapa_por_missao = reg_data.get("mapa_por_missao", {})

    por_id: dict[str, dict] = {}
    for m in missoes:
        mid = str(m.get("id", ""))
        if not mid:
            erros.append("Missao sem campo 'id' em campanha_missoes.json")
            continue
        if mid in por_id:
            erros.append(f"ID de missao duplicado: {mid}")
        por_id[mid] = m

    for esperada in ESPERADAS_MISSOES:
        if esperada not in por_id:
            erros.append(f"Missao obrigatoria ausente: {esperada}")

    if len(por_id) != 15:
        erros.append(f"Esperadas 15 missoes principais, encontradas {len(por_id)}")

    # Valida requisitos e grafo aciclico (0 = nao visitado, 1 = visitando, 2 = fechado)
    estado: dict[str, int] = {mid: 0 for mid in por_id}

    def dfs(node: str) -> None:
        estado[node] = 1
        reqs = por_id[node].get("pre_requisitos", por_id[node].get("requisitos", []))
        for req in reqs:
            req_id = str(req)
            if req_id not in por_id:
                erros.append(f"Missao {node} aponta pre_requisito inexistente: {req_id}")
                continue
            if estado[req_id] == 1:
                erros.append(f"Ciclo detectado em pre_requisitos envolvendo {node} -> {req_id}")
            elif estado[req_id] == 0:
                dfs(req_id)
        estado[node] = 2

    for mid in por_id:
        if estado[mid] == 0:
            dfs(mid)

    ids_objetivos_globais: set[str] = set()
    props_dir = ROOT / "assets" / "sprites" / "props"

    for mid, m in por_id.items():
        cena = str(m.get("cena_tatica", ""))
        if not cena.startswith("res://") or not (ROOT / cena[len("res://") :]).exists():
            erros.append(f"Missao {mid} com cena_tatica ausente: {cena}")

        cena_reg = str(mapa_por_missao.get(mid, ""))
        if not cena_reg.startswith("res://") or not (ROOT / cena_reg[len("res://") :]).exists():
            erros.append(f"Missao {mid} ausente ou invalida em registro_mapas.json: {cena_reg}")

        cond_vit = str(m.get("condicao_vitoria", ""))
        if cond_vit not in CONDICOES_VITORIA_VALIDAS:
            erros.append(f"Missao {mid} com condicao_vitoria invalida: '{cond_vit}'")

        objs = m.get("objetivos_taticos", [])
        if not isinstance(objs, list) or len(objs) == 0:
            erros.append(f"Missao {mid} sem objetivos_taticos nao vazios")
        else:
            for obj in objs:
                oid = str(obj.get("id", ""))
                tipo = str(obj.get("tipo", ""))
                rotulo = str(obj.get("rotulo", "")).strip()
                interacao = str(obj.get("interacao", ""))
                visual = str(obj.get("visual", ""))
                ancora_idx = obj.get("ancora_idx", -1)
                if not oid:
                    erros.append(f"Missao {mid} possui objetivo sem id")
                elif oid in ids_objetivos_globais:
                    erros.append(f"ID de objetivo duplicado globalmente: {oid}")
                else:
                    ids_objetivos_globais.add(oid)
                if tipo not in TIPOS_OBJETIVO_VALIDOS:
                    erros.append(f"Objetivo {oid} ({mid}) com tipo invalido: {tipo}")
                if not rotulo:
                    erros.append(f"Objetivo {oid} ({mid}) sem rotulo")
                if interacao not in INTERACOES_VALIDAS:
                    erros.append(f"Objetivo {oid} ({mid}) com interacao invalida: {interacao}")
                if not isinstance(ancora_idx, int) or ancora_idx < 0:
                    erros.append(f"Objetivo {oid} ({mid}) com ancora_idx invalido: {ancora_idx}")
                if not visual or not (props_dir / visual).exists():
                    erros.append(f"Objetivo {oid} ({mid}) com visual ausente em props/: {visual}")

        comp = m.get("composicao_inimigos", [])
        if not isinstance(comp, list) or len(comp) == 0:
            erros.append(f"Missao {mid} sem composicao_inimigos nao vazia")

    print(f"[OK] Consistencia das {len(por_id)} missoes e {len(ids_objetivos_globais)} objetivos taticos verificada.")
    return erros


def main() -> int:
    todas_falhas: list[str] = []
    todas_falhas.extend(validar_jsons())
    todas_falhas.extend(validar_referencias_res())
    todas_falhas.extend(validar_zero_inferencia_gd())
    todas_falhas.extend(validar_consistencia_missoes())

    if todas_falhas:
        print("\n=== FALHAS ENCONTRADAS ===")
        for f in todas_falhas:
            print(f"[FALHA] {f}")
        print(f"Total de falhas: {len(todas_falhas)}")
        return 1

    print("\nVALIDACAO DO PROJETO: 0 FALHAS.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
