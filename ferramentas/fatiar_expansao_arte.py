#!/usr/bin/env python3
"""
fatiar_expansao_arte.py — Recortador Automatico do ZIP 10 (Sombra da Mata - Godot 4)

Coloque as 9 imagens geradas na pasta `raw_expansao/` com os nomes abaixo e execute:
    python ferramentas/fatiar_expansao_arte.py

Arquivos esperados em raw_expansao/ (aceita .png ou .jpg/.jpeg):
  1. batedor_sheet                     -> assets/sprites/sheets/batedor_sheet.png (1024x1024 RGBA 4x4)
  2. retrato_batedor                   -> assets/sprites/portraits/retrato_batedor.png (512x512)
  3. capitao_mato_sheet                -> assets/sprites/sheets/capitao_mato_sheet.png (1024x1024 RGBA 4x4)
  4. cao_caca_sheet                    -> assets/sprites/sheets/cao_caca_sheet.png (1024x1024 RGBA 4x4)
  5. jurupari_sheet                    -> assets/sprites/sheets/jurupari_sheet.png (1024x1024 RGBA 4x4)
  6. espiritos_extras_3x1              -> 3 PNGs transparentes em assets/sprites/vfx/
  7. icones_habilidades_espiritos_4x3  -> 12 PNGs transparentes em assets/sprites/ui/icones_habilidades/
  8. icones_itens_status_4x3           -> 12 PNGs transparentes em assets/sprites/ui/icones_itens_status/
  9. botoes_taticos_hud_4x3            -> 12 PNGs transparentes em assets/sprites/ui/botoes_taticos/
"""
import os
import numpy as np
from PIL import Image

try:
    import cv2
    HAS_CV2 = True
except ImportError:
    HAS_CV2 = False

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAW = os.path.join(ROOT, "raw_expansao")

HAB_NAMES = [
    "hab_lanceiro_lanca.png",
    "hab_arqueiro_arco.png",
    "hab_curandeiro_ervas.png",
    "hab_paje_maraca.png",
    "hab_batedor_armadilha.png",
    "esp_onca_pintada.png",
    "esp_jiboia.png",
    "esp_harpia.png",
    "esp_tamandua_bandeira.png",
    "esp_lobo_guara.png",
    "esp_tatu_canastra.png",
    "hab_isca_sonora.png",
]

ITEM_STATUS_NAMES = [
    "item_cataplasmas.png",
    "item_ervas_rituais.png",
    "item_flechas_incendiarias.png",
    "item_dardos_curare.png",
    "item_iscas_sonoras.png",
    "item_armadilhas_estaca.png",
    "item_pontas_aco.png",
    "item_tonico_estamina.png",
    "status_hemorragia.png",
    "status_veneno.png",
    "status_queimadura.png",
    "status_desequilibrio.png",
]

BTN_NAMES = [
    "btn_postura_agressivo.png",
    "btn_postura_defensivo.png",
    "btn_postura_furtivo.png",
    "btn_postura_foco.png",
    "btn_grupo_coeso.png",
    "btn_grupo_subgrupos.png",
    "btn_grupo_individual.png",
    "btn_alternar_furtivo.png",
    "btn_pausa_tatica.png",
    "btn_montar_tocaia.png",
    "btn_extracao_canoa.png",
    "btn_opcoes_pedra.png",
]

SPIRIT_NAMES = [
    "espirito_tamandua_bandeira.png",
    "espirito_lobo_guara.png",
    "espirito_tatu_canastra.png",
]


def find_raw(stem: str):
    for ext in [".png", ".jpg", ".jpeg", ".webp"]:
        p = os.path.join(RAW, stem + ext)
        if os.path.exists(p):
            return p
    return None


def remove_white_bg(pil_img: Image.Image, thresh: int = 236) -> Image.Image:
    rgba = pil_img.convert("RGBA")
    arr = np.array(rgba)
    if np.mean(arr[:, :, 3] < 20) > 0.08:
        return rgba
    rgb = arr[:, :, :3].astype(np.int16)
    lum = rgb.mean(axis=2)
    chroma = rgb.max(axis=2) - rgb.min(axis=2)
    bg_cand = (lum >= thresh) & (chroma <= 22)

    if HAS_CV2:
        _, labels = cv2.connectedComponents(bg_cand.astype(np.uint8), connectivity=4)
        border = (
            set(np.unique(labels[0, :]))
            | set(np.unique(labels[-1, :]))
            | set(np.unique(labels[:, 0]))
            | set(np.unique(labels[:, -1]))
        )
        border.discard(0)
        is_bg = np.isin(labels, list(border))
        alpha = np.where(is_bg, 0, 255).astype(np.uint8)
        # Soft anti-aliased edge cleanup
        eroded = cv2.erode(alpha, np.ones((3, 3), np.uint8), iterations=1)
        edge = (alpha > 0) & (eroded == 0)
        alpha[edge] = np.where((lum[edge] > 215) & (chroma[edge] < 25), 75, 225).astype(np.uint8)
    else:
        alpha = np.where(bg_cand, 0, 255).astype(np.uint8)

    out = arr.copy()
    out[:, :, 3] = alpha
    return Image.fromarray(out, mode="RGBA")


