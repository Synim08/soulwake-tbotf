# Estudio: llevar el combate al diorama 3D

Fecha: 30 de noviembre de 2026. Rama `prueba/estilo-25d`. Es solo un estudio: no se ha cambiado nada en `juego/`.

## Conclusión

**Es viable, y sin reescribir el combate.** Las reglas de `juego/realtime/arena.gd` ya son 2D puras: posiciones `Vector2` en píxeles, rectángulos y un `AStar2D` para las rutas. No usan el motor de física de Godot ni nodos de colisión. Por eso el 3D puede ser **una vista que lee ese estado en cada cuadro y lo coloca sobre un suelo 3D**, mientras las reglas siguen calculándose igual. Las pruebas de reglas no tendrían por qué cambiar.

El trabajo grande no está en el combate, sino en **construir las salas en 3D** y en **dar cuerpo 3D a cada tipo de enemigo**.

## Qué hay hoy

| Pieza | Dónde | Tamaño | Qué significa para el 3D |
|---|---|---|---|
| Reglas del combate y la exploración | `arena.gd`, líneas ~480–4180 | ~3.700 líneas | Se quedan tal cual. |
| Estado del jugador | `combat_state.gd` (`RefCounted`) | 290 líneas | Sin dibujo; no se toca. |
| Dibujo del mundo, avisos y efectos | `arena.gd`, `_draw()` y `_draw_*` | ~1.000 líneas | Se reparte: avisos al suelo, texto a pantalla, cuerpos a 3D. |
| Arte de las salas | `forest_room_art.gd`, `route_layout.gd`, `entry_layout.gd`, `branch_layout.gd`, `arena_art.gd` | ~1.200 líneas | Hay que escribir su equivalente 3D. **Los datos de cada sala (planos, semillas) ya existen**; solo cambia quién los pinta. |
| Caelan | `Caelan.tscn` + `caelan_sprite.gd` | 116 líneas | **Ya está separado**: recibe acción, dirección y progreso. Un Caelan 3D puede recibir lo mismo. |
| HUD | `prototype_hud.gd` (`Control`) | 522 líneas | Funciona encima del 3D sin cambios. |

Otros datos útiles:

- **No hay cámara.** Cada sala cabe en una pantalla: el campo de juego es `FIELD = Rect2(54, 85, 1044, 486)` dentro de 1152 × 768. Con Caelan de 72 px igual a 1,73 m, una sala mide unos **25 × 11,7 m**, casi lo mismo que el Claro de la muestra (24 × 20 m).
- **Las «alturas» actuales son trucos de pantalla**: el «!» del centinela se dibuja 126 px por encima y el salto del slime se simula con desplazamientos. En 3D pasan a ser alturas reales. Es una mejora, no un problema.

## Dónde se toca el dibujo con las reglas

1. **Funciones de pose dentro de `arena.gd`** (`_slime_visual_pose`, `_light_swing_pose`, `_light_sprite_row_offset`…). Son funciones puras que devuelven datos. Las pruebas las usan unas 150 veces, así que **se quedan donde están** y la vista 3D las llama igual que hoy `_draw()`.
2. **Avisos sobre el suelo**: círculos de aterrizaje, conos de escupitajo, carrera del carnero, golpe del centinela, pulso, fuego, hilos de la tejedora. Están dibujados en coordenadas del suelo. **Se pueden reutilizar sin reescribirlos**: se dibujan en una textura transparente del tamaño de la sala y esa textura se coloca sobre el suelo 3D. Coinciden con las reglas al píxel.
3. **Texto en el mundo**: «!», números de daño, «¡PARRY!», «Salto fuerte», resistencias. Se pasan a una capa 2D encima del 3D, convirtiendo la posición del mundo en posición de pantalla con la cámara.
4. **Un panel en coordenadas fijas de pantalla** (la pista «Interrumpe el salto con un ataque pesado»). Pasa al HUD.
5. **Cuerpos**: Caelan, los slimes, el centinela, el vigía, el carnero, la tejedora, la garza, los proyectiles y las chispas. Cada uno necesita su versión 3D: casi siempre un sprite que mira a la cámara, como en la muestra.

## Arquitectura propuesta

