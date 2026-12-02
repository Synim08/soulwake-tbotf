"""Ambiente del bosque sintetizado: viento en las copas, hojas, pájaros y algo de espacio.

Uso: python tools/ambiente.py  ->  juego/realtime/assets/sonido/bosque.ogg (bucle estéreo de ~30 s)
y una copia en capturas/sonido/propio-bosque.ogg para escucharlo fuera del juego.
Todo con numpy: el ruido se colorea en frecuencia (FFT) y los pájaros son senos con su contorno.
"""
import shutil
import subprocess
from pathlib import Path
import numpy as np

SR = 44100
LARGO = 30.0  # s del bucle
CRUCE = 3.0  # s de fundido en la costura
RAIZ = Path(__file__).resolve().parent.parent
FFMPEG = shutil.which("ffmpeg") or r"C:/Users/Synim/AppData/Local/Microsoft/WinGet/Packages/Gyan.FFmpeg_Microsoft.Winget.Source_8wekyb3d8bbwe/ffmpeg-9.1-full_build/bin/ffmpeg"
rng = np.random.default_rng(2026)
N = int(SR * (LARGO + CRUCE))


def ruido_coloreado(n, forma):
    """Ruido blanco con el espectro multiplicado por forma(frecuencias)."""
    f = np.fft.rfftfreq(n, 1 / SR)
    espectro = np.fft.rfft(rng.standard_normal(n)) * forma(np.maximum(f, 1.0))
    x = np.fft.irfft(espectro, n)
    return x / np.abs(x).max()


def lento(n, hz, semilla_fase=0.0):
    """Una curva suave entre 0 y 1 (ráfagas): suma de senos lentos con fases al azar."""
    tt = np.arange(n) / SR
    c = sum(np.sin(2 * np.pi * hz * k * tt + rng.uniform(0, 2 * np.pi)) / k for k in (1, 1.7, 2.9, 4.3))
    return (c - c.min()) / (c.max() - c.min())


def banda(centro, ancho):
    return lambda f: np.exp(-0.5 * (np.log(f / centro) / ancho) ** 2)


def nota(f0, f1, dur, curva=1.0, armonico=0.15):
    """Una nota de pájaro: el tono va de f0 a f1 con la curva dada y una envolvente redonda."""
    n = int(SR * dur)
    k = np.linspace(0, 1, n) ** curva
    f = f0 + (f1 - f0) * k
    fase = 2 * np.pi * np.cumsum(f) / SR
    env = np.sin(np.pi * np.linspace(0, 1, n)) ** 1.5
    return (np.sin(fase) + armonico * np.sin(2 * fase)) * env


def silencio(dur):
    return np.zeros(int(SR * dur))


def petirrojo():
    """Un gorjeo de notas sueltas, agudas y cambiantes."""
    partes = []
    for _ in range(rng.integers(5, 10)):
        a, b = rng.uniform(2600, 5200, 2)
        partes += [nota(a, b, rng.uniform(0.05, 0.13), rng.uniform(0.5, 2)), silencio(rng.uniform(0.02, 0.07))]
    return np.concatenate(partes)


def llamada():
    """Dos o tres «pi-u» que bajan."""
    partes = []
    alto = rng.uniform(3600, 4600)
    for _ in range(rng.integers(2, 4)):
        partes += [nota(alto, alto * 0.68, 0.14, 0.7), silencio(0.16)]
    return np.concatenate(partes)


def trino():
    """Un trino rápido que baja un poco al final."""
    pulsos = rng.integers(14, 24)
    alto = rng.uniform(4800, 6200)
    partes = []
    for i in range(pulsos):
        f = alto * (1 - 0.15 * i / pulsos)
        partes += [nota(f * 1.05, f * 0.95, 0.022), silencio(0.016)]
    return np.concatenate(partes)


