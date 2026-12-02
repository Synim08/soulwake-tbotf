"""Genera mapas de normales para sprites pixel art (convención OpenGL, la que usa Godot 2D).

Uso: python tools/normal_map.py sprite.png [más.png ...]  ->  escribe sprite_n.png al lado.
La altura sale del canal alfa suavizado (bisel en los bordes) más un poco de luminancia (relieve interno).
"""
import sys
from PIL import Image, ImageFilter

STRENGTH = 2.2


def normal_map(path: str) -> str:
    src = Image.open(path).convert("RGBA")
    w, h = src.size
    alpha = src.getchannel("A").filter(ImageFilter.BoxBlur(1))
    lum = src.convert("L")
    a, l = alpha.load(), lum.load()
    sa = src.getchannel("A").load()

    def height(x, y):
        x, y = min(max(x, 0), w - 1), min(max(y, 0), h - 1)
        return a[x, y] / 255 + 0.35 * (l[x, y] / 255) * (sa[x, y] / 255)

    out = Image.new("RGBA", (w, h))
    px = out.load()
    for y in range(h):
        for x in range(w):
            dx = height(x + 1, y) - height(x - 1, y)
            dy = height(x, y + 1) - height(x, y - 1)
            nx, ny, nz = -dx * STRENGTH, dy * STRENGTH, 1.0  # Y hacia arriba
            n = (nx * nx + ny * ny + nz * nz) ** 0.5
            px[x, y] = (int((nx / n * 0.5 + 0.5) * 255), int((ny / n * 0.5 + 0.5) * 255),
                        int((nz / n * 0.5 + 0.5) * 255), sa[x, y])
    dst = path[:-4] + "_n.png"
    out.save(dst)
    return dst


if __name__ == "__main__":
    for p in sys.argv[1:]:
        print(normal_map(p))