- `arena.gd` sigue siendo el que manda. Se añade un interruptor de vista (2D/3D) para comparar y para tener siempre una vuelta atrás.
- Un nodo nuevo, `realtime/vista_3d.gd`, con el mundo 3D y la cámara inclinada. En cada cuadro lee `player`, `enemies`, `projectiles`, `impact_sparks`, `zone`… y coloca sprites y efectos en `Vector3(x, 0, y) × 0,024`.
- Un `SubViewport` transparente donde `arena.gd` dibuja solo los avisos de suelo. Su textura va sobre el suelo de la sala.
- Constructores 3D de sala que leen los mismos planos que hoy usa el arte 2D: `_forest_plan()`, `entry_layout`, `branch_layout`…
- Renderizador Forward+, en todo el proyecto (la web ya no es requisito).

## Plan por pasos

Cada paso deja el juego jugable, con la vista 2D disponible.

| Paso | Qué | Tamaño | Cómo se comprueba |
|---|---|---|---|
| 0 | Cambiar a Forward+ | Pequeño | Pasan las 17 pruebas; la exportación de Windows funciona. |
| 1 | Vista 3D del Claro: suelo plano, Caelan y slimes como sprites, cámara fija, interruptor 2D/3D | Medio | Se juega el Claro entero en 3D con las mismas reglas. |
| 2 | Avisos proyectados en el suelo y texto sobre el 3D | Medio | Cada aviso coincide con el de la vista 2D (captura lado a lado). |
| 3 | Caelan completo: acciones, espada y estela | Medio | Todas las acciones de `caelan_sprite.gd` se ven bien en 3D. |
| 4 | Constructores 3D de las salas del Sendero desde sus planos | Grande | Varias semillas se ven correctas y los obstáculos coinciden con las colisiones. |
| 5 | Resto de enemigos y efectos (centinela, vigía, carnero, tejedora, garza, fuego, hielo, pulso) | Grande | Revisión de cada aviso en combate real. |
| 6 | Laderas, pueblo y menús | Grande | Recorrido completo de la demo de dos pisos. |

Los pasos 1–3 bastan para decidir con el juego real si el 3D convence, antes de invertir en los pasos grandes.

## Riesgos

- **Lectura del combate en perspectiva.** Los círculos de aviso se ven como elipses y lo lejano es algo más pequeño. Con un campo de visión bajo (≈ 35°) apenas se nota. Hay que validarlo jugando, sobre todo el salto del slime y el carnero.
- **Cosas tapadas.** Un enemigo detrás de un árbol o de una cornisa: copas translúcidas cuando hay alguien debajo, como en la muestra 2D.
- **Pruebas con imágenes.** `capture_hud_integration.gd` y la lectura de hojas de sprites en `test_realtime_arena.gd` pueden necesitar ajustes si cambia la escena principal. Las de reglas, no.
- **Rendimiento.** El `SubViewport` de avisos se redibuja cada cuadro, como hoy `_draw()`; no debería pesar, pero conviene medirlo en el equipo más modesto previsto.
- **Decisiones registradas.** D28 dice «escenario 2D pixel art». Antes del paso 1 habría que registrar una decisión nueva que la sustituya.

## Estado: pasos 0 y 1 hechos (30 de noviembre de 2026)

- **Paso 0.** `juego/project.godot` usa Forward+ (Mobile para el perfil móvil). Las 17 pruebas pasan antes y después del cambio. `test_expedition_store.gd` varía su número de comprobaciones entre ejecuciones también sin estos cambios, así que esa variación no la causa el 3D.
- **Paso 1.** `juego/realtime/vista_3d.gd` dibuja las expediciones en 3D. `arena.gd` solo cambia en lo mínimo: crea la vista, la alterna con **F3**, oculta el dibujo 2D del mundo mientras está activa y separa la pista del ataque pesado (`_draw_heavy_hint`), que va en coordenadas de pantalla y se sigue mostrando. Con `--test-mode` la vista 3D no se crea, de modo que las pruebas no la cargan.
  - **Caelan** copia en cada cuadro la animación y el cuadro del nodo 2D (`caelan_sprite.gd`), así que muestra **todas sus acciones** desde ya. Le falta la espada, que se dibuja aparte (paso 3).
  - **Slimes** con la misma pose que el 2D (`_slime_visual_pose`): aplastamiento, estiramiento y **altura real del salto**. El centinela usa sus cuatro texturas. El resto de enemigos aparece de momento con forma de slime.
  - **Obstáculos**: los grandes son bosque (árboles con copas pixel art; los de delante, matorral bajo para no tapar el combate) y los pequeños, rocas del mismo tamaño que en las reglas.
  - **Avisos**: solo el círculo de aterrizaje del salto, con los mismos colores de fijado. Los proyectiles se ven como esferas.
