"""Hoja de diseño: Caelan como títere de papel articulado (muestra, no recurso del juego).

Cada pieza es un recortable de pixel art con su margen de cartulina; las piezas se unen con
un encuadernador dorado en la articulación y se colocan por cinemática directa.
Uso: python tools/caelan_titere.py  ->  muestras/caelan-titere/*.png
"""
from math import cos, sin, radians
from pathlib import Path
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
sys.path.insert(0, str(Path(__file__).resolve().parent))
from recortables import con_margen, TINTA

RAIZ = Path(__file__).resolve().parent.parent
SALIDA = RAIZ / "muestras/caelan-titere"
FUENTE = RAIZ / "juego/hud/assets/fonts/PixelifySans-Variable.ttf"
INK = tuple(int(c) for c in TINTA)
ORO = (199, 165, 107)  # oro antiguo de DIRECCION-VISUAL.md: los encuadernadores
ESCALA = 5

VARIANTES = {
    "A · fiel al retrato": dict(
        pelo="#5a3a26", pelo_luz="#7a5236", piel="#edd09c", piel_sombra="#d09b65", ojo="#2c2320",
        camisa="#d0bf99", pantalon="#4d352c", bota="#61412c", capa="#24483f", capa_luz="#3d6b5c",
        cinto="#77543a", acento="#b3a486", capa_larga=False),
    "B · dirección visual": dict(
        pelo="#2e2430", pelo_luz="#4a3a48", piel="#edd09c", piel_sombra="#d09b65", ojo="#e0a93a",
        camisa="#efe4cb", pantalon="#4a3d3a", bota="#6b4a32", capa="#24483f", capa_luz="#3d6b5c",
        cinto="#875c3e", acento="#f2a541", capa_larga=False),
    "C · capa larga de viajero": dict(
        pelo="#2e2430", pelo_luz="#4a3a48", piel="#edd09c", piel_sombra="#d09b65", ojo="#e0a93a",
        camisa="#efe4cb", pantalon="#4a3d3a", bota="#6b4a32", capa="#24483f", capa_luz="#3d6b5c",
        cinto="#875c3e", acento="#f2a541", capa_larga=True),
}


def rgb(c):
    return tuple(int(c[i:i + 2], 16) for i in (1, 3, 5)) if isinstance(c, str) else c


def acabar(img):
    """Contorno de tinta en el borde y un volumen sencillo: luz arriba-derecha, sombra abajo-izquierda."""
    a = np.asarray(img).copy()
    op = a[..., 3] > 0
    pad = np.pad(op, 1)
    def vacio(dy, dx):
        return ~pad[1 + dy:1 + dy + op.shape[0], 1 + dx:1 + dx + op.shape[1]]
    borde = op & (vacio(-1, 0) | vacio(1, 0) | vacio(0, -1) | vacio(0, 1))
    interior = op & ~borde
    pad2 = np.pad(interior, 1)
    def fuera(dy, dx):
        return ~pad2[1 + dy:1 + dy + op.shape[0], 1 + dx:1 + dx + op.shape[1]]
    luz = interior & fuera(-1, 1) & ~fuera(1, -1)
    sombra = interior & fuera(1, -1) & ~fuera(-1, 1)
    rgbf = a[..., :3].astype(float)
    rgbf[luz] = rgbf[luz] * 0.8 + 255 * 0.2
    rgbf[sombra] = rgbf[sombra] * 0.72
    a[..., :3] = rgbf.astype(np.uint8)
    a[borde, :3] = INK
    return a


class Pieza:
    def __init__(self, w, h, pivote, dibujo, uniones=None):
        img = Image.new("RGBA", (w, h))
        dibujo(ImageDraw.Draw(img))
        self.img = Image.fromarray(acabar(img), "RGBA")
        self.recorte = Image.fromarray(con_margen(np.asarray(self.img), margen=1, tinta=False), "RGBA")
        self.pivote = pivote
        self.uniones = dict(uniones or {})


