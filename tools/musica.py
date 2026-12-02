"""Música del pueblo: piano y cuerdas en calma, sintetizados nota a nota (sin samples).

Uso: python tools/musica.py  ->  juego/realtime/assets/sonido/musica-pueblo.ogg (bucle estéreo)
y una copia en capturas/sonido/propio-musica-pueblo.ogg.

Re mayor, 66 pulsos por minuto, 16 compases. Los 8 primeros: piano solo con un colchón de cuerdas
graves. Los 8 siguientes: entra el violín con la melodía. La cola de reverberación del final se
suma al principio, así el bucle no tiene costura.
"""
import shutil
import subprocess
from pathlib import Path
import numpy as np

SR = 44100
BPM = 66
PULSO = 60 / BPM
COMPAS = 4 * PULSO
COMPASES = 16
LARGO = COMPASES * COMPAS
RAIZ = Path(__file__).resolve().parent.parent
FFMPEG = shutil.which("ffmpeg") or r"C:/Users/Synim/AppData/Local/Microsoft/WinGet/Packages/Gyan.FFmpeg_Microsoft.Winget.Source_8wekyb3d8bbwe/ffmpeg-9.1-full_build/bin/ffmpeg"
rng = np.random.default_rng(35)

# acordes por compás (notas MIDI, de grave a agudo)
D, Bm, G, A, Em, Fsm, Asus = ([50, 57, 61, 66], [47, 54, 57, 62], [43, 50, 54, 59], [45, 52, 57, 61],
                              [40, 47, 55, 62], [42, 49, 57, 64], [45, 52, 57, 62])
ACORDES = [D, Bm, G, Asus, D, Bm, G, A,  Em, Fsm, G, Asus, D, Bm, G, A]
# melodía del violín (compases 9-16): (nota MIDI o None, pulsos)
MELODIA = [
    (78, 2), (81, 1), (79, 1),   (78, 3), (76, 1),   (74, 2), (76, 1), (78, 1),   (76, 4),
    (79, 2), (83, 1), (81, 1),   (81, 3), (78, 1),   (83, 2), (81, 1), (79, 1),   (78, 2), (76, 2),
]
# un eco del piano en la mitad A, para que no sea solo arpegio (compases 5-8)
ECO_PIANO = [(None, 16), (78, 2), (76, 2), (74, 4), (71, 2), (74, 2), (76, 4), (None, 0)]


def hz(midi):
    return 440.0 * 2 ** ((midi - 69) / 12)


def piano(midi, dur, fuerza=0.6):
    """Cuerda percutida: parciales algo inarmónicos que se apagan antes cuanto más agudos."""
    f = hz(midi)
    n = int(SR * (dur + 1.5))
    t = np.arange(n) / SR
    x = np.zeros(n)
    for k in range(1, 14):
        fk = k * f * np.sqrt(1 + 0.0004 * k * k)
        if fk > 12000:
            break
        caida = 3.2 / (1 + 0.45 * k) * (262 / f) ** 0.35
        x += np.sin(2 * np.pi * fk * t + rng.uniform(0, 6.28)) * np.exp(-t / caida) / k ** 1.4
    x *= np.minimum(t / 0.004, 1)
    soltar = int(SR * dur)  # el apagador baja: se corta en 0,35 s
    x[soltar:] *= np.exp(-np.arange(n - soltar) / SR / 0.35)
    golpe = rng.standard_normal(int(SR * 0.02)) * np.exp(-np.arange(int(SR * 0.02)) / 80) * 0.15
    x[: len(golpe)] += golpe
    return x * fuerza


def cuerda(midi, dur, fuerza=0.5, voces=3, vibrato=0.0045, ataque=0.35):
    """Cuerda frotada: dientes de sierra limitados en banda, algo desafinados entre sí, con vibrato
    que llega tarde y un filtro de «caja» que suaviza los agudos."""
    f = hz(midi)
    n = int(SR * (dur + 0.6))
    t = np.arange(n) / SR
    x = np.zeros(n)
    llega = np.clip((t - 0.25) / 0.6, 0, 1)
    for v in range(voces):
        desafina = 2 ** (rng.uniform(-7, 7) / 1200)
        vib = 1 + vibrato * llega * np.sin(2 * np.pi * rng.uniform(5.0, 6.0) * t + rng.uniform(0, 6.28))
        fase = 2 * np.pi * np.cumsum(f * desafina * vib) / SR
        for k in range(1, 24):
            if k * f > 9000:
                break
            caja = 1 / (1 + (k * f / 2600) ** 2) + 0.35 * np.exp(-((k * f - 520) / 260) ** 2)
            x += np.sin(k * fase) / k * caja
    x /= voces
    env = np.minimum(t / ataque, 1) ** 1.5
    soltar = int(SR * dur)
    env[soltar:] *= np.exp(-np.arange(n - soltar) / SR / 0.45)
    arco = np.convolve(rng.standard_normal(n), np.ones(6) / 6, "same") * 0.02  # el roce del arco
    return (x + arco) * env * fuerza


