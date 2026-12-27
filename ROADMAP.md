# Roadmap de Soulwake

La dirección actual es un **roguelite 2D de acción con pueblo persistente**. La 0.6 une el pueblo y el sendero en un único proyecto activo. El primer ciclo ya permite salir, cargar madera en riesgo, extraer, vencer al guardián, morir y reanudar desde un punto seguro. [Instrucciones](juego/LEEME.md).

Las fases y cifras del piloto que se detallan abajo son históricas. [EXPEDICION-001.md](EXPEDICION-001.md) documenta su primera expedición por turnos.

## Bitácora del prototipo en tiempo real

| Hito | Qué se incorporó | Verificación |
|---|---|---|
| Arena de prueba | Combo de dos ligeros, pesado, bloqueo frontal, estamina y búfer de 200 ms. Poción que gasta una carga al empezar y se interrumpe al recibir daño. | Pruebas de reglas y escena en Godot. |
| Combate durante la exploración | Detección frontal, alerta a aliados, persecución limitada, salida fuera de combate, maná y pulso. Se amplió la persecución y el pulso pasó de 105 a 120 px. | El usuario confirmó el sendero y el ajuste de persecución. |
| Proyecto unificado 0.6 | Se integró el sendero en el proyecto con el pueblo y el almacén. Extraer o vencer asegura la madera, morir pierde la transportada y reanudar conserva el último punto seguro. | Pruebas de campaña y guardado. La ranura del piloto por turnos queda separada. |
| Animaciones de Caelan | Fotogramas de cuerpo entero para locomoción, ataques, defensa, poción, pulso, daño y caída. Se unificaron las hojas del editor y se corrigieron los ataques con ambos clics del ratón. | Render y pruebas en Godot. El usuario aprobó las animaciones nuevas. |
| Mejoras y guardián | Bloqueo resonante recupera maná con una guardia válida. Corte de ruptura añade interrupción al segundo ligero. El guardián alterna embate y salto fuerte. | El usuario confirmó la oferta de mejoras y el guardián. |
| Desvíos y generación por semilla | La Ribera ofrece una fuente de vida o maná. La Linde ofrece un combate, madera extra y Pulso de savia. Cada desvío tiene dos variantes. | El usuario confirmó ambas rutas. Las cuatro combinaciones se verificaron en Godot. |
| Expedición en mapas separados | La Entrada del bosque enlaza con el desvío elegido y luego con el Umbral del guardián. El guardado conserva semilla, zona, punto seguro y recompensas. | El usuario completó la prueba y confirmó el flujo. |
| Primera reconstrucción del pueblo | La Botica cuesta 3 maderas y desbloquea dos kits. La concentrada tiene 2 cargas del 35 % de la vida máxima y la fraccionada tiene 3 del 20 %. Cada expedición conserva el kit con el que salió. | El usuario confirmó ambos porcentajes jugando. |
| Primer enemigo a distancia | El claro abierto de la Linde incorpora al slime escupidor y una roca de cobertura. El paso estrecho conserva el slime de salto. Ambos otorgan madera y Pulso de savia. La primera salida nueva tras el ajuste abre el claro y las siguientes admiten hasta dos pasos estrechos seguidos. | Godot verificó el acceso y el límite de repeticiones. El usuario encontró al escupidor jugando, confirmó que funciona y aprobó el encuentro. |
| Encuentro mixto de la Linde | El claro disputado combina un saltador y un escupidor con roca de cobertura, avisos escalonados y un cartel propio. Derrotar a los dos otorga dos maderas y Pulso de savia. | Pruebas de selección, cobertura, coordinación, reanudación y recompensa. El usuario aprobó el encuentro tras probarlo. |
| Altar de sacrificio | El Umbral ofrece el Pacto de represalia. Reduce la vida máxima un 20 % y potencia un 30 % el siguiente pesado tras un bloqueo frontal sin ruptura. La oferta es fija hasta que haya más pactos exclusivos que puedan elegirse por semilla. | Godot verificó la elección, la curación, el daño y la reanudación con una carga pendiente. El usuario confirmó el funcionamiento jugando. |
| Recompensa inicial variable | Cada expedición nueva ofrece dos de cuatro mejoras por semilla. Impulso reduce el coste del siguiente pesado a 35 de estamina al acertar el segundo ligero. Eco de savia potencia el próximo ligero un 50 % si el pulso alcanza a un enemigo. Al reanudar se conservan la oferta, la elección y la carga. | Godot verificó la selección en la interfaz, el coste, el daño, el consumo de la carga y la reanudación. El usuario confirmó el funcionamiento jugando. |
| Sala opcional antes del guardián | Las Ruinas del sendero ofrecen un combate entre coberturas a cambio de una segunda mejora temporal. Se puede ir directo al Umbral desde la Ribera o la Linde. Las dos mejoras se combinan y sus cargas se guardan por separado. | Godot verificó la ruta, la selección sin duplicados, la reanudación y la combinación de Impulso con Eco de savia. El usuario confirmó jugando que la segunda mejora compensa el riesgo del encuentro. |
| Diorama 3D | El escenario pasa a ser una maqueta 3D con personajes en pixel art, luz a contraluz y cambio de sala como un libro desplegable. Se retiran el piloto por turnos y la versión 0.2 (D35, D36). | El usuario aprobó la vista jugando. |
| Esencias y herrería | Los enemigos sueltan esencias de fuego, agua y viento. La herrería forja armas, les pone runas y les da temple. [Diseño](docs/superpowers/specs/2026-12-02-herreria-design.md). | Pruebas de campaña y guardado. |
| Tres armas | Espada con combo de tres golpes y pesado doble, mazo para controlar la zona y lanza que clava puntas y las arranca. El mazo y la lanza tienen mejoras propias. | Pruebas en Godot. El usuario las ha jugado y ajustado. Falta probar la lanza con Guardián y Contraataque. |
| Tres especializaciones | Guardián, Contraataque y Berserker, que se eligen en el Ayuntamiento. | Pruebas en Godot. |
| Mejoras con huecos y rangos | Bosque de prueba de hasta 10 pisos, solo con el Guardián: 4 a 8 huecos, tres cartas por nivel, tres rangos, cambio de cartas, cuatro mejoras defensivas y +3 de vida máxima por jefe. [Diseño](docs/superpowers/specs/2026-12-13-mejoras-huecos-rangos-design.md). | Pruebas en Godot. El usuario lo jugó, lo aprobó y pidió cuatro correcciones, ya hechas (D39). |