def piezas(p):
    c = {k: rgb(v) for k, v in p.items() if k != "capa_larga"}
    P = {}

    def cabeza(d):
        d.ellipse((2, 4, 15, 17), fill=c["pelo"])
        d.polygon([(8, 7), (16, 8), (17, 13), (15, 17), (9, 17), (7, 12)], fill=c["piel"])
        d.polygon([(1, 6), (4, 2), (7, 1), (6, 0), (10, 1), (13, 0), (12, 2), (16, 3), (18, 6),
                   (17, 8), (14, 7), (12, 9), (10, 7), (8, 10), (6, 13), (4, 15), (2, 12)], fill=c["pelo"])
        d.line([(5, 4), (9, 2), (13, 3)], fill=c["pelo_luz"])
        d.rectangle((13, 10, 14, 11), fill=c["ojo"])
        d.point((14, 10), fill=(250, 240, 220))
        d.line([(14, 14), (15, 14)], fill=c["piel_sombra"])
        d.rectangle((8, 11, 9, 13), fill=c["piel_sombra"])  # oreja
    P["cabeza"] = Pieza(19, 19, (9, 17), cabeza)

    def torso(d):
        d.polygon([(3, 1), (13, 1), (15, 10), (15, 17), (1, 17), (1, 9)], fill=c["camisa"])
        d.line([(9, 4), (9, 12)], fill=c["acento"] if c["acento"] != c["camisa"] else c["cinto"])  # cordón
        d.polygon([(1, 0), (15, 0), (15, 4), (9, 7), (6, 7), (1, 4)], fill=c["capa"])  # cuello de la capa
        d.rectangle((11, 4, 12, 5), fill=c["acento"])  # broche
        d.rectangle((1, 13, 15, 15), fill=c["cinto"])
        d.rectangle((8, 13, 10, 15), fill=ORO)
        d.line([(2, 5), (12, 13)], fill=c["cinto"], width=2)  # correa de la espada a la espalda
    P["torso"] = Pieza(17, 19, (8, 16), torso, {"cuello": (8, 1), "hombro": (8, 5), "cadera": (8, 16)})

    def brazo(d):
        d.rounded_rectangle((0, 0, 6, 10), 3, fill=c["camisa"])
        d.line([(1, 8), (5, 8)], fill=c["cinto"])  # brazal
    P["brazo"] = Pieza(7, 11, (3, 2), brazo, {"codo": (3, 9)})

    def antebrazo(d):
        d.rounded_rectangle((0, 0, 6, 6), 3, fill=c["camisa"])
        d.rounded_rectangle((0, 5, 6, 10), 2, fill=c["piel"])
        d.line([(1, 5), (5, 5)], fill=c["cinto"])
    P["antebrazo"] = Pieza(7, 11, (3, 2), antebrazo, {"mano": (3, 8)})

    def muslo(d):
        d.rounded_rectangle((0, 0, 7, 11), 3, fill=c["pantalon"])
    P["muslo"] = Pieza(8, 12, (4, 2), muslo, {"rodilla": (4, 10)})

    def pierna(d):
        d.rounded_rectangle((0, 0, 7, 7), 3, fill=c["pantalon"])
        d.polygon([(0, 6), (7, 6), (7, 9), (10, 10), (11, 12), (11, 13), (0, 13)], fill=c["bota"])
        d.line([(0, 7), (7, 7)], fill=c["cinto"])
    P["pierna"] = Pieza(12, 14, (4, 2), pierna)

    largo = 30 if p["capa_larga"] else 21
    def capa(d):
        d.polygon([(3, 0), (11, 0), (15, largo - 5), (14, largo), (9, largo - 2), (5, largo), (0, largo - 4)],
                  fill=c["capa"])
        d.line([(6, 3), (4, largo - 5)], fill=c["capa_luz"])
        d.line([(10, 4), (11, largo - 6)], fill=c["capa_luz"])
        if p["capa_larga"]:
            d.ellipse((1, 0, 12, 8), fill=c["capa"])  # capucha caída
            d.arc((3, 2, 10, 8), 200, 340, fill=c["capa_luz"])
    P["capa"] = Pieza(16, largo + 1, (7, 2), capa)

    def espada(d):
        d.rectangle((1, 0, 2, 3), fill=c["cinto"])  # empuñadura
        d.rectangle((0, 4, 3, 4), fill=ORO)
        d.polygon([(1, 5), (2, 5), (2, 17), (1, 18)], fill=(222, 214, 190))
    P["espada"] = Pieza(4, 19, (1, 2), espada)
    return P


# Esqueleto de perfil (mira a la derecha): pieza, padre, unión del padre, capa de dibujo.
ESQUELETO = [  # en orden de padres a hijos; «z» decide qué se dibuja encima
    ("torso", None, None, 5),
    ("capa", "torso", "hombro", 0),
    ("brazo_atras", "torso", "hombro", 1), ("antebrazo_atras", "brazo_atras", "codo", 2),
    ("muslo_atras", "torso", "cadera", 3), ("pierna_atras", "muslo_atras", "rodilla", 4),
    ("muslo", "torso", "cadera", 6), ("pierna", "muslo", "rodilla", 7),
    ("cabeza", "torso", "cuello", 8),
    ("brazo", "torso", "hombro", 10), ("antebrazo", "brazo", "codo", 11),
    ("espada", "antebrazo", "mano", 9),
]

