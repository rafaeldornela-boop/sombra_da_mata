#!/usr/bin/env python3
"""
fatiar_ui_pack.py — Recortador automatico do Kit de UI (Sombra da Mata - Godot 4)

Como usar:
1. Coloque suas artes originais dentro da pasta `raw_ui/` com os nomes abaixo
   (pode colocar todas ou apenas as que quiser atualizar):
   - raw_ui/aldeia_16x9.png           -> copia/redimensiona para assets/sprites/ui/aldeia_panoramica_16x9.png
   - raw_ui/tela_titulo_16x9.png      -> copia/redimensiona para assets/sprites/ui/tela_titulo_16x9.png
   - raw_ui/icones_aldeia_4x3.png     -> fatia os 12 icones em PNG transparente 256x256
   - raw_ui/kit_ui_madeira_pedra.png  -> fatia painel 9-slice, moldura 1:1, 3 botoes, barra HUD e barra de progresso
   - raw_ui/logo_sombra_da_mata.png   -> remove margens sobrando e salva em assets/sprites/ui/logo_sombra_da_mata.png
   - raw_ui/icone_executavel.png      -> gera icon.png (256x256) e icon.ico (Windows multi-resolucao) na raiz

2. Execute na raiz do projeto:
   python ferramentas/fatiar_ui_pack.py
"""
import os
import sys
import numpy as np
from PIL import Image

try:
    import cv2
    HAS_CV2 = True
except ImportError:
    HAS_CV2 = False

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAW_DIR = os.path.join(ROOT, "raw_ui")
UI_DIR = os.path.join(ROOT, "assets", "sprites", "ui")
KIT_DIR = os.path.join(UI_DIR, "kit_ui")
ICONS_DIR = os.path.join(UI_DIR, "icones_aldeia")

os.makedirs(KIT_DIR, exist_ok=True)
os.makedirs(ICONS_DIR, exist_ok=True)

ICON_NAMES_4X3 = [
    "icone_mantimentos.png",
    "icone_botanica.png",
    "icone_espolio.png",
    "icone_harmonia.png",
    "icone_fogueira_conselho.png",
    "icone_oca_paje.png",
    "icone_casa_ervas.png",
    "icone_oficina_guerrilha.png",
    "icone_terreiro_treino.png",
    "icone_cais_canoa.png",
    "icone_alerta_trauma.png",
    "icone_pesquisa_ancestral.png",
]


def remove_background_rgba(pil_img: Image.Image) -> Image.Image:
    """Remove fundo solido (branco, cinza/xadrez ou escuro uniforme) preservando transparencia nativa."""
    rgba = pil_img.convert("RGBA")
    arr = np.array(rgba)
    # Se ja tem transparencia real significativa, apenas retorna
    if np.mean(arr[:, :, 3] < 20) > 0.08:
        return rgba

    rgb = arr[:, :, :3].astype(np.float32)
    h, w, _ = rgb.shape
    # Amostra os 4 cantos para detectar a cor dominante de fundo
    corners = np.concatenate([
        rgb[:12, :12].reshape(-1, 3),
        rgb[:12, -12:].reshape(-1, 3),
        rgb[-12:, :12].reshape(-1, 3),
        rgb[-12:, -12:].reshape(-1, 3),
    ], axis=0)
    bg_med = np.median(corners, axis=0)
    lum = rgb.mean(axis=2)
    chroma = rgb.max(axis=2) - rgb.min(axis=2)

    # Detecta se e fundo claro/xadrez ou cor solida dos cantos
    if bg_med.mean() > 175 and (bg_med.max() - bg_med.min()) < 22:
        bg_mask = (lum > 170) & (chroma < 18)
    else:
        dist = np.linalg.norm(rgb - bg_med[None, None, :], axis=2)
        bg_mask = dist < 28.0

    if HAS_CV2:
        num, labels = cv2.connectedComponents(bg_mask.astype(np.uint8), connectivity=4)
        border = (
            set(np.unique(labels[0, :]))
            | set(np.unique(labels[-1, :]))
            | set(np.unique(labels[:, 0]))
            | set(np.unique(labels[:, -1]))
        )
        border.discard(0)
        is_bg = np.isin(labels, list(border))
        alpha = np.where(is_bg, 0, 255).astype(np.uint8)
        # Suavizacao de 1px na borda
        eroded = cv2.erode(alpha, np.ones((3, 3), np.uint8), iterations=1)
        edge = (alpha > 0) & (eroded == 0)
        alpha[edge] = np.where(lum[edge] > 170, 90, 210).astype(np.uint8)
    else:
        alpha = np.where(bg_mask, 0, 255).astype(np.uint8)

    out = arr.copy()
    out[:, :, 3] = alpha
    return Image.fromarray(out, mode="RGBA")


def trim_rgba(img: Image.Image, pad: int = 4) -> Image.Image:
    arr = np.array(img.convert("RGBA"))
    nz = np.argwhere(arr[:, :, 3] > 16)
    if nz.size == 0:
        return img
    y0, x0 = nz.min(axis=0)
    y1, x1 = nz.max(axis=0) + 1
    y0 = max(0, y0 - pad)
    x0 = max(0, x0 - pad)
    y1 = min(arr.shape[0], y1 + pad)
    x1 = min(arr.shape[1], x1 + pad)
    return Image.fromarray(arr[y0:y1, x0:x1], mode="RGBA")


