"""Piezas de teatro de papel para el diorama (D35): cada sprite recibe el margen de papel
que deja la tijera al recortarlo, y se generan árboles y rocas como piezas enteras.

Uso: python tools/recortables.py  ->  escribe *_papel.png y canto.png en juego/realtime/assets/diorama/.
"""
from pathlib import Path
import sys
import numpy as np
from PIL import Image
sys.path.insert(0, str(Path(__file__).resolve().parent))
from paleta_comparar import recolor_array  # la paleta de D35, la misma de la comparación

RAIZ = Path(__file__).resolve().parent.parent
DIORAMA = RAIZ / "juego/realtime/assets/diorama"
PAPEL = np.array([217, 203, 176], np.uint8)  # cartulina color hueso
TINTA = np.array([42, 28, 34], np.uint8)  # tinta sepia que tira a ciruela
MARGEN = 2  # píxeles de papel alrededor de la ilustración
rng = np.random.default_rng(7)


def cargar(ruta):
    return np.asarray(Image.open(ruta).convert("RGBA")).copy()


def con_margen(img, margen=MARGEN, tinta=True):
    """Ensancha el lienzo y rellena de papel todo lo que está a <= margen de la ilustración."""
    h, w = img.shape[:2]
    out = np.zeros((h + 2 * margen, w + 2 * margen, 4), np.uint8)
    out[margen:margen + h, margen:margen + w] = img
    opaco = out[..., 3] > 127
    crecido = opaco.copy()
    for dy in range(-margen, margen + 1):
        for dx in range(-margen, margen + 1):
            if dx * dx + dy * dy <= margen * margen + 1:
                crecido |= np.roll(np.roll(opaco, dy, 0), dx, 1)
    borde = crecido & ~opaco
    out[borde, :3] = PAPEL
    out[borde, 3] = 255
    # Contorno de tinta: el último píxel de la ilustración junto al papel, con alguna
    # interrupción y algún engrosamiento, como un trazo de plumilla hecho a mano.
    if not tinta:  # las piezas diminutas (flores) quedarían enteras de tinta
        return out
    interior = opaco.copy()
    for paso in (1, 2):  # dos píxeles de grosor: a la distancia de la cámara, uno solo no se ve
        interior &= np.roll(opaco, paso, 0) & np.roll(opaco, -paso, 0) & np.roll(opaco, paso, 1) & np.roll(opaco, -paso, 1)
    linea = opaco & ~interior & (rng.random(opaco.shape) > 0.06)
    gruesa = opaco & ~linea & (np.roll(linea, 1, 0) | np.roll(linea, -1, 1)) & (rng.random(opaco.shape) < 0.18)
    out[linea | gruesa, :3] = TINTA
    return out


def a_la_paleta(img, desplazamiento=0.0):
    """Lleva la ilustración a la paleta del bosque, conservando la transparencia."""
    out = img.copy()
    out[..., :3] = (recolor_array(img[..., :3].astype(float) / 255, desplazamiento) * 255).astype(np.uint8)
    return out


def guardar(nombre, img):
    Image.fromarray(img, "RGBA").save(DIORAMA / f"{nombre}.png")
    return nombre


def arbol(copa_png, tronco_png):
    """Copa sobre tronco en una sola pieza, como se recortaría de una lámina."""
    copa = cargar(copa_png)
    tronco = cargar(tronco_png)
    w = max(copa.shape[1], tronco.shape[1])
    solape = int(copa.shape[0] * 0.3)
    h = copa.shape[0] + tronco.shape[0] - solape
    img = np.zeros((h, w, 4), np.uint8)
    tx = (w - tronco.shape[1]) // 2
    img[h - tronco.shape[0]:, tx:tx + tronco.shape[1]] = tronco
    cx = (w - copa.shape[1]) // 2
    zona = img[:copa.shape[0], cx:cx + copa.shape[1]]
    tapa = copa[..., 3:4] > 127
    img[:copa.shape[0], cx:cx + copa.shape[1]] = np.where(tapa, copa, zona)
    return img