# Ángulos en grados, positivo = giro antihorario en pantalla (una pierna colgando avanza).
POSES = {
    "reposo": dict(capa=-6, brazo=6, antebrazo=8, brazo_atras=-6, antebrazo_atras=4, muslo=4,
                   pierna=-4, muslo_atras=-4, pierna_atras=-2, espada=-150),
    "golpe": dict(torso=-12, cabeza=8, capa=-38, brazo=105, antebrazo=10, brazo_atras=-40,
                  antebrazo_atras=-30, muslo=32, pierna=-20, muslo_atras=-30, pierna_atras=-25, espada=0),
    "daño": dict(torso=16, cabeza=18, capa=24, brazo=-35, antebrazo=40, brazo_atras=-55,
                 antebrazo_atras=30, muslo=12, pierna=-25, muslo_atras=-12, pierna_atras=10, espada=-120),
}


def girar(v, ang):
    r = radians(ang)
    return (v[0] * cos(r) + v[1] * sin(r), -v[0] * sin(r) + v[1] * cos(r))


def _scale2x(a):
    """Scale2x sobre píxeles RGBA empaquetados (uint32): agranda x2 sin inventar colores."""
    p = np.pad(a, 1, mode="edge")
    B, D, E, F, H = p[:-2, 1:-1], p[1:-1, :-2], p[1:-1, 1:-1], p[1:-1, 2:], p[2:, 1:-1]
    out = np.empty((a.shape[0] * 2, a.shape[1] * 2), a.dtype)
    out[0::2, 0::2] = np.where((D == B) & (B != F) & (D != H), D, E)
    out[0::2, 1::2] = np.where((B == F) & (B != D) & (F != H), F, E)
    out[1::2, 0::2] = np.where((D == H) & (D != B) & (H != F), D, E)
    out[1::2, 1::2] = np.where((H == F) & (D != H) & (B != F), F, E)
    return out


def rotsprite(img, ang, centro):
    """Gira pixel art como RotSprite: Scale2x tres veces, giro sin filtrar y vuelta al tamaño.
    Los bordes salen limpios en vez de dentados y no aparecen colores nuevos."""
    if ang % 360 == 0:
        return img
    a = np.ascontiguousarray(np.asarray(img)).view(np.uint32)[..., 0]
    for _ in range(3):
        a = _scale2x(a)
    big = Image.fromarray(a.view(np.uint8).reshape(*a.shape, 4), "RGBA")
    big = big.rotate(ang, resample=Image.Resampling.NEAREST, center=(centro[0] * 8, centro[1] * 8))
    return Image.fromarray(np.asarray(big)[4::8, 4::8].copy(), "RGBA")


def anillo_de_tinta(arr):
    """Un píxel de tinta alrededor de la figura (en el juego, figura_papel.gdshader pone la cartulina)."""
    out = np.zeros((arr.shape[0] + 2, arr.shape[1] + 2, 4), np.uint8)
    out[1:-1, 1:-1] = arr
    op = out[..., 3] > 0
    crece = op.copy()
    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        crece |= np.roll(np.roll(op, dy, 0), dx, 1)
    out[crece & ~op] = (*INK, 255)
    return np.pad(out, ((1, 1), (1, 1), (0, 0)))  # mismo tamaño que con el margen de 2


