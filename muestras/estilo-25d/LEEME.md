# Muestra de estilo 2.5D: «La muerte florece» (ruta A)

**Esto es solo una prueba**, en la rama `prueba/estilo-25d`. No cambia `juego/` ni las decisiones registradas (D28 sigue vigente).

Es una sala de las Laderas hecha en **Godot 2D** a la que se le añade profundidad y luz:

- `CanvasModulate` frío: todo lo muerto (piedra, hueso, ruinas) queda apagado.
- `PointLight2D` solo en lo vivo: flores, setas, grietas del Necrovórtice, la runa del centinela y el farol de Caelan.
- Mapas de normales en Caelan y el centinela, para que la luz les dé volumen. Se generan con `python tools/normal_map.py <png>`.
- Glow HDR (`WorldEnvironment` + `rendering/viewport/hdr_2d`): solo brilla lo que pasa de 1.0, es decir, lo emisivo.
- Profundidad: tres capas de `Parallax2D` (cordillera con el faro apagado, ruinas y árboles muertos, matas y raíces delante), niebla en bandas, suelo más frío y oscuro cuanto más lejos y menos velocidad de Caelan en el eje vertical.
- Al liberar al centinela, su cuerpo se disuelve con el borde turquesa, suelta almas y en el sitio donde cae brotan musgo y flores en espiral. La zona izquierda muestra cómo queda una zona ya recuperada.

## Abrir

Abre `project.godot` con Godot 4.7.2 y pulsa F5. Flechas/WASD para moverse; Espacio junto al centinela para liberarlo.

Para regenerar las capturas: `Godot_v4.7.2-stable_win64_console.exe --path . -- --capturar`.

## Capturas

`capturas/1-zona-recuperada.png` · `2-antes.png` · `3-disolucion.png` · `4-despues.png`

## Límites

El terreno, las rocas, las flores y el fondo están dibujados con código como relleno provisional, no son arte final. Los sprites de Caelan y del centinela son copias de `juego/realtime/assets/`. No hay combate: Espacio solo dispara el efecto de la muerte. La muestra usa el renderizador Forward+ porque `hdr_2d` no funciona en Compatibilidad, que es el que usa el juego (y el que permite exportar a la web). Antes de llevar esto al juego habría que decidir si se cambia el renderizador o si el glow se resuelve de otra forma, por ejemplo con halos pintados o un shader propio.

## Segunda prueba: vista desde arriba (`cenital.tscn`, escena principal)

La primera muestra pensaba en moverse de lado. El juego se ve desde arriba y Caelan se mueve libremente, así que aquí **la profundidad es la altura, no la distancia**, y funciona igual en las ocho direcciones:

- Cada capa tiene un factor de altura `f`. Se coloca en `base + (base − centro de cámara) · (f − 1)`: lo que está por encima del suelo se aleja del centro de la pantalla y lo que está por debajo se acerca, sea cual sea la dirección en la que te muevas.
  - Barranco con corriente de almas: `f = 0,9`. El suelo tiene un hueco transparente y el fondo se desliza por debajo de los bordes.
  - Suelo, puente de tronco caído, troncos, rocas y personajes: `f = 1`, ordenados por profundidad.
  - Copas de árboles: `f = 1,12`. Matas del borde del recinto: `f = 1,3`.
- Las copas se vuelven translúcidas cuando Caelan o un enemigo está debajo.
- Una luna fija (`DirectionalLight2D`) da la misma dirección de sombra a todo; el borde norte del barranco recibe luz y el sur queda en sombra.
- La niebla usa ruido en dos ejes y deriva en diagonal, sin franjas horizontales.
- Caelan va a la misma velocidad en todas las direcciones y solo cruza el barranco por el puente.
- Fuera el cielo, el horizonte y el oscurecimiento por posición en pantalla.

Capturas: `capturas/cenital-1-recuperada.png` · `cenital-2-puente.png` · `cenital-3-bajo-copa.png` · `cenital-4-antes.png` · `cenital-5-despues.png`. Para regenerarlas: `Godot_v4.7.2-stable_win64_console.exe --path . res://cenital.tscn -- --capturar`.

La inclinación de las copas solo se aprecia en movimiento: hay que jugarla. La muestra lateral sigue en `main.tscn`.
