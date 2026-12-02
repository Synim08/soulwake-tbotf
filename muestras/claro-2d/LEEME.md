# Muestra del Claro en 2D con aspecto de diorama

**Prueba** en la rama `prueba/estilo-25d`. Es el mismo Claro que `muestras/claro-hd2d`, pero en 2D: el juego podría seguir siendo 2D y el combate de `juego/realtime/arena.gd` no tendría que cambiar de mundo. Encaja con D28.

## Cómo imita cada efecto del 3D

| Diorama 3D | Aquí, en 2D |
|---|---|
| Desenfoque de maqueta | `maqueta.gdshader`: en la vista 3/4, arriba es «lejos» y abajo es «cerca». Desenfoca ambas franjas y deja nítida la de Caelan (la franja lo sigue). Arriba añade una bruma cálida suave. |
| Sombras del sol | `sombra_de()`: la silueta del propio sprite, volteada desde el pie e inclinada. Todas caen hacia el mismo lado. La de Caelan sigue su animación. |
| Sombras moteadas de las copas | `sombra_copa.gdshader`: la silueta de la copa sobre el suelo, con huecos de luz que se mueven como hojas al viento. |
| Volumen | Sprites en 3/4 (cara superior clara, frontal oscura) con mapas de normales y una luz direccional 2D. |
| Altura | Las copas se desplazan un 8 % más que el suelo y se vuelven translúcidas si Caelan pasa por debajo. Los haces de luz, un 15 %. |
| Resplandor | Glow HDR 2D, solo en la runa, las partículas y las flores del Vórtice. |

Todo a 1 píxel de textura = 1 píxel de mundo (32 px por metro), con la ventana a 640 × 360 ampliada ×2: el píxel es igual en todo.

## Abrir

Godot 4.7.2 → `project.godot` → F5. Flechas/WASD para moverse.

Capturas: `capturas/1-claro.png` … `4-camino.png`, y `comparar-*.png` con el 3D arriba y el 2D abajo, desde la misma posición. Para regenerarlas: `Godot_v4.7.2-stable_win64_console.exe --path . -- --capturar`. Sprites: `python generar_sprites.py`.

## Pulido (segunda pasada)

- **Encuadre.** La cámara mira 45 px más hacia el fondo, como una cámara inclinada, y la ladera sube en dos escalones más cerca del claro: la cornisa ya entra en cuadro.
- **Roca.** Cara de la ladera con losas irregulares (Voronoi), arista superior iluminada, musgo y mapa de normales, en lugar de la textura en bloques.
- **Luz.** Suelo, hierba y matas aclarados y con menos saturación (`generar_sprites.py`); piedras de la tumba más claras; flores del Vórtice en turquesa, no en blanco.
- **Relieve del suelo.** Manchas de sol cálidas que derivan despacio (`manchas_sol.gdshader`) y oclusión al pie de cada tronco y de cada escalón.
- **Haces de luz** más anchos y visibles.

## Diferencias que quedan frente al 3D

- El 3D sigue enseñando más claro y más fondo a la vez; el 2D lo compensa con el encuadre, no del todo.
- Caelan se ve algo más oscuro que en 3D.
- Los árboles del fondo, sobre la meseta, solo se ven al acercarse a la cornisa.
- Los sprites son procedurales y provisionales, igual que en el 3D.