def roca(w=40, h=30):
    """Roca pintada: un bloque redondeado con luz desde arriba a la izquierda."""
    yy, xx = np.mgrid[0:h, 0:w]
    d = np.hypot((xx - w / 2) / (w * 0.48), (yy - h * 0.58) / (h * 0.55))
    dentro = (d < 1) & (yy < h - 1)
    luz = 0.75 - (xx - w / 2) / w * 0.6 - (yy - h / 2) / h * 0.7 + rng.random((h, w)) * 0.12
    tonos = np.array([[48, 54, 64], [66, 73, 84], [86, 94, 106], [108, 117, 129], [134, 143, 154]], np.uint8)
    img = np.zeros((h, w, 4), np.uint8)
    img[..., :3] = tonos[np.clip((luz * len(tonos)).astype(int), 0, len(tonos) - 1)]
    musgo = dentro & (yy < h * 0.35) & (rng.random((h, w)) < 0.3)
    img[musgo, :3] = (86, 128, 74)
    img[..., 3] = np.where(dentro, 255, 0)
    return img


def canto(w=64, h=64):
    """Corte del cartón de la base: capas de cartulina y la onda del cartón."""
    img = np.zeros((h, w, 4), np.uint8)
    img[..., 3] = 255
    for y in range(h):
        if y < 6 or y >= h - 6:
            img[y, :, :3] = PAPEL
        elif y in (6, h - 7):
            img[y, :, :3] = (122, 98, 74)
        else:
            img[y, :, :3] = (82, 60, 48)
    for x in range(w):  # la onda del cartón corrugado
        y = int(h / 2 + np.sin(x / w * np.pi * 8) * (h / 2 - 12))
        img[max(7, y - 1):min(h - 7, y + 2), x, :3] = (128, 100, 76)
    return img


if __name__ == "__main__":
    fuente = RAIZ / "muestras/claro-2d/assets"
    # Copas un poco más claras que el matorral y este más que el suelo: misma paleta, distinto valor.
    hechos = [guardar(f"arbol_{i}_papel", con_margen(a_la_paleta(arbol(DIORAMA / f"copa_{i}.png", fuente / "tronco.png"), 0.06))) for i in range(3)]
    hechos += [guardar(f"roca_{i}_papel", con_margen(a_la_paleta(roca(*tam)))) for i, tam in enumerate([(40, 30), (30, 22), (52, 34)])]
    for i in range(3):
        hechos.append(guardar(f"copa_{i}_papel", con_margen(a_la_paleta(cargar(DIORAMA / f"copa_{i}.png"), -0.02))))
    hechos.append(guardar("mata_bosque", a_la_paleta(cargar(DIORAMA / "mata.png"), 0.1)))  # hierba suelta, sin margen
    # Flor magenta (la floración de D35): la lila con los pétalos recoloreados.
    magenta = cargar(DIORAMA / "flor_lila.png")
    petalo = np.all(magenta[..., :3] == (180, 138, 224), axis=-1)
    magenta[petalo, :3] = (224, 85, 154)
    hechos.append(guardar("flor_magenta_papel", con_margen(magenta, tinta=False)))
    # Flores del jardín que deja cada caída: margen de 1 px, para que el color pese más que el papel.
    hechos.append(guardar("flor_magenta_jardin", con_margen(magenta, 1, tinta=False)))
    hechos += [guardar(f"{n}_jardin", con_margen(cargar(DIORAMA / f"{n}.png"), 1, tinta=False)) for n in ["flor_lila", "flor_vortice"]]
    # Flores y restos son acentos o memoria: conservan su color.
    for nombre in ["mata", "flor_blanca", "flor_amarilla", "flor_lila", "flor_vortice", "estandarte", "espada_a", "espada_b", "casco"]:
        hechos.append(guardar(f"{nombre}_papel", con_margen(cargar(DIORAMA / f"{nombre}.png"), tinta=not nombre.startswith(("flor", "mata")))))
    Image.fromarray(canto(), "RGBA").save(DIORAMA / "canto.png")
    print(len(hechos) + 1, "piezas en", DIORAMA)
