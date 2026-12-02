# Caelan como títere de papel articulado — hoja de diseño

Muestra, no recurso del juego. La genera `python tools/caelan_titere.py`.

- `hoja-titere.png`: tres variantes con su despiece, tres poses (reposo, golpe, daño) y una comparación de escala con el sprite actual, el retrato del HUD (`caelan_front.png`) y el centinela de pizarra.
- `X-pose.png`: cada pose montada al tamaño del diseño.
- `_actual.png`: cuadro de reposo del sprite actual, reducido al tamaño del diseño. Solo sirve para comparar.

**Cómo está hecho.** Cada pieza es pixel art: cabeza, torso, capa, brazo, antebrazo, muslo, pierna y espada. Tiene contorno de tinta y un volumen sencillo. Las piezas se montan por cinemática directa, girando cada una alrededor de su articulación. Las del lado de atrás se oscurecen. La figura montada lleva un solo margen de cartulina, como los demás recortables (`tools/recortables.py`). Los puntos dorados son los encuadernadores de las articulaciones.

**Variantes.** A sigue la paleta del retrato. B aplica DIRECCION-VISUAL.md: pelo oscuro, ojos dorados, ropa clara y ámbar como acento. C es B con capa larga y capucha caída.

**Pendiente.** Solo existe la vista de perfil. Frente y espalda necesitan su propio juego de piezas. Las piezas giradas con «vecino más cercano» dejan bordes dentados, propios del recortable. Aún no se ha probado en el diorama 3D.

## Segunda ronda: bocetos y «esbelto»

La hoja anterior (A, B, C) no convenció: el aspecto chocaba. `tools/caelan_bocetos.py` dibuja tres bocetos de frente píxel a píxel, en el lenguaje del diorama: formas grandes, dos tonos, contorno de tinta y borde de cartulina (`bocetos.png`). El usuario eligió el 2, «esbelto».

`tools/caelan_titere_esbelto.py` lo despieza de perfil y lo monta con las mismas articulaciones. Genera:

- `esbelto-hoja.png`: piezas, poses (reposo, preparar, golpe, daño) y escala.
- `esbelto-titere.gif`: el títere en movimiento.

Cada pieza lleva su contorno de tinta para que se lean los cortes. Brazo y antebrazo van bajo la capa, como en el boceto de frente.

## Frente y espalda

`tools/caelan_titere_esbelto.py` despieza también el boceto 2 de frente: cabeza, torso, capa, dos brazos bajo la capa y dos piernas (muslo y pierna con bota). La espalda usa las mismas piezas recoloreadas: pelo en la cabeza, capa sobre el torso y una vaina cruzada. Las dos vistas comparten esqueleto; solo cambia qué pieza va encima. `tools/caelan_titere_atlas.py` les da poses propias:

- Carrera: un balanceo de piernas y brazos.
- Golpe: de frente con el brazo izquierdo de la pantalla, de espaldas con el derecho, como en la hoja anterior.
- Guardia, poción, pulso y daño.
- Caída: de lado hasta quedar tumbado.

`frente-en-el-diorama.png` lo muestra en el juego.