def center_in_square(img: Image.Image, size: int = 256, pad: int = 12) -> Image.Image:
    trimmed = trim_rgba(img, pad=2)
    tw, th = trimmed.size
    max_s = size - pad * 2
    scale = min(max_s / max(tw, 1), max_s / max(th, 1))
    resized = trimmed.resize((max(1, int(tw * scale)), max(1, int(th * scale))), Image.Resampling.LANCZOS)
    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    canvas.paste(resized, ((size - resized.width) // 2, (size - resized.height) // 2), resized)
    return canvas


def process_backgrounds():
    for src_name, dst_name in [
        ("aldeia_16x9.png", "aldeia_panoramica_16x9.png"),
        ("tela_titulo_16x9.png", "tela_titulo_16x9.png"),
    ]:
        src = os.path.join(RAW_DIR, src_name)
        if os.path.exists(src):
            img = Image.open(src).convert("RGB").resize((1920, 1080), Image.Resampling.LANCZOS)
            dst = os.path.join(UI_DIR, dst_name)
            img.save(dst, "PNG", optimize=True)
            print(f"[OK] Fundo 16:9 salvo: {dst}")


def process_logo():
    src = os.path.join(RAW_DIR, "logo_sombra_da_mata.png")
    if os.path.exists(src):
        img = trim_rgba(remove_background_rgba(Image.open(src)), pad=8)
        dst = os.path.join(UI_DIR, "logo_sombra_da_mata.png")
        img.save(dst, "PNG", optimize=True)
        print(f"[OK] Logotipo PNG transparente salvo: {dst} ({img.size})")


def process_app_icon():
    for candidate in ["icone_executavel.png", "icone_executavel.jpg"]:
        src = os.path.join(RAW_DIR, candidate)
        if os.path.exists(src):
            img = Image.open(src).convert("RGBA")
            w, h = img.size
            side = min(w, h)
            crop = img.crop(((w - side) // 2, (h - side) // 2, (w + side) // 2, (h + side) // 2))
            icon_256 = crop.resize((256, 256), Image.Resampling.LANCZOS)
            icon_png = os.path.join(ROOT, "icon.png")
            icon_ico = os.path.join(ROOT, "icon.ico")
            icon_256.save(icon_png, "PNG", optimize=True)
            icon_256.save(icon_ico, format="ICO", sizes=[(16, 16), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])
            print(f"[OK] Icone do executavel salvo: {icon_png} e {icon_ico}")
            return


def process_12_icons():
    src = os.path.join(RAW_DIR, "icones_aldeia_4x3.png")
    if not os.path.exists(src):
        return
    sheet = remove_background_rgba(Image.open(src))
    w, h = sheet.size
    cw, ch = w / 4.0, h / 3.0
    idx = 0
    for row in range(3):
        for col in range(4):
            box = (int(col * cw), int(row * ch), int((col + 1) * cw), int((row + 1) * ch))
            cell = center_in_square(sheet.crop(box), size=256, pad=14)
            dst = os.path.join(ICONS_DIR, ICON_NAMES_4X3[idx])
            cell.save(dst, "PNG", optimize=True)
            idx += 1
    print(f"[OK] 12 icones recortados em {ICONS_DIR}")


def process_ui_kit_sheet():
    """Fatia a folha do Kit de Molduras/Botoes em madeira e pedra (layout padrao 2x3)."""
    src = os.path.join(RAW_DIR, "kit_ui_madeira_pedra.png")
    if not os.path.exists(src):
        return
    sheet = remove_background_rgba(Image.open(src))
    w, h = sheet.size
    # Regioes proporcionais da folha gerada (superior esq: painel modal, sup dir: moldura retrato,
    # centro dir: 3 estados de botao, inf esq: barra HUD, inf dir: barra progresso)
    regions = {
        "painel_modal.png":     (0.00, 0.00, 0.56, 0.66),
        "moldura_retrato.png":  (0.56, 0.00, 1.00, 0.42),
        "btn_normal.png":       (0.56, 0.42, 1.00, 0.54),
        "btn_hover.png":        (0.56, 0.54, 1.00, 0.66),
        "btn_pressed.png":      (0.56, 0.66, 1.00, 0.78),
        "barra_hud.png":        (0.00, 0.66, 0.62, 1.00),
        "barra_progresso_bg.png": (0.62, 0.78, 1.00, 1.00),
    }
    for fname, (x0, y0, x1, y1) in regions.items():
        crop = trim_rgba(sheet.crop((int(w * x0), int(h * y0), int(w * x1), int(h * y1))), pad=2)
        dst = os.path.join(KIT_DIR, fname)
        crop.save(dst, "PNG", optimize=True)
    print(f"[OK] Kit de UI fatiado em {KIT_DIR}")


def main():
    print("=== Fatiador Automatico de UI — Sombra da Mata ===")
    process_backgrounds()
    process_logo()
    process_app_icon()
    process_12_icons()
    process_ui_kit_sheet()
    print("Concluido! Abra o projeto na Godot 4 e aperte F5.")


if __name__ == "__main__":
    main()
