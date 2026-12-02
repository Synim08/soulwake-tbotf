# Caelan como títere de papel articulado — hoja de diseño

Muestras, no recursos del juego. La primera hoja (variantes A, B y C) se descartó y sus imágenes no se guardan; `python tools/caelan_titere.py` la regenera si hace falta. Ese script sigue siendo la base del montaje (`montar`, `rotsprite`).

**Cómo está hecho.** Cada pieza es pixel art: cabeza, torso, capa, brazo, antebrazo, muslo, pierna y espada. Tiene contorno de tinta y un volumen sencillo. Las piezas se montan por cinemática directa, girando cada una alrededor de su articulación. Las del lado de atrás se oscurecen. La figura montada lleva un solo margen de cartulina, como los demás recortables (`tools/recortables.py`). Los puntos dorados son los encuadernadores de las articulaciones.

**Variantes.** A sigue la paleta del retrato. B aplica DIRECCION-VISUAL.md: pelo oscuro, ojos dorados, ropa clara y ámbar como acento. C es B con capa larga y capucha caída.

## Segunda ronda: bocetos y «esbelto»

La hoja anterior (A, B, C) no convenció: el aspecto chocaba. `tools/caelan_bocetos.py` dibuja tres bocetos de frente píxel a píxel, en el lenguaje del diorama: formas grandes, dos tonos, contorno de tinta y borde de cartulina (`bocetos.png`). El usuario eligió el 2, «esbelto».

`tools/caelan_titere_esbelto.py` lo despieza de perfil y lo monta con las mismas articulaciones. Genera:

- `esbelto-hoja.png`: piezas, poses (reposo, preparar, golpe, daño) y escala.
- `esbelto-titere.gif`: el títere en movimiento.

Cada pieza lleva su contorno de tinta para que se lean los cortes. Brazo y antebrazo van bajo la capa, como en el boceto de frente.

## Frente y espalda

`tools/caelan_titere_esbelto.py` despieza también el boceto 2 de frente: cabeza, torso, capa, dos brazos bajo la capa y dos piernas (muslo y pierna con bota). La espalda usa las mismas piezas recoloreadas: pelo en la cabeza, capa sobre el torso y una vaina cruzada. Las dos vistas comparten esqueleto; solo cambia qué pieza va encima. `tools/caelan_titere_atlas.py` les da poses propias:

- Carrera: pasos alternos. La pierna que avanza sube y se esconde en parte tras el torso, y el brazo contrario se adelanta.
- Golpe: de frente con el brazo izquierdo de la pantalla, de espaldas con el derecho, como en la hoja anterior.
- Guardia, poción, pulso y daño. De espaldas, la guardia separa un poco los codos y las piernas: las manos asoman por los lados de la capa, sin llegar a la T.
- Caída: de lado hasta quedar tumbado.

`frente-en-el-diorama.png` lo muestra en el juego.

Las piezas se giran con RotSprite (`rotsprite` en `tools/caelan_titere.py`): se amplían con Scale2x tres veces, se giran sin filtrar y se reducen otra vez. Así los bordes no salen dentados y no aparecen colores nuevos.
