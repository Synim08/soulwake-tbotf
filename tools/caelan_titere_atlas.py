"""Prueba en el juego: hornea el títere «esbelto» en la hoja de animaciones de Caelan.

Mantiene el contrato de caelan_simple_frames.tres (mismos nombres, direcciones y número de
cuadros, celdas de 64 px): solo reescribe la imagen y los agarres de la espada. El perfil es
el títere articulado; frente y espalda usan por ahora el boceto 2 quieto (aún no tienen piezas).
Uso: python tools/caelan_titere_atlas.py
"""
from math import sin, pi
from pathlib import Path
import re
import sys
import numpy as np
from PIL import Image
sys.path.insert(0, str(Path(__file__).resolve().parent))
import caelan_titere_esbelto as E
from caelan_bocetos import COLORES as _C, esbelto, BASE
from recortables import TINTA
from animate_caelan_simple import MOVEMENT_FRAMES

ROOT = Path(__file__).resolve().parents[1] / "juego/realtime"
CELDA = 64
ALTO = 39  # alto de la figura en reposo, con su anillo de tinta (lo comprueba main)
# vista_3d.gd centra la celda 32,33 px de pantalla sobre el pie, que queda 4,5 px por debajo
# del suelo bajo la sombra: con ART_SCALE = 72 / ALTO, el pie va en esta fila de la celda.
SUELO = 32 + round((32.33 + 4.5) * ALTO / 72)
P = E.piezas(False)  # sin espada: la dibuja caelan_sprite.gd a partir de los agarres

POSES = dict(E.POSES,
    guardia=dict(torso=4, cabeza=-2, capa=4, brazo=70, antebrazo=70, brazo_atras=20, antebrazo_atras=40,
                 muslo=14, pierna=-6, muslo_atras=-12, pierna_atras=-4),
    beber=dict(cabeza=14, capa=4, brazo=30, antebrazo=135, brazo_atras=-6, antebrazo_atras=6,
               muslo=4, pierna=-4, muslo_atras=-4, pierna_atras=-2),
    pulso=dict(torso=-6, cabeza=4, capa=-16, brazo=88, antebrazo=0, brazo_atras=-25, antebrazo_atras=-20,
               muslo=16, pierna=-10, muslo_atras=-14, pierna_atras=-8),
)
# Cuadro en que la mano llega más lejos en cada ataque (el mismo que en animate_caelan_simple.py).
GOLPE = {"light_first": 2, "light_second": 3, "heavy": 4, "pulse": 2}


def carrera(i, n=8):
    s = sin(2 * pi * i / n)
    return dict(torso=-8, cabeza=4, capa=-20 - 10 * abs(s), muslo=34 * s, muslo_atras=-34 * s,
                pierna=-10 - 45 * max(0.0, -s), pierna_atras=-10 - 45 * max(0.0, s),
                brazo=-30 * s, antebrazo=30, brazo_atras=30 * s, antebrazo_atras=30)


def tramo(claves, n):
    """Reparte n cuadros entre poses clave [(cuadro, pose)] interpolando entre ellas."""
    out = []
    for i in range(n):
        for (a, pa), (b, pb) in zip(claves, claves[1:]):
            if a <= i <= b:
                out.append(E.mezcla(pa, pb, (i - a) / max(b - a, 1)))
                break
    return out


def poses_de(accion, n):
    R, D = POSES["reposo"], POSES["daño"]
    if accion == "idle":
        return [dict(R, torso=1.5 if i % 4 >= 2 else 0) for i in range(n)]
    if accion == "run":
        return [carrera(i) for i in range(n)]
    if accion in MOVEMENT_FRAMES:
        return [carrera(MOVEMENT_FRAMES[accion][i]) for i in range(n)]
    if accion in GOLPE:
        g = GOLPE[accion]
        fin = POSES["pulso"] if accion == "pulse" else POSES["golpe"]
        return tramo([(0, R), (max(g - 1, 0), POSES["preparar"]), (g, fin), (g + 1, fin), (n - 1, R)], n)
    if accion == "guard":
        return tramo([(0, R), (2, POSES["guardia"]), (n - 1, POSES["guardia"])], n)
    if accion == "guard_break":
        return tramo([(0, POSES["guardia"]), (2, D), (n - 1, R)], n)
    if accion == "drink":
        return tramo([(0, R), (2, POSES["beber"]), (4, POSES["beber"]), (n - 1, R)], n)
    if accion == "hurt":
        return tramo([(0, R), (1, D), (n - 1, R)], n)
    if accion == "fall":  # cae de espaldas: el cuerpo entero gira hasta quedar tumbado
        return [dict(E.mezcla(R, D, min(i / 2, 1)), torso=D["torso"] + (90 - D["torso"]) * i / (n - 1)) for i in range(n)]
    raise KeyError(accion)