- Capturas: `capturas/vista-3d/` (se regeneran con `Godot --path juego --script res://tests/capture_vista_3d.gd`, con ventana).


## Estado: paso 2 hecho (30 de noviembre de 2026)

- **Marcas de suelo reutilizadas, no reescritas.** Lo que en 2D se dibuja plano sobre el suelo (todos los avisos de ataque, las salidas y sus rótulos, el fuego, los hilos de la tejedora, el pulso, los destellos, los anillos de bloqueo, poción y parry, y la estela del arma) está ahora en dos funciones de `arena.gd`, `_draw_ground_marks_back()` y `_draw_ground_marks_front()`, que pintan sobre `lienzo`. En 2D, `lienzo` es la propia arena. En 3D, es una textura del tamaño de la arena colocada sobre el suelo, así que **cada aviso coincide con las reglas al píxel**. La conversión fue mecánica (`draw_x(` → `lienzo.draw_x(`) en esas funciones y en sus ayudantes.
- **Caminos y suelo de cada sala**: `_draw_route_ground()` pasa a `_draw_route_ground_on(canvas)`; la vista 3D lo pinta una vez por sala en otra textura del suelo.
- **Textos sobre los cuerpos** en una capa encima del 3D, siguiendo cada posición con la cámara: números de daño, «!», barras de vida, nombres, resistencias, «¡PARRY!», «Sin guardia» y la grieta de interrupción.
- **Cámara que sigue a Caelan.** Con perspectiva, ver la sala entera obligaba a alejar tanto la cámara que Caelan quedaba diminuto, o a recortar las esquinas de abajo. Ahora el encuadre sigue a Caelan con un margen limitado (≈ 80 % del ancho a la vista), como en la muestra del diorama. **Esto cambia la información en pantalla respecto al 2D**: hay que validar jugando que no haya amenazas fuera de cuadro.
- **El ratón apunta sobre el suelo 3D**: `vista.ground_point()` convierte la posición de pantalla en un punto de la arena. `capture_vista_3d.gd` comprueba la ida y vuelta.
- Las 17 pruebas pasan y la vista 2D se ve igual que antes.

Pendiente: objetos de cada sala en 3D (campamento, mojones, tronco caído; ahora se ven pintados en el suelo), y cuerpos 3D para el resto de enemigos (paso 5).

## Estado: paso 3 hecho (30 de noviembre de 2026)

- **Espada 3D.** La vista lee lo que ya calcula `caelan_sprite.gd` (`sword_grip`, `sword_direction`, `sword_length`, `sword_heavy`). La mano queda sobre el sprite de Caelan y el filo apunta en el plano del suelo, así que al girar el golpe la hoja pasa por delante o por detrás de él con la profundidad real. Mismos colores que el 2D: hoja, filo claro, guarda y empuñadura.
- **Estela con volumen.** `arena.gd` expone `sword_sample()` (mano, dirección y largo en un instante del golpe) y `sword_trail_window()` (tramo visible y grosor). La estela 2D los usa igual que antes, sin cambios visibles. La 3D construye con ellos una superficie que barre en horizontal a la altura de la mano, con brillo en el filo. En 3D la estela plana del suelo ya no se dibuja.
- Capturas `5-ligero-3d.png` y `6-pesado-3d.png` en `capturas/vista-3d/`. Las 17 pruebas pasan.

## Estado: paso 4, primera parte (30 de noviembre de 2026)

El usuario validó jugando los pasos 0–3 y se registró **D35**: el diorama 3D sustituye a D28.

Las cuatro salas con plano del Sendero (Claro, Arboleda, Paso del tronco caído y Claro de los mojones) se construyen ahora desde ese plano, en `vista_3d.gd`:

