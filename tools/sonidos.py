"""Sonidos de papel y tinta sintetizados (prueba para comparar con bancos libres).

Uso: python tools/sonidos.py  ->  escribe .wav en capturas/sonido/.
Sin dependencias aparte de numpy: los filtros son un SVF de Chamberlin muestra a muestra.
"""
from pathlib import Path
import wave
import numpy as np

SR = 44100
SALIDA = Path(__file__).resolve().parent.parent / "capturas/sonido"
rng = np.random.default_rng(3)


def t(dur):
    return np.arange(int(SR * dur)) / SR


def svf(x, corte, q=0.7, modo="bp"):
    """Filtro de estado variable; `corte` puede ser un número o un array (barrido)."""
    corte = np.broadcast_to(np.asarray(corte, float), x.shape)
    f = 2 * np.sin(np.pi * np.clip(corte, 20, SR / 6) / SR)
    amort = 1 / q
    lp = bp = 0.0
    out = np.empty_like(x)
    for i, v in enumerate(x):
        hp = v - lp - amort * bp
        bp += f[i] * hp
        lp += f[i] * bp
        out[i] = {"bp": bp, "lp": lp, "hp": hp}[modo]
    return out


def env(n, ataque, caida):
    """Envolvente: sube en `ataque` s y cae exponencial con constante `caida` s."""
    tt = np.arange(n) / SR
    return np.minimum(tt / max(ataque, 1e-4), 1) * np.exp(-np.maximum(tt - ataque, 0) / caida)


def normal(x, pico=0.8):
    return x / (np.abs(x).max() + 1e-9) * pico


