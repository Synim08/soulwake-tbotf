"""Caelan «esbelto» como títere de papel, de perfil (muestra, no recurso del juego).

Las piezas están dibujadas píxel a píxel en el lenguaje del boceto 2 (tools/caelan_bocetos.py);
el montaje y las poses reutilizan tools/caelan_titere.py.
Uso: python tools/caelan_titere_esbelto.py  ->  muestras/caelan-titere/esbelto-*.png y .gif
"""
from pathlib import Path
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
sys.path.insert(0, str(Path(__file__).resolve().parent))
import caelan_titere as T
from caelan_bocetos import COLORES, pintar, esbelto, BASE
from recortables import con_margen, TINTA

COLORES = dict(COLORES, R="#4e3322", e="#dcd4bc", E="#9a927c")  # suela, hoja de la espada y su filo

# Cada pieza: filas de píxeles, pivote (donde gira) y uniones (donde cuelgan sus hijas).
PIEZAS = {
    "cabeza": ([
        "....h..h......",
        "..hhhhhhhh.h..",
        ".hhhhhllhhhh..",
        "hhhhhlhhhhhhh.",
        "hhhhhhhhhhhhhh",
        "hhhhhhhhhsshh.",
        "hhhhhhhsssssh.",
        "hHhhhssssssss.",
        "hHhhSsssskssss",
        ".HhHSsssskssss",
        ".HHHSssssssss.",
        "..HHSSsssssS..",
        "....SSSSSSS...",
    ], (7, 12), {}),
    "torso": ([
        "..gggggg..",
        ".gggggggg.",
        ".gGwwwwwa.",
        ".Gwwwwwwww",
        "..wwwwwwww",
        "..wwwwwwww",
        "..Wwwwwwww",
        "..Wwwwwwww",
        "..Wwwwwwww",
        "..bbbbbbob",
        "..bbbbbbbb",
        "..Wwwwwwww",
        "..WWwwwwW.",
    ], (5, 11), {"cuello": (6, 0), "hombro": (5, 3), "cadera": (5, 11)}),
    "capa": ([
        "...gggg.",
        "..gggggg",
        ".gGggggg",
        ".gGggggg",
        "gGGgggg.",
        "gGGgggg.",
        "gGGgggg.",
        "gGGgggg.",
        "gGGggggg",
        "GGGgggg.",
        "GGgg.gg.",
    ], (6, 1), {}),
    "brazo": ([  # bajo la capa, como en el boceto de frente
        ".gg.",
        "gggg",
        "gggg",
        "gGgg",
        "gGgg",
        "gGgg",
        ".gg.",
    ], (1, 1), {"codo": (1, 5)}),
    "antebrazo": ([
        ".gg.",
        "gggg",
        "gGgg",
        "bbbb",
        "ssss",
        "ssss",
        ".ss.",
    ], (1, 1), {"mano": (1, 5)}),
    "muslo": ([
        ".ppp.",
        "ppppp",
        "ppppp",
        "ppppp",
        "pppPp",
        "pppPp",
        ".ppp.",
    ], (2, 1), {"rodilla": (2, 5)}),
    "pierna": ([
        ".pppp..",
        ".pppp..",
        ".pPpp..",
        ".rrrr..",
        ".rrrr..",
        ".rrrr..",
        ".rrrrrr",
        ".rrrrrr",
        ".RRRRRR",
    ], (2, 1), {}),
    "espada": ([
        ".o.",
        ".b.",
        ".b.",
        "ooo",
        ".e.",
        ".e.",
        ".e.",
        ".e.",
        ".e.",
        ".e.",
        ".e.",
        ".e.",
        ".E.",
    ], (1, 1), {}),
}


def rgb(c):
    return tuple(int(c[i:i + 2], 16) for i in (1, 3, 5)) if isinstance(c, str) else tuple(c)


class Pieza:
    """Interfaz que espera T.montar: img, pivote, uniones (en píxeles de la imagen)."""
    def __init__(self, filas, pivote, uniones, vacia=False):
        h, w = len(filas), len(filas[0])
        assert all(len(f) == w for f in filas), filas
        a = np.zeros((h + 2, w + 2, 4), np.uint8)
        if not vacia:
            for y, f in enumerate(filas):
                for x, ch in enumerate(f):
                    if ch != ".":
                        a[y + 1, x + 1] = (*rgb(COLORES[ch]), 255)
            op = a[..., 3] > 0  # cada pieza lleva su contorno de tinta: así se leen los cortes
            crece = op.copy()
            for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                crece |= np.roll(np.roll(op, dy, 0), dx, 1)
            a[crece & ~op] = (*TINTA, 255)
        self.img = Image.fromarray(a, "RGBA")
        self.recorte = Image.fromarray(con_margen(a, margen=1, tinta=False), "RGBA")
        self.pivote = (pivote[0] + 1, pivote[1] + 1)
        self.uniones = {k: (x + 1, y + 1) for k, (x, y) in uniones.items()}


