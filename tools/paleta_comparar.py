"""Comparación de paleta (D35): recolorea una captura con la paleta propuesta, sin tocar el juego.

Cada píxel se clasifica por su tono (verde, tierra/madera o neutro) y se lleva a una rampa de la
paleta según su luminosidad; las sombras se enfrían hacia azul y ciruela. Los acentos (turquesa,
magenta, ámbar) se conservan.

Uso: python tools/paleta_comparar.py captura.png [más.png ...] salida.png
"""
import sys
import colorsys
import numpy as np
from PIL import Image


def hexa(h):
    return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], float) / 255


# Rampas de oscuro a claro.
BOSQUE = [hexa(c) for c in ["#0d1a1f", "#163033", "#21443d", "#335a47", "#4f7556", "#7c9673"]]
TIERRA = [hexa(c) for c in ["#1c1416", "#3a2a28", "#5c4335", "#7d6148", "#a58a66", "#cdb994"]]
NEUTRO = [hexa(c) for c in ["#111418", "#262c35", "#3e4652", "#5d6672", "#8a919a", "#c8c2b2"]]
PAPEL = hexa("#d9cbb0")  # hueso: el margen de los recortables
CIRUELA = hexa("#3a2340")


def rampa(colores, t):
    t = np.clip(t, 0, 0.9999) * (len(colores) - 1)
    i = t.astype(int)
    f = (t - i)[..., None]
    a = np.stack(colores)[i]
    b = np.stack(colores)[np.minimum(i + 1, len(colores) - 1)]
    return a * (1 - f) + b * f


def recolorear(ruta):
    rgb = np.asarray(Image.open(ruta).convert("RGB"), float) / 255
    return Image.fromarray((recolor_array(rgb) * 255).astype(np.uint8))


def recolor_array(rgb, desplazamiento=0.0):
    """rgb en 0..1 (alto, ancho, 3). «desplazamiento» aclara u oscurece la rampa del bosque
    para variar copas, matorral y suelo sin salir de la paleta."""
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    maxc, minc = rgb.max(-1), rgb.min(-1)
    sat = np.where(maxc > 0, (maxc - minc) / np.maximum(maxc, 1e-6), 0)
    hue = np.vectorize(lambda R, G, B: colorsys.rgb_to_hsv(R, G, B)[0])(r, g, b) * 360
    lum = 0.3 * r + 0.59 * g + 0.11 * b
    t = np.clip((lum - 0.05) / 0.85, 0, 1) ** 0.9

    out = rampa(NEUTRO, t)
    verde = (hue > 55) & (hue < 170) & (sat > 0.18)
    tierra = (hue >= 12) & (hue <= 55) & (sat > 0.2)
    crema = (sat < 0.25) & (lum > 0.78)
    acento = ((hue > 170) & (hue < 200) & (sat > 0.35)) | ((hue > 280) | (hue < 12)) & (sat > 0.45)
    out[verde] = rampa(BOSQUE, np.clip(t + desplazamiento, 0, 1))[verde]
    out[tierra] = rampa(TIERRA, t * 0.92)[tierra]
    out[crema] = PAPEL
    out[acento] = rgb[acento]  # la vida conserva su color
    # Sombras con tono: lo oscuro se enfría hacia ciruela, sin oscurecer más.
    sombra = np.clip((0.32 - lum) / 0.32, 0, 1)[..., None] * 0.35
    out = out * (1 - sombra) + CIRUELA * sombra
    return np.clip(out, 0, 1)


if __name__ == "__main__":
    entradas, salida = sys.argv[1:-1], sys.argv[-1]
    filas = []
    for e in entradas:
        antes = Image.open(e).convert("RGB")
        despues = recolorear(e)
        fila = Image.new("RGB", (antes.width * 2 + 12, antes.height), (20, 16, 14))
        fila.paste(antes, (0, 0))
        fila.paste(despues, (antes.width + 12, 0))
        filas.append(fila)
    total = Image.new("RGB", (filas[0].width, sum(f.height for f in filas) + 12 * (len(filas) - 1)), (20, 16, 14))
    y = 0
    for f in filas:
        total.paste(f, (0, y))
        y += f.height + 12
    total.save(salida)
    print(salida)