Las cifras de combate y economía son valores de prueba. La guía editable recoge controles, reglas, instrucciones de reanudación y ubicación de las animaciones. [Guía de la versión actual](juego/LEEME.md).

## Objetivo

El jugador prepara una incursión desde un pueblo que conserva habitantes y reconstrucciones. Explora rutas variables, combate en tiempo real, construye mejoras temporales y decide hasta dónde arriesgarse. La extracción asegura los materiales transportados. Caer termina la salida y pierde lo que seguía en riesgo.

El tono combina desafío, descubrimiento y recuperación del valle. La muerte debe cerrar una expedición, no borrar la campaña. Las mejoras permanentes deben abrir opciones y sostener la historia, sin sustituir las decisiones tácticas por una escalada ilimitada de estadísticas.

### Ascenso de la Gran Montaña

Cada expedición comienza en el Sendero y alcanza las zonas superiores recorriendo la montaña en orden. Durante el desarrollo, un cartel de pruebas podrá llevar directamente a la zona nueva para probarla de forma aislada.

La primera Ladera se construye con el dibujo 2D de las Ruinas. Su dirección visual combina riscos oscuros, niebla al fondo, terrazas de piedra y un mirador desde el que apenas se ve el valle. El Necrovórtice aparece de forma sutil en vetas turquesa y un mojón tallado. La [prueba de Meshy](muestras/meshy-mojon/LEEME.md) queda como referencia visual.

El guardián abre la subida en las expediciones nuevas. Se puede extraer en el Umbral o continuar con los recursos y el botín en riesgo. La primera Ladera tiene un combate y otra salida de extracción. El cartel de pruebas del editor arranca una salida aislada del guardado de la campaña. Godot verificó el acceso, la reanudación, el depósito del botín y el aislamiento de la prueba. El usuario confirmó que las Laderas funcionan bien al jugarlas.

