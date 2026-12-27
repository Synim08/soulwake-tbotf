# Soulwake · Guía para retomar la demo de dos pisos

## Estado al 13 de diciembre de 2026

**Dónde estamos.** Se está terminando el Guerrero antes de empezar otra clase. Tiene tres armas (espada, mazo y lanza) y tres especializaciones (Guardián, Contraataque y Berserker). El plan está en el [roadmap](ROADMAP.md#terminar-el-guerrero--acuerdos-del-13-de-diciembre-de-2026) y los motivos, en D37, D38 y D39 de [DECISIONES.md](DECISIONES.md).

**Lo último.** Mejoras con huecos y rangos, en la rama `feat/mejoras-huecos`. Funcionan con el Guardián, en el bosque de prueba y en las expediciones de la campaña, que las guardan. Las demás especializaciones y las expediciones ya empezadas siguen con las ofertas de antes.

**Cómo probarlo.** Abre el juego desde el editor y usa uno de los carteles «Prueba · piso 1, 4 o 7» del pueblo. No guarda partida. Al terminar cada piso se apuntan el tiempo, la vida perdida y las mejoras en `user://bosque_de_prueba.txt`.

**Altar del olvido.** Programado en el bosque de prueba (pisos 2, 4, 6 y 8, en la Entrada). Pasa las pruebas y está jugado (confirmado el 23 de diciembre).

**Mejoras de las armas.** Once nuevas (cinco de espada, cuatro de lanza y dos de mazo) y tres cartas al azar por nivel, que pueden ser todas del arma. El usuario las dio por buenas. Detalle en D39.

**Contraataque y Berserker con rangos (21 de diciembre, jugado).** Sus expediciones nuevas salen con huecos, rangos, cambio de cartas y altar, como las del Guardián; las ya empezadas terminan como antes. El bosque de prueba usa la especialización elegida en el Ayuntamiento. Ajustes hechos al programar, en el diseño de huecos, etapa 2.

**A prueba.** La estamina vuelve un 50 % más rápido, la guardia rota dura 1,2 s (antes 0,62) y la réplica tras un parry hace 20 de daño. Se probaron los ligeros sin coste y se descartaron. Motivos y cómo volver atrás, en D39.

**Mazo largo a dos manos (18 de diciembre, a prueba).** El primer ligero es un mazazo vertical: dura 0,75 s, el daño cae a los 0,40 s, alcanza 105 en un cono de ±37°, hace 22, no empuja y avanza 10 al caer. Ningún ligero interrumpe al enemigo, como con la espada: el mazazo aturdía 0,25 s y se quitó el 21 de diciembre, porque cortaba todos los ataques. El segundo es un barrido bajo que empuja como antes y alcanza 95. El pesado se carga con el mazo en alto. Al conectar, el mazo pausa 80 ms (100 el pesado) y sacude la pantalla 3 px (hasta 6 con la carga completa). Choque ya solo sale del barrido. Caelan tiene tres animaciones nuevas a dos manos en el atlas. Sus cuadros van numerados desde el 100: al principio repetían los números 64 a 67 y Caelan desaparecía al ir a la derecha (corregido, con una prueba que lo vigila). [Diseño](docs/superpowers/specs/2026-12-18-mazo-dos-manos-design.md). A vigilar: que el mazazo no resulte demasiado lento contra enemigos rápidos y que la sacudida no moleste.

**Remolino (26 de diciembre).** No se notaba: el empujón del pesado alejaba al enemigo justo antes del tirón y casi lo anulaba. Ahora, a quien atrae no lo empuja (tampoco Al límite) y lo acerca el 40 % del diseño, sin meterlo encima de Caelan. Jugado.

**Lo siguiente.** Diseñar la tercera tanda de Contraataque (7, con Señuelo de tinta, que gustó) y luego las 22 de Guardián. La [segunda tanda](docs/superpowers/specs/2026-12-26-contraataque-tanda-2-design.md) está jugada (26 de diciembre). Al terminar de diseñar todas las mejoras, se diseñan las sinergias. Sin anotar en el roadmap: el diseño del 13 de diciembre pide que cada expedición use unas 18 de las 30 propias, y no está programado.

**Dónde está el código.** Reglas de huecos y pisos en [run_slots.gd](juego/realtime/run_slots.gd), textos y rangos en [run_upgrade.gd](juego/realtime/run_upgrade.gd), efectos en [arena.gd](juego/realtime/arena.gd) y pruebas en [test_huecos.gd](juego/tests/test_huecos.gd).

**A tener en cuenta.** Las Laderas están apartadas de las expediciones normales (`ascent_in_expeditions` en [campaign.gd](juego/realtime/campaign.gd)). El repositorio es público: los sonidos de Sonniss no se suben, porque su licencia no permite redistribuirlos.

**Lo que sigue es la guía del 30 de noviembre.** Sus controles y la descripción de las salas aún sirven. Sus prioridades, la lista de especializaciones y las cifras de hielo y de explosiones están superadas.

---

Actualización del 30 de noviembre de 2026. Proyecto jugable **0.6.0-dev** en **Godot 4.7.2**. La rama de trabajo es [main de Synim08/soulwake-tbotf](https://github.com/Synim08/soulwake-tbotf). Esta guía está pensada para quien recibe el proyecto por primera vez.

**Lo primero que toca es jugar el Paso del tronco caído con las semillas 1 y 0.** Acabamos de colocar un escupidor a cada lado del tronco en la variante abierta y de aumentar la detección un 20 %. Queremos saber si se puede elegir a qué tirador enfrentarse usando el tronco, y si el combate sigue siendo legible al empezar antes. El código ya está integrado. Falta el veredicto en partida sobre la combinación de ambos cambios.

## 1. Abrir la versión correcta

1. Clona el repositorio o descarga su código. Importa [juego/project.godot](juego/project.godot) en Godot 4.7.2, espera a que termine la primera importación y pulsa **F5**. Debe abrirse el **pueblo**, con la salida al Sendero, la Botica y la casilla de prueba **Contraataque**. Si solo aparecen dos slimes en una arena, has abierto la muestra histórica de combate.
2. El recorrido normal es **Pueblo → Entrada → Claro → Arboleda → Paso del tronco caído → Claro de los mojones → Ribera o Linde → Ruinas opcionales → Umbral del guardián → Laderas → Mirador → Explanada del Carnero**. Hay puntos de extracción antes del final. El cartel «Laderas · prueba» del editor sirve para ensayar el segundo piso por separado.
3. En expedición, **WASD** mueve, **ratón** apunta, **clic izquierdo** hace un ligero, **clic derecho o F** hace un pesado, **Espacio** bloquea o hace parry con Contraataque, **R** usa el pulso, **Q** bebe, **E** interactúa y **Esc** abre la pausa. Con mando, usa los sticks para moverte y apuntar, **X/Y** para atacar, **LB** para defender, **RB** para el pulso, **B** para beber, **A** para interactuar y **Start** para pausar.
4. El nombre interno «Aventura del Valle» identifica la carpeta de datos de Godot. La campaña usa `user://soulwake_realtime_slot_v1.json`. Dos clones pueden compartir partida en el mismo perfil de usuario. Para empezar de cero sin tocar una campaña personal, usa un perfil de prueba. **Reanudar** recupera el plano existente. **Abandonar** pierde el botín en riesgo.

## 2. Primera sesión de prueba

En el editor de Godot, añade los argumentos de usuario `-- --sendero-seed=1` e inicia **una expedición nueva** desde el pueblo. Llega al Paso por el recorrido normal. Repite con `-- --sendero-seed=0`. Para jugar estas variantes usa el arranque normal del editor. La opción `--test-mode` pertenece a las pruebas automáticas: aísla el guardado, pero la campaña usa la misma configuración que en partida (parejas de escupidores, prototipos y pruebas de hielo y tejedora). Una prueba que necesite la composición antigua la desactiva explícitamente.

| Prueba | Qué hacer | Qué observar |
| --- | --- | --- |
| Semilla **1**, Paso abierto | Entra por un lado del tronco y usa la cobertura para atacar al escupidor visible. En otro intento, toma el flanco contrario. | Los dos escupidores ocupan carriles opuestos. El tronco debe poder cortar un tiro mientras te acercas al otro. Anota desde dónde te alcanzaron si ambos pudieron dispararte a la vez. |
| Semilla **0**, paso estrecho | Localiza al escarabajo y al tirador que cubre su acceso. Intenta rodear al escarabajo. Con Contraataque, intenta parrear su cabezazo y avanzar antes de que vuelva a orientarse. | ¿Qué apertura conseguiste con cada maniobra? ¿El segundo escupidor creó presión mientras aún había una salida visible? El escarabajo protege su frente incluso al estar aturdido. |
| Ambas variantes | Camina en línea recta, cambia de dirección durante la preparación y esquiva cuando brille la boca del tirador. Repite con el mismo equipo para comparar. | El escupidor sigue a Caelan, adelanta el tiro en movimiento estable (también con mando) y fija el rumbo los últimos **0,16 s**. El brillo permite leer ese instante, pero no la dirección. Si dispara hacia un lado inesperado, guarda un clip con la semilla, el flanco y el momento del giro. |
| Persistencia | Derrota a uno de los dos tiradores y reanuda desde un punto guardado. Completa el encuentro. | Deben conservarse el plano, el puesto del superviviente y la baja del compañero. Comprueba que la recompensa se entrega una sola vez. Las expediciones antiguas conservan su composición original. |

**Una fila por intento basta para dar feedback.** Anota semilla, especialización, flanco elegido, tiempo desde la detección hasta la primera baja, duración de la pelea, daño recibido y su causa. La observación más útil es «desde este punto pude tapar a uno y llegar al otro» o «aquí recibí este golpe sin ver una salida». Indica también qué respuesta intentaste.

**Qué decidir después.** Si el tronco permite aislar un tirador y ambos carriles dan decisiones distintas, la siguiente propuesta es probar **una sola sala adicional** con ambos tiradores cubriendo un acceso y un rodeo lateral practicable. Si la primera sala produce impactos difíciles de leer, corrige el puesto, la línea de tiro o la cobertura de esa semilla y vuelve a jugarla antes de extender la composición. La segunda sala está pendiente de decidir tras esta prueba.

## 3. Sistemas con los que ya se puede diseñar

| Sistema | Estado en la campaña actual |
| --- | --- |
| Salas y expediciones | La Entrada, los tramos intermedios y las ramas del Sendero ya varían por semilla. Se guardan sus planos. Las Ruinas, los encuentros de jefe y partes de las Laderas tienen disposición propia. La meta es generar las salas ordinarias y reservar ciertos eventos o hitos para diseño manual. |
| Recursos | Extraer asegura madera y mineral. Caer o abandonar pierde los materiales que siguen en la mochila. La Botica ya se reconstruye con **3 maderas**. Ofrece **2 pociones del 35 %** o **3 del 20 %** de la vida máxima. Acertar golpes recupera cargas. |
| Guerrero y Contraataque | Ligero y pesado gastan **25 y 50** de estamina base. La regeneración es **45/s en combate y 90/s fuera** (a prueba; antes 30 y 60). Contraataque reemplaza el bloqueo por un parry físico de **220 ms en 360°**. Cuesta **12**, devuelve **25** al acertar, permite otro parry inmediato y penaliza un fallo con **300 ms**. La réplica ligera hace **20** de daño con cualquier arma, funciona en movimiento, durante **0,85 s** y desde hasta **149,5 unidades**. El usuario ya probó y aprobó esta respuesta. |
| Experiencia y ofertas | Los enemigos dejan cristales. Los umbrales acumulados son **4, 9, 15, 21 y 26**. Normalmente se elige una de dos mejoras por nivel. Hay mejoras generales, de Contraataque, elementales, recompensas de sala y un pacto opcional que sacrifica vida máxima. La primera salida de prueba de hielo de un perfil puede ofrecer solo **Pulso de marea** y después **Corte de vendaval**. Reanudar conserva las elecciones pendientes. |
| Elementos | Las afinidades son agua, viento, fuego y tierra. **Agua + viento** congela a enemigos normales y ralentiza a élites y jefes. Un ligero o pesado rompe el hielo con **30 %** adicional. **Fuego + viento** puede producir una descarga que se encadena entre mojados. La electricidad conserva Mojado, que reduce resistencias. Con tres cargas de quemadura la explosión conserva las cargas y puede repetirse tras **2 s**. El pulso base del guerrero es de tierra. |
| Composiciones del Sendero | Saltador para presión cercana, escupidor para presión a distancia, escarabajo para guardar un frente, garza para forzar movimiento lateral, tejedora para cerrar rutas y brote para sostener al grupo. La tejedora necesita **al menos dos enemigos que hagan daño**. El brote huye, descansa y, mientras vive, cura un **20 %** y acelera a aliados cercanos. El rol debe poder funcionar en la geometría que salió. |
| Escupidores y detección | En expediciones nuevas se agrega un segundo tirador en cada sala que ya tenía uno, incluidas las Laderas. Ribera y la garganta de la Linde conservan sus propios encuentros. El tiro viaja a **434 unidades/s**, su alcance de ataque es **285** y el radio inicial habitual de detección es **270** (antes 225). La boca avisa cuándo dispara, pero no hacia dónde: el usuario prefiere esa incertidumbre (1 de diciembre de 2026). Tras disparar, el tirador se aparta hacia el lado desde el que sigue viendo a Caelan. |
| Segundo piso | Las Laderas ya tienen Centinela de pizarra, extracción, mirador con atajo, alijo, mojón que responde a **R**, veta de mineral, derrumbe, Vigía del risco y jefe **Carnero**. El Vigía queda expuesto al detenerse a disparar. El usuario aprobó la pelea del Carnero. |

## 4. Trabajo posterior por orden de decisión

| Orden | Qué hacer | Cómo decidir que se puede avanzar |
| --- | --- | --- |
| 1. Ritmo de los dos pisos | Cronometrar varias semillas. En Sendero, comparar una ruta directa al Umbral con otra que pase por las Ruinas. En Laderas, anotar por separado subida al mirador, desvío al alijo y jefe. Separar combate, desplazamiento y tiempo en menús. | Comparar cada piso con el objetivo de **2–5 minutos**. Identificar qué tramo alarga o vacía la expedición antes de añadir salas o enemigos. Registrar si el jugador extrajo o siguió al jefe. |
| 2. Salas y equipos | Refinar primero el Sendero. Añadir variantes que cambien la aproximación, la cobertura o la elección de objetivo. Llevar a las Laderas las reglas que funcionen y ajustarlas a sus terrazas y riscos. | Entrada, recompensa, salida y al menos una respuesta al grupo deben ser accesibles en cada semilla. Al reanudar se recupera el mismo encuentro. Una tejedora necesita atacantes que realmente puedan cubrirla. |
| 3. Mejoras y elementos | Ampliar el catálogo por grupos pequeños alrededor de acciones del Guerrero. Por ejemplo, comparar una combinación que nace de un parry con otra que Caelan puede iniciar con R y su segundo ligero. Revisar la oferta por nivel y sus requisitos. | Dos expediciones deben admitir decisiones distintas. Una mejora dependiente de un elemento debe contar con una fuente disponible. Las combinaciones deben poder activarse con las herramientas del jugador incluso en suelo neutro. El [Word con 30 propuestas](Soulwake%20-%2030%20propuestas%20de%20mejoras.docx) sirve para **aceptar, modificar o descartar** ideas. |
| 4. Pueblo y especialización | Prototipar un uso del mineral en la herrería. Acordar con el usuario el coste y qué opción permanente abre. Después, concretar qué edificio desbloquea cada especialización y cómo esta cambia el repertorio de armas y mejoras. | El jugador entiende qué ganó al extraer y puede preparar una expedición diferente. La Botica y la prueba de Contraataque ya ofrecen ejemplos de este ciclo. |
| 5. Cerrar la demo | Jugar desde un pueblo nuevo hasta el Carnero, más una extracción, una derrota y una reanudación. Revisar claridad del tutorial, controles de ratón y mando, señales enemigas y lectura de estados. | Dejar registradas la versión jugada, las semillas, las incidencias reproducibles y la valoración humana de ambos pisos, antes de proponer un tercero. |

**Decisiones pendientes para hablar con el usuario.** Qué hará tierra además del pulso, cómo cubrir daño mixto con un futuro parry elemental, qué genera vapor y cuánto dura. Para el vapor se acordó ocultar solo a Caelan y reservar la curación para un talento. La polilla de ascua tiene diseño en el roadmap. También queda pausar el combate mientras se lee el aviso de interrupción, conservando su aparición única por partida guardada. La prioridad actual es el combate y la demo de dos pisos. La historia completa, los demás protagonistas y el tercer piso pueden esperar.

## 5. Dónde trabajar y cómo comprobar un cambio

| Para cambiar… | Empezar por… |
| --- | --- |
| Pueblo, preparación, elección de semilla y reanudación | [campaign.gd](juego/realtime/campaign.gd) y [expedition_store.gd de tiempo real](juego/realtime/expedition_store.gd) |
| IA, detección, colocación de la pareja, impactos, parry y señales | [arena.gd](juego/realtime/arena.gd), [combat_state.gd](juego/realtime/combat_state.gd) y [arena_art.gd](juego/realtime/arena_art.gd) |
| Geometría, composiciones y encuentros por zona | [forest_room.gd](juego/realtime/forest_room.gd), [entry_layout.gd](juego/realtime/entry_layout.gd), [branch_layout.gd](juego/realtime/branch_layout.gd) y [sendero_events.gd](juego/realtime/sendero_events.gd) |
| Experiencia, requisitos, ofertas y persistencia | [run_progress.gd](juego/realtime/run_progress.gd), [run_upgrade.gd](juego/realtime/run_upgrade.gd) y el guardado de tiempo real |
| Arte jugable de Caelan | [escena activa](juego/realtime/Caelan.tscn) y [fotogramas simplificados](juego/realtime/caelan_simple_frames.tres). Se conserva el sprite detallado entre los recursos del proyecto. |

Desde la raíz del repositorio, con Godot 4.7.2 disponible como `godot`, estas órdenes de PowerShell importan una copia nueva y comprueban el cambio más reciente. Si usas el ejecutable de Windows, sustituye `godot` por `& "ruta/al/ejecutable_de_consola.exe"`.

```powershell
godot --headless --path juego --import
godot --headless --path juego --script res://tests/test_realtime_spitter.gd -- --test-mode
godot --headless --path juego --script res://tests/test_realtime_exploration.gd -- --test-mode
godot --headless --path juego --script res://tests/test_realtime_forest_room.gd -- --test-mode
godot --headless --path juego --script res://tests/test_forest_room_generator.gd -- --test-mode
```

Para comprobar toda la campaña y sus pilotos históricos, ejecuta también el conjunto completo. Cada script debe terminar con código cero. Cuando pruebes un ajuste de IA, anota por separado el resultado automatizado y lo que se sintió al jugar.

```powershell
foreach ($suite in Get-ChildItem juego/tests/test_*.gd) {
    godot --headless --path juego --script "res://tests/$($suite.Name)" -- --test-mode
    if ($LASTEXITCODE -ne 0) { throw "Falló $($suite.Name)" }
}
```

**Referencia de verificación del 30 de noviembre.** Godot abrió la campaña desde una copia limpia. Pasaron los 17 scripts de prueba de la revisión `a08b045`. En esa ejecución, dieciséis informaron **4.449 comprobaciones** en total y el generador revisó **384 semillas**, con **384 claros y 380 pasos distintos**. El ensayo de exploración incluye volver a salir de la persecución. La valoración del fuego cruzado y los tiempos por piso corresponden a la próxima sesión jugada.

El [roadmap](ROADMAP.md) recoge acuerdos y evolución. La primera sección de la [guía jugable](juego/LEEME.md) describe la campaña en tiempo real. Las secciones posteriores documentan pilotos históricos. Las Biblias externas de mecánicas v0.5, expediciones y progresión v0.1, narrativa y mundo v0.1, y el documento *Worldbuilding* son referencias adicionales del autor. Para retomar esta prueba bastan los archivos del repositorio.