def guardar(nombre, x):
    SALIDA.mkdir(parents=True, exist_ok=True)
    x = np.concatenate([np.zeros(int(SR * 0.02)), x, np.zeros(int(SR * 0.05))])
    datos = (np.clip(x, -1, 1) * 32767).astype("<i2")
    with wave.open(str(SALIDA / f"{nombre}.wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(datos.tobytes())
    return nombre


def pincelada(pesado=False):
    """Golpe como pincelada: un roce de cerdas que barre de agudo a grave y una salpicadura húmeda."""
    dur = 0.32 if pesado else 0.2
    n = len(t(dur))
    ruido = rng.standard_normal(n)
    barrido = np.geomspace(4200, 700 if pesado else 1200, n)
    roce = svf(ruido, barrido, 1.6) * env(n, 0.012, dur * 0.35)
    # las cerdas: chasquidos finos al principio
    granos = (rng.random(n) < 0.004) * rng.standard_normal(n) * env(n, 0.002, 0.05)
    granos = svf(granos, 6000, 2, "hp")
    x = roce + 0.5 * granos
    if pesado:  # el peso del golpe: un golpe sordo grave con algo de cuerpo
        tt = t(dur)
        golpe = np.sin(2 * np.pi * np.cumsum(np.geomspace(140, 55, n)) / SR) * env(n, 0.004, 0.07)
        x = x + 1.4 * golpe
    return normal(x)


def gota():
    """Gota de tinta que cae: un 'plip' que sube de tono y la mancha que se abre, sorda, en el papel."""
    n = len(t(0.55))
    tono = np.concatenate([np.geomspace(520, 1500, int(SR * 0.035)), np.full(n - int(SR * 0.035), 1500.0)])
    plip = np.sin(2 * np.pi * np.cumsum(tono) / SR) * env(n, 0.002, 0.03)
    plaf = svf(rng.standard_normal(n), 900, 0.8, "lp") * env(n, 0.003, 0.05)
    # la mancha: un susurro grave que se expande y se apaga despacio
    expande = svf(rng.standard_normal(n), np.geomspace(1800, 300, n), 0.9, "bp")
    expande *= np.concatenate([np.zeros(int(SR * 0.03)), env(n - int(SR * 0.03), 0.08, 0.16)])
    return normal(0.9 * plip + 0.6 * plaf + 0.7 * expande)


def pagina(plegar=True):
    """Página que se pliega (o se levanta): un aleteo de papel con crujidos y un 'tup' al asentarse."""
    dur = 0.5
    n = len(t(dur))
    tt = t(dur)
    # el aire que mueve la hoja: ruido filtrado con un vaivén lento
    vaiven = 0.5 + 0.5 * np.sin(2 * np.pi * 7 * tt) ** 2
    aire = svf(rng.standard_normal(n), 1400 + 900 * vaiven, 0.6, "bp")
    forma = np.sin(np.pi * np.clip(tt / (dur * 0.8), 0, 1)) ** 1.5
    # crujidos del papel: impulsos sueltos, más densos a mitad del gesto
    densidad = 0.002 + 0.012 * forma
    crujido = (rng.random(n) < densidad) * rng.standard_normal(n)
    crujido = svf(crujido, 3500, 1.2, "bp")
    x = aire * forma * 0.6 + crujido * (0.3 + forma)
    # al asentarse: un golpecito sordo de cartulina
    asiento = int(SR * dur * 0.82)
    tup = np.zeros(n)
    m = n - asiento
    tup[asiento:] = svf(rng.standard_normal(m), 450, 1.0, "lp") * env(m, 0.002, 0.03)
    x = x + 2.2 * tup
    if not plegar:
        x = x[::-1].copy()  # levantarse: el gesto al revés
        x[: int(SR * 0.04)] *= np.linspace(0, 1, int(SR * 0.04))
    return normal(x)


def campana(f, dur, fuerza=1.0):
    """Nota de celesta o copa de cristal: parciales inarmónicos que se apagan, los agudos antes."""
    tt = t(dur)
    x = np.zeros(len(tt))
    for razon, peso, caida in [(1.0, 1.0, 0.9), (2.76, 0.35, 0.35), (5.40, 0.15, 0.15), (8.93, 0.06, 0.07)]:
        x += peso * np.sin(2 * np.pi * f * razon * tt) * np.exp(-tt / (caida * dur))
    return x * np.minimum(tt / 0.002, 1) * fuerza


def poner(pista, sonido, en):
    i = int(en * SR)
    pista[i:i + len(sonido)] += sonido[: len(pista) - i]


def hz(midi):
    return 440.0 * 2 ** ((midi - 69) / 12)


def madera():
    """Trozo de madera que cae en el montón: un toc hueco (modos de la tabla) y el roce al asentarse."""
    n = len(t(0.35))
    tt = t(0.35)
    toc = sum(p * np.sin(2 * np.pi * f * tt) * np.exp(-tt / c) for f, p, c in
              [(310, 1.0, 0.05), (720, 0.6, 0.03), (1480, 0.3, 0.015), (2650, 0.15, 0.008)])
    clic = svf(rng.standard_normal(n), 3000, 1.0, "bp") * env(n, 0.0005, 0.004)
    # rebota una vez, más flojo
    rebote = np.zeros(n)
    poner(rebote, toc[: n // 2] * 0.35, 0.07)
    return normal(svf(toc + 0.2 * clic + rebote, 1800, 0.7, "lp"), 0.6)  # apagado: de fondo


def mana():
    """Almas que entran: un susurro de aire que sube y un tono puro, flotante, que aparece y se va."""
    n = len(t(0.7))
    tt = t(0.7)
    forma = np.sin(np.pi * tt / 0.7) ** 2  # entra y sale sin golpe
    susurro = svf(rng.standard_normal(n), np.geomspace(900, 2600, n), 3.0, "bp")
    tono = np.sin(2 * np.pi * np.cumsum(np.geomspace(hz(81), hz(86), n)) / SR)  # la -> re, suave
    tono *= 1 + 0.3 * np.sin(2 * np.pi * 5.5 * tt)  # el temblor de algo vivo
    return normal(svf((0.6 * susurro + 0.5 * tono) * forma, 3000, 0.7, "lp"), 0.5)


def florecer():
    """Donde cae el enemigo brota el jardín: un soplo que se abre y dos notas de cristal graves, suaves."""
    n = len(t(1.6))
    tt = t(1.6)
    soplo = svf(rng.standard_normal(n), np.geomspace(500, 2400, n), 1.2, "bp")
    soplo *= np.sin(np.pi * np.clip(tt / 0.9, 0, 1)) ** 2
    pista = 0.5 * soplo
    poner(pista, campana(hz(78), 1.3, 0.7), 0.12)  # fa#
    poner(pista, campana(hz(83), 1.2, 0.55), 0.3)  # si
    return normal(svf(pista, 5000, 0.7, "lp"), 0.6)  # apagado: es una muerte, no un premio


def martillo(temple=False):
    """Martillazo en la herrería: el chasquido del golpe, los modos inarmónicos del acero (los agudos
    se apagan antes, con un batido que lo hace brillar), un 'tum' grave de cuerpo y la cola que zumba."""
    dur = 1.1 if temple else 0.45
    n = len(t(dur))
    tt = t(dur)
    f0 = 820.0 if temple else 1250.0
    largo = 2.4 if temple else 1.0  # cuánto aguanta el metal
    metal = np.zeros(n)
    for razon, peso, caida in [(1.0, 1.0, 0.22), (1.59, 0.7, 0.15), (2.33, 0.55, 0.1), (3.21, 0.35, 0.06), (4.52, 0.2, 0.035)]:
        f = f0 * razon
        batido = 0.5 * (np.sin(2 * np.pi * f * tt) + np.sin(2 * np.pi * (f * 1.004) * tt))
        metal += peso * batido * np.exp(-tt / (caida * largo))
    clic = svf(rng.standard_normal(n), 5200, 0.9, "bp") * env(n, 0.0003, 0.003)
    tum = np.sin(2 * np.pi * np.cumsum(np.geomspace(160 if temple else 220, 70, n)) / SR) * env(n, 0.001, 0.05 if temple else 0.025)
    x = 0.55 * metal * np.minimum(tt / 0.001, 1) + 0.6 * clic + (0.9 if temple else 0.5) * tum
    return normal(svf(x, 7000, 0.7, "lp"), 0.7)


if __name__ == "__main__":
    hechos = [
        guardar("propio-pincelada-ligera", pincelada()),
        guardar("propio-pincelada-pesada", pincelada(True)),
        guardar("propio-gota-de-tinta", gota()),
        guardar("propio-pagina-plegar", pagina()),
        guardar("propio-pagina-levantar", pagina(False)),
        guardar("propio-madera", madera()),
        guardar("propio-mana", mana()),
        guardar("propio-florecer", florecer()),
        guardar("propio-martillo-ligero", martillo()),
        guardar("propio-martillo-temple", martillo(True)),
    ]
    # los que usa el juego, sin el prefijo de la comparación
    juego = Path(__file__).resolve().parent.parent / "juego/realtime/assets/sonido"
    juego.mkdir(parents=True, exist_ok=True)
    for nombre in hechos:
        if "pagina" in nombre:
            continue  # en el juego van las de Sonniss (tools/sonidos_sonniss.py); estas quedan para comparar
        (juego / (nombre.removeprefix("propio-") + ".wav")).write_bytes((SALIDA / f"{nombre}.wav").read_bytes())
    print(len(hechos), "sonidos en", SALIDA)