- **Muros del plano → bosque.** Los que quedan delante de la sala son matorral bajo. Las franjas estrechas también reciben árboles.
- **Coberturas según su tipo, como en el arte 2D:** tronco caído (cilindro tumbado con brotes encima), tocón en la Arboleda y piedras repartidas a lo largo de la cobertura; en los Mojones, con la runa del Vórtice.
- **Mojones de paso** en cada salida, con su color de destino.
- **Objetos de los eventos:** campamento con una hoguera tibia e isla de raíces en el Claro; mojón y nicho en los Mojones, que se iluminan al abrirse; atajo del tronco y alijo en la Arboleda, que cambian al romperse o recogerse. En 3D ya no se pintan planos en el suelo (`lienzo == self` en `arena.gd`).
- **Memoria de la Gran Guerra (D35):** en cada sala, restos oxidados sobre ceniza con flores lila y, a menudo, una tumba de la que sube el Vórtice con flores turquesa. Son decoración sin colisión, junto al borde del bosque y lejos de obstáculos y salidas.
- El suelo pintado en 2D se aclara en 3D para que el bosque sea de día.

Capturas `7-paso-tronco.png`, `8-arboleda.png` y `9-mojones.png`. Las 17 pruebas pasan.

**Segunda parte (1 de diciembre de 2026): el resto del Sendero.**

- Fuera de las salas con plano, los obstáculos son **bancos de roca** (Entrada, Linde, coberturas de escupidor) y ya no se confunden con bosque por su tamaño.
- **Entrada:** el tronco que se rompe es un tronco caído 3D y desaparece al romperlo.
- **Ribera:** el cauce de las reglas es **agua** con piedras en la orilla; el paso es un puente de tablas o un vado de losas según la variante, y la fuente que cura tiene pila, agua y luz.
- **Ruinas:** las coberturas son **bloques tallados** derrumbados, de alturas distintas.
- **Umbral** y el resto: restos de la guerra y tumbas del Vórtice a lo largo del borde superior del campo, lejos de obstáculos y salidas.

Capturas `10-ribera.png` a `13-umbral.png`. Las 17 pruebas pasan. Con esto el paso 4 queda hecho para todo el Sendero; las Laderas van con el paso 6.

### Corrección: «hitbox raras» de los slimes en 3D

El usuario notó que algunos slimes, como el saltador del Paso del tronco caído, parecían tener la zona de golpe desplazada. Las reglas no cambian entre 2D y 3D; el problema era de lectura visual:

- **Sombras.** Los enemigos proyectaban la sombra del sol, inclinada; la de un slime en el aire caía hasta un metro al lado de su posición real. Ahora no proyectan sombra del sol y llevan una **sombra de contacto justo bajo su posición en las reglas**, que encoge al saltar, igual que en 2D.
- **Puntería.** El ratón apuntaba al suelo bajo el cursor, que está por detrás del cuerpo que se ve, sobre todo si el slime salta. Ahora apunta a la altura de un cuerpo (0,35 m) y, si el cursor está sobre un enemigo, **apunta a ese enemigo** (`vista.ground_point()`). `capture_vista_3d.gd` comprueba ambas cosas.

## Estado: paso 5 hecho (1 de diciembre de 2026)

El escarabajo, la garza, la tejedora, el vigía y el carnero ya no salen con forma de slime. En lugar de redibujarlos, la vista 3D **pinta su mismo dibujo 2D** (`_draw_enemy_prototype`, `_draw_weaver`, `_draw_lookout_watch`, `_draw_ram`) dentro de la textura de un sprite que mira a la cámara, cuadro a cuadro. Así conservan sus poses, sus giros y el destello al recibir un golpe, y cualquier cambio en su dibujo 2D aparece también en 3D.

En `arena.gd`:

- Los avisos de embestida, picotazo y telaraña salen de esas funciones a `_draw_prototype_warning()` y `_draw_weaver_warning()`, dentro de las marcas de suelo, para que en 3D se proyecten sobre el suelo y no queden pegados al sprite.
- Con la vista 3D activa, esas funciones no pintan su sombra, su nombre ni su barra de vida: la vista pone la sombra de contacto y la capa de textos (nombres «Carnero del risco» / «Vigía del risco» y barras).
- En 2D se ven igual que antes.

Capturas `14-mirador.png` y `15-explanada.png` (carnero) y `10-ribera.png` (garza). El vigía solo aparece en las expediciones de subida, así que no sale en las capturas automáticas. Las 17 pruebas pasan.

### Corrección: un solo estilo de suelo en todas las salas

El usuario notó que las salas no compartían estilo: las del Sendero con plano mostraban el suelo pintado en 2D (verde apagado, sombras del bosque y rocas pintadas), mientras las demás mostraban la hierba 3D con un camino fino.

