"""Texturas pixel art provisionales del Claro (32 px por metro, la densidad de los sprites de Caelan).

Uso: python generar_texturas.py  ->  escribe los PNG en assets/.
"""
from pathlib import Path
import numpy as np
from PIL import Image

OUT = Path(__file__).parent / "assets"
OUT.mkdir(exist_ok=True)
rng = np.random.default_rng(12)


def hexc(h):
    return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], dtype=np.uint8)


def ruido(w, h, celdas, octavas=3):
    total = np.zeros((h, w))
    amp, peso = 1.0, 0.0
    for o in range(octavas):
        c = celdas * 2 ** o
        g = Image.fromarray((rng.random((c + 1, c + 1)) * 255).astype(np.uint8))
        total += amp * np.asarray(g.resize((w, h), Image.BILINEAR), dtype=float) / 255
        peso += amp
        amp *= 0.5
    return total / peso


def paleta(valores, colores):
    """Cuantiza un campo 0..1 a una rampa de colores: el aspecto pixel art sale de aquí."""
    idx = np.clip((valores * len(colores)).astype(int), 0, len(colores) - 1)
    return np.stack([hexc(c) for c in colores])[idx]


def guardar(nombre, rgb, alfa=None):
    if alfa is None:
        Image.fromarray(rgb.astype(np.uint8), "RGB").save(OUT / nombre)
    else:
        Image.fromarray(np.dstack([rgb, alfa]).astype(np.uint8), "RGBA").save(OUT / nombre)


HIERBA = ["#29502e", "#386c37", "#467f3d", "#568f44", "#6ba352"]
TIERRA = ["#6f5238", "#8a6a48", "#9c7a52", "#b08c60"]
CENIZA = ["#3f3d3b", "#504d4a", "#625e59", "#76716a"]

# --- Suelo del claro: 24 × 20 m ---
W, H = 24 * 32, 20 * 32
y, x = np.mgrid[0:H, 0:W]
n = ruido(W, H, 6) * 0.7 + rng.random((H, W)) * 0.3
suelo = paleta(np.clip(n * 1.1 - 0.05, 0, 0.999), HIERBA)
# camino de tierra: entra por abajo y sube hacia la izquierda
cx = W * 0.5 + np.sin(y / H * 3.0) * W * 0.12 - (H - y) / H * W * 0.12
d = np.abs(x - cx) / 40.0 + ruido(W, H, 20, 1) * 0.5
camino = d < 1.0
suelo[camino] = paleta(np.clip(n[camino] * 0.9 + 0.05, 0, 0.999), TIERRA)
borde = (d >= 1.0) & (d < 1.25) & (rng.random((H, W)) < 0.5)
suelo[borde] = hexc("#5c6a38")
# ceniza de la Gran Guerra alrededor de las reliquias (x = 5.5, z = 2.5 en metros)
rx, rz = (5.5 + 12) * 32, (2.5 + 10) * 32
dc = np.hypot((x - rx) * 0.8, y - rz) / 60.0 + ruido(W, H, 10, 2) * 0.9 - 0.3
ceniza = (dc < 0.75) | ((dc < 1.15) & (rng.random((H, W)) < (1.15 - dc) * 2.2))  # borde tramado que se mezcla con la hierba
suelo[ceniza] = paleta(np.clip(n[ceniza], 0, 0.999), CENIZA)
# motas: tréboles claros y florecillas diminutas
motas = (rng.random((H, W)) < 0.004) & ~camino & ~ceniza
suelo[motas] = hexc("#a8d870")
motas2 = (rng.random((H, W)) < 0.0015) & ~camino & ~ceniza
suelo[motas2] = hexc("#f2ecd0")
guardar("suelo.png", suelo)

# --- Texturas repetibles para triplanar (64 px = 2 m) ---
def repetible(colores, celdas, grano=0.3):
    n = ruido(64, 64, celdas) * (1 - grano) + rng.random((64, 64)) * grano
    return paleta(np.clip(n, 0, 0.999), colores)

guardar("hierba.png", repetible(HIERBA, 4))
roca = repetible(["#3e4550", "#525a66", "#6b7480", "#8792a0"], 3, 0.2)
for fila in (13, 31, 47):  # juntas entre losas
    roca[fila, :] = hexc("#2e333c")
for col, (a, b) in [(9, (0, 13)), (37, (13, 31)), (21, (31, 47)), (50, (47, 64))]:
    roca[a:b, col] = hexc("#2e333c")
guardar("roca.png", roca)
corteza = repetible(["#43302a", "#5a4030", "#6e503a"], 2, 0.15)
for c in range(0, 64, 7):
    corteza[:, c] = hexc("#382620")
guardar("corteza.png", corteza)
guardar("hojas.png", repetible(["#24502c", "#2f6b35", "#3f8a3e", "#5aa64a", "#7cc25c"], 5, 0.45))
guardar("oxido.png", repetible(["#5a3424", "#7a4a2c", "#94603a", "#6d7378"], 3, 0.4))

# --- Sprites pequeños con transparencia ---
def sprite(dibujo, w, h):
    rgb = np.zeros((h, w, 3), np.uint8)
    a = np.zeros((h, w), np.uint8)
    for (px, py), c in dibujo:
        rgb[py, px] = hexc(c)
        a[py, px] = 255
    return rgb, a

def mata(w=16, h=14):
    pts = []
    for b in range(9):
        x0 = rng.integers(2, w - 2)
        alto = rng.integers(5, h)
        inclin = rng.choice([-1, 0, 1])
        for k in range(alto):
            px = int(np.clip(x0 + inclin * (k // 4), 0, w - 1))
            pts.append(((px, h - 1 - k), HIERBA[min(4, 1 + k * 4 // alto)]))
    return sprite(pts, w, h)

guardar("mata.png", *mata())

def flor(petalo, centro):
    pts = [((4, k), "#3f7a3a") for k in range(5, 12)] + [((3, 9), "#4f8f3f"), ((5, 8), "#4f8f3f")]
    for dx, dy in [(-1, 0), (1, 0), (0, -1), (0, 1), (-2, 0), (2, 0), (0, -2), (-1, -1), (1, -1), (-1, 1), (1, 1)]:
        pts.append(((4 + dx, 3 + dy), petalo))
    pts.append(((4, 3), centro))
    return sprite(pts, 9, 12)

for nombre, p, c in [("blanca", "#f4f0e0", "#f2c84a"), ("amarilla", "#f2c84a", "#c07a2a"),
                     ("lila", "#b48ae0", "#f4f0e0"), ("vortice", "#7ff0e0", "#e8fff8")]:
    guardar(f"flor_{nombre}.png", *flor(p, c))

print("texturas en", OUT)