def montar(P, pose, oscuro_atras=True, raiz=(32.0, 40.0), recortar=True, cartulina=True, esqueleto=None):
    """Compone el títere en una pose; devuelve una imagen RGBA a la resolución del diseño.
    Con recortar=False devuelve el lienzo entero (64 + 2 de margen por lado) y dónde quedó cada pivote."""
    lienzo = Image.new("RGBA", (64, 64))
    mundo = {}  # nombre -> (posición del pivote, ángulo)
    capas = []
    for nombre, padre, union, z in esqueleto or ESQUELETO:
        base = nombre.replace("_atras", "")
        pieza = P[base]
        ang = pose.get(nombre, 0)
        if padre is None:
            pos, total = raiz, ang
        else:
            ppos, pang = mundo[padre]
            pp = P[padre.replace("_atras", "")]
            u = pp.uniones[union]
            d = girar((u[0] - pp.pivote[0], u[1] - pp.pivote[1]), pang)
            pos, total = (ppos[0] + d[0], ppos[1] + d[1]), pang + ang
        pos = (pos[0], pos[1] - pose.get("alza_" + nombre, 0))  # sube la pieza (y lo que cuelga de ella)
        mundo[nombre] = (pos, total)
        capas.append((z, nombre, pieza, pos, total))
    pines = []
    for z, nombre, pieza, pos, total in sorted(capas, key=lambda t: t[0]):
        img = pieza.img
        if oscuro_atras and nombre.endswith("_atras"):
            a = np.asarray(img).copy()
            a[..., :3] = (a[..., :3] * 0.72).astype(np.uint8)
            img = Image.fromarray(a, "RGBA")
        lado = 2 * int(max(img.size)) + 4
        caja = Image.new("RGBA", (lado, lado))
        caja.alpha_composite(img, (lado // 2 - pieza.pivote[0], lado // 2 - pieza.pivote[1]))
        caja = rotsprite(caja, total, (lado // 2, lado // 2))
        lienzo.alpha_composite(caja, (round(pos[0]) - lado // 2, round(pos[1]) - lado // 2))
        if not nombre.startswith(("torso", "espada", "capa", "vaina")) and not nombre.endswith("_atras"):
            pines.append((round(pos[0]), round(pos[1])))
    for px, py in pines:  # los encuadernadores de las articulaciones que se ven
        lienzo.putpixel((px, py), ORO + (255,))
    # un solo margen de cartulina alrededor del títere entero, como los demás recortables
    arr = np.asarray(lienzo)
    lienzo = Image.fromarray(con_margen(arr, margen=2, tinta=False) if cartulina else anillo_de_tinta(arr), "RGBA")
    if not recortar:
        return lienzo, {n: ((p[0] + 2, p[1] + 2), a) for n, (p, a) in mundo.items()}
    return lienzo.crop(lienzo.getbbox())


def grande(img, k=ESCALA):
    return img.resize((img.width * k, img.height * k), Image.Resampling.NEAREST)


def hoja():
    SALIDA.mkdir(parents=True, exist_ok=True)
    fuente = ImageFont.truetype(str(FUENTE), 28)
    chica = ImageFont.truetype(str(FUENTE), 20)
    fondo, papel_fondo = (159, 181, 154), (232, 222, 200)
    col_w, alto = 760, 1180
    hoja = Image.new("RGB", (col_w * len(VARIANTES) + 40, alto), papel_fondo)
    d = ImageDraw.Draw(hoja)
    for i, (titulo, paleta) in enumerate(VARIANTES.items()):
        x0 = 20 + i * col_w
        P = piezas(paleta)
        d.rectangle((x0 + 10, 10, x0 + col_w - 10, alto - 10), fill=fondo)
        d.text((x0 + 30, 24), titulo, font=fuente, fill=INK)
        # despiece
        d.text((x0 + 30, 70), "piezas (el punto dorado es el encuadernador)", font=chica, fill=INK)
        x, y, fila_h = x0 + 30, 104, 0
        for nombre in ("cabeza", "torso", "capa", "brazo", "antebrazo", "muslo", "pierna", "espada"):
            g = grande(P[nombre].recorte, 5)
            if x + g.width > x0 + col_w - 20:
                x, y, fila_h = x0 + 30, y + fila_h + 14, 0
            hoja.paste(g, (x, y), g)
            px, py = P[nombre].pivote
            d.rectangle((x + (px + 1) * 5, y + (py + 1) * 5, x + (px + 1) * 5 + 4, y + (py + 1) * 5 + 4), fill=ORO)
            x, fila_h = x + g.width + 16, max(fila_h, g.height)
        # poses
        y = 300
        d.text((x0 + 30, y - 34), "reposo · golpe · daño", font=chica, fill=INK)
        x = x0 + 30
        for nombre, pose in POSES.items():
            g = grande(montar(P, pose))
            hoja.paste(g, (x, y + 420 - g.height), g)
            montar(P, pose).save(SALIDA / f"{titulo[0]}-{nombre}.png")
            x += g.width + 24
        # escala junto a lo que ya hay en el juego
        y = 790
        d.text((x0 + 30, y), "escala: actual · títere · retrato · centinela", font=chica, fill=INK)
        actual = Image.open(RAIZ / "muestras/caelan-titere/_actual.png") if (SALIDA / "_actual.png").exists() else None
        x = x0 + 30
        for img in [actual, montar(P, POSES["reposo"]),
                    Image.open(RAIZ / "juego/realtime/assets/caelan_front.png").convert("RGBA"),
                    Image.open(RAIZ / "muestras/centinela-pizarra/centinela-guardia.png").convert("RGBA")]:
            if img is None:
                continue
            g = grande(img, 4)
            hoja.paste(g, (x, alto - 60 - g.height), g)
            x += g.width + 30
    hoja.save(SALIDA / "hoja-titere.png")
    return hoja


if __name__ == "__main__":
    hoja()