Ahora el suelo 3D de todas las salas pasa por `camino_3d.gdshader`: del dibujo 2D de la sala solo conserva los **caminos de tierra**, recoloreados con una única paleta de día, y descarta hierba, sombras y rocas pintadas. Debajo queda siempre la misma hierba 3D. También se quitó la mancha oscura de sotobosque bajo los árboles, que solo tenían las salas con plano. La vista 2D no cambia.

Sigue habiendo una diferencia de diseño, no de estilo: en las salas con plano el camino ocupa el pasillo entero, y en las demás es un sendero estrecho.

## Terreno común para todas las salas (prueba en Paso del tronco caído y Linde)

Para que todas las salas parezcan del mismo mundo, el terreno ya no se reinterpreta desde el dibujo 2D de cada generador. `realtime/terreno_3d.gd` lo construye siempre igual a partir de lo que todas las salas comparten: dónde se puede caminar (`FIELD` menos los muros de la sala) y sus puertas (llegada y salidas).

- **Montículo de bosque con borde orgánico** alrededor de la zona caminable, que sigue plana a altura 0 (las reglas no cambian). Cada puerta abre un hueco hacia fuera de la sala.
- **Árboles sobre el montículo**; donde un árbol alto taparía el suelo jugable que queda detrás, solo matorral bajo.
- **Senderos calculados** (A* por el centro del suelo libre, suavizados) de la llegada a cada salida.
- **Una sola hierba** (`terreno_3d.gdshader`) con manchas suaves, trébol, senderos de borde deshilachado y guijarros, en la rejilla de 32 px por metro.

Solo se aplica a `SALAS_TERRENO = ["crossing", "edge"]` en `vista_3d.gd`, para comparar antes de extenderlo. Las demás salas siguen con el suelo anterior. Las 17 pruebas pasan.

## Teatro de papel (prueba en Paso del tronco caído y Linde)

El usuario propuso que toda la estética sea una maqueta y eligió el estilo **teatro de papel**: las figuras planas en pixel art son piezas de cartulina recortadas, lo que convierte la limitación de los sprites en parte del estilo. En las salas de `SALAS_TERRENO`:

- **La sala es una maqueta sobre su base.** La plancha del terreno termina justo debajo de la arena y muestra su **canto de cartón** (capas de cartulina y cartón corrugado, `canto.png`) hasta una **mesa de madera**. Luz de estudio: fondo neutro, sin cielo ni bruma, y algo más de desenfoque de maqueta.
- **Recortables.** Árboles, sotobosque y rocas son piezas de cartulina de pie (sin girar hacia la cámara), con el **margen de papel** que deja la tijera, el grosor del cartón asomando por detrás y una pestaña que las sostiene. `tools/recortables.py` genera las piezas (`*_papel.png`) a partir de los sprites del diorama.
- **Peanas.** Caelan y los enemigos están de pie sobre una peana de cartulina, bajo su posición real en las reglas.
- La hierba suelta no lleva margen de papel (a ese tamaño solo era ruido) y hay menos.

Las 17 pruebas pasan. El resto de salas sigue con el diorama anterior hasta que se apruebe.

### Ajustes tras la primera prueba del teatro de papel

- **Parpadeo de los árboles del fondo.** Los recortables usaban filtro *nearest* sin mipmaps, que titila en lo lejano al moverse la cámara. Ahora sus texturas se importan con mipmaps (`*_papel.png.import`) y se muestran con `NEAREST_WITH_MIPMAPS`. El grosor del cartón está más separado de la pieza para que no compitan por la profundidad.
- **Rocas.** Más oscuras, sin grosor ni pestaña (una roca baja se apoya sola) y una sola por obstáculo salvo los muy alargados: dos rocas una detrás de otra se leían como una pieza con dos capas.
- **Slimes sin peana**: vista desde arriba parecía el pie de una seta. Las figuras de pie (centinela, vigía, carnero, garza, escarabajo, tejedora y Caelan) la conservan.
- **Borde de papel en Caelan y los enemigos** con `figura_papel.gdshader`: el margen de cartulina se dibuja alrededor del cuadro actual. Como Sprite3D no pasa su textura a un material propio, `vista_3d.gd` la asigna en cada cuadro (`_borde_de_papel`), junto con el destello del golpe.

## Tinta sobre papel (prueba en Paso del tronco caído y Linde)