def piezas(con_espada):
    P = {n: Pieza(*d) for n, d in PIEZAS.items()}
    if not con_espada:  # en el juego la espada la dibuja caelan_sprite.gd; aquí solo se ve al golpear
        P["espada"] = Pieza(*PIEZAS["espada"], vacia=True)
    return P


POSES = {
    "reposo": dict(capa=-4, brazo=4, antebrazo=10, brazo_atras=-4, antebrazo_atras=6, muslo=4,
                   pierna=-4, muslo_atras=-4, pierna_atras=-2),
    "preparar": dict(torso=8, cabeza=-4, capa=6, brazo=-40, antebrazo=70, brazo_atras=30,
                     antebrazo_atras=20, muslo=-6, pierna=-6, muslo_atras=10, pierna_atras=-12, espada=40),
    "golpe": dict(torso=-12, cabeza=8, capa=-38, brazo=100, antebrazo=0, brazo_atras=-40,
                  antebrazo_atras=-30, muslo=32, pierna=-22, muslo_atras=-30, pierna_atras=-25, espada=-10),
    "daño": dict(torso=16, cabeza=20, capa=26, brazo=-35, antebrazo=40, brazo_atras=-55,
                 antebrazo_atras=30, muslo=12, pierna=-25, muslo_atras=-12, pierna_atras=10),
}


def montar(pose, espada=False):
    return T.montar(piezas(espada), pose)


def mezcla(a, b, t):
    return {k: a.get(k, 0) * (1 - t) + b.get(k, 0) * t for k in set(a) | set(b)}


