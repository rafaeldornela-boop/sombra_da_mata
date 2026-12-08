"""
Utilitario opcional para limpar o fundo (branco, cinza ou quadriculado) dos
spritesheets ilustrados gerados e salvar em PNG transparente (RGBA).

Uso:
  1. Instale o Pillow se ainda nao tiver:  pip install pillow
  2. Coloque as imagens baixadas em uma pasta (ex: ./originais/)
  3. Rode:  python ferramentas/preparar_sprites.py ./originais ./assets/sprites/sheets
"""

import os
import sys
from collections import deque
from PIL import Image


def is_bg_pixel(r: int, g: int, b: int, bg_samples: list[tuple[int, int, int]], tol: int = 34) -> bool:
    for br, bg, bb in bg_samples:
        if abs(r - br) <= tol and abs(g - bg) <= tol and abs(b - bb) <= tol:
            return True
    return False


def remove_background_floodfill(input_path: str, output_path: str, tol: int = 36) -> None:
    img = Image.open(input_path).convert("RGBA")
    w, h = img.size
    px = img.load()

    # Coleta cores de borda (suporta fundo branco, cinza solido e quadriculado xadrez)
    samples_set = set()
    for x in range(0, w, max(1, w // 40)):
        for y in (0, 1, 2, 16, h - 1, h - 2):
            if 0 <= y < h:
                r, g, b, _ = px[x, y]
                samples_set.add((r, g, b))
    for y in range(0, h, max(1, h // 40)):
        for x in (0, 1, 2, 16, w - 1, w - 2):
            if 0 <= x < w:
                r, g, b, _ = px[x, y]
                samples_set.add((r, g, b))

    # Reduz amostras para cores neutras/predominantes das bordas (evita apagar partes do personagem)
    bg_samples = []
    for c in samples_set:
        if max(c) - min(c) <= 28:  # Branco, cinza ou bege neutro de fundo
            bg_samples.append(c)
    if not bg_samples:
        bg_samples = list(samples_set)[:6]

    visited = bytearray(w * h)
    q = deque()

    def try_seed(sx: int, sy: int):
        idx = sy * w + sx
        if not visited[idx]:
            r, g, b, a = px[sx, sy]
            if is_bg_pixel(r, g, b, bg_samples, tol):
                visited[idx] = 1
                q.append((sx, sy))

    for x in range(w):
        try_seed(x, 0)
        try_seed(x, h - 1)
    for y in range(h):
        try_seed(0, y)
        try_seed(w - 1, y)

    while q:
        x, y = q.popleft()
        px[x, y] = (0, 0, 0, 0)
        for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
            if 0 <= nx < w and 0 <= ny < h:
                idx = ny * w + nx
                if not visited[idx]:
                    r, g, b, a = px[nx, ny]
                    if is_bg_pixel(r, g, b, bg_samples, tol):
                        visited[idx] = 1
                        q.append((nx, ny))

    img.save(output_path, "PNG")
    print(f"[OK] Salvo transparente: {output_path} ({w}x{h})")


def main():
    if len(sys.argv) < 3:
        print("Uso: python preparar_sprites.py <pasta_entrada> <pasta_saida>")
        sys.exit(1)

    in_dir, out_dir = sys.argv[1], sys.argv[2]
    os.makedirs(out_dir, exist_ok=True)
    for fn in sorted(os.listdir(in_dir)):
        if fn.lower().endswith((".png", ".jpg", ".jpeg", ".webp")):
            stem = os.path.splitext(fn)[0]
            remove_background_floodfill(
                os.path.join(in_dir, fn),
                os.path.join(out_dir, stem + ".png"),
            )


if __name__ == "__main__":
    main()