El usuario propuso mezclar el teatro de papel con un estilo de tinta. Se toma la idea general de un mundo ilustrado a plumilla y coloreado con acuarela, no el arte ni las mecánicas de ningún juego concreto. La tinta une el pixel art y el papel: las piezas pasan a ser cartulina ilustrada a mano.

- **Contorno de tinta** de dos píxeles entre la ilustración y el margen de papel, con alguna interrupción y algún engrosamiento, como trazado a mano: en los recortables lo genera `tools/recortables.py`; en Caelan y los enemigos, `figura_papel.gdshader`.
- **Suelo de acuarela** (`terreno_3d.gdshader`): dos pasadas de verde que no cubren del todo y dejan asomar el papel, pigmento acumulado en los bordes de cada mancha, grano del papel y senderos con el borde más oscuro. Conserva un poco de la hierba pixelada como trazo.

Pendiente si convence: tramado de plumilla en las sombras y el Vórtice como tinta que florece (muertes que salpican y brotan).

### Ajustes de la tinta: contorno en pantalla y una maqueta más oscura

- **El contorno de tinta no se notaba**: dibujado en las texturas, los mipmaps lo borraban a distancia. Ahora `tinta_pantalla.gdshader` lo calcula en pantalla allí donde la profundidad salta (silueta de cada pieza, figura, roca o del canto), con el mismo grosor de cerca y de lejos. Un cuadro pegado a la cámara lo aplica solo en las salas de maqueta.
- **Demasiado claro para la idea del estilo** («oscuro pero vibrante»): la maqueta está ahora en un taller en penumbra con un foco cálido. Fondo casi negro, luz ambiente fría y baja, exposición algo menor, más contraste y una acuarela de verdes profundos con el papel más apagado. El color intenso queda donde da la luz.

### Paleta de D35 aplicada a la maqueta

El problema del tono no era el brillo sino los colores: todo era el mismo verde lima saturado, sin jerarquía. Se aplica la paleta definida al principio (petróleo, pizarra, hueso, ciruela y acentos de vida), primero comparada sobre capturas con `tools/paleta_comparar.py` (`capturas/vista-3d/paleta-comparacion.png`) y después en el juego:

- **Recortables** (`tools/recortables.py`, que reutiliza la misma función): copas, matorral y rocas pasan a verdes fríos de petróleo y pizarra, con copas algo más claras que el matorral para que no se fundan. Hierba suelta propia (`mata_bosque.png`). Flores y restos de la guerra conservan su color: son acentos y memoria.
- **Papel color hueso** y **tinta sepia que tira a ciruela** en recortables, figuras y contorno en pantalla.
- **Acuarela del suelo** en musgo frío y petróleo; la textura de hierba queda solo como trazo, sin su verde. Caminos en tierra apagada. Canto de la base en cartón oscuro.
- **Luz normal** otra vez (exposición y contraste por defecto): el tono lo da la paleta. Se mantienen la luz cálida y la penumbra fría, para que las sombras tiren a azul.
- Caelan y los enemigos conservan sus colores para destacar sobre el bosque.

### Acentos de vida sobre la base fría

Con el bosque en la paleta fría, lo vibrante queda reservado a la vida (D35):

- **Tumba del Vórtice** siempre presente en las salas de maqueta, con su brillo turquesa y sus flores.
- **Macizos de flores** junto al borde del bosque, lejos del camino: magenta (nueva `flor_magenta_papel.png`, con luz propia), lila y flores del Vórtice que brillan.
- **Farol ámbar** en cada salida: calor en la penumbra y ayuda para encontrarla.
- **Luciérnagas ámbar** flotando sobre el bosque de atrás y de delante, sin tapar el suelo jugable.

`tools/recortables.py` ya no pone contorno de tinta a las piezas diminutas (flores y hierba): con dos píxeles de línea quedaban enteras de tinta.

### Todo el bosque en el estilo nuevo

`SALAS_TERRENO` incluye ya todas las salas del Sendero (Entrada, Claro, Arboleda, Paso del tronco caído, Mojones, Ribera, Linde, Ruinas y Umbral). Las Laderas siguen con el diorama anterior hasta el paso 6.