def paloma():
    """El arrullo grave y lejano: hu-húu-hu."""
    partes = []
    for dur, f in [(0.22, 520), (0.42, 560), (0.24, 500)]:
        partes += [nota(f, f * 0.94, dur, armonico=0.4), silencio(0.12)]
    return np.concatenate(partes)


def suavizar(x, ancho):
    return np.convolve(x, np.ones(ancho) / ancho, mode="same")


def colocar(mezcla, sonido, en, volumen, pan, lejos):
    """Pone un canto en la mezcla: lejos suena más bajo y más apagado."""
    if lejos > 0:
        sonido = suavizar(sonido, 1 + int(lejos * 6))
    sonido = sonido * volumen
    i = int(en * SR)
    j = min(i + len(sonido), mezcla.shape[1])
    izq, der = np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4)
    mezcla[0, i:j] += sonido[: j - i] * izq
    mezcla[1, i:j] += sonido[: j - i] * der


def reverberacion(x, segundos=1.1, mezcla=0.35):
    """El espacio del bosque: una cola de ruido que se apaga, distinta en cada canal."""
    n = int(SR * segundos)
    salida = np.empty_like(x)
    for c in range(2):
        cola = rng.standard_normal(n) * np.exp(-np.arange(n) / (SR * segundos / 5))
        cola = suavizar(cola, 4)
        tam = 1 << int(np.ceil(np.log2(x.shape[1] + n)))
        mojado = np.fft.irfft(np.fft.rfft(x[c], tam) * np.fft.rfft(cola, tam), tam)[: x.shape[1]]
        salida[c] = x[c] + mezcla * mojado / (np.abs(mojado).max() + 1e-9) * np.abs(x[c]).max()
    return salida


def bosque():
    mezcla = np.zeros((2, N))
    # viento en las copas: grave y ancho, con ráfagas lentas e independientes por lado
    for c in range(2):
        rafagas = 0.35 + 0.65 * lento(N, 0.045)
        viento = ruido_coloreado(N, lambda f: banda(380, 1.0)(f) / np.sqrt(f / 100))
        hojas = ruido_coloreado(N, banda(3800, 0.5))
        crujir = (rng.random(N) < 0.0025 * rafagas ** 2) * rng.standard_normal(N)  # hojas sueltas
        crujir = np.convolve(crujir, np.exp(-np.arange(60) / 12) * np.sin(np.arange(60) * 0.6), "same")
        mezcla[c] += 0.32 * viento * rafagas + 0.06 * hojas * rafagas ** 3 + 0.05 * crujir
    # pájaros repartidos en el tiempo, cada uno con su sitio y distancia
    cantos = [(petirrojo, 3), (llamada, 4), (trino, 3), (paloma, 2)]
    for canto, veces in cantos:
        for _ in range(veces):
            lejos = rng.uniform(0.2, 1.0) if canto is not paloma else 1.0
            colocar(mezcla, canto(), rng.uniform(0, LARGO), 0.16 * (1.2 - lejos) + 0.03, rng.uniform(-0.8, 0.8), lejos)
    mezcla = reverberacion(mezcla)
    # bucle: los últimos CRUCE s se funden con los primeros
    n = int(SR * CRUCE)
    k = np.linspace(0, 1, n)
    bucle = mezcla[:, :-n].copy()
    bucle[:, :n] = bucle[:, :n] * k + mezcla[:, -n:] * (1 - k)
    return bucle / np.abs(bucle).max() * 0.8


def ogg(ruta, x):
    ruta.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run([FFMPEG, "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", "4", str(ruta)], input=x.T.astype(np.float32).tobytes(), check=True)


if __name__ == "__main__":
    x = bosque()
    assert x.shape[0] == 2 and abs(x.shape[1] / SR - LARGO) < 0.01
    ogg(RAIZ / "juego/realtime/assets/sonido/bosque.ogg", x)
    ogg(RAIZ / "capturas/sonido/propio-bosque.ogg", x)
    print(f"bosque: {x.shape[1] / SR:.1f} s")