def trim_rgba(img: Image.Image, pad: int = 2) -> Image.Image:
    arr = np.array(img.convert("RGBA"))
    nz = np.argwhere(arr[:, :, 3] > 20)
    if nz.size == 0:
        return img
    y0, x0 = nz.min(axis=0)
    y1, x1 = nz.max(axis=0) + 1
    y0 = max(0, y0 - pad)
    x0 = max(0, x0 - pad)
    y1 = min(arr.shape[0], y1 + pad)
    x1 = min(arr.shape[1], x1 + pad)
    return Image.fromarray(arr[y0:y1, x0:x1], mode="RGBA")


def fit_square(img: Image.Image, size: int, pad: int = 8) -> Image.Image:
    tr = trim_rgba(img, pad=2)
    tw, th = tr.size
    avail = size - pad * 2
    scale = min(avail / max(tw, 1), avail / max(th, 1))
    res = tr.resize((max(1, int(tw * scale)), max(1, int(th * scale))), Image.Resampling.LANCZOS)
    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    canvas.paste(res, ((size - res.width) // 2, (size - res.height) // 2), res)
    return canvas


def process_4x4_sheet(stem: str, dst_rel: str):
    src = find_raw(stem)
    if not src:
        return
    clean = remove_white_bg(Image.open(src))
    w, h = clean.size
    cw, ch = w / 4.0, h / 4.0
    out_sheet = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0))
    for r in range(4):
        for c in range(4):
            cell = clean.crop((int(c * cw), int(r * ch), int((c + 1) * cw), int((r + 1) * ch)))
            fitted = fit_square(cell, 256, pad=10)
            out_sheet.paste(fitted, (c * 256, r * 256), fitted)
    dst = os.path.join(ROOT, dst_rel)
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    out_sheet.save(dst, "PNG", optimize=True)
    print(f"[OK] Spritesheet 4x4 RGBA salvo: {dst}")


def process_portrait(stem: str, dst_rel: str):
    src = find_raw(stem)
    if not src:
        return
    img = Image.open(src).convert("RGB").resize((512, 512), Image.Resampling.LANCZOS)
    dst = os.path.join(ROOT, dst_rel)
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    img.save(dst, "PNG", optimize=True)
    print(f"[OK] Retrato 512x512 salvo: {dst}")


def process_3x1_spirits(stem: str):
    src = find_raw(stem)
    if not src:
        return
    clean = remove_white_bg(Image.open(src), thresh=242)
    w, h = clean.size
    cw = w / 3.0
    out_dir = os.path.join(ROOT, "assets", "sprites", "vfx")
    os.makedirs(out_dir, exist_ok=True)
    for i, name in enumerate(SPIRIT_NAMES):
        cell = clean.crop((int(i * cw), 0, int((i + 1) * cw), h))
        fitted = fit_square(cell, 512, pad=16)
        dst = os.path.join(out_dir, name)
        fitted.save(dst, "PNG", optimize=True)
    print(f"[OK] 3 Espiritos-Guia extras recortados em {out_dir}")


def process_4x3_icons(stem: str, names: list, out_rel_dir: str):
    src = find_raw(stem)
    if not src:
        return
    clean = remove_white_bg(Image.open(src))
    w, h = clean.size
    cw, ch = w / 4.0, h / 3.0
    out_dir = os.path.join(ROOT, out_rel_dir)
    os.makedirs(out_dir, exist_ok=True)
    idx = 0
    for r in range(3):
        for c in range(4):
            cell = clean.crop((int(c * cw), int(r * ch), int((c + 1) * cw), int((r + 1) * ch)))
            fitted = fit_square(cell, 256, pad=8)
            fitted.save(os.path.join(out_dir, names[idx]), "PNG", optimize=True)
            idx += 1
    print(f"[OK] 12 icones/botoes recortados em {out_dir}")


def main():
    print("=== Fatiador da Expansao de Arte, Icones e Botoes (ZIP 10) ===")
    process_4x4_sheet("batedor_sheet", "assets/sprites/sheets/batedor_sheet.png")
    process_portrait("retrato_batedor", "assets/sprites/portraits/retrato_batedor.png")
    process_4x4_sheet("capitao_mato_sheet", "assets/sprites/sheets/capitao_mato_sheet.png")
    process_4x4_sheet("cao_caca_sheet", "assets/sprites/sheets/cao_caca_sheet.png")
    process_4x4_sheet("jurupari_sheet", "assets/sprites/sheets/jurupari_sheet.png")
    process_3x1_spirits("espiritos_extras_3x1")
    process_4x3_icons("icones_habilidades_espiritos_4x3", HAB_NAMES, "assets/sprites/ui/icones_habilidades")
    process_4x3_icons("icones_itens_status_4x3", ITEM_STATUS_NAMES, "assets/sprites/ui/icones_itens_status")
    process_4x3_icons("botoes_taticos_hud_4x3", BTN_NAMES, "assets/sprites/ui/botoes_taticos")
    print("Concluido!")


if __name__ == "__main__":
    main()