def mano(pose_mundo):
    (px, py), ang = pose_mundo["antebrazo"]
    a = P["antebrazo"]
    u = a.uniones["mano"]
    dx, dy = E.T.girar((u[0] - a.pivote[0], u[1] - a.pivote[1]), ang)
    return px + dx, py + dy


def a_la_celda(img, punto):
    """Apoya la figura en el suelo de la celda (SUELO) centrada; devuelve celda y punto movido."""
    caja = img.getbbox()
    dx = CELDA // 2 - (caja[0] + caja[2]) // 2
    dy = SUELO - caja[3]
    celda = Image.new("RGBA", (CELDA, CELDA))
    celda.alpha_composite(img, (dx, dy)) if dx >= 0 and dy >= 0 else celda.paste(img, (dx, dy), img)
    return celda, (punto[0] + dx, punto[1] + dy)


def plano(filas):
    """Frente y espalda provisionales: el boceto quieto, sin piezas."""
    a = np.zeros((len(filas), len(filas[0]), 4), np.uint8)
    for y, f in enumerate(filas):
        for x, ch in enumerate(f):
            if ch != ".":
                c = _C[ch]
                a[y, x] = (*(tuple(int(c[i:i + 2], 16) for i in (1, 3, 5)) if isinstance(c, str) else c), 255)
    img = Image.fromarray(E.T.anillo_de_tinta(E.T.anillo_de_tinta(a)[1:-1, 1:-1]), "RGBA")
    manos = [(x, y) for y, f in enumerate(filas) for x, c in enumerate(f) if c == "s" and y > 13]
    hx, hy = max(manos) if manos else (15, 20)
    return img, (hx + 3, hy + 3)  # +2 de los dos anillos de tinta y +1 del relleno


def espalda(filas):
    out = []
    for y, f in enumerate(filas):
        if y < 13:
            f = f.translate(str.maketrans("sSk", "hHh"))
        elif y < 22:
            f = f.translate(str.maketrans("wWaos", "gGgGg"))
        out.append(f)
    return out


def main():
    plantilla = (ROOT / "caelan_simple_frames.tres").read_text(encoding="utf-8")
    regiones = dict(re.findall(r'id="(frame_\d+_\d+)"\]\s*atlas = [^\n]+\nregion = Rect2\((\d+, \d+), 64, 64\)', plantilla))
    clips = re.findall(r'"frames":\s*\[(.*?)\]\s*,\s*"loop":.*?"name": &"([^"]+)"', plantilla, re.S)
    atlas = Image.new("RGBA", (1024, 2176))
    frente, espalda_img = plano(esbelto(BASE)), plano(espalda(esbelto(BASE)))
    agarres = []
    for clip, nombre in clips:
        accion, lado = nombre.rsplit("_", 1)
        ids = re.findall(r'SubResource\("(frame_\d+_\d+)"\)', clip)
        poses = poses_de(accion, len(ids))
        anclas = []
        for i, (fid, pose) in enumerate(zip(ids, poses)):
            if lado in ("left", "right"):
                img, mundo = E.T.montar(P, pose, recortar=False, cartulina=False)
                celda, (gx, gy) = a_la_celda(img, mano(mundo))
                if lado == "left":
                    celda = celda.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
                    gx = CELDA - 1 - gx
            else:
                img, punto = frente if lado == "front" else espalda_img
                rebote = 1 if accion in ("run", "start", "stop", "turn", "backstep", "sidestep", "guard_step") and i % 2 else 0
                celda, (gx, gy) = a_la_celda(img, punto)
                if rebote:
                    celda = celda.transform(celda.size, Image.Transform.AFFINE, (1, 0, 0, 0, 1, 1))
                    gy -= 1
                if lado == "back":
                    gx = CELDA - 1 - gx
            x, y = map(int, regiones[fid].split(", "))
            atlas.alpha_composite(celda, (x, y))
            anclas.append(f"Vector2({int(gx)}, {int(gy)})")
        if accion in ("light_first", "light_second", "heavy"):
            agarres.append(f'\t&"{nombre}": [' + ", ".join(anclas) + "],")
    atlas.save(ROOT / "assets/caelan_simple/caelan_action_poses.png")
    (ROOT / "caelan_simple_grips.gd").write_text(
        "extends RefCounted\n\n# Generated by tools/caelan_titere_atlas.py.\nconst FRAMES := {\n"
        + "\n".join(agarres) + "\n}\n", encoding="utf-8")
    reposo, _ = E.T.montar(P, POSES["reposo"], recortar=False, cartulina=False)
    caja = reposo.getbbox()
    assert caja[3] - caja[1] == ALTO, f"ALTO debería ser {caja[3] - caja[1]}"
    print("suelo en la fila", SUELO)


if __name__ == "__main__":
    main()
