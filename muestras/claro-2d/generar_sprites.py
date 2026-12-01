"""Sprites 3/4 del Claro en 2D (1 píxel de textura = 1 píxel de mundo, 32 px por metro).

Copia lo que ya existe (suelo, hierba, flores, Caelan), dibuja árboles, tumba y reliquias,
y genera los mapas de normales con tools/normal_map.py.  Uso: python generar_sprites.py
"""
import shutil
import subprocess
import sys
from pathlib import Path
import numpy as np
from PIL import Image

AQUI = Path(__file__).parent
RAIZ = AQUI.parent.parent
OUT = AQUI / "assets"
OUT.mkdir(exist_ok=True)
rng = np.random.default_rng(3)

for f in ["suelo", "mata", "flor_blanca", "flor_amarilla", "flor_lila", "flor_vortice", "roca", "hierba"]:
    shutil.copy(AQUI.parent / "claro-hd2d" / "assets" / f"{f}.png", OUT / f"{f}.png")
# las texturas del 3D esperan un sol fuerte; en 2D se aclaran y se les baja la saturación
for f in ["suelo", "hierba", "mata"]:
    im = np.asarray(Image.open(OUT / f"{f}.png").convert("RGBA")).astype(float)
    rgb = im[..., :3] * 1.16 + 10
    gris = rgb @ np.array([0.3, 0.59, 0.11])
    rgb = rgb * 0.82 + gris[..., None] * 0.18
    im[..., :3] = np.clip(rgb, 0, 255)
    Image.fromarray(im.astype(np.uint8), "RGBA").save(OUT / f"{f}.png")
for d in ["front", "back", "left", "right"]:
    for e in ["idle", "run"]:
        shutil.copy(RAIZ / "juego/realtime/assets/caelan_animations" / f"{d}_{e}.png", OUT / f"caelan_{d}_{e}.png")


def hexc(h):
    return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], dtype=np.uint8)


def lienzo(w, h):
    return np.zeros((h, w, 4), np.uint8)


def guardar(nombre, img):
    Image.fromarray(img, "RGBA").save(OUT / nombre)
    return OUT / nombre


LUZ = np.array([-0.6, -0.8])  # el sol viene de arriba a la izquierda
HOJAS = ["#1d4426", "#26562c", "#2f6b35", "#3f8a3e", "#5aa64a", "#7cc25c"]
PIEDRA = ["#525a66", "#6b7480", "#8792a0", "#a3adb8", "#c3cbd2"]
OXIDO = ["#4a2a1e", "#6a3e26", "#8a5634", "#a8703f"]


def sombreado(campo_luz, colores):
    idx = np.clip((campo_luz * len(colores)).astype(int), 0, len(colores) - 1)
    return np.stack([hexc(c) for c in colores])[idx]


def copa(w, h, n_bultos):
    """Copa de árbol vista en 3/4: bultos redondos iluminados desde arriba a la izquierda."""
    img = lienzo(w, h)
    yy, xx = np.mgrid[0:h, 0:w]
    altura = np.zeros((h, w))
    for _ in range(n_bultos):
        cx, cy = rng.uniform(0.25, 0.75) * w, rng.uniform(0.3, 0.7) * h
        r = rng.uniform(0.2, 0.32) * min(w, h * 1.3)
        d = np.hypot(xx - cx, (yy - cy) * 1.15) / r
        altura = np.maximum(altura, np.sqrt(np.clip(1 - d ** 2, 0, 1)))
    dentro = altura > 0
    gy, gx = np.gradient(altura)
    luz = 0.55 + (-gx * LUZ[0] - gy * LUZ[1]) * 14.0 + altura * 0.2 + rng.random((h, w)) * 0.18 - 0.2
    rgb = sombreado(np.clip(luz, 0, 0.999), HOJAS)
    borde = dentro & ~(np.roll(dentro, -1, 0) & np.roll(dentro, 1, 0) & np.roll(dentro, -1, 1) & np.roll(dentro, 1, 1))
    rgb[borde] = hexc("#163a20")
    img[..., :3] = rgb
    img[..., 3] = np.where(dentro, 255, 0)
    return img


def tronco(w=22, h=64):
    img = lienzo(w, h)
    for y in range(h):
        ancho = w / 2 - 3 + (y / h) ** 3 * 4  # raíces que se abren abajo
        for x in range(w):
            t = (x - w / 2) / ancho
            if abs(t) <= 1:
                luz = 0.55 - t * 0.45 + rng.random() * 0.12
                c = sombreado(np.array([min(0.999, max(0, luz))]), ["#2e211b", "#43302a", "#5a4030", "#6e503a"])[0]
                if x % 5 == 0 and abs(t) < 0.8:
                    c = hexc("#382620")
                img[y, x, :3] = c
                img[y, x, 3] = 255
    return img


def caja_34(img, x, y, w, alto_frente, fondo, colores, rugosidad=0.12):
    """Bloque en 3/4: cara superior clara, cara frontal oscura, borde izquierdo con luz."""
    for yy in range(fondo):
        for xx in range(w):
            v = 0.8 + rng.random() * rugosidad - (yy / fondo) * 0.1
            img[y + yy, x + xx, :3] = sombreado(np.array([min(0.999, v)]), colores)[0]
            img[y + yy, x + xx, 3] = 255
    for yy in range(alto_frente):
        for xx in range(w):
            v = 0.35 - yy / alto_frente * 0.15 + (0.15 if xx < 2 else 0) + rng.random() * rugosidad
            img[y + fondo + yy, x + xx, :3] = sombreado(np.array([min(0.999, max(0, v))]), colores)[0]
            img[y + fondo + yy, x + xx, 3] = 255
    img[y + fondo, x:x + w, :3] = hexc(colores[-1])  # arista iluminada