def poner(pista, sonido, en):
    i = max(0, int(en * SR))  # la soltura humana puede adelantar la primera nota
    j = min(i + len(sonido), len(pista))
    pista[i:j] += sonido[: j - i]


def componer():
    total = int(SR * (LARGO + 4))
    pianoL, pianoR = np.zeros(total), np.zeros(total)
    cuerdas, violin = np.zeros(total), np.zeros(total)
    for c, acorde in enumerate(ACORDES):
        t0 = c * COMPAS
        # piano: bajo en el 1, arpegio en corcheas, un poco suelto (humano)
        poner(pianoL, piano(acorde[0] - 12, COMPAS * 0.95, 0.55), t0)
        arpegio = [acorde[1], acorde[2], acorde[3], acorde[2] + 12, acorde[3], acorde[2], acorde[1] + 12, acorde[3]]
        for i, nota in enumerate(arpegio):
            cuando = t0 + i * PULSO / 2 + rng.normal(0, 0.008)
            destino = pianoR if nota >= 62 else pianoL
            poner(destino, piano(nota, PULSO * 0.9, 0.22 + 0.06 * (i % 4 == 0)), cuando)
        # colchón de cuerdas graves: raíz y quinta, muy suave
        for nota in (acorde[0] - 12, acorde[1]):
            poner(cuerdas, cuerda(nota, COMPAS, 0.16, ataque=0.9), t0)
    # eco del piano en la mitad A
    t = 0.0
    for nota, pulsos in ECO_PIANO:
        if nota is not None:
            poner(pianoR, piano(nota, pulsos * PULSO, 0.34), t + rng.normal(0, 0.01))
        t += pulsos * PULSO
    # violín en la mitad B
    t = 8 * COMPAS
    for nota, pulsos in MELODIA:
        if nota is not None:
            poner(violin, cuerda(nota, pulsos * PULSO * 0.98, 0.3, voces=2, vibrato=0.006, ataque=0.18), t)
        t += pulsos * PULSO
    # mezcla estéreo: piano a lo ancho, cuerdas al centro algo a la izquierda, violín algo a la derecha
    L = 0.9 * pianoL + 0.5 * pianoR + 0.75 * cuerdas + 0.55 * violin
    R = 0.5 * pianoL + 0.9 * pianoR + 0.6 * cuerdas + 0.75 * violin
    x = np.vstack([L, R])
    return x


def reverberacion(x, segundos=2.6, mezcla=0.45):
    n = int(SR * segundos)
    salida = np.empty_like(x)
    tam = 1 << int(np.ceil(np.log2(x.shape[1] + n)))
    for c in range(2):
        cola = rng.standard_normal(n) * np.exp(-np.arange(n) / (SR * segundos / 6))
        cola = np.convolve(cola, np.ones(8) / 8, "same")  # sala cálida: sin brillo en la cola
        cola[: int(SR * 0.02)] = 0  # predelay
        mojado = np.fft.irfft(np.fft.rfft(x[c], tam) * np.fft.rfft(cola, tam), tam)[: x.shape[1]]
        salida[c] = x[c] + mezcla * mojado / (np.abs(mojado).max() + 1e-9) * np.abs(x[c]).max()
    return salida


def en_bucle(x):
    """Lo que suena después del final (la cola) se suma al principio."""
    n = int(SR * LARGO)
    bucle = x[:, :n].copy()
    cola = x[:, n:]
    bucle[:, : cola.shape[1]] += cola
    return bucle


def ogg(ruta, x):
    ruta.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run([FFMPEG, "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", "5", str(ruta)], input=x.T.astype(np.float32).tobytes(), check=True)


if __name__ == "__main__":
    assert sum(p for _, p in MELODIA) == 32, "la melodía ocupa los 8 compases de la mitad B"
    x = en_bucle(reverberacion(componer()))
    x = x / np.abs(x).max() * 0.85
    ogg(RAIZ / "juego/realtime/assets/sonido/musica-pueblo.ogg", x)
    ogg(RAIZ / "capturas/sonido/propio-musica-pueblo.ogg", x)
    print(f"música del pueblo: {x.shape[1] / SR:.1f} s")
