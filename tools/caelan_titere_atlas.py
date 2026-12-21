"""Prueba en el juego: hornea el títere «esbelto» en la hoja de animaciones de Caelan.

Mantiene el contrato de caelan_simple_frames.tres (mismos nombres, direcciones y número de
cuadros, celdas de 64 px): solo reescribe la imagen y los agarres de la espada. El perfil es
el títere articulado de tools/caelan_titere_esbelto.py; frente y espalda, el boceto 2 despiezado.
Uso: python tools/caelan_titere_atlas.py
"""
from math import sin, pi
from pathlib import Path
import re
import sys
from PIL import Image
sys.path.insert(0, str(Path(__file__).resolve().parent))
import caelan_titere_esbelto as E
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
    # Mazo a dos manos: las dos manos juntas en el mango.
    alzar=dict(torso=8, cabeza=-6, capa=10, brazo=165, antebrazo=10, brazo_atras=150, antebrazo_atras=25,
               muslo=10, pierna=-6, muslo_atras=-14, pierna_atras=-6),
    mazazo=dict(torso=-22, cabeza=10, capa=-32, brazo=70, antebrazo=-10, brazo_atras=58, antebrazo_atras=8,
                muslo=30, pierna=-26, muslo_atras=-30, pierna_atras=-22),
    preparar_bajo=dict(torso=6, cabeza=-2, capa=6, brazo=-30, antebrazo=30, brazo_atras=-20, antebrazo_atras=40,
                       muslo=-4, pierna=-14, muslo_atras=8, pierna_atras=-18),
    barrido_bajo=dict(torso=-14, cabeza=6, capa=-26, brazo=55, antebrazo=-20, brazo_atras=40, antebrazo_atras=10,
                      muslo=24, pierna=-32, muslo_atras=-24, pierna_atras=-22),
)
# Cuadro en que la mano llega más lejos en cada ataque (el mismo que en animate_caelan_simple.py).
GOLPE = {"light_first": 2, "light_second": 3, "heavy": 4, "pulse": 2}
# Mazo a dos manos: poses clave por cuadro; el golpe cae en el cuadro 3 (FRAME_STARTS de caelan_sprite.gd).
MAZO = {
    "mace_slam": [(0, "reposo"), (2, "alzar"), (3, "mazazo"), (4, "mazazo"), (6, "reposo")],
    "mace_sweep": [(0, "reposo"), (2, "preparar_bajo"), (3, "barrido_bajo"), (4, "barrido_bajo"), (6, "reposo")],
    "mace_heavy": [(0, "reposo"), (1, "alzar"), (2, "alzar"), (3, "mazazo"), (4, "mazazo"), (6, "reposo")],
}
MAZO_CUADROS = 7
MAZO_PRIMERA = 100  # ids frame_100_* en adelante (los del 0 al 67 ya existen); las filas van debajo del atlas anterior
MAZO_Y = 2176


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
    if accion in MAZO:
        return tramo([(i, POSES[p]) for i, p in MAZO[accion]], n)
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


# Frente y espalda: los brazos giran hacia fuera (izquierdo: ángulo negativo) y las piernas se
# balancean. De frente golpea el brazo izquierdo de la pantalla; de espaldas, el derecho
# (los mismos lados que usaba la hoja anterior).
PF, PE = E.piezas_frente(), E.piezas_espalda()
PLANO = {
    "reposo": dict(brazo_i=-4, brazo_d=4, vaina=-35),
    "preparar": dict(torso=-4, brazo_i=40, brazo_d=10, vaina=-35),
    "golpe": dict(torso=6, cabeza=-4, capa=6, brazo_i=-100, brazo_d=20, muslo_i=-10, muslo_d=6, vaina=-35),
    "pulso": dict(torso=4, brazo_i=-90, brazo_d=10, muslo_i=-6, vaina=-35),
    "guardia": dict(brazo_i=55, brazo_d=-55, muslo_i=-6, muslo_d=6, vaina=-35),
    "beber": dict(cabeza=6, brazo_i=-4, brazo_d=150, vaina=-35),
    "daño": dict(torso=-8, cabeza=12, capa=-6, brazo_i=-40, brazo_d=40, muslo_i=-8, muslo_d=8, vaina=-35),
    "alzar": dict(torso=-2, cabeza=-3, alza_brazo_i=4, alza_brazo_d=4, brazo_i=-140, brazo_d=140, muslo_i=-8, muslo_d=8, vaina=-35),
    "mazazo": dict(torso=4, cabeza=6, capa=6, brazo_i=-25, brazo_d=25, muslo_i=-12, muslo_d=12, vaina=-35),
    "preparar_bajo": dict(torso=-4, brazo_i=60, brazo_d=40, muslo_i=-8, muslo_d=8, vaina=-35),
    "barrido_bajo": dict(torso=6, cabeza=-3, capa=6, brazo_i=-95, brazo_d=-60, muslo_i=-12, muslo_d=10, vaina=-35),
}


def espejar(pose):
    """De espaldas el golpe va al otro lado: se intercambian los brazos y se invierten los giros."""
    cambio = {"brazo_i": "brazo_d", "brazo_d": "brazo_i", "muslo_i": "muslo_d", "muslo_d": "muslo_i"}
    return {cambio.get(k, k): (v if k == "vaina" else -v) for k, v in pose.items()}