- **Puertas por sala** para el terreno: la Entrada usa su propia puerta y su extracción; el Umbral, su extracción y la subida a las Laderas cuando está abierta; la Ribera y la Linde, la puerta de las Ruinas si están activas.
- **Camino que parecía transitable en la Arboleda.** Con el suelo anterior, el bosque de delante era solo matorral bajo sobre hierba, así que un muro de las reglas parecía un camino libre. Con el terreno nuevo, todo muro es montículo de bosque y se ve como tal.
- **Parpadeo de los árboles.** Las piezas de la misma fila quedaban exactamente en el mismo plano y se peleaban por la profundidad al moverse la cámara; ahora cada una lleva una pequeña separación en profundidad. Además, el sol tiene más margen de sombra para que las piezas planas, casi rasantes a la luz, no se sombreen a sí mismas.
- **El contorno de tinta borraba lo transparente** (el agua de la Ribera, las luciérnagas), porque copiaba la imagen antes de dibujarlo. Ahora dibuja solo la línea, encima de todo.

## HUD del juego en el combate en tiempo real

La HUD de las expediciones es ya la HUD real del juego (`hud/compact_hud`, la de `muestras/hud-godot`), no la de prueba (`realtime/prototype_hud`). Ocupa solo las esquinas: la franja inferior de 144 px desaparece y la maqueta llega hasta el borde de abajo (`terreno_3d.gd`, `FILAS = 74`).

- **Qué muestra, y nada más:** vida, estamina (fila nueva y opcional, para que la expedición por turnos no cambie), maná y pociones; el nivel; el nombre de la sala con los enemigos derrotados; «Hostil» mientras hay combate; si la retirada está disponible; y la mochila con la madera y el mineral en riesgo. Un error de guardado sustituye al objetivo, porque avisa de una pérdida de datos.
- **Fuera de la pantalla** (exceso de datos, acordado con el usuario): el modo de Caelan («Listo», «Ligero 1/2»…), la barra y la nota de recarga de poción, la experiencia en cifras, la lista de mejoras activas y los mensajes de combate.
- **Los controles** de teclado y mando pasan a la pausa.
- **Menús** (pausa, mejoras, fuente, altar) siguen en `prototype_hud`, por encima de la HUD. Su franja inferior se oculta.
- Menú abre la pausa y Q bebe la poción. No hay mapa en el combate en tiempo real, así que el botón Mapa se oculta (`map_enabled`).
- Los paneles de la HUD bloquean el clic: pulsar sobre ellos no lanza un ataque (prueba adaptada en `test_realtime_campaign.gd`).

## Pueblo como maqueta, menús y Laderas apartadas

El usuario prefiere terminar el bosque antes de seguir con las Laderas.

- **Laderas fuera de las expediciones.** El paso del Umbral a las Laderas queda cerrado (`arena.ascent_gate_open`, que la campaña abre solo con `ascent_in_expeditions` o en la práctica). Sus reglas, enemigos y guardado no cambian, para no desajustar las partidas; la práctica del pueblo («Laderas · prueba») ya no aparece en el editor, solo con `--test-slope`. Las pruebas de las Laderas activan el paso.
- **El pueblo es una maqueta** (`realtime/pueblo_3d.gd`), con el mismo estilo que el bosque: terreno común, árboles recortables, flores, faroles, luciérnagas, tinta y paleta. Las casas son de cartulina: tejado gris y ventanas apagadas mientras están en ruinas; tejado rojizo y ventanas ámbar al restaurarse. El mapa por casillas (`expedition_world.gd`) sigue llevando el movimiento y las interacciones; solo deja de dibujarse. Caelan se desliza entre casillas con su animación de correr, y el objeto con el que se puede interactuar lleva un aro ámbar y el rótulo «E · …».
- **Menús con el estilo de la HUD:** el pueblo usa el mismo marco (`hud/assets/panel.svg`) en títulos, botones y paneles; el fondo de los menús (pausa, mejoras, fuente, altar y botica) es una penumbra neutra en lugar de verde; los controles solo se ven en la pausa; la pista del ataque pesado no aparece sobre la fuente ni el altar.
- Los rótulos y barras de la vista 3D se dibujaban por encima de los menús; ahora van debajo de toda la interfaz.

Capturas: `capturas/vista-3d/pueblo.png`, `menu-botica.png`, `menu-pausa.png` y `menu-fuente.png` (scripts `tests/capture_pueblo.gd` y `tests/capture_menus.gd`, con ventana). Las 17 pruebas pasan.
