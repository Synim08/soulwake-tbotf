"""Bocetos de Caelan dibujados píxel a píxel, en el lenguaje del diorama (muestra, no recurso).

Formas grandes, dos tonos por material, contorno de tinta y margen de cartulina, como el slime
y los recortables. Inspirado en el retrato (pelo revuelto, capa verde, espada a la espalda).
Uso: python tools/caelan_bocetos.py  ->  muestras/caelan-titere/bocetos.png
"""
from pathlib import Path
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
sys.path.insert(0, str(Path(__file__).resolve().parent))
from recortables import con_margen, TINTA

RAIZ = Path(__file__).resolve().parent.parent
SALIDA = RAIZ / "muestras/caelan-titere"
FUENTE = RAIZ / "juego/hud/assets/fonts/PixelifySans-Variable.ttf"

COLORES = {
    "k": tuple(TINTA), "h": "#5a3a28", "H": "#3e2820", "l": "#7c5638",
    "s": "#edcf9c", "S": "#d29e6a", "g": "#2f5e50", "G": "#1f4038",
    "w": "#e4d6b4", "W": "#bfae8c", "b": "#7a5238", "o": "#c7a56b", "a": "#f2a541",
    "p": "#5a4038", "P": "#41302b", "r": "#6e4a30", "m": "#8a8a7a",
}

# Base: chibi de dos cabezas, capa en campana. 20 columnas por fila.
BASE = [
    ".......h...h........",
    ".....h.hhhhhh.h.....",
    "....hhhhhhhhhhhh....",
    "...hhhllhhhhhhhhh...",
    "...hhlhhhhhhhhhhhh..",
    "..hhhhhhhhhhhhhhhh..",
    "..hhhhhsshhhhsshhh..",
    "..hHhssssshsssssHh..",
    "..hHsssssssssssssH..",
    "..hHsskssssssksssH..",
    "..hHsskssssssksssH..",
    "...HSsssssssssssS...",
    "....SSsssssssssSS...",
    ".....ggSSSSSSSgg....",
    "...gggggwwwwwgggg...",
    "..ggggggwwawwggggg..",
    "..gGggggwwwwwgggGg..",
    ".gGGgggwwwwwwwggGGg.",
    ".gGGggwwwwwwwwwgGGg.",
    ".gGGgswwwwwwwwwsgGg.",
    ".gGGgsbbbbobbbbsgGg.",
    ".gGGggwwwwwwwwwggGg.",
    ".GGGggwwWWwWWwwggGG.",
    "..GGGgppppppppggGG..",
    "...GG.pppp.ppppGG...",
    "......pppp.pppp.....",
    "......PpPp.PpPP.....",
    ".....rrrrr.rrrrr....",
    ".....rrrrr.rrrrr....",
]


def esbelto(filas):
    """Tres cabezas: torso y piernas más largos, capa corta a la altura de la cintura."""
    f = list(filas)
    torso = f[14:23]
    torso = torso[:5] + [torso[4]] + torso[5:7] + [torso[7]] + torso[7:]
    piernas = ["......pppp.pppp.....", "......pppp.pppp.....", "......pppp.pppp.....",
               "......PpPp.PpPP.....", "......PpPp.PpPP.....",
               ".....rrrrr.rrrrr....", ".....rrrrr.rrrrr....", ".....rrrrr.rrrrr...."]
    cintura = ["...gGGgppppppppgGG..", "....GG.pppp.pppp....", "......pppp.pppp....."]
    return f[:14] + torso + cintura + piernas


def capucha(filas):
    """Capucha verde sobre el pelo revuelto: solo asoma el flequillo."""
    f = list(filas)
    arriba = [
        "........gggg........",
        "......gggggggg......",
        "....gggggggggggg....",
        "...gggggggggggggg...",
        "..gggghhhhhhhhgggg..",
        "..ggghhhhhhhhhhhgg..",
        "..gghhhhhsshhsshhg..",
        "..gGhssssshsssssGg..",
        "..gGsssssssssssssG..",
        "..gGsskssssssksssG..",
        "..gGsskssssssksssG..",
        "..gGSsssssssssssSg..",
        "..ggGSsssssssssSGg..",
    ]
    return arriba + f[13:]


VARIANTES = {
    "1 · chibi": BASE,  # de frente la espada queda oculta tras la espalda; se verá de perfil
    "2 · esbelto": esbelto(BASE),
    "3 · capucha": capucha(BASE),
}


def pintar(filas):
    assert all(len(r) == 20 for r in filas), [len(r) for r in filas]
    img = np.zeros((len(filas) + 2, 22, 4), np.uint8)
    for y, fila in enumerate(filas):
        for x, ch in enumerate(fila):
            if ch == ".":
                continue
            c = COLORES[ch]
            c = tuple(int(c[i:i + 2], 16) for i in (1, 3, 5)) if isinstance(c, str) else c
            img[y + 1, x + 1] = (*c, 255)
    # contorno de tinta por fuera de la figura, de un píxel, como el slime
    op = img[..., 3] > 0
    crece = op.copy()
    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        crece |= np.roll(np.roll(op, dy, 0), dx, 1)
    img[crece & ~op] = (*TINTA, 255)
    return con_margen(img, margen=2, tinta=False)


def hoja():
    SALIDA.mkdir(parents=True, exist_ok=True)
    fuente = ImageFont.truetype(str(FUENTE), 26)
    fondo = (159, 181, 154)
    figuras = {t: Image.fromarray(pintar(f), "RGBA") for t, f in VARIANTES.items()}
    for t, im in figuras.items():
        im.save(SALIDA / f"boceto-{t[0]}.png")
    vecinos = [Image.open(RAIZ / p).convert("RGBA") for p in (
        "juego/realtime/assets/diorama/slime.png", "muestras/centinela-pizarra/centinela-guardia.png",
        "juego/realtime/assets/diorama/casa_puerta_papel.png")]
    k, kk = 8, 4
    ancho = 60 + max(sum(im.width * k + 60 for im in figuras.values()),
                     sum(im.width * kk + 30 for im in list(figuras.values()) + vecinos))
    out = Image.new("RGB", (ancho, 790), fondo)
    d = ImageDraw.Draw(out)
    x = 40
    for t, im in figuras.items():
        g = im.resize((im.width * k, im.height * k), Image.Resampling.NEAREST)
        out.paste(g, (x, 400 - g.height), g)
        d.text((x, 20), t, font=fuente, fill=tuple(TINTA))
        x += g.width + 60
    # en fila con lo que ya hay en el diorama, a la misma escala de píxel
    d.text((40, 440), "a escala con el slime, el centinela y una puerta", font=fuente, fill=tuple(TINTA))
    x = 40
    for im in list(figuras.values()) + vecinos:
        g = im.resize((im.width * kk, im.height * kk), Image.Resampling.NEAREST)
        out.paste(g, (x, 770 - g.height), g)
        x += g.width + 30
    out.save(SALIDA / "bocetos.png")


if __name__ == "__main__":
    hoja()
