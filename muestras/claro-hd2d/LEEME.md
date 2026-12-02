# Muestra diorama del Claro (sprites pixel art en escenario 3D)

**Prueba** en la rama `prueba/estilo-25d`. No cambia `juego/` ni las decisiones registradas: D28 dice «escenario 2D pixel art» y esta muestra lo pone en duda a propósito.

## Qué es

El Claro del Sendero como diorama 3D visto con la cámara inclinada, con Caelan como sprite 2D que siempre mira a la cámara. Es la técnica conocida como HD-2D; se toma la técnica, no el arte de ningún juego concreto.

- **De día y agradable.** Sol cálido con sombras reales, cielo suave, bruma volumétrica ligera, polen en el aire, hierba y flores como billboards pixel art.
- **El toque sombrío es la memoria de la Gran Guerra.** Espadas y un casco oxidados, un estandarte descolorido y una mancha de ceniza donde solo crecen flores lila.
- **El Necrovórtice como vida.** De la tumba de piedras apiladas suben partículas turquesa, con una runa que brilla y flores del Vórtice alrededor. Sigue el worldbuilding: una energía vital nacida de los caídos, no una amenaza.
- **Aspecto de maqueta.** El desenfoque cercano y lejano deja nítida la franja donde está Caelan.
- **Movimiento libre** en ocho direcciones a la misma velocidad; los árboles, la tumba y las reliquias bloquean el paso.
- Todo usa 32 px por metro, la misma densidad que los sprites de Caelan, y filtro *nearest* para que el píxel se vea también en las superficies 3D.

## Abrir

Godot 4.7.2 → `project.godot` → F5. Flechas/WASD para moverse.

Capturas: `capturas/1-claro.png` · `2-tumba.png` · `3-reliquias.png` · `4-camino.png`. Para regenerarlas: `Godot_v4.7.2-stable_win64_console.exe --path . -- --capturar`.

Texturas: `python generar_texturas.py` las vuelve a crear en `assets/`.

## Pulido (para comparar con `muestras/claro-2d`)

- **Copas de los árboles:** tres láminas pixel art (los mismos sprites que la versión 2D) a distinta altura y profundidad, sobre el tronco 3D. Dan volumen y sombras moteadas con el sol real.
- **Reliquias:** los sprites del 2D en lugar de cajas, con sombra real. Ahora se leen como espadas, casco y estandarte.
- **Cornisa y tumba:** roca de losas irregulares (`roca_cara.png`) en lugar de bloques.
- **Luz:** menos bruma, algo más de contraste y luz ambiente; las copas, algo atenuadas para que el sol directo no las queme.

## Límites

- Las texturas, los árboles (cilindros y esferas), la cornisa y las reliquias son relleno procedural, no arte final. Las reliquias quedan algo pequeñas.
- Caelan no tiene mapa de normales: en 3D se ilumina como una tarjeta plana.
- Usa Forward+ (niebla volumétrica, desenfoque, SSAO). Se acordó que la exportación web ya no es requisito.
- No hay combate ni enemigos. Llevar esto al juego implica que el combate, hoy dibujado en 2D en `juego/realtime/arena.gd`, se represente en 3D. Antes hay que estudiar cuánto se puede separar la lógica del dibujo.