El Centinela de pizarra sustituye al saltador de las Laderas y combate junto al escupidor. Usa cuatro poses de cuerpo entero para guardia, aviso, impacto y flanco expuesto. Godot verificó la coraza frontal, el arco fijo, la respuesta con bloqueo y el turno de aviso compartido con el escupidor. El pulso de R cancela el ataque durante el aviso y abre el flanco durante 0,95 s. Pendiente probar jugando el equilibrio de la apertura. [Dirección visual](DIRECCION-VISUAL.md#centinela-de-pizarra).

#### Ampliación de las Laderas

La prioridad es darles más contenido a las Laderas antes de añadir otro piso. Las dos rutas alternativas al mirador se dejan para una ampliación posterior.

1. **Mirador implementado.** El puesto abandonado abre un atajo de regreso a la extracción. La semilla sitúa un alijo de madera en el puesto o en una terraza inferior. Se puede localizar desde la terraza alta. Godot verificó el recorrido, la reanudación, la entrega del botín y el aislamiento del modo de prueba. La campaña admite guardados activos después de vencer a todos los enemigos, para que se pueda seguir explorando. El usuario confirmó que el acceso funciona después de la corrección.
2. **Mojón implementado.** La inscripción «La piedra escucha el pulso» sirve de pista. Un pulso dirigido al mojón abre el nicho.
3. **Veta superficial implementada.** El nicho contiene un mineral, que queda en riesgo hasta extraer. Se gasta en la herrería.
4. **Derrumbe implementado.** El polvo advierte dónde caerán las piedras en la entrada al mirador. Se puede esperar o rodear el tramo.
5. **Vigía del risco implementado.** Huye más rápido que Caelan y se detiene para apuntar, disparar y recuperarse. Esa pausa abre la ventana para alcanzarlo. Conserva 36 PV. Aparece en las expediciones nuevas y en la prueba directa.
6. **Carnero del risco implementado.** La explanada se alcanza desde el mirador, después de la opción de extraer. La embestida aturde al Carnero si choca y el pisotón usa polvo para anunciar piedras. La victoria asegura la mochila y añade un mineral. Godot verificó los dos ataques, la reanudación y el depósito. El usuario confirmó que la pelea funciona bien al jugarla.

## Terminar el Guerrero — acuerdos del 13 de diciembre de 2026

Es lo que toca ahora. **No se empieza otra clase hasta que el Guerrero esté completo:** mecánicas pulidas y al menos 30 mejoras propias por especialización, 10 de ellas defensivas.

| Orden | Qué | Estado |
|---|---|---|
| 1 | **Huecos, rangos y cambio de cartas**, solo con el Guardián y en el bosque de prueba. | Hecho y jugado (13 de diciembre) |
| 2 | **Altar del olvido.** Borra una mejora y deja elegir otra con un rango menos. | Hecho en el bosque de prueba (13 de diciembre) y jugado |
| 3 | **Llevarlo a la campaña**, con su guardado. | Hecho (13 de diciembre) y jugado |
| 4 | **Once mejoras nuevas de las armas** y cartas al azar entre especialización, arma y generales. | Hecho y aprobado por el usuario (13 de diciembre) |
| 5 | **Ritmo de la estamina.** Vuelve un 50 % más rápido y la guardia rota dura 1,2 s (antes 0,62). Los ligeros sin coste se probaron y se descartaron (D39). | Estamina jugada y confirmada (23 de diciembre); guardia rota jugada y aprobada (18 de diciembre) |
| 5b | **Mazo largo a dos manos**, como se pensó desde el principio. Va antes que la fila 6 para probar los rangos de «Mazo y parada» con el mazo definitivo. Enfoque elegido: mazazo vertical, barrido bajo y pesado desde arriba ([diseño](docs/superpowers/specs/2026-12-18-mazo-dos-manos-design.md)). | Hecho (18 de diciembre) y jugado |
| 6 | **Contraataque y Berserker** pasan al sistema, con sus rangos. Se pulen las mecánicas flojas de las tres especializaciones con cada arma. | Hecho y jugado (22 de diciembre): sin nada raro que pulir por ahora |
| 7 | **Mejoras nuevas por tandas**, hasta 30 propias por especialización. Incluye las que se apartaron. | En curso: Berserker completo (30 propias y 12 sinergias, 23 de diciembre); las cuatro tandas jugadas (26 de diciembre). Contraataque: primera tanda (8) programada el 26 de diciembre, sin jugar; faltan 14. Después Guardián (faltan 22) |
| 8 | **Sinergias del Guerrero**, hasta 12 por especialización. Se diseñan al terminar de diseñar todas sus mejoras (26 de diciembre). | Pendiente para Contraataque y Guardián |

[Diseño completo](docs/superpowers/specs/2026-12-13-mejoras-huecos-rangos-design.md).

**Pisos y dificultad.** El juego tendrá unos **10 pisos en una sola expedición**. Algunos estarán cerrados hasta avanzar en la historia o vencer a cierto jefe. La dificultad vendrá sobre todo de **enemigos con ataques y combinaciones nuevas**, no de subirles los números. Cada jefe da **+3 de vida máxima** durante la expedición.

**El bosque repetido es solo una prueba.** Los carteles «Prueba · piso 1, 4 y 7» repiten el Sendero con enemigos algo más duros. No forma parte del juego final: cada piso repetido se sustituye por uno de verdad cuando exista.

**A tener en cuenta:** las Laderas están apartadas de las expediciones normales mientras se termina el bosque. Los 6 niveles de la demo y el altar del Mirador dependen de reabrirlas.

## Clases y personajes — acuerdos del 11 de diciembre de 2026

Las filas 6 y 7 esperan a que [el Guerrero esté terminado](#terminar-el-guerrero--acuerdos-del-13-de-diciembre-de-2026).

**Personajes.** Thaleon será el Guerrero del juego (D16 sigue en pie: Ícaro, Asesino; Caelan, Mago). Para ahorrar tiempo, **Caelan es el personaje de prueba de todas las clases**. El arte y la historia de los demás se hacen cuando las clases funcionen. El papel jugable de Sigrid sigue sin concretar.

| Orden | Qué | Estado |
|---|---|---|
| 1 | **Ayuntamiento.** Edificio del pueblo, sin coste, donde se elige la especialización. Sustituye a los interruptores de prueba. Más adelante, también la clase y el personaje, que vivirán ahí. El diseño visual de los edificios se trabaja más adelante. | Hecho (12 de diciembre) |
| 2 | **Ira del Berserker.** Solo suya. Sube al golpear y al recibir golpes; mientras sube, pega más y aguanta más. No tiene bloqueo ni parry. | Hecho (12 de diciembre) |
| 3 | **Ataque especial con Espacio.** Solo con la ira completa, y la gasta entera. Uno por arma: Torbellino (espada), Derrumbe (mazo) y seis lanzas arrojadas que dejan puntas clavadas (lanza). | Hecho (12 de diciembre) |
| 4 | **Mejoras propias del Berserker.** Sin respiro, Rescoldo, Sed de sangre y Furia ardiente. [Diseño](docs/superpowers/specs/2026-12-12-berserker-mejoras-design.md). | Hecho (12 de diciembre) |
| 5 | **La lanza en cada especialización.** Guardián clava al bloquear; Contraataque arranca con el parry. | Programado (12 de diciembre); falta probarlo jugando |
| 6 | **Las otras clases, de una en una.** Propuesta: primero el Asesino, que pelea de cerca; después el Mago, que puede obligar a revisar salas y enemigos. | Después de terminar el Guerrero; orden por confirmar |
| 7 | **Los demás personajes.** Thaleon e Ícaro, con su arte. | Al final |

Diseño: [ayuntamiento y Berserker](docs/superpowers/specs/2026-12-11-ayuntamiento-berserker-design.md) y [la lanza en cada especialización](docs/superpowers/specs/2026-12-12-lanza-especializaciones-design.md).

**Para cerrar la demo de dos pisos** quedan tres pasos: medir a reloj si cada piso dura de 2 a 5 minutos, añadir variantes de salas según lo que salga, y una prueba completa desde un pueblo nuevo hasta el Carnero. Sin confirmar: si la demo se cierra con el Guerrero completo, antes de las otras clases.

**En espera:** la polilla de ascua y el vapor. Las mejoras de Guardián y Contraataque que se apartaron entran en las tandas nuevas.

## Demo de dos pisos

La prioridad es completar una demo con el Sendero y las Laderas antes de construir otro piso. Cada piso debe durar aproximadamente de 2 a 5 minutos de expedición. El recorrido normal sigue empezando en el Sendero.

1. **Salas y rutas.** Generar la geometría y conexiones por semilla y ampliar ambos pisos. Conservar entradas, extracciones y jefes como puntos de referencia. Medir recorridos directos y recorridos con desvíos. El prototipo del Sendero inserta un tramo antes de la bifurcación. Genera primero un camino y luego da forma al claro, coloca coberturas y sitúa un saltador y un escupidor. Guarda el plano validado y el estado del encuentro. Las expediciones anteriores conservan su recorrido.
2. **Experiencia y niveles.** Los enemigos derrotados sueltan cristales que se recogen al acercarse. Los niveles llegan a los 4, 9, 15, 21 y 26 de experiencia acumulada. En cada nivel se elige entre dos mejoras. El sistema de huecos y rangos cambiará los umbrales y ofrecerá tres cartas cuando llegue a la campaña. La semilla conserva la oferta pendiente al reanudar.
3. **Mejoras temporales.** La primera tanda tiene siete opciones de nivel para daño ligero, daño pesado, velocidad, bloqueo, coste de pulso, recuperación de estamina y maná al derrotar enemigos. Pueden combinarse con las recompensas de la Entrada, el alijo y las Ruinas. Queda por ajustar el ritmo de niveles y el equilibrio entre opciones al jugar.
4. **Enemigos y encuentros.** Añadir enemigos propios de cada piso y combinar sus funciones con las características de las salas.
5. **Pueblo.** Dar uso a los materiales recuperados mediante nuevas construcciones. La herrería ya usa el mineral y las esencias.
6. **Guerrero.** Pulir el conjunto de acciones que ya se usa en la expedición y preparar sus primeras especializaciones. Definir qué desbloquea cada una y cómo cambia las mejoras que aparecen durante una salida.

Contraataque tiene una prueba que se elige en el pueblo. Sustituye el bloqueo por un parry multidireccional. Las ofertas por nivel pueden enseñar a cancelar el segundo ligero acertado con una parada, dar un paso lateral al responder con un ligero o lanzar el pulso desde el atacante que se acaba de parar. En la prueba actual, un parry acertado devuelve el coste de un ataque ligero (25 puntos de estamina). Activar el parry cuesta 12 puntos, de modo que incluso si se inicia con la estamina justa, al acertar se puede responder con un ligero. Durante los siguientes 0,85 segundos, un ligero puede hacer una réplica asistida. Prioriza a un enemigo visible en la dirección de apuntado. Si no encuentra uno, puede responder al atacante parado si sigue visible y al alcance. La réplica alcanza desde un 30 % más lejos que en la primera prueba (149,5 unidades frente a 115). Caelan puede desplazarse lateralmente durante el acercamiento y el golpe se orienta al objetivo. Conserva el coste y daño habituales. Se puede encadenar otro parry o utilizar las respuestas de pesado y pulso cuando una mejora las habilita. El usuario confirmó en partida que, con la devolución de estamina y el alcance ampliado de la réplica en movimiento, el parry se siente recompensante.

Las expediciones nuevas encadenan el claro amplio y el **Paso del tronco caído** antes de la bifurcación. El claro permite rodear a un saltador y un escupidor. En el paso, un tronco bloquea disparos y permite acercarse al escupidor por cualquiera de sus dos lados. La semilla varía la posición del tronco y el suelo alrededor. Los planos se guardan al salir del pueblo y se conservan al reanudar. Las expediciones anteriores mantienen su recorrido.

La revisión generó 384 claros y 380 pasos distintos en 384 semillas. Se probaron las transiciones, la reanudación en ambas salas y los recorridos hacia Ribera, Linde y el Umbral. Queda por cronometrar jugando el recorrido directo y los desvíos, y comprobar cuándo conviene tomar cada lado del tronco. [Reglas de generación para la demo](TECNICA.md#reglas-de-generación-para-la-demo)

La ruta ampliada añade la Arboleda después del claro y el Claro de los mojones después del tronco. Cada sala anterior del Sendero gana un saltador en expediciones nuevas, incluida la Ribera y el Umbral. Las dos salas nuevas arrancan con tres enemigos cada una. Entre combates la estamina se recupera al doble de velocidad, con la misma pausa tras gastar estamina.

Ribera y Linde generan sus propios planos en expediciones nuevas. Ribera puede ofrecer un puente, un vado o un rodeo y conserva la fuente. Linde puede ofrecer una garganta o un claro rocoso y conserva la recompensa de combate. La semilla varía el terreno y los puestos de los enemigos. Se guardan ambos planos al salir del pueblo. Las expediciones iniciadas con las variantes anteriores conservan esos desvíos.

La Entrada también guarda un plano generado por semilla en expediciones nuevas. La posición del tronco, las rocas, el primer encuentro y los accesos determinan cómo se cruza el claro. El tronco puede rodearse o romperse con un golpe pesado. Los guardados anteriores siguen cargando su Entrada original.

El camino de la Entrada alterna entre el norte y el sur del tronco al iniciar expediciones consecutivas. La semilla sigue variando las posiciones del terreno y los encuentros. Al reanudar se recupera el camino que ya estaba guardado.

La Arboleda une dos claros por un rodeo al norte o al sur. El tronco central se puede romper con un pesado para cruzar directamente. El escupidor guarda un alijo opcional con el Filo de raíz, que añade 3 de daño a los pesados durante la expedición. El atajo y el alijo se guardan al reanudar. En algunas variantes, una tejedora de zarzas reemplaza al saltador extra. Su aparición exige al menos dos compañeros con rol de daño. En los claros procedurales y el paso del tronco, el puesto adicional prioriza la distancia de alerta y una línea de tiro libre desde el escupidor hacia su compañero y la aproximación de Caelan. En la Arboleda, el saltador y el escupidor cubren el mismo flanco del rodeo con el tronco cerrado. La tejedora combina apoyo, distancia y control del terreno. Busca tejer a 170–270 unidades de Caelan y proyecta la red hacia la pelea. Busca una posición alcanzable desde la que pueda cruzar un paso transitable de Caelan con la hebra. Prioriza cubrir también la ruta directa hacia el escupidor y ajusta los anclajes a los bordes del terreno. Puede mantener hasta tres hebras. Golpearla mientras teje cancela la nueva hebra. Una hebra tensa se puede cortar con la espada o romper al hacer tropezar a Caelan o a un slime. El tirón físico de la tejedora se puede parar para acercarla. Las hebras activas son propias del encuentro y se reinician al recargar la sala.

### Variantes y eventos del Sendero

El Paso del tronco caído tiene dos configuraciones para el escarabajo y el escupidor. En el paso estrecho comparten el acceso con línea de tiro y el otro ofrece un rodeo. En el claro abierto cada uno empieza en un acceso. En el claro abierto el brote elige al iniciar la huida un refugio detrás del escarabajo y lo conserva hasta descansar. Si el escarabajo está derrotado, aturdido o congelado, o el refugio queda demasiado lejos, huye libremente. La semilla cambia la posición del tronco y el lado de salida de los enemigos. Para comparar las dos configuraciones en una expedición nueva desde Godot, usar `--sendero-seed=0` y `--sendero-seed=1` como argumentos de usuario. Queda por comprobar en partida si el flanco directo y el avance tras el parry dan resultados distintos.

El escarabajo del Paso del tronco caído pasa de 36 a 42 de vida. Un pesado y un ligero base suman 40 al conectar por el flanco. El Filo de raíz permite que esa secuencia vuelva a bastar. En partida, comparar de frente y por el flanco con la misma semilla. Observar cuánto pasa desde que te detectan hasta la primera baja, si el escupidor dispara mientras lo cubren y cuánto dura la pelea. Si el golpe añadido solo alarga el remate de un escarabajo aislado, revisar el ajuste y la colocación inicial del dúo.

Los escupidores siguen a Caelan durante la preparación del disparo. Apuntan directamente al cambiar Caelan de rumbo y adelantan la mira hasta 128 unidades tras observar 0,12 segundos de movimiento estable y fijan el tiro en los últimos 0,16 segundos. El cuerpo se hincha y la boca brilla al fijar la dirección. El proyectil viaja a 434 unidades por segundo. El alcance es de 285 unidades y la recuperación dura 0,56 segundos. Pueden preparar el tiro mientras un saltador anuncia el salto. Cada sala con escupidor añade un segundo en expediciones nuevas. En el Paso abierto empiezan en lados opuestos del tronco y este permite cortar una de las líneas de tiro al avanzar. Pueden encadenar avisos durante la recuperación del compañero. Los enemigos detectan a Caelan a un 20 % más de distancia. El alcance inicial habitual pasa de 225 a 270 unidades.

Los patrones probados en el primer claro se aplican a todos los saltadores y escupidores, incluido el escupidor de Laderas. El saltador usa un salto corto si Caelan está cerca y queda más tiempo expuesto tras el salto largo. El escupidor puede apuntar mientras el salto está en el aire y busca otro ángulo lateral tras disparar. La prueba jugable confirmó el cambio de ritmo. Desde el 13 de diciembre, los escupitajos atraviesan a los demás enemigos sin afectarlos. En el primer claro, un aterrizaje en el charco salpica y aplica Mojado alrededor. Algunas variantes de Arboleda tienen un brote de savia que emite un pulso verde cada 4 segundos durante el combate, con el primero al cabo de 1 segundo. A 175 unidades, cura el 20 % de la vida máxima y aumenta la velocidad de movimiento un 30 % durante 2,5 segundos. El brote huye al detectar a Caelan y se detiene al cansarse. Durante esa pausa, un ligero o un pesado lo derrota y detiene sus pulsos por el resto de la expedición. El brote no ataca y es opcional. Pendiente de comparar estas tres interacciones en partida.

- El primer claro tiene una isla de raíces que permite rodear el encuentro por dos lados. Su campamento abandonado contiene una poción que recupera el 15 % de la vida máxima o una nota sobre la fuente de Ribera.
- El Claro de los mojones tiene un paso hundido entre taludes y espacio para rodearlo. Un pulso dirigido al mojón abre un nicho con hasta 45 de maná.
- La Ribera alterna los bancos de piedra. En algunas semillas el slime aparece junto a la fuente y hay que derrotarlo para usarla.
- El cartel de las Ruinas cambia de ubicación en Ribera y Linde. Las salas del evento conservan su plano.
- Los saltadores y escupidores varían de posición según el terreno y mantienen el tamaño de los encuentros.

Godot comprobó accesos, guardado y uso único de las recompensas. Queda por medir en partidas jugadas la duración del Sendero con los desvíos y eventos.

### Avisos de interrupción

En el saltador y el escupidor, una grieta sobre el enemigo indica que el pesado puede cortar su preparación. Pierde intensidad cuando queda poco tiempo para iniciar el golpe y se parte si el pesado interrumpe. En el primer salto largo de la Entrada o el primer claro se muestra una ayuda breve con el control de pesado. El aviso se registra una sola vez por partida guardada. Queda pendiente detener el combate mientras se lee el tutorial.

### Enemigos y composiciones del Sendero

Diseño aprobado el 22 de noviembre de 2026. Las expediciones nuevas incluyen el escarabajo con escupidores en el Paso del tronco caído y la garza con saltador en Ribera. La garza ya recibió una valoración positiva en partida. La siguiente prueba se centra en el fuego cruzado y la detección en el Paso. La polilla queda diseñada para una fase posterior.

| Enemigo | Comportamiento | Respuestas de Caelan |
| --- | --- | --- |
| Escarabajo de corteza | Tanque y guardaespaldas. Se interpone entre Caelan y un aliado, planta las placas y tarda en girar. Tiene un cabezazo físico corto. Los escupitajos de sus aliados lo atraviesan (13 de diciembre). Si Caelan retrocede de forma sostenida, el dúo se repliega a un puesto cercano con línea de tiro. Un aturdimiento interrumpe la maniobra. Bloquea los ataques directos de frente en todas sus fases, incluso aturdido. Las placas también cubren a sus aliados en la línea de ataque. | Flanquearlo o parrear el cabezazo para ganar tiempo y llegarle al costado. |
| Garza del vado | Ataca en línea tanto en seco como en Ribera. Anuncia el picotazo inclinando el cuello y levantando una pata, fija la dirección, da una zancada y queda expuesta mientras recoge el cuello. Una salpicadura cercana, incluso la de un saltador, puede atraer su ataque. | Salir de la línea por un lateral o parrear el picotazo y usar la réplica contra la garza o el saltador. Su puesto necesita una salida lateral transitable. |
| Polilla de ascua | Carga una brasa entre las alas y puede encender hierba seca. La brasa cae donde la polilla la suelta. | Un ligero interrumpe y apaga la brasa. Un pulso de tierra desplaza a la polilla y le hace soltarla, con la posibilidad de encender hierba bajo el grupo enemigo. |

**Composiciones y generación procedural**

- **Cerrar el paso.** Tejedora, saltador y escupidor. Mientras la tejedora prepara una hebra, el escupidor busca cubrir un acceso visible y el saltador presiona a Caelan. La variante con escarabajo sustituye al saltador para probar una defensa física. El escarabajo guarda un acceso y el escupidor amenaza otro. Se prueba con un solo escarabajo por grupo.
- **Fuego cruzado.** Escupidor y dos saltadores. Un saltador entra primero y el segundo ocupa un lateral para dejar libre el tiro. Caelan puede pasar por el hueco que deja un salto largo. Los disparos ya no chocan con los saltadores.
- **Sostener el frente.** El brote cura y acelera a los enemigos dentro de su pulso. Acompaña a los slimes de la Arboleda y al escarabajo y escupidor en el claro abierto del Paso. Caelan puede atraer a los enemigos fuera del radio o perseguir al brote hasta que se canse.
- Las etiquetas de rol filtran candidatos. La generación comprueba que el terreno permita ejecutar la maniobra del grupo y deje una abertura para el jugador. Se revisan la línea de tiro, la distancia de apoyo y los flancos transitables. Si la sala impide la maniobra o bloquea su respuesta, se elige otra composición. La tejedora requiere al menos dos atacantes en su sala.
- Al probar el escarabajo con el escupidor, hay que comprobar que plantar las placas se lea en combate y que Caelan pueda rodearlo o provocar el cabezazo. Como ya no tapa los disparos de su compañero, conviene vigilar si la pareja resulta demasiado dura. Con la garza y el saltador, se comprueba si la combinación hace que moverse de lado tenga sentido.

Referencias de diseño. [Valve sobre la colocación por clase en Left 4 Dead](https://steamcdn-a.akamaihd.net/apps/valve/2009/ai_systems_of_l4d_mike_booth.pdf), [Digital Extremes sobre cómo mostrar la protección entre enemigos](https://www.warframe.com/en/patch-notes/switch/31-5-0), [Nintendo sobre conectar el contraataque con la acción siguiente](https://metroid.nintendo.com/dread/news/metroid-dread-report-vol-9/) y [Motion Twin sobre excluir combinaciones problemáticas](https://dead-cells.com/patchnotes/13).

### Sistema elemental

Diseño acordado para la demo de dos pisos. La prioridad es construir builds alrededor de un estado y encadenar reacciones entre varios elementos. El terreno amplía esas opciones durante el combate. Referencias de diseño: `Worldbuilding.docx`, sobre las manifestaciones del Necrovórtice, y `Soulwake - biblia de mecanicas v0.5.docx`, apartados 34–35 y 45–46.

**Reglas acordadas**

- **Afinidades.** Agua, viento, fuego y tierra son las cuatro manifestaciones elementales que se pueden controlar mediante el Necrovórtice. Hielo, electricidad y otros efectos derivan de combinarlas. Las recetas concretas siguen abiertas.
- **Acceso.** Todos los personajes pueden acceder a los cuatro elementos y combinar afinidades en una expedición. Cada clase y especialización define con qué frecuencia y de qué forma los aplica. Guerrero y Contraataque tienen un acceso intermedio. El pulso base del Guerrero que estamos probando con Caelan es una onda de tierra y puede adquirir propiedades durante la expedición.
- **Aplicación y ofertas.** Un básico, un remate, una técnica o una respuesta a un parry pueden aplicar un elemento cuando una habilidad, mejora o imbuición lo habilita. Una oferta que depende de un elemento aparece solo si la configuración actual ya puede infligir ese tipo de daño mediante alguna habilidad, mejora, arma o técnica, incluidas las imbuidas. Una mejora que introduce el elemento puede aparecer como punto de entrada.
- **Fuego y quemadura.** Toda quemadura puede acumular tres cargas hasta causar una explosión. La explosión conserva las cargas y cada enemigo puede volver a explotar tras 2 segundos si las tres siguen activas. Ese intervalo es un valor de prueba. Distintas clases alcanzarán ese umbral con más o menos facilidad. La hierba puede arder y el fuego en el suelo afecta tanto a Caelan como a los enemigos que lo toquen, venga de quien venga. Los charcos apagan el fuego que alcanzan. La propagación queda limitada por distancia, duración y cantidad.
- **Agua y derivados.** Un enemigo que siga mojado al salir del charco puede participar en una reacción. Mojado reduce las resistencias elementales mientras esté activo. La primera prueba resta 10 puntos porcentuales con un mínimo del 0 %. El escupidor del primer claro tiene 30 % de resistencia al fuego en seco y 20 % mientras está mojado. La descarga puede encadenarse por enemigos mojados, incluso fuera de un charco, y por el agua del escenario. La electricidad conserva Mojado y su duración sigue corriendo. El hielo se forma con agua y viento. La congelación inmoviliza a enemigos normales y ralentiza a élites y jefes. Los enemigos tendrán resistencias elementales.
- **Vapor.** La nube oculta al jugador; los enemigos siguen visibles. El comportamiento propuesto es que los enemigos busquen en el último lugar donde vieron a Caelan y vuelvan a detectarlo si se revela al atacar. La curación dentro del vapor queda reservada para un talento futuro. La generación de la nube y su duración siguen por definir.
- **Defensa.** El parry básico funciona en 360° y por defecto no detiene daño elemental. Una mejora específica podrá añadir esa defensa. Queda por definir cómo se resuelven los impactos que mezclan daño físico y elemental y qué efectos cubre esa mejora.
- **Salas y generación.** Las builds deben poder generar sus propias condiciones de reacción durante el combate. La hierba, los charcos y las demás superficies de cada semilla ofrecen oportunidades adicionales. El combate directo sigue siendo viable.

**Orden de desarrollo**

1. **Probar fuego y agua en el Sendero.** Primera versión implementada y aprobada por el usuario tras jugarla. El objetivo es preparar una sala con hierba, un charco y al menos un enemigo que pueda quemarse. Introducir una mejora temporal de Contraataque que aplique fuego. La candidata es que el primer pesado tras un parry deje brasas y permita elegir entre golpear al rival o encender la hierba. Probar la secuencia de acumulación a explosión, el fuego del suelo sobre ambos bandos y el apagado con agua. Usar señales visuales que permitan distinguir la quemadura en un enemigo del fuego en el terreno.
2. **Construir las primeras builds de expedición.** Implementado en expediciones nuevas. Si la primera mejora es Contraataque de brasas, el segundo nivel ofrece Pulso de ascuas, que acerca al enemigo a la explosión con R, o Brasa viajera, que extiende la quemadura a los supervivientes cercanos de una explosión. Pulso de marea aparece en el segundo nivel sin Contraataque de brasas o en el tercero con esa mejora y aplica mojado fuera de charcos. Queda comparar las dos builds jugando en distintas semillas.
3. **Ampliar las reacciones.** La primera versión de electricidad combina el fuego de Contraataque de brasas con el viento de Corte de vendaval. Se ofrece al cuarto nivel en expediciones nuevas que tienen Brasas. El usuario confirmó que la descarga funciona y que su activación se revisará cuando haya más mejoras e imbuidos. La primera resistencia al fuego está implementada. La primera prueba de hielo combina Pulso de marea y Corte de vendaval. Congela durante 1 s a enemigos normales y ralentiza durante 2 s a élites y jefes. El primer ligero o pesado que acierta sobre un enemigo congelado inflige un 30 % más de daño y lo descongela. Consume Mojado y espera 3 s desde la aplicación antes de permitir otro efecto de hielo sobre el mismo enemigo. La electricidad tiene prioridad en objetivos mojados y quemados. Queda definir el papel de tierra. Probar descargas entre mojados y a través de agua, congelación o ralentización según el enemigo y resistencias que el jugador pueda reconocer. Diseñar y probar la mejora de parry elemental una vez estén claras las reglas del daño y de los efectos derivados.
4. **Extender al Sendero y las Laderas.** Incorporar las superficies y encuentros que hayan funcionado al conjunto de salas de la demo. Validar rutas en distintas semillas, legibilidad de estados y reacciones encadenadas, ritmo de combate y qué se conserva al reanudar una expedición. Comparar recorridos con builds elementales y de combate directo.
5. **Llevar las afinidades al pueblo.** Añadir desbloqueos para imbuir habilidades y técnicas y conseguir armas con distintas afinidades. Integrar esas fuentes con las mejoras temporales para poder salir con un plan y combinarlo con lo que aparezca durante la expedición. El servicio concreto, sus costes y sus desbloqueos quedan por definir.

**Balance de la primera prueba.** Para la primera prueba siguen abiertos el umbral y la duración de quemadura, el alcance de la explosión y los límites de propagación.

## Resumen de fases

| Fase | Resultado | Estado | Dependencia |
|---|---|---|---|
| F0 | Alcance mínimo y base Godot | Hecho | Ninguna |
| F1 | Prototipo incremental de la primera aventura | Hecho; histórico | F0 |
| F2 | Diseño del nuevo ciclo y prototipo de expedición | Implementado 0.3; validación exportada/humana en curso | F1 como base reutilizable |
| F3 | Vertical slice roguelite con una expedición completa | Base del piloto implementada; pendiente de aceptación jugable | F2 |
| F4 | Pueblo persistente, campaña y variedad de expediciones | Pendiente | F3 |
| F5 | Retos, balance, accesibilidad y contenido avanzado | Pendiente | F4 |
| F6 | Preparación de publicación | Pendiente | Candidato de las fases anteriores |

F1 acredita una aventura completa jugable y sistemas persistentes, pero no valida el género nuevo. Los hitos anteriores y sus pruebas se conservan en [AVANCE-001.md](AVANCE-001.md) y [AVANCE-002.md](AVANCE-002.md).

## F0 — base y reglas mínimas — completada

Proyecto Godot 4.7.2 con GDScript, exportaciones Windows/web, combate por turnos, mapa, economía y guardado. Consultar informes por el alcance exacto. La base se reutilizará donde encaje; no obliga a conservar las reglas incrementales.

## F1 — aventura original — completada como prototipo histórico

La primera versión implementó el pueblo, bosque, mina, herrería, ayudantes, guardián y faro, junto a producción offline y tres estilos. El usuario completó la restauración del faro y probó la versión 0.2. Esta historia y sus activos pueden servir como prólogo, zona inicial o contenido de la campaña, tras adaptarlos al nuevo ciclo.

## F2 — rediseño del ciclo roguelite y prototipo de expedición — implementado, en validación

0.3 implementa las reglas definidas en EXPEDICION-001.md. E1–E5 tienen código y comprobaciones de lógica/persistencia; E6 está en revisión. Mantener como criterios del hito los puntos siguientes y registrar las comprobaciones de plataforma en AVANCE-003.md.

- Diseñar estados y flujo: pueblo → preparar → elegir expedición/ruta → explorar y combatir → jefe, retirada o derrota → resolver botín y regreso.
- Separar explícitamente estado persistente de campaña y estado temporal de expedición. Especificar qué se conserva, pierde, convierte o desbloquea al volver.
- Prototipar una expedición corta con bifurcaciones legibles, encuentros, al menos una decisión de recompensa y un jefe final.
- Usar combate por turnos y los estilos/equipo existentes como andamiaje; registrar clases y talentos como provisionales, sin hacer ahora una pasada de balance que el usuario aplazó.
- Probar una pequeña selección de reliquias/mejoras temporales que genere sinergias y elecciones con costes reales.
- Usar mapa de rutas con pequeños escenarios explorables según D10/D11; generación aleatoria completa no es requisito del prototipo.
- Definir la duración objetivo de una expedición, guardado y reanudación a mitad de intento, retirada voluntaria y recuperación tras cierre inesperado.

Aceptación: una persona puede iniciar, tomar decisiones tácticas, llegar al final o retirarse, entender qué conservó y empezar otra expedición. La segunda tentativa cambia al menos ruta/recompensas/encuentros de forma que produzca decisiones diferentes. La persistencia no duplica premios ni convierte la derrota en pérdida de campaña.

## F3 — vertical slice

- Construir una región de expedición con inicio, varias rutas, encuentros variados, eventos/recompensas y jefe.
- Añadir botín temporal: equipo, consumibles y reliquias que cambien la estrategia dentro de esa tentativa.
- Introducir recursos persistentes obtenidos en expedición y uno o dos proyectos del pueblo que los gasten en desbloqueos concretos.
- Hacer persistente la expedición en curso, incluida semilla/ruta, estado de salas, inventario temporal y resultado pendiente.
- Dar a los enemigos patrones que se puedan leer y responder; la variedad debe producir decisiones, no solo más PV.
- Crear la transición completa de regreso por victoria, retirada o caída, con resumen comprensible.

Aceptación: varias expediciones consecutivas funcionan de extremo a extremo, pueden guardarse y reanudarse, no duplican recompensas y el campamento ofrece una mejora persistente que cambia opciones disponibles. Validación jugable humana requerida además de comprobaciones automáticas.

## F4 — pueblo y campaña persistentes

- Convertir reconstrucción, ayudantes y misiones en metaprogresión conectada a expediciones.
- Desbloquear destinos, personajes, servicios, objetos iniciales, eventos y rutas nuevas mediante hitos de campaña.
- Dar a cada región identidad, bioma, eventos, enemigos, jefe y materiales propios.
- Integrar el faro como hito narrativo en el nuevo orden; decidir si la historia de 0.1/0.2 se conserva como prólogo o se reinicia en una campaña nueva.
- Controlar la inflación: mejoras permanentes favorecen variedad, preparación y comodidad; las mejoras de poder son limitadas y se calibran contra la dificultad.
- Sustituir producción offline continua como fuente principal del progreso. Si se conserva alguna actividad del pueblo entre sesiones, que sea optativa, acotada y subordinada a las expediciones.

Aceptación: la campaña tiene metas próximas y un cierre reconocible; los intentos fallidos aún avanzan por descubrimiento, historia o recursos; nuevos desbloqueos cambian las posibilidades sin hacer trivial el contenido anterior.

## F5 — profundidad y pulido

- Añadir desafíos opcionales/modificadores de dificultad, rutas de riesgo, encuentros especiales y variantes de jefes.
- Completar equipamiento, configuraciones y sinergias, haciendo balance de clases cuando se retome esa prioridad.
- Evaluar generación modular reproducible por semilla; validar conectividad, accesibilidad de recompensas y ritmo antes de usarla a gran escala.
- Mejorar diario, mapa de nodos, resumen de expedición, estadísticas y legibilidad de probabilidades/reglas.
- Revisar controles, accesibilidad, mando, táctil y rendimiento en plataformas objetivo.

Aceptación: diversidad estratégica real entre intentos, dificultad comprensible y ajustable si las pruebas lo justifican; ningún reto opcional bloquea la campaña.

## F6 — preparación de publicación

- Confirmar plataforma y navegadores objetivo; comprobar guardado, suspensión/reanudación, exportación e importación en cada uno.
- Probar tutorial, dificultad, ritmo de sesiones, accesibilidad, audio y rendimiento con jugadores.
- Verificar migración o separación explícita de partidas del prototipo 0.2; ofrecer copia/exportación antes de cambios incompatibles.
- Revisar licencias, créditos, instalación, controles y notas de versión.
- Preparar una versión candidata reproducible. Publicar se decide como acción separada cuando esté en alcance.

Aceptación: lista de comprobaciones con evidencia, limitaciones registradas y paquete reproducible. Una exportación exitosa no sustituye probar una campaña completa.

## Siguiente paso concreto

Vigente desde el 13 de diciembre de 2026: [terminar el Guerrero](#terminar-el-guerrero--acuerdos-del-13-de-diciembre-de-2026). Lo siguiente es **jugar la primera tanda de Contraataque** y diseñar la segunda (fila 7); cuando estén diseñadas todas las mejoras, se diseñan las sinergias (fila 8). El 23 de diciembre el usuario confirmó como probados el mazo a dos manos, el altar, la campaña con huecos, el ritmo de la estamina y las dos tandas. Lo que sigue es anterior.

Jugar expediciones nuevas con las semillas 1 y 0 para comparar el Paso abierto y el estrecho. Comprobar si el tronco permite aislar un escupidor, si flanquear y parrear ofrecen entradas distintas y cómo se siente la detección a mayor distancia. Registrar el tiempo hasta la primera baja y la causa del daño recibido. A partir del resultado, decidir si conviene ensayar otra disposición y medir las rutas directas y opcionales de los dos pisos. [Guía para retomar la demo](CONTINUIDAD.md).

## Registro de entregas

2026-11-09 — 0.1.0-dev y 0.2.0-dev: prototipo incremental en Godot, historia completada por el usuario y persistencia/comprobaciones registradas en AVANCE-001/002. Se conserva como base y versión histórica; no se presenta como roguelite.

2026-11-09 — nueva dirección aprobada: roguelite por turnos con pueblo y campaña persistentes; F2 reordenada para diseñar y prototipar el ciclo de expedición. Ver D09.

## Actualización de acuerdos — 2026-11-13 (D10)

D10 acordó Guerrero/Asesino/Mago, botín compatible, pérdida de mochila al caer y escenarios explorables. D11 concretó rescates al regresar a salvo y ausencia de huida en combate. Estas reglas están implementadas en el piloto 0.3; la campaña completa y el balance humano siguen pendientes.

F3/F4 incorporan especializaciones desbloqueadas por edificios/personajes/misiones. Catálogo concreto aún provisional. El balance fino de clases sigue aplazado.

El desarrollo procedural avanza de contenido variable en mapas fijos a geometría y conexiones generadas por semilla en la demo de dos pisos. Las reglas más amplias por bioma quedan para F5. Mantener semillas reproducibles y validación de recorridos.


2026-11-13 — 0.3.0-dev: piloto de expediciones implementado; siete escenarios visitados entre dos bifurcaciones, tres especializaciones básicas, botín temporal, Mara, dos proyectos y ranura independiente. Comprobaciones automáticas y estado de exportación/interfaz en AVANCE-003.md.

## Entrega 0.3 — 13 de noviembre de 2026

Implementado el primer ciclo roguelite (X01–X05), con exportaciones Windows/Web. Recorrido web completo con Guardián, rescate, victoria, depósito y edificio comprobados; derrota y retirada revisadas mediante estados preparados. 1842 comprobaciones automáticas aprobadas en el build registrado. X06 sigue parcial por juego humano de ritmo/balance y recorrido visual nativo completo; ver AVANCE-003.md. La siguiente acción es probar esta entrega antes de ampliar subclases o procedural.

## Entrega 0.4 — 14 de noviembre de 2026

Implementada variedad de contenido en escenarios fijos: variantes de encuentros y tres eventos opcionales, persistidos al iniciar la salida. No se genera geometría nueva. Compatibilidad con salidas 0.3 conservada. Evidencia en AVANCE-004.md. Próximo paso vigente: recoger experiencia del usuario con variedad/eventos; secretos y encargos permanecen pendientes.

## Nueva dirección narrativa — Ascendant Odyssey

D15, 14 de noviembre de 2026: unificar mundo e historia con el proyecto anterior del usuario y sus amigos. La próxima preparación de contenido debe partir de INTEGRACION-ASCENSION.md: establecer continuidad del valle con la Gran Montaña, acordar el papel de personajes y preparar una primera misión de facción. La propuesta «El registro perdido de Chaan» conecta los encargos/secretos con Ohr y el Necrovórtice; aún no está implementada ni aprobada en sus detalles. No ampliar primero con encargos genéricos desconectados de este universo.


## Revisión visual actual — 2026-11-14

D25/D26 y X12: muestra independiente de exploración/diálogo preparada, con tipografía «Pixel art legible» escogida por el usuario. Revisar esta versión antes de diseñar la pantalla de combate y convertir la dirección elegida en recursos e interfaz Godot. No amplía la versión 0.4 ni implementa aún el prólogo. Véanse DIRECCION-VISUAL.md y muestras/necrovortice-v1/LEEME.md para imágenes, procedencia y comprobaciones.


Actualización visual D27: V2 de marcos curvos, cintas turquesa y anillos dorados preparada en muestras/necrovortice-v2; Almendra mantenida en diálogo. Revisar esta muestra antes de diseñar combate e integrar recursos en Godot. La V1 queda disponible para comparar. X12 continúa parcial.


Actualización D30 — 2026-11-16: primera HUD nativa implementada en laboratorio Godot independiente (muestras/hud-godot). X12 avanza con recursos/controles nativos y comprobaciones registradas en AVANCE-HUD-001.md; sigue parcial por revisión humana, integración con la campaña, combate y otros tamaños/plataformas. El mundo 2D y el juego principal no cambiaron.


Actualización D31 — 2026-11-16: HUD de exploración integrada en la campaña 0.5.0-dev con datos reales, menú/mapa/mochila y reglas existentes. Ver AVANCE-005.md. La conexión y las pruebas automatizadas están hechas; quedan revisión humana y dirección visual de combate, móvil/mando y arte/narrativa. El laboratorio de HUD se conserva como referencia.