def tumba():
    img = lienzo(48, 50)
    caja_34(img, 4, 30, 40, 12, 8, PIEDRA)
    caja_34(img, 9, 17, 30, 11, 7, PIEDRA)
    caja_34(img, 14, 5, 20, 10, 6, PIEDRA)
    for yy in range(26, 31):  # runa del Vórtice en la piedra central
        img[yy, 23:25, :3] = hexc("#53CFC0")
    img[27, 21:27, :3] = hexc("#53CFC0")
    img[38:42, 6:10, :3] = hexc("#5f8f4a")  # musgo
    img[24:26, 30:34, :3] = hexc("#5f8f4a")
    return img


def linea(img, a, b, color, grosor=1):
    n = int(max(abs(b[0] - a[0]), abs(b[1] - a[1]))) + 1
    for t in np.linspace(0, 1, n):
        x, y = int(round(a[0] + (b[0] - a[0]) * t)), int(round(a[1] + (b[1] - a[1]) * t))
        img[y:y + grosor, x:x + grosor, :3] = hexc(color)
        img[y:y + grosor, x:x + grosor, 3] = 255


def espada(inclin):
    img = lienzo(28, 46)
    base, punta = (14, 45), (14 + inclin, 6)
    linea(img, base, punta, OXIDO[2], 3)
    linea(img, (base[0] + 1, base[1]), (punta[0] + 1, punta[1]), OXIDO[3], 1)  # filo con luz
    gx, gy = punta[0], punta[1] + 3
    linea(img, (gx - 7, gy + 1), (gx + 7, gy - 1), OXIDO[1], 2)
    linea(img, (gx, gy - 6), (gx, gy), "#43302a", 2)
    return img


def casco():
    img = lienzo(26, 20)
    yy, xx = np.mgrid[0:20, 0:26]
    d = np.hypot((xx - 13) / 12, (yy - 13) / 10)
    dentro = (d < 1) & (yy < 16)
    luz = 0.75 - (xx - 13) / 26 - (yy - 8) / 30 + rng.random((20, 26)) * 0.15
    img[..., :3] = sombreado(np.clip(luz, 0, 0.999), OXIDO)
    img[..., 3] = np.where(dentro, 255, 0)
    img[14:16, 2:24, :3] = hexc(OXIDO[0])
    return img


def estandarte():
    img = lienzo(40, 80)
    linea(img, (8, 79), (14, 2), "#43302a", 2)
    tela = ["#6e3a34", "#8a4a40", "#a06a5a", "#b8988a"]
    for y in range(6, 40):
        for x in range(15, 15 + 22 - max(0, (y - 30)) * 2):
            if (x + y) % 9 == 0 and y > 26:
                continue  # jirones
            v = 0.6 - (x - 15) / 50 + np.sin(y * 0.4 + x * 0.2) * 0.12 + rng.random() * 0.1
            img[y, x, :3] = sombreado(np.array([min(0.999, max(0, v))]), tela)[0]
            img[y, x, 3] = 255
    return img


def roca_cara(w=128, h=64):
    """Cara de roca de la ladera: losas irregulares (Voronoi) con la arista de arriba iluminada."""
    pts = np.column_stack([rng.uniform(0, w, 26), rng.uniform(0, h, 26)])
    pts = np.vstack([pts + [dx, 0] for dx in (-w, 0, w)])  # repetible en horizontal
    yy, xx = np.mgrid[0:h, 0:w]
    d = np.hypot(xx[..., None] - pts[:, 0], (yy[..., None] - pts[:, 1]) * 1.6)
    orden = np.sort(d, axis=-1)
    celda = np.argmin(d, axis=-1) % 26
    borde = (orden[..., 1] - orden[..., 0]) < 1.6
    tono = rng.uniform(0.35, 0.75, 26)[celda]
    cy = pts[np.argmin(d, axis=-1), 1]
    luz = tono + np.clip((cy - yy) / 14.0, -0.25, 0.3) + rng.random((h, w)) * 0.1 - yy / h * 0.18
    img = lienzo(w, h)
    img[..., :3] = sombreado(np.clip(luz, 0, 0.999), ["#3a3f48", "#4c535e", "#5f6773", "#757e8a", "#8d96a1"])
    img[borde, :3] = hexc("#262a31")
    musgo = (yy < 10 + rng.random((h, w)) * 8) & (rng.random((h, w)) < 0.35) & ~borde
    img[musgo, :3] = hexc("#56804a")
    img[..., 3] = 255
    return img


rutas = [guardar(f"copa_{i}.png", copa(*tam)) for i, tam in enumerate([(118, 92, 6), (100, 80, 5), (132, 100, 7)])]
rutas += [guardar("roca_cara.png", roca_cara()), guardar("tronco.png", tronco()), guardar("tumba.png", tumba()), guardar("espada_a.png", espada(5)),
          guardar("espada_b.png", espada(-7)), guardar("casco.png", casco()), guardar("estandarte.png", estandarte())]
rutas += [p for p in sorted(OUT.glob("caelan_*.png")) if not p.stem.endswith("_n")]  # no reprocesar los mapas de normales
subprocess.run([sys.executable, str(RAIZ / "tools/normal_map.py"), *map(str, rutas)], check=True)
