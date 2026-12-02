"""Música del bosque en tres capas sincronizadas: el tema del pueblo, lejos de casa.

Uso: python tools/musica_bosque.py  ->  juego/realtime/assets/sonido/bosque-{base,pulso,combate}.ogg
y en capturas/sonido/ las capas y mezclas para escucharlas (bosque-capas.html).

Si menor (la relativa del re mayor del pueblo), 88 pulsos por minuto, 16 compases. Las tres capas
duran lo mismo y empiezan a la vez: el juego las tiene sonando siempre y sube o baja cada una.
- base: pedal grave de cuerdas y acordes lentos de piano (explorar).
- pulso: ostinato del piano en semicorcheas y pizzicato (hay enemigos).
- combate: tambor de marco, madera, trémolo grave y el violín con trozos del tema (pelea).
En la segunda mitad aparece un do mayor (napolitano): el acorde «equivocado» que da el peligro.
"""
from pathlib import Path
import numpy as np
import musica
from musica import SR, piano, cuerda, poner, hz, ogg

BPM = 88
PULSO = 60 / BPM
COMPAS = 4 * PULSO
LARGO = 16 * COMPAS
RAIZ = Path(__file__).resolve().parent.parent
rng = np.random.default_rng(88)
musica.rng = rng

Bm, G, Em, Fs7, C = [47, 54, 59, 62], [43, 50, 55, 59], [40, 47, 55, 59], [42, 49, 52, 58], [48, 55, 60, 64]
ACORDES = [Bm, Bm, G, G, Em, Em, Fs7, Fs7,  Bm, G, Em, Fs7, Bm, G, C, Fs7]
# el violín: trozos del tema del pueblo, que nunca termina la frase (64 pulsos)
VIOLIN = [
    (None, 8),
    (78, 1), (81, 1), (79, 1), (78, 1), (76, 3), (None, 1),
    (None, 4), (71, 1), (74, 1), (76, 2),
    (73, 2), (76, 2), (78, 4),
    (78, 1), (81, 1), (79, 1), (78, 1),   (76, 3), (74, 1),   (76, 1), (78, 1), (79, 2),   (78, 3), (None, 1),
    (83, 2), (81, 1), (79, 1),   (78, 3), (76, 1),   (79, 2), (76, 1), (74, 1),   (73, 2), (70, 1), (73, 1),
]


def pizzicato(midi, fuerza=0.3):
    """Cuerda pellizcada: pocos parciales que se apagan enseguida."""
    f = hz(midi)
    n = int(SR * 0.6)
    t = np.arange(n) / SR
    x = sum(np.sin(2 * np.pi * k * f * t) * np.exp(-t / (0.22 / k)) / k for k in range(1, 7))
    return x * np.minimum(t / 0.003, 1) * fuerza


def tambor(fuerza=0.6):
    """Tambor de marco: un golpe grave que baja de tono y la piel que suena un instante."""
    n = int(SR * 0.7)
    t = np.arange(n) / SR
    tono = 2 * np.pi * np.cumsum(55 + 45 * np.exp(-t / 0.04)) / SR
    piel = np.convolve(rng.standard_normal(n), np.ones(30) / 30, "same") * np.exp(-t / 0.03)
    return (np.sin(tono) * np.exp(-t / 0.22) + 0.6 * piel) * fuerza


def madera(fuerza=0.2):
    """Golpe seco de madera: un clic hueco y corto."""
    n = int(SR * 0.12)
    t = np.arange(n) / SR
    return (np.sin(2 * np.pi * 880 * t) + 0.5 * np.sin(2 * np.pi * 1310 * t)) * np.exp(-t / 0.018) * fuerza


def tremolo(midi, dur, fuerza=0.12):
    """Cuerdas en trémolo: el arco va y viene muy rápido, como un zumbido inquieto."""
    x = cuerda(midi, dur, fuerza, ataque=0.3)
    t = np.arange(len(x)) / SR
    return x * (0.55 + 0.45 * np.abs(np.sin(2 * np.pi * 6.5 * t)))


def humano(t):
    return t + rng.normal(0, 0.006)