def animacion(k=8):
    """Reposo con respiración, preparar, golpe, vuelta, y un golpe recibido."""
    tramos = [("reposo", "reposo", 6, False), ("reposo", "preparar", 4, True), ("preparar", "golpe", 2, True),
              ("golpe", "golpe", 4, True), ("golpe", "reposo", 5, True), ("reposo", "reposo", 5, False),
              ("reposo", "daño", 2, False), ("daño", "daño", 4, False), ("daño", "reposo", 6, False)]
    cuadros = []
    for i, (a, b, n, espada) in enumerate(tramos):
        for j in range(n):
            t = j / max(n - 1, 1) if a != b else 0
            pose = mezcla(POSES[a], POSES[b], t)
            if a == b == "reposo":
                pose["torso"] = pose.get("torso", 0) + (1.5 if (j + i) % 4 < 2 else 0)  # respira
            cuadros.append(montar(pose, espada))
    lado = 72
    fondo = (159, 181, 154, 255)
    out = []
    for c in cuadros:
        lienzo = Image.new("RGBA", (lado, lado), fondo)
        lienzo.alpha_composite(c, (lado // 2 - c.width // 2 + 4, lado - 6 - c.height))
        out.append(lienzo.resize((lado * k, lado * k), Image.Resampling.NEAREST).convert("P", palette=Image.Palette.ADAPTIVE))
    out[0].save(T.SALIDA / "esbelto-titere.gif", save_all=True, append_images=out[1:], duration=70, loop=0)


def hoja():
    fuente = ImageFont.truetype(str(T.FUENTE), 26)
    fondo = (159, 181, 154)
    k = 8
    out = Image.new("RGB", (1500, 980), fondo)
    d = ImageDraw.Draw(out)
    tinta = tuple(TINTA)
    d.text((30, 20), "piezas (el punto dorado es el encuadernador)", font=fuente, fill=tinta)
    P = piezas(True)
    x = 30
    for n in ("cabeza", "torso", "capa", "brazo", "antebrazo", "muslo", "pierna", "espada"):
        g = P[n].recorte.resize((P[n].recorte.width * 6, P[n].recorte.height * 6), Image.Resampling.NEAREST)
        out.paste(g, (x, 70), g)
        px, py = P[n].pivote
        d.rectangle((x + (px + 1) * 6, 70 + (py + 1) * 6, x + (px + 1) * 6 + 5, 70 + (py + 1) * 6 + 5), fill=T.ORO)
        x += g.width + 24
    d.text((30, 220), "reposo · preparar · golpe · daño", font=fuente, fill=tinta)
    x = 30
    for n, pose in POSES.items():
        im = montar(pose, n in ("preparar", "golpe"))
        im.save(T.SALIDA / f"esbelto-{n}.png")
        g = im.resize((im.width * k, im.height * k), Image.Resampling.NEAREST)
        out.paste(g, (x, 650 - g.height), g)
        x += g.width + 30
    d.text((30, 680), "frente (boceto 2) y perfil, a escala con el slime y el centinela", font=fuente, fill=tinta)
    x = 30
    frente = Image.fromarray(pintar(esbelto(BASE)), "RGBA")
    for im in [frente, montar(POSES["reposo"])] + [Image.open(T.RAIZ / p).convert("RGBA") for p in (
            "juego/realtime/assets/diorama/slime.png", "muestras/centinela-pizarra/centinela-guardia.png")]:
        g = im.resize((im.width * 4, im.height * 4), Image.Resampling.NEAREST)
        out.paste(g, (x, 960 - g.height), g)
        x += g.width + 30
    out.save(T.SALIDA / "esbelto-hoja.png")


if __name__ == "__main__":
    hoja()
    animacion()


# --- Frente y espalda: el boceto 2 despiezado (mismas filas que caelan_bocetos.esbelto) ---
# Las dos vistas comparten nombres de pieza y esqueleto; cambia qué se dibuja encima.
FR = esbelto(BASE)


def _mapa(filas, tabla):
    return [f.translate(str.maketrans(*tabla)) for f in filas]


def _espejo(filas):
    return [f[::-1] for f in filas]


BRAZO_I = [".gg.", "gGgg", "gGgg", "gGgg", "gGgg", "gGgg", "gGgg", "gGgg", ".ss.", ".ss."]
TORSO_F = [f[4:16] for f in FR[13:25]]
TORSO_F = [f[0] + f[1:].replace("s", "g") if i > 5 else f for i, f in enumerate(TORSO_F)]  # las manos van en los brazos
CAPA = [("".join("." if c == "." else ("G" if c == "G" else "g") for c in f)) for f in FR[14:26]]
CABEZA_F = [f[2:18] for f in FR[0:13]]
UNIONES_TORSO = {"cuello": (6, 0), "espalda": (6, 1), "hombro_i": (-1, 3), "hombro_d": (13, 3),
                 "cadera_i": (4, 12), "cadera_d": (9, 12), "vaina": (10, 0)}
VAINA = [".o.", "ooo", ".b.", ".b.", ".b.", ".b.", ".b.", ".b.", ".b.", ".b.", ".b.", ".R."]


def _comunes():
    return {
        "capa": (CAPA, (10, 0), {}),
        "muslo_i": (["pppp"] * 6, (2, 0), {"rodilla": (2, 6)}),
        "muslo_d": (["pppp"] * 6, (2, 0), {"rodilla": (2, 6)}),
        "pierna_i": ([".PpPp", ".PpPp", "rrrrr", "rrrrr", "rrrrr"], (3, 0), {}),
        "pierna_d": (["PpPP.", "PpPP.", "rrrrr", "rrrrr", "rrrrr"], (2, 0), {}),
        "brazo_i": (BRAZO_I, (2, 1), {"mano": (2, 9)}),
        "brazo_d": (_espejo(BRAZO_I), (1, 1), {"mano": (1, 9)}),
    }


def piezas_frente():
    d = dict(_comunes(), torso=(TORSO_F, (6, 12), UNIONES_TORSO), cabeza=(CABEZA_F, (8, 13), {}))
    P = {n: Pieza(*v) for n, v in d.items()}
    P["vaina"] = Pieza(VAINA, (1, 1), {}, vacia=True)  # de frente la espada queda tras la espalda
    return P


def piezas_espalda():
    torso = _mapa(TORSO_F, ("wWaobsS", "gGgGGgg"))
    cabeza = _mapa(CABEZA_F, ("sSk", "hHh"))
    d = dict(_comunes(), torso=(torso, (6, 12), UNIONES_TORSO), cabeza=(cabeza, (8, 13), {}),
             vaina=(VAINA, (1, 1), {}))
    return {n: Pieza(*v) for n, v in d.items()}


_PIERNAS = [("muslo_i", "torso", "cadera_i", 1), ("pierna_i", "muslo_i", "rodilla", 2),
            ("muslo_d", "torso", "cadera_d", 1), ("pierna_d", "muslo_d", "rodilla", 2)]
ESQ_FRENTE = [("torso", None, None, 3), ("capa", "torso", "espalda", 0)] + _PIERNAS + [
    ("brazo_i", "torso", "hombro_i", 4), ("brazo_d", "torso", "hombro_d", 4),
    ("vaina", "torso", "vaina", 0), ("cabeza", "torso", "cuello", 6)]
ESQ_ESPALDA = [("torso", None, None, 3), ("capa", "torso", "espalda", 4)] + _PIERNAS + [
    ("brazo_i", "torso", "hombro_i", 2.5), ("brazo_d", "torso", "hombro_d", 2.5),
    ("vaina", "torso", "vaina", 5), ("cabeza", "torso", "cuello", 6)]
