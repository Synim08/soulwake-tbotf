"""Prepara para el juego los sonidos elegidos del bundle Sonniss GDC 2026.

Su licencia no deja redistribuirlos sueltos: la carpeta de salida está en .gitignore y el juego
funciona sin ella (en silencio). Cada quien que clone el repo baja el bundle y corre esto.

Uso: python tools/sonidos_sonniss.py "C:/ruta/al/bundle/descomprimido"
"""
import shutil
import subprocess
import sys
from pathlib import Path
import numpy as np

SR = 44100
SALIDA = Path(__file__).resolve().parent.parent / "juego/realtime/assets/sonido/sonniss"
FFMPEG = shutil.which("ffmpeg") or r"C:/Users/Synim/AppData/Local/Microsoft/WinGet/Packages/Gyan.FFmpeg_Microsoft.Winget.Source_8wekyb3d8bbwe/ffmpeg-9.1-full_build/bin/ffmpeg"

# nombre en el juego -> (archivo del bundle, desde s, hasta s, bucle)
ELEGIDOS = {
    "pagina-pasar": ("A4 Printing Paper Rattle Page Turn Tail.wav", 0.0, None, False),
    "pagina-abrir": ("Encyclopedia Glossy Page Turn Muted.wav", 0.0, 0.34, False),
    "fogata": ("24 Campfire, Dropping Fresh Pine Branches in Fire, Crackling, Sizzling Strong, Close 02.wav", 12.0, 34.0, True),
}
CRUCE = 1.5  # s de fundido en la costura del bucle


def leer(ruta, desde, hasta):
    args = [FFMPEG, "-loglevel", "error", "-ss", str(desde), "-i", str(ruta)]
    if hasta is not None:
        args += ["-t", str(hasta - desde)]
    crudo = subprocess.run(args + ["-ac", "1", "-ar", str(SR), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(crudo, np.float32).copy()


def en_bucle(x):
    """El final se funde con el principio: al repetir no se oye la costura."""
    n = int(CRUCE * SR)
    cuerpo = x[:-n].copy()
    k = np.linspace(0, 1, n, dtype=np.float32)
    cuerpo[:n] = cuerpo[:n] * k + x[-n:] * (1 - k)
    return cuerpo


def escribir(nombre, x):
    x = x / (np.abs(x).max() + 1e-9) * 0.9
    subprocess.run([FFMPEG, "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", "5", str(SALIDA / f"{nombre}.ogg")], input=x.astype(np.float32).tobytes(), check=True)


if __name__ == "__main__":
    bundle = Path(sys.argv[1])
    SALIDA.mkdir(parents=True, exist_ok=True)
    for nombre, (archivo, desde, hasta, bucle) in ELEGIDOS.items():
        ruta = next(bundle.rglob(archivo))
        x = leer(ruta, desde, hasta)
        escribir(nombre, en_bucle(x) if bucle else x)
        print(nombre, f"{len(x) / SR:.2f} s")