def capas():
    total = int(SR * (LARGO + 4))
    base, pulso, combate = (np.zeros((2, total)) for _ in range(3))

    def en(pista, sonido, cuando, pan=0.0):
        izq, der = np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4)
        poner(pista[0], sonido * izq * 1.41, cuando)
        poner(pista[1], sonido * der * 1.41, cuando)

    for c, acorde in enumerate(ACORDES):
        t0 = c * COMPAS
        # base: pedal de si grave en toda la pieza (cambia a la raíz sólo en el napolitano) y piano lento
        pedal = 35 if acorde is not C else 36
        en(base, cuerda(pedal, COMPAS * 1.05, 0.2, ataque=1.2), t0, -0.2)
        en(base, cuerda(acorde[1], COMPAS, 0.08, ataque=1.0), t0, 0.2)
        en(base, piano(acorde[0], COMPAS * 0.9, 0.35), humano(t0), -0.3)
        for i, nota in enumerate(acorde[1:]):  # el acorde, despacio, como si dudara
            en(base, piano(nota + 12, PULSO * 2, 0.16), humano(t0 + PULSO * (1.5 + i * 0.5)), 0.3)
        # pulso: semicorcheas graves del piano (raíz, octava, quinta, octava) y pizzicato en cada tiempo
        r = acorde[0]
        figura = [r, r + 12, r + 7, r + 12]
        for s in range(16):
            fuerza = 0.2 if s % 4 == 0 else 0.12
            en(pulso, piano(figura[s % 4], PULSO / 4 * 0.6, fuerza), humano(t0 + s * PULSO / 4), -0.25)
        for b in range(4):
            en(pulso, pizzicato(acorde[1 + b % 3] + 12, 0.22 if b % 2 == 0 else 0.15), humano(t0 + b * PULSO), 0.35)
        # combate: tambor en 1 y 3 con anacrusa, madera en 2 y 4, trémolo grave
        for b, f in [(0, 0.7), (2, 0.55), (3.5, 0.35)]:
            en(combate, tambor(f), humano(t0 + b * PULSO), 0.0)
        for b in (1, 3):
            en(combate, madera(), humano(t0 + b * PULSO), 0.5)
        for nota in (acorde[0], acorde[0] + 7):
            en(combate, tremolo(nota, COMPAS), t0, -0.35)
    t = 0.0
    for nota, pulsos in VIOLIN:
        if nota is not None:
            en(combate, cuerda(nota, pulsos * PULSO * 0.95, 0.3, voces=2, vibrato=0.006, ataque=0.08), t, 0.3)
        t += pulsos * PULSO
    return base, pulso, combate


def en_bucle(x):
    n = int(SR * LARGO)
    bucle = x[:, :n].copy()
    bucle[:, : x.shape[1] - n] += x[:, n:]
    return bucle


def reverb(x):
    """La misma sala del pueblo, algo más corta: el bosque es más seco."""
    rng_sala = musica.rng
    musica.rng = np.random.default_rng(7)  # la misma cola en las tres capas: suenan en el mismo sitio
    y = musica.reverberacion(x, segundos=2.0, mezcla=0.38)
    musica.rng = rng_sala
    return y


if __name__ == "__main__":
    assert sum(p for _, p in VIOLIN) == 64, "el violín ocupa los 16 compases"
    hechas = {nombre: en_bucle(reverb(x)) for nombre, x in zip(["base", "pulso", "combate"], capas())}
    pico = np.abs(sum(hechas.values())).max()
    hechas = {k: v / pico * 0.85 for k, v in hechas.items()}  # mismo factor: la mezcla no satura
    juego = RAIZ / "juego/realtime/assets/sonido"
    escuchar = RAIZ / "capturas/sonido"
    for nombre, x in hechas.items():
        ogg(juego / f"bosque-{nombre}.ogg", x)
        ogg(escuchar / f"bosque-{nombre}.ogg", x)
    ogg(escuchar / "bosque-base+pulso.ogg", hechas["base"] + hechas["pulso"])
    ogg(escuchar / "bosque-todo.ogg", sum(hechas.values()))
    print(f"bosque: 3 capas de {LARGO:.1f} s")