def paso(i, n=8):
    """Paso de frente: la pierna que avanza sube (se acorta tras el torso) y el brazo contrario se adelanta."""
    s = sin(2 * pi * i / n)
    i_, d_ = max(0.0, s), max(0.0, -s)
    return dict(torso=2 * s, cabeza=-1 * s, capa=-4 * s, vaina=-35,
                alza_muslo_i=4 * i_, alza_muslo_d=4 * d_, pierna_i=-8 * i_, pierna_d=8 * d_,
                alza_brazo_i=2 * d_, alza_brazo_d=2 * i_, brazo_i=-6 + 14 * d_, brazo_d=6 - 14 * i_)


def poses_plano(accion, n, atras):
    L = {k: (espejar(v) if atras else v) for k, v in PLANO.items()}
    if atras:  # de espaldas los brazos cruzados quedan bajo la capa: se abren a los lados para que se lea
        L["guardia"] = dict(brazo_i=-30, brazo_d=30, cabeza=-3, capa=0, muslo_i=10, muslo_d=-10, vaina=-35)
    R, D = L["reposo"], L["daño"]
    if accion == "idle":
        return [dict(R, cabeza=(1 if i % 4 >= 2 else 0)) for i in range(n)]
    if accion == "run":
        return [paso(i) for i in range(n)]
    if accion in MOVEMENT_FRAMES:
        return [paso(MOVEMENT_FRAMES[accion][i]) for i in range(n)]
    if accion in MAZO:
        return tramo([(i, L[p]) for i, p in MAZO[accion]], n)
    if accion in GOLPE:
        g = GOLPE[accion]
        fin = L["pulso"] if accion == "pulse" else L["golpe"]
        return tramo([(0, R), (max(g - 1, 0), L["preparar"]), (g, fin), (g + 1, fin), (n - 1, R)], n)
    if accion == "guard":
        return tramo([(0, R), (2, L["guardia"]), (n - 1, L["guardia"])], n)
    if accion == "guard_break":
        return tramo([(0, L["guardia"]), (2, D), (n - 1, R)], n)
    if accion == "drink":
        return tramo([(0, R), (2, L["beber"]), (4, L["beber"]), (n - 1, R)], n)
    if accion == "hurt":
        return tramo([(0, R), (1, D), (n - 1, R)], n)
    if accion == "fall":  # cae de lado hasta quedar tumbado
        lado = -1 if atras else 1
        return [dict(E.mezcla(R, D, min(i / 2, 1)), torso=lado * 90 * i / (n - 1)) for i in range(n)]
    raise KeyError(accion)


def mano(pose_mundo, piezas=None, brazo="antebrazo"):
    (px, py), ang = pose_mundo[brazo]
    a = (piezas or P)[brazo]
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


def con_mazo(plantilla):
    """Añade a la hoja los clips del mazo a dos manos si aún no están (una fila de 7 cuadros por clip)."""
    if '&"mace_slam_right"' in plantilla:
        return plantilla
    subs, anims = [], []
    k = 0
    for accion in MAZO:
        for lado in ("back", "front", "left", "right"):
            fila = MAZO_PRIMERA + k
            ids = [f"frame_{fila}_{i}" for i in range(MAZO_CUADROS)]
            for i, fid in enumerate(ids):
                subs.append(f'[sub_resource type="AtlasTexture" id="{fid}"]\natlas = ExtResource("1")\n'
                            f'region = Rect2({i * CELDA}, {MAZO_Y + k * CELDA}, 64, 64)\nfilter_clip = true\n\n')
            cuadros = ", ".join('{\n"duration": 1.0,\n"texture": SubResource("%s")\n}' % fid for fid in ids)
            anims.append('{\n"frames": [%s],\n"loop": 0,\n"name": &"%s_%s",\n"speed": 14.0\n}' % (cuadros, accion, lado))
            k += 1
    cabeza, cola = plantilla.split("[resource]\n", 1)
    assert cola.rstrip().endswith("}]")
    cola = cola.rstrip()[:-1] + ", " + ", ".join(anims) + "]\n"
    return cabeza + "".join(subs) + "[resource]\n" + cola


def main():
    plantilla = con_mazo((ROOT / "caelan_simple_frames.tres").read_text(encoding="utf-8"))
    (ROOT / "caelan_simple_frames.tres").write_text(plantilla, encoding="utf-8")
    regiones = dict(re.findall(r'id="(frame_\d+_\d+)"\]\s*atlas = [^\n]+\nregion = Rect2\((\d+, \d+), 64, 64\)', plantilla))
    clips = re.findall(r'"frames":\s*\[(.*?)\]\s*,\s*"loop":.*?"name": &"([^"]+)"', plantilla, re.S)
    atlas = Image.new("RGBA", (1024, MAZO_Y + 3 * 4 * CELDA))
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
                atras = lado == "back"
                pz, esq = (PE, E.ESQ_ESPALDA) if atras else (PF, E.ESQ_FRENTE)
                pose = poses_plano(accion, len(ids), atras)[i]
                img, mundo = E.T.montar(pz, pose, recortar=False, cartulina=False, esqueleto=esq)
                celda, (gx, gy) = a_la_celda(img, mano(mundo, pz, "brazo_d" if atras else "brazo_i"))
            x, y = map(int, regiones[fid].split(", "))
            atlas.alpha_composite(celda, (x, y))
            anclas.append(f"Vector2({int(gx)}, {int(gy)})")
        if accion in ("light_first", "light_second", "heavy") or accion in MAZO:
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
