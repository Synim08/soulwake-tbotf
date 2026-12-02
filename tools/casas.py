"""Casas del pueblo como recortables (D35): fachada, tejado y puerta, en pixel art con el margen
de papel y la tinta de tools/recortables.py. La restaurada es cálida; la ruina, gris y rota.

Uso: python tools/casas.py  ->  escribe casa_*_papel.png en juego/realtime/assets/diorama/.
Las medidas de FACHADA, VENTANAS y PUERTA las repite realtime/pueblo_3d.gd para colocar la luz.
"""
import numpy as np
from recortables import con_margen, guardar

W, H = 172, 72  # fachada, sin margen
VENTANAS = [(36, 31), (136, 31)]  # centros
VENTANA = (16, 18)
PUERTA = (86, 52, 18, 30)  # centro x, centro y, ancho, alto
ZOCALO = 63  # desde aquí, piedra
rng = np.random.default_rng(11)

MADERA = [(66, 44, 34), (92, 62, 44)]
PIEDRA = [(102, 100, 98), (124, 120, 112), (88, 84, 82)]


def pinta(img, mask, tonos, grano=1):
    """Rellena con tonos repartidos al azar en motas de grano x grano."""
    h, w = mask.shape
    idx = rng.integers(0, len(tonos), ((h + grano - 1) // grano, (w + grano - 1) // grano))
    idx = np.kron(idx, np.ones((grano, grano), int))[:h, :w]
    for i, t in enumerate(tonos):
        m = mask & (idx == i)
        img[m, :3] = t
        img[m, 3] = 255


def fachada(viva):
    img = np.zeros((H, W, 4), np.uint8)
    yy, xx = np.mgrid[0:H, 0:W]
    todo = np.ones((H, W), bool)
    revoque = [(214, 190, 150), (200, 174, 134), (226, 204, 166)] if viva else [(150, 144, 128), (134, 128, 114), (160, 154, 138)]
    pinta(img, todo, revoque, 2)
    # vigas: dintel, solera y pies derechos, con jabalcones
    viga = (yy < 3) | ((yy >= ZOCALO - 3) & (yy < ZOCALO)) | (xx < 4) | (xx >= W - 4) | (abs(xx - 60) < 2) | (abs(xx - 112) < 2)
    for x0, sentido in [(4, 1), (62, -1), (114, 1), (W - 4, -1)]:  # riostras en diagonal
        d = (xx - x0) * sentido
        viga |= (abs(d - (yy - 3) * 0.55) < 1.3) & (d >= 0) & (d < 14) & (yy < 28)
    pinta(img, viga, MADERA)
    # zócalo de piedra: hiladas con llagas
    zocalo = yy >= ZOCALO
    pinta(img, zocalo, PIEDRA, 3)
    junta = zocalo & (((yy - ZOCALO) % 4 == 3) | (((xx + 5 * ((yy - ZOCALO) // 4)) % 11) == 0))
    img[junta, :3] = (64, 58, 60)
    if not viva:  # grietas, desconchones y musgo
        for _ in range(7):
            x, y = rng.integers(6, W - 6), rng.integers(6, ZOCALO - 6)
            for _ in range(rng.integers(6, 14)):
                img[y, x, :3] = (70, 62, 60)
                x = int(np.clip(x + rng.integers(-1, 2), 0, W - 1))
                y = int(np.clip(y + 1, 0, H - 1))
        musgo = (rng.random((H, W)) < 0.35) & (yy > ZOCALO - 8) & (np.sin(xx / 9.0) > 0.2)
        img[musgo, :3] = (86, 110, 70)
    # ventanas
    vw, vh = VENTANA
    for cx, cy in VENTANAS:
        x0, y0 = cx - vw // 2, cy - vh // 2
        marco = (xx >= x0 - 2) & (xx < x0 + vw + 2) & (yy >= y0 - 2) & (yy < y0 + vh + 3)
        pinta(img, marco, MADERA)
        hueco = (xx >= x0) & (xx < x0 + vw) & (yy >= y0) & (yy < y0 + vh)
        img[hueco, :3] = (34, 40, 48) if viva else (26, 20, 24)
        if viva:
            cruz = hueco & ((xx == cx) | (xx == cx - 1) | (yy == cy))
            img[cruz, :3] = MADERA[1]
            for lado in (-1, 1):  # contraventanas abiertas
                sx = x0 - 9 if lado < 0 else x0 + vw + 2
                post = (xx >= sx) & (xx < sx + 7) & (yy >= y0 - 1) & (yy < y0 + vh + 1)
                pinta(img, post, [(64, 96, 88), (56, 84, 78)])
                img[post & ((xx - sx) % 3 == 2), :3] = (44, 66, 62)
        else:  # tablas clavadas en aspa
            for s in (1, -1):
                tabla = hueco & (abs((xx - cx) * s - (yy - cy) * vw / vh) < 2.2)
                pinta(img, tabla, [(120, 92, 64), (104, 78, 54)])
    # vano de la puerta, con arco
    px, py, pw, ph = PUERTA
    arco = ((xx - px) / (pw / 2 + 2)) ** 2 + ((yy - (py - ph / 2 + pw / 2)) / (pw / 2 + 2)) ** 2 < 1
    jamba = (abs(xx - px) < pw / 2 + 2) & (yy >= py - ph / 2 + pw / 2) & (yy < py + ph / 2)
    pinta(img, arco | jamba, PIEDRA, 2)
    arco = ((xx - px) / (pw / 2)) ** 2 + ((yy - (py - ph / 2 + pw / 2)) / (pw / 2)) ** 2 < 1
    jamba = (abs(xx - px) < pw / 2) & (yy >= py - ph / 2 + pw / 2) & (yy < py + ph / 2)
    img[arco | jamba, :3] = (26, 18, 22)
    return img


def puerta():
    pw, ph = PUERTA[2], PUERTA[3]
    img = np.zeros((ph, pw, 4), np.uint8)
    yy, xx = np.mgrid[0:ph, 0:pw]
    forma = (((xx - pw / 2 + 0.5) / (pw / 2)) ** 2 + ((yy - pw / 2) / (pw / 2)) ** 2 < 1) | (yy >= pw / 2)
    pinta(img, forma, [(120, 80, 52), (132, 90, 58)], 2)
    img[forma & (xx % 4 == 0), :3] = (86, 56, 38)  # tablas
    img[forma & ((yy == 9) | (yy == 22)) & (xx > 1) & (xx < pw - 2), :3] = (60, 56, 62)  # herrajes
    img[(yy == 16) & (xx == pw - 5), :3] = (214, 170, 82)
    return img


def tejado(viva):
    alto, abajo, arriba = 46, W + 18, 124
    chimenea = 14 if viva else 0
    img = np.zeros((alto + chimenea, abajo, 4), np.uint8)
    yy, xx = np.mgrid[0:alto + chimenea, 0:abajo]
    y = yy - chimenea
    medio = abajo / 2
    ancho = arriba + (abajo - arriba) * np.clip(y / (alto - 1), 0, 1)
    forma = (y >= 0) & (abs(xx - medio + 0.5) < ancho / 2)
    tejas = [(150, 74, 56), (128, 60, 46), (168, 88, 66)] if viva else [(70, 74, 80), (58, 62, 68), (82, 86, 92)]
    pinta(img, forma, tejas, 3)
    fila = y // 5
    junta = forma & ((y % 5 == 4) | (((xx + (fila % 2) * 4) % 8) == 0))
    img[junta, :3] = (96, 44, 36) if viva else (42, 44, 50)
    luz = forma & (y % 5 == 0)
    img[luz, :3] = (186, 108, 80) if viva else (98, 102, 108)
    img[forma & (y < 3), :3] = MADERA[0]  # caballete
    if viva:  # chimenea de piedra
        cx = int(abajo * 0.7)
        chim = (xx >= cx) & (xx < cx + 12) & (yy < chimenea + 8)
        pinta(img, chim, PIEDRA, 2)
        img[chim & (yy < 3), :3] = MADERA[0]
    else:  # tejas caídas: se ven los cabios
        for _ in range(5):
            cx, cy = rng.integers(20, abajo - 20), rng.integers(8, alto - 8)
            r = rng.integers(4, 9)
            hueco = forma & (((xx - cx) / 1.6) ** 2 + (yy - chimenea - cy) ** 2 < r * r)
            img[hueco, :3] = (30, 22, 26)
            img[hueco & (xx % 7 < 2), :3] = MADERA[1]
        roto = forma & (y > alto - 4) & (rng.random(forma.shape) < 0.5)  # alero mellado
        img[roto, 3] = 0
    return img


if __name__ == "__main__":
    for viva, nombre in [(True, "viva"), (False, "ruina")]:
        guardar(f"casa_fachada_{nombre}_papel", con_margen(fachada(viva)))
        guardar(f"casa_tejado_{nombre}_papel", con_margen(tejado(viva)))
    guardar("casa_puerta_papel", con_margen(puerta()))
    print("casas listas")
