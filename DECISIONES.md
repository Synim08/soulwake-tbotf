# Decisiones y registro de cambios

Última actualización: 2026-11-30.

## Decisiones aceptadas

### D01 — ampliar el juego con Godot y GDScript

Fecha: 2026-11-09. Estado: aceptada como dirección.

El usuario quiere un juego más grande y aceptó la recomendación de Godot. El objetivo es facilitar mapas, contenido, interfaces y reutilización. La elección no corrige por sí sola los errores de lógica del prototipo ni acredita mejoras de rendimiento. No se iniciará una reescritura en C como parte de esta dirección.

### D02 — conservar la posibilidad de navegador

Fecha: 2026-11-09. Estado: dirección técnica.

El navegador es una opción válida para el usuario. Se contempla exportación web con GDScript y se mantiene escritorio como posibilidad. No se ha acordado todavía la plataforma de la primera publicación ni una lista de dispositivos garantizados.

### D03 — exploración, reconstrucción y ayudantes conectados — dirección anterior, reemplazada parcialmente por D09

Fecha: 2026-11-09. Estado: dirección aceptada.

Esta fue la visión del RPG incremental aprobada inicialmente. D09 cambia el ciclo principal: se conservan exploración, reconstrucción y habitantes, pero producción continua/offline deja de ser el motor de la progresión. Las propuestas se mantienen solo cuando apoyan las expediciones roguelite.

### D04 — primera muestra incremental — hito histórico completado

Fecha: 2026-11-09. Estado: alcance del prototipo 0.1, completado como historia previa a D09.

Objetivo inicial: pueblo con herrería reparable, bosque, mina, tres enemigos, jefe y dos ayudantes. Validar el ciclo completo y el guardado antes de construir una campaña extensa. Las cantidades son una referencia inicial que se puede ajustar con motivo documentado.

### D05 — documentación mantenible y evidencia

Fecha: 2026-11-09. Estado: solicitada explícitamente por el usuario.

Mantener roadmap, diseño, técnica, backlog, decisiones e investigación para conservar todas las ideas y actualizar el trabajo. Distinguir aprobado, propuesto, implementado y comprobado. No marcar el motor, las plataformas ni las mecánicas como implementados por aparecer en un plan.

## Reglas todavía por concretar

El prototipo 0.2 usa Godot 4.7.2 y sus estadísticas, costes y límite offline siguen descritos en juego/LEEME.md como reglas de esa versión. D09 reemplaza el ciclo incremental como dirección vigente. Siguen pendientes las decisiones del roguelite O08–O14 en BACKLOG.md, el balance de clases (aplazado), alcance de campaña y plataforma final.

## Plantilla para nuevas decisiones

ID y título:

Fecha y estado:

Problema o necesidad:

Decisión y motivo:

Alternativas consideradas, si resultan relevantes:

Tareas, reglas y guardados afectados:

Evidencia y cuestiones pendientes:

## Registro de cambios

### 2026-11-09 — documentación inicial

- Conservada la dirección acordada en esta conversación.
- Registradas las 14 ideas jugables y 12 líneas de trabajo técnico; las ocho prioridades técnicas iniciales se desarrollan y complementan con herramientas, números grandes y mantenimiento.
- Organizado el trabajo en F0–F6, con dependencias y criterios de aceptación.
- Registrados los fallos reproducidos de derrota/victoria y la observación de tiempo del HTML.
- Conservada la limitación de las pruebas: no hubo partida completa ni validación móvil real.
- Añadidas referencias oficiales y opiniones de usuarios con su alcance.
- Incluida una copia del prototipo original para futuras comparaciones.
- Sin implementación nueva, publicación ni cambios en el HTML original.

## D06 — valores operativos de la primera muestra

Fecha: 2026-11-09. Estado: decisiones de implementación provisionales para probar la dirección aceptada.

Motor 4.7.2, renderizador Compatibility, GDScript, lienzo 1152×768 y movimiento por casillas. Primera cadena: lobo abre mina → reparar herrería → Mara produce mineral e Ivo lingotes → fabricar espada → guardián → restaurar faro. Ayudantes con funciones fijas en esta muestra; su reasignación a profesiones diferentes pertenece a F3.

Reglas iniciales: offline hasta 8 horas; vida 38 y maná 12; derrota pierde hasta 5 monedas, conserva materiales y recupera vida/maná al confirmar el regreso; retirada segura. Enemigos vencidos no reaparecen. Venta de mineral a 3 monedas para evitar un bloqueo económico. Sin audio ni migración del HTML; partidas de las versiones HTML, web Godot y Windows son independientes.

No son nuevos compromisos de balance aprobados uno a uno por el usuario. Se adoptan como punto de partida reversible y deben ajustarse según las pruebas. Se mantienen abiertas las decisiones posteriores de campaña, talentos y renacimiento.

### 2026-11-09 — primera implementación

- Creado el proyecto Godot, los datos de enemigos y los servicios de combate, producción y guardado.
- Construidas tres regiones y el primer ciclo de reconstrucción.
- Generadas exportaciones web y Windows; verificadas con el alcance descrito en AVANCE-001.md.
- Registradas 42 comprobaciones de lógica aprobadas; no equivalen a una prueba humana completa ni a validación móvil.
- F0 completada y F1 en curso. El objetivo siguiente es probar y pulir esta muestra antes de ampliar contenido.

### 2026-11-09 — recorrido principal validado por el usuario

El usuario confirmó haber vencido al guardián y restaurado el faro, tras declarar que el juego funciona a la perfección. Se acredita el recorrido humano completo de la muestra. Plataforma, duración y estrategia no especificadas. F1 sigue en curso por las comprobaciones de persistencia y flujo de copias pendientes; esta validación no demuestra soporte móvil o equilibrio de sesiones largas.

## D07 — cerrar F1 y entregar una primera selección de F2

Fecha: 2026-11-09. Estado: implementación de la continuación autorizada por el usuario.

F1 se cierra para escritorio/navegador horizontal tras validar el recorrido humano y completar copias, derrota y ausencia real en Chromium. El alcance no se extiende a móvil/mando sin pruebas.

F2 comienza con tres estilos y dos talentos alternativos por estilo, gratuitos en el pueblo. La herrería ofrece espada, bastón y arco tras el hito de fabricación existente; el guardián desbloquea dos reliquias. Cada estilo recuerda su equipo y talento. Se elige un entrenamiento sin premios y con suministros restaurados para probar esta ampliación después del final actual. Estas son decisiones de prototipo reversibles, no balance definitivo.

La compatibilidad de partidas se amplía mediante esquema 2 y migración desde esquema 1, conservando el progreso narrativo y una copia original separada. Los nuevos estados de combate persisten. Las pruebas y límites se registran en AVANCE-002.md.

## D08 — aplazar los ajustes de clases

Fecha: 2026-11-09. Estado: preferencia explícita del usuario tras probar 0.2.

El usuario considera la versión satisfactoria y pide atender los arreglos de clases más adelante. Se aplazan los ajustes de balance y reglas de clases/talentos; el siguiente bloque propuesto de F2 se centra en enemigos y exploración. La aceptación de la muestra no se interpreta como equilibrio definitivo ni finalización de toda F2.

## D09 — cambiar la dirección a roguelite de expediciones

Fecha: 2026-11-09. Estado: **aceptada por el usuario; diseño por concretar y aún sin implementar**.

El objetivo deja de ser un RPG incremental centrado en producción continua/offline. La nueva dirección es un roguelite 2D por turnos, con expediciones que cambian entre intentos y un pueblo/campaña persistentes. Ciclo propuesto: preparar en el pueblo → elegir una expedición y ruta → explorar, combatir y escoger recompensas → llegar al jefe, retirarse o caer → liquidar lo recuperado y regresar → desbloquear opciones y preparar el siguiente intento.

La muerte termina el intento y puede hacer perder parte del botín temporal; no borra la campaña. El progreso persistente debe priorizar nuevos servicios, rutas, equipo, relatos y opciones tácticas. Las mejoras de poder permanentes serán acotadas para conservar decisiones y desafío. Esta regla general queda aprobada como dirección; las cantidades exactas y qué recursos sobreviven siguen abiertas.

Godot/GDScript, combate por turnos, guardado versionado, definiciones de equipo/enemigos, interfaz y partes del mundo de 0.2 son base potencialmente reutilizable. La economía offline y la cadena de producción dejan de ser el bucle central. La aventura del faro puede adaptarse como prólogo o contenido de campaña; falta decidirlo. No se reinicia ni sobrescribe la partida 0.2 sin copia y política de compatibilidad documentadas.

La primera iteración será una expedición pequeña con caminos ramificados, recompensas que creen sinergias y un jefe; generación procedural completa no es requisito. Se conservará por ahora el combate por turnos. Los ajustes finos de clases siguen aplazados según D08; se reutilizan provisionalmente para probar el ciclo.

Elementos afectados: ROADMAP F2–F6; diseño J01–J14; backlog J/T/O; arquitectura de guardado, tiempo y generación en TECNICA.md. La evidencia externa se resume en R11–R12 de INVESTIGACION.md. No hay nueva implementación en esta actualización documental.

## D10 — clases, pérdida de materiales y exploración acordadas

Fecha: 2026-11-13. Estado: dirección aceptada; pendiente de implementación.

- Clases iniciales: Guerrero, Asesino y Mago. Adaptar el Explorador del prototipo a Asesino. Cada clase tendrá especializaciones elegidas antes de salir, desbloqueadas mediante edificios, personajes o misiones del pueblo.
- El botín incluirá objetos comunes útiles y armas/mejoras del catálogo de la especialización elegida. Evitar recompensas principales incompatibles con el personaje. Mantener varias estrategias dentro de cada especialización.
- Al caer se pierden todos los materiales transportados en esa expedición y su configuración temporal. Permanecen el pueblo, materiales ya almacenados y desbloqueos anteriores. Esta decisión sustituye la propuesta de conservar un 25 % al morir.
- Retirarse desde un lugar despejado conserva los materiales recogidos y termina la expedición sin premio de jefe. Vencer al jefe conserva materiales y concede un desbloqueo/hito adicional.
- Exploración mediante un mapa general de rutas y pequeños escenarios recorribles con caminos, desvíos, secretos, personajes y encuentros.
- Ampliación futura: generación procedural por módulos diseñados a mano, avanzando desde escenarios fijos con contenido variable hacia conexiones variables y reglas por bioma. Semilla reproducible, conectividad entre entrada/salida y premios accesibles; botín sujeto a especialización.

Ejemplos aún provisionales: Guardián/Berserker, Alquimista/Duelista y Piromante/Criomante; sus edificios y nombres no constituyen un catálogo cerrado. Duración de 15–25 minutos y seis a ocho localizaciones son objetivos iniciales para probar, no cifras validadas. El balance fino de clases continúa aplazado. Falta concretar huida durante combate, misiones/rescates pendientes y momento exacto de consolidar nuevos desbloqueos.

## D11 — alcance de diseño de la primera expedición

Fecha: 2026-11-13. Estado: especificación de prototipo dentro de la continuación autorizada; pendiente de implementación y prueba humana. Los detalles numéricos son decisiones operativas reversibles, no aprobaciones individuales del usuario.

Concretado en [EXPEDICION-001.md](EXPEDICION-001.md): Bosque del Sendero con siete escenarios visitados y dos bifurcaciones, enemigo final, mejoras compatibles y regreso. Clases iniciales Guerrero/Guardián, Asesino/Duelista y Mago/Piromante, habilitadas por el Patio de aventureros de la introducción. No se amplía todavía a seis especializaciones.

Para el piloto: retorno desde nodo despejado; sin escape durante combate, aviso previo al compromiso y confirmación de veterano/jefe. Materiales transportados se depositan al retirarse/vencer y se pierden todos al caer. Mara se consolida como rescatada solo al regresar viva la expedición; si se cae, puede reencontrarse. El jefe finaliza la salida al vencer y su hito se concede una sola vez. Costes, efectos y cantidades iniciales están en la especificación y se revisarán jugando.

Usar campaña/ranura piloto independientes del incremental 0.2, sin importar automáticamente economía ni progreso. Conservar la partida antigua; la integración narrativa del faro sigue abierta. Los primeros proyectos, Botica de campaña y Banco de equipo, abren suministros y armas iniciales alternativos. No hay producción offline en este piloto.

Se mantiene aplazado el balance fino de clases y se reutilizan inicialmente pasivas/acciones de 0.2 donde encajan. Procedural modular y especializaciones adicionales vienen después de validar este ciclo. Esta entrega es documental: no altera el ejecutable ni acredita duración, balance o persistencia nuevos.

## D12 — primer piloto roguelite implementado

Fecha: 2026-11-13. Estado: entrega 0.3.0-dev, con evidencia y límites en AVANCE-003.md.

Se implementa EXPEDICION-001 en módulos de reglas, mapas, mundo, interfaz, servicio y guardado del piloto. Los catálogos iniciales son diccionarios de datos; ampliar a recursos editables cuando lo requiera el contenido. Compilaciones nuevas bajo `compilaciones/expediciones`; las históricas 0.2 y su guardado permanecen separados.

El balance fino sigue aplazado: pasivas/armas base reutilizadas, veterano nuevo y mejoras paramétricas. Escenarios a mano y cuatro rutas; aún sin generación procedural ni subclases adicionales. La partida piloto comienza con su introducción gratuita, sin convertir recursos o historia de 0.2.

Comprobaciones automáticas y recorrido web completo registrados. La próxima prioridad es jugar la versión, recoger claridad/duración/dificultad y corregir problemas observados antes de añadir sistemas.

## D13 — prueba funcional del usuario y equipo aplazado

Estado: confirmación del usuario tras jugar 0.3.

El usuario indica que funciona todo y reporta que las armas tácticas no cambian nada. Pide no priorizar ese detalle por tratarse de una prueba. Registrar Q01 como incidencia pendiente de diagnóstico y corrección, sin asumir que es solo balance o solo presentación. Se mantiene la preferencia de aplazar arreglos de equipo/clases.

Se propone continuar con variedad de contenido y objetivos de repetición en el bosque; el catálogo y alcance concreto de esa siguiente entrega aún deben acordarse.

## D14 — contenido variable 0.4

Fecha: 2026-11-14. Implementado el alcance autorizado: variantes de patrones y tres eventos opcionales. Una variante por nodo y un evento de campamento se fijan al iniciar cada salida. Mantener partidas 0.3 sin alterar sus encuentros en curso; las novedades aparecen en salidas nuevas. Reglas, costes y pruebas en AVANCE-004.md. Q01 y balance fino siguen aplazados.

## D15 — unificar el universo con Ascendant Odyssey

Fecha: 2026-11-14. Estado: dirección expresamente aceptada por el usuario tras revisar Project Ascension.

Respuesta del usuario: «Unificar el mundo y la historia, y también tomar elementos concretos». Ascendant Odyssey pasa a ser el universo narrativo de referencia, conservando la base jugable roguelite actual y adaptando el material por etapas. La revisión, fuentes, diferencias y primera misión propuesta están en INTEGRACION-ASCENSION.md.

No se ha elegido todavía el título público, el papel jugable de cada personaje ni versiones canónicas de los borradores contradictorios. No cambiar nombre de aplicación/ubicación del guardado sin migración. Q01 y el balance fino siguen aplazados. Esta actualización documenta la dirección; todavía no integra personajes ni arte en el ejecutable.


## D16 — protagonistas seleccionables

Fecha: 2026-11-14. Estado: decisión explícita del usuario: «Jugar como esos protagonistas».

El jugador elige un protagonista antes de cada expedición y controla a uno durante la salida. La dirección inicial es Thaleon (Guerrero), Ícaro (Asesino) y Caelan (Mago), cada uno con identidad e historia propias y especializaciones de su clase. Los demás pueden participar desde el refugio y la narrativa; no implica una escuadra de personajes controlados simultáneamente.

Sigrid forma parte del universo; su incorporación jugable y una posible clase de arquera quedan para una ampliación por concretar. No se decide todavía su momento de aparición. Separar identidad, clase y especialización; la magia no elemental de Caelan requiere diseño propio, no un simple cambio de nombre del Piromante.

Siguiente decisión narrativa: qué reúne al grupo y cuál es su primer objetivo común. Aún sin cambios al ejecutable o a las partidas.

## D17 — premisa inicial compartida

Fecha: 2026-11-14. Estado: aprobada explícitamente por el usuario.

Los protagonistas llegan por motivos distintos a un refugio al pie de la Gran Montaña. El camino de ascenso está interrumpido. Su primer objetivo común es recuperar los senderos y restaurar un antiguo faro para alcanzar el santuario. Reconstruir el pueblo y preparar expediciones permite avanzar a todos, conservando sus motivaciones personales.

Quedan pendientes la causa de la interrupción, por qué dejó de funcionar el faro y las circunstancias concretas de llegada/encuentro de cada protagonista. No atribuir estos hechos al Renegado ni a una propiedad destructiva inherente del Necrovórtice sin una decisión posterior. Esta premisa no está implementada en el piloto 0.4.

## D18 — pulso anómalo y misterio inicial

Fecha: 2026-11-14. Estado: aprobado por el usuario.

Un pulso anómalo del Necrovórtice alteró la zona, interrumpió el camino de ascenso y apagó el antiguo faro. Los guardianes reaccionan de forma extraña y los senderos antes seguros se volvieron peligrosos. Al comienzo se desconoce si el fenómeno fue natural o provocado. Esta incógnita debe descubrirse explorando; no se ha decidido culpable ni causa última.

Se conserva la capacidad creadora y sanadora del Necrovórtice descrita en el material original. Próxima decisión: cómo presentar al grupo y qué protagonista abre la historia. No se ha implementado esta narrativa en 0.4.

## D19 — apertura con Caelan

Fecha: 2026-11-14. Estado: elección explícita del usuario: «Prefiero que iniciemos con Caelan».

Caelan será el protagonista de la apertura, sustituyendo la propuesta de empezar con Ícaro. Mantener su identidad del material original: doce años, curiosidad, optimismo y conexión singular con la montaña; desconoce el origen completo de su nacimiento y su poder. No atribuirle conocimiento del responsable del pulso ni revelar todo su pasado al comenzar.

D16 se mantiene: protagonistas seleccionables durante el juego. Aún debe concretarse cuándo quedan disponibles Thaleon e Ícaro, la primera misión y las circunstancias de llegada al refugio. Esta decisión es narrativa; no cambia todavía el personaje del ejecutable 0.4.

## D20 — Caelan vive en el pueblo y desobedece por curiosidad

Fecha: 2026-11-14. Aporte narrativo del usuario incorporado al borrador: «Podría ser que Caelan ya vivía en ese pueblo de antes, sus cuidadores le advierten que no se acerque, pero él desobedece por pura curiosidad».

Caelan es habitante previo del pueblo/refugio, no un recién llegado. Sus cuidadores le advierten que evite la zona peligrosa y él desobedece por curiosidad. Se conserva la familia que lo cría según su biografía original; no se identifica a los cuidadores como sus padres biológicos. Su inicio ya no depende de aceptar un encargo para llegar al lugar del misterio.

Pendientes de concretar: nombres de cuidadores, lugar exacto prohibido, primera señal que atrae su atención y consecuencias del descubrimiento. Los detalles de escena que proponga el asistente se mantienen como borrador, no como hechos aprobados individualmente. Sin cambios de código.

## D21 — fragmento del faro y guardián que reconoce a Caelan

Fecha: 2026-11-14. Estado: combinación elegida explícitamente por el usuario.

Caelan encuentra un fragmento apagado del faro que responde a su presencia y late al acercarse. Tocarlo despierta a su guardián. Durante el encuentro, este parece reconocerlo y comunica una pista incompleta. La combinación abre la posibilidad de regresar con el fragmento y un misterio personal.

No se fija todavía la frase, identidad del guardián, explicación de su reconocimiento ni forma de resolver el encuentro. No convertir la insinuación en conocimiento explícito del pasado de Caelan. La secuencia acordada del prólogo está reunida en PROLOGO-CAELAN.md. Implementación pendiente.


## D22 — combate defensivo y escape del prólogo

Fecha: 2026-11-14. Estado: propuesta aceptada por el usuario.

El encuentro con el guardián es un primer combate defensivo: Caelan intenta protegerse mientras el guardián alterna ataques y palabras entrecortadas. El fragmento acumula energía y provoca una descarga que interrumpe al guardián, permitiendo escapar con el cristal. Introduce lectura de intenciones y defensa.

Pista acordada: «Te llevaron… lejos de aquí…». Identidad del guardián, significado de la frase y origen último de la descarga permanecen como misterio. No se establece que el guardián muera. Pendientes: número de turnos, acciones concretas del tutorial y tratamiento de una derrota/reintento. Siguiente escena por concretar: regreso al pueblo y reacción de los cuidadores.

## D23 — conocimiento limitado de los cuidadores

Fecha: 2026-11-14. Estado: decisión del usuario: «Solo saben que el guardián los dejó a su cuidado».

Los cuidadores únicamente saben que un guardián les confió a Caelan. No conocen su nacimiento, padres biológicos, propósito o explicación de sus poderes. La escena de regreso no debe insinuar que ocultan esos conocimientos ni que comprenden la frase del encuentro. Pueden relacionar el relato con lo que presenciaron al recibirlo, sin dar respuestas que no poseen.

Se habla de un guardián que entregó a Caelan; no se confirma que sea el mismo del fragmento. Pendiente decidir si Caelan ya sabe que fue acogido o si se entera en esta conversación. La reacción detallada de los cuidadores sigue siendo borrador.

## D24 — Caelan descubre su acogida durante el viaje

Fecha: 2026-11-14. Estado: decisión explícita del usuario.

Caelan no sabe que fue acogido. Por ahora, quienes conozcan esa circunstancia en el pueblo no se la cuentan porque quieren protegerlo. La conversación de regreso del prólogo no revela que un guardián lo dejó con sus cuidadores. Se sustituye la recomendación previa de que ya lo supiera y se descarta el diálogo propuesto que lo contaba directamente.

El descubrimiento sucede progresivamente durante el viaje mediante pistas y experiencias. Diferenciar saber que fue acogido de conocer su nacimiento, padres biológicos y conexión con el Necrovórtice. No atribuir a todos los habitantes información sobre su origen: sus cuidadores solo conocen la entrega por un guardián (D23). La frase del primer encuentro puede generar dudas, sin resolverlas ni provocar una confesión inmediata del pueblo.

El silencio se motiva por protección. No implica que sus cuidadores conozcan el secreto completo, formen una conspiración o sean antagonistas. El momento exacto y la secuencia de revelaciones siguen pendientes.

## D25 — estética del Necrovórtice y referencias de interfaz

Fecha: 2026-11-14. Requisito explícito del usuario: mantener la estética del Necrovórtice independientemente del HUD elegido y adaptar las referencias de Pinterest a esa identidad. Se conservaron las tres imágenes como referencias en referencias/interfaz. Lectura y propuesta en DIRECCION-VISUAL.md.

No se aprobó todavía un diseño final de HUD, paleta exacta, iconos o pixel art. La propuesta combina composición compacta/pixelada de la imagen 2 con motivos de energía de la 1 y marcos jerárquicos de la 3. No implica adoptar sus personajes, cráneos, coronas ni temática literal. Sin modificación del ejecutable.


## D26 — muestra visual y tipografía pixelada legible

Fecha: 2026-11-14. El usuario pidió preparar una muestra a partir de D25. Tras verla, indicó que lo único que no le convencía era la fuente y eligió «Pixel art legible».

Muestra independiente en muestras/necrovortice-v1 con exploración y diálogo. Se sustituye la serif clásica por Pixelify Sans en títulos, nombres y números; Atkinson Hyperlegible mantiene legibles los textos largos. Se preservan composición, colores y motivos de la propuesta. Archivos de las fuentes y licencias incluidos localmente. La elección define esta revisión de la muestra; integración en Godot y HUD de combate pendientes. No modifica jugabilidad, versión 0.4 ni guardados.


Aclaración posterior de D26 (2026-11-14): el usuario se refería específicamente al cuerpo del diálogo y pidió probar una fuente similar a Arcane Fable. La muestra ahora ensaya Almendra Regular para ese texto (32 px, interlineado 1,35); Atkinson sigue en descripciones/etiquetas y Pixelify en nombres/títulos/cifras. Esta es una prueba visual pendiente de opinión del usuario, no una elección definitiva de Arcane Fable ni una nueva integración en Godot. Referencias 04/05 conservadas en referencias/interfaz; captura de detalle en muestras/necrovortice-v1/dialogo-almendra-detalle.png.


## D27 — marcos curvos y ornamentación de energía

Fecha: 2026-11-14. El usuario respondió favorablemente a Almendra para el cuerpo del diálogo y pidió tomar más inspiración de la referencia de marcos de oro/turquesa para los cuadros y la HUD general.

Se conserva la fuente del diálogo. La dirección visual suma cintas turquesa, filamentos curvos de oro antiguo, anillos asimétricos y cartelas curvas, adaptados al Necrovórtice. El centro de los paneles debe seguir despejado y la decoración no debe invadir letras, cifras ni botones. Referencia conservada en referencias/interfaz/06-marcos-curvos-energia.png.

Muestra V2 preparada en muestras/necrovortice-v2: exploración/diálogo, estado, objetivo, mochila, accesos y paneles. V1 se conserva para comparar. Marcos dibujados en SVG original editable; acabado definitivo y conversión a interfaz/recursos Godot pendientes de revisión. Esta petición fija la intención de acercarse a la referencia, no una aprobación anticipada del resultado V2. Sin cambios al juego 0.4 ni sus guardados.


## D28 — escenario 2D pixel art e implementación pendiente

> **Sustituida por D35** (2026-11-30): el escenario pasa a ser un diorama 3D con personajes y objetos en pixel art.

Fecha: 2026-11-14. El usuario confirma que el escenario debe continuar siendo 2D con pixel art, como en el desarrollo actual, y pide explícitamente no implementar aún la propuesta visual.

La muestra V2 orienta el aspecto de la HUD y los cuadros de texto. No supone sustituir el mundo jugable por la ilustración de concepto ni cambiar su dirección 2D/pixel art. La incorporación en Godot queda pendiente de una instrucción posterior del usuario. En esta actualización solo se registra la decisión; no se modifican código, recursos del juego, compilaciones ni guardados.


## D29 — muestra de HUD sobre escenario 2D, sin integración

Fecha: 2026-11-16. Petición del usuario: preparar una muestra de la HUD en estilo 2D. Se mantiene D28: no implementar aún en el juego.

Se crea muestras/necrovortice-v3-2d como maqueta separada, con HUD V2 y fondo cenital de pixel art dibujado en Canvas. Escenario/sprite son provisionales; la nueva muestra no confirma un ángulo final ni reemplaza mapas, sprites o recursos del proyecto Godot. Fuentes y marcos de V2 conservados, incluidas las licencias. V1/V2 permanecen disponibles.


## D30 — autorización de HUD nativa en escena de prueba aislada

Fecha: 2026-11-16. Tras limitar el trabajo a la HUD y proponer trasladarla a una escena independiente de Godot, el usuario indicó «Perfecto, implementala».

Se autoriza ese paso: recursos y controles nativos, adaptación de tamaño y pruebas de estados/teclado en un laboratorio separado. La pausa anterior se levanta para esta implementación de HUD. Escenario, lógica, partida principal y guardados continúan fuera del cambio. Se implementó muestras/hud-godot con escena reutilizable y exportaciones independientes. Detalle y validación en AVANCE-HUD-001.md.

La conexión a los datos y pantallas reales de la campaña queda para un paso posterior a revisar esta entrega. La autorización no cambia el canon ni implica aprobación de todos los detalles visuales nuevos.


## D31 — integrar la HUD en el juego con datos y reglas reales

Fecha: 2026-11-16. El usuario autorizó el paso propuesto de conexión, sustitución de interfaz de exploración y prueba de expedición completa. Se implementa en 0.5.0-dev, con respaldo de la base0.4 y guardados antes del cambio.

No se inventan nivel de personaje ni capacidad12: el piloto carece de ambos. La HUD se adapta a especialización, inventario y reglas de uso/retirada reales. Las pantallas de combate/recompensa/resultados/copias siguen activas; el escenario, balance y formato de guardado permanecen. El laboratorio anterior se conserva. Evidencia, límites y rutas actuales en AVANCE-005.md.


## D32 — título del juego

19 de noviembre de 2026. El título vigente hasta nuevo aviso es **Soulwake: The Bloom of the Fallen**. Aventura del Valle identifica las versiones y los archivos históricos del proyecto.


## D33 — combate en tiempo real como dirección vigente

Fecha: 2026-11-30, registro posterior de un cambio iniciado el 19 de noviembre de 2026. Estado: dirección vigente. El usuario probó y aprobó jugando los hitos marcados así en la bitácora del [roadmap](ROADMAP.md#bitácora-del-prototipo-en-tiempo-real). «Arena de prueba» y «Proyecto unificado 0.6» solo tienen pruebas automáticas.

Problema: D09 fijó un roguelite **por turnos**. Desde la muestra `muestras/combate-tiempo-real` (19 de noviembre) el desarrollo continuó con combate de acción en tiempo real. La 0.6 lo integró en el proyecto principal con el pueblo, el almacén y la campaña. Ninguna decisión registraba ese cambio. DISENO.md seguía describiendo combate por turnos.

Decisión: el combate del juego es **2D de acción en tiempo real**, con vista cenital. Se conserva el resto de D09/D10: expediciones variables, pueblo persistente, extracción que asegura los materiales y caída que pierde los que siguen en la mochila. Caelan, como Guerrero, es el personaje jugable de la demo. Los encuentros se diseñan como roles legibles (señales, ventanas y respuestas) en lugar de turnos.

Afectados:

- **Código activo:** `juego/realtime/`, con escena principal `res://realtime/campaign.tscn`.
- **Piloto por turnos 0.3–0.5:** se conserva en `juego/scripts/` como referencia histórica. Usa una ranura de guardado separada.
- **Guardado de la campaña en tiempo real:** `user://soulwake_realtime_slot_v1.json`.
- **D11:** la regla de «sin huida en combate» deja de aplicarse. En tiempo real se puede salir de la persecución.

Pendiente: revisar la plantilla de especializaciones de D10 (Guardián/Duelista/Piromante) frente a las especializaciones del Guerrero en tiempo real, como Contraataque. Revisar también qué partes del piloto por turnos se retiran del proyecto.


## D34 — prueba de vista diorama 3D sobre el combate

Fecha: 2026-11-30. Estado: **en prueba** en la rama `prueba/estilo-25d`; no sustituye todavía a D28.

El usuario quiere un estilo 2.5D que muestre la belleza de la muerte dando paso a la vida. Tras compartir el worldbuilding de Project Ascension, la dirección es: Necrovórtice vital y luminoso, bosque claro y agradable con el toque sombrío de la Gran Guerra. Se compararon dos muestras pulidas del Claro: diorama 3D con sprites pixel art (`muestras/claro-hd2d`) y su equivalente en 2D (`muestras/claro-2d`). El usuario eligió **seguir con el 3D** y pidió conservar las muestras 2D como alternativa.

Se acordó también que la exportación web deja de ser requisito: se puede usar Forward+.

Alcance de la prueba, según [ESTUDIO-COMBATE-3D.md](ESTUDIO-COMBATE-3D.md): las reglas de `arena.gd` siguen en 2D y una vista 3D las representa. Pasos 0–1: Forward+ y el Claro en 3D con Caelan y slimes, con un interruptor 2D/3D. Si el usuario lo aprueba jugando, D28 se sustituirá por una decisión definitiva.


## D35 — diorama 3D con pixel art como estilo del juego

Fecha: 2026-11-30. Estado: **vigente**. Sustituye a D28 y cierra la prueba de D34.

El usuario jugó la vista 3D (pasos 0–3 de [ESTUDIO-COMBATE-3D.md](ESTUDIO-COMBATE-3D.md)) y confirmó que se ve bien, incluidas la cámara que sigue a Caelan y la lectura de los avisos en perspectiva.

Decisión: el escenario del juego es un **diorama 3D** con personajes, enemigos y objetos pequeños en **pixel art** (sprites que miran a la cámara), luz de día, sombras reales y desenfoque de maqueta. Las reglas del combate siguen en 2D (`arena.gd`) y `vista_3d.gd` las representa. El renderizador es Forward+; la exportación web deja de ser requisito.

Dirección artística (worldbuilding de Project Ascension): el Necrovórtice es energía vital y luminosa; el Sendero es un bosque claro y agradable con el toque sombrío de la Gran Guerra (restos oxidados, ceniza, tumbas de las que sube el Vórtice). Lo oscuro y caótico queda para los Desgarraalmas.

Se conservan como referencia y alternativa las muestras 2D (`muestras/claro-2d`, `muestras/estilo-25d`) y la vista 2D del juego (F3). Siguiente paso: salas del Sendero en 3D (paso 4).


## D36 — retirar el piloto por turnos y la versión 0.2

Fecha: 2026-12-01. Petición del usuario: comprobar qué necesita hoy el proyecto y eliminar el resto. Resuelve el pendiente de D33.

- **Se retira:** el piloto por turnos 0.3–0.5 (`scenes/expedition.tscn`, `scripts/expedition*.gd`, la HUD adaptada y sus autoloads), la versión incremental 0.2 (`scenes/main.tscn`, `scripts/` restantes, `data/`), los dibujos sueltos de `assets/` que solo usaban esas versiones y sus pruebas (`test_core`, `test_persistence`, `test_builds`, `test_expedition`, `test_expedition_store`, `test_variations`, `test_hud_integration`).
- **Se conserva:** lo único que la campaña en tiempo real tomaba del piloto era la escritura atómica con respaldo del guardado. Ahora vive entera en `realtime/expedition_store.gd`. La ranura `user://soulwake_realtime_slot_v1.json` y su formato no cambian.
- **El pueblo** deja de usar el mapa por casillas del piloto: `realtime/pueblo.gd` lleva el movimiento libre y las interacciones, y `realtime/pueblo_3d.gd` lo dibuja como maqueta (D35).
- Las compilaciones antiguas, donde se conserven, están en `compilaciones/expediciones-0.5/` (fuera de git); las nuevas se exportan a `compilaciones/soulwake-0.6/`. El código queda en el historial de git (commit `7579a61` y anteriores).


## D37 — herrería, armas y mejoras por arma

Fecha: 2 al 12 de diciembre de 2026, registro posterior. Estado: vigente.

- **La herrería da uso al mineral y a las esencias.** Las armas se forjan, se mejoran por separado y se elige con cuál salir. Motivo: mezclar progresión y elección. [Herrería](docs/superpowers/specs/2026-12-02-herreria-design.md), [esencias](docs/superpowers/specs/2026-12-02-esencias-design.md), [temple](docs/superpowers/specs/2026-12-02-temple-design.md).
- **Cada arma es otra forma de jugar.** La espada es la equilibrada, el [mazo](docs/superpowers/specs/2026-12-02-mazo-design.md) controla la zona y la [lanza](docs/superpowers/specs/2026-12-03-lanza-design.md) pega de lejos. Las tres tienen mejoras de expedición propias.
- **Cada arma vive en su propio archivo** (`juego/realtime/armas/`), porque llegarán muchas más. [Diseño](docs/superpowers/specs/2026-12-03-armas-separadas-design.md).
- **La lanza clava y arranca.** Atravesar no se aprovechaba, porque los enemigos casi nunca se ponen en fila. Cada estocada deja una punta y el pesado las arranca. [Diseño](docs/superpowers/specs/2026-12-12-lanza-clavar-design.md).
- **Cada especialización usa la lanza a su manera:** Guardián clava al bloquear y Contraataque arranca con el parry. Arrancar quema solo si es con un parry. [Diseño](docs/superpowers/specs/2026-12-12-lanza-especializaciones-design.md).


## D38 — Ayuntamiento, Berserker y orden de las clases

Fecha: 11 y 12 de diciembre de 2026, registro posterior. Estado: vigente.

- **La especialización se elige en el Ayuntamiento**, sin coste. Sustituye a los interruptores de prueba.
- **Berserker** es la tercera especialización del Guerrero: sin bloqueo ni parry, con una barra de ira que se llena al pegar y al recibir golpes. [Diseño](docs/superpowers/specs/2026-12-11-ayuntamiento-berserker-design.md) y [sus mejoras](docs/superpowers/specs/2026-12-12-berserker-mejoras-design.md).
- **Caelan es el personaje de prueba de todas las clases.** Thaleon será el Guerrero cuando las clases funcionen. Motivo: ahorrar tiempo de arte.


## D39 — terminar el Guerrero y mejoras con huecos y rangos

Fecha: 13 de diciembre de 2026. Estado: vigente. Primera tanda hecha y jugada por el usuario. [Diseño](docs/superpowers/specs/2026-12-13-mejoras-huecos-rangos-design.md).

**Problema.** Siempre salían las mismas sinergias, así que las expediciones con la misma arma y especialización se parecían demasiado.

**Decisiones del usuario.**

- Terminar el Guerrero antes de empezar otra clase, con al menos 30 mejoras propias por especialización.
- El número de mejoras es limitado. Con los huecos llenos, subir de nivel mejora las que ya se llevan. Se pueden cambiar las cartas y habrá un altar para quitarse mejoras.
- Unos 10 pisos en una sola expedición, algunos cerrados por la historia o por un jefe.
- La dificultad final viene de los propios enemigos, no de subir sus números. Cada jefe da +3 de vida máxima.
- Añadir mejoras defensivas, porque casi todas eran ofensivas. Las cuatro primeras son Corteza, Piel curtida, Trago firme y Segundo latido, que con rango 3 se recarga cada tres pisos.
- Repetir el bosque como pisos falsos, solo para probar. No irá en el diseño final.

**Correcciones tras jugarlo, para todo el juego.**

- Congelar dura 2 s en vez de 1. La espera para volver a congelar sube de 3 a 4 s, para que nadie quede congelado sin parar.
- Con Brasa viajera la explosión llega a 100 en vez de 64 (150 con rango 3) y renueva la quemadura de quien ya arde. La llama se dibuja siempre del tamaño de antes, aunque el alcance sea mayor: con rango 3 tapaba la pantalla. Esa renovación no da explosiones nuevas; si no, dos enemigos juntos se quemarían entre sí sin fin.
- Los disparos de los escupidores atraviesan a sus aliados, también al escarabajo. Chocar era más molesto que útil. Los que desvía Caelan sí golpean.

**Cambios al programarlo.** El rango 3 de Escudo de ascuas y Pulso de ascuas quema enemigos en vez de prender la hierba, que solo existe en una sala por piso. El de Corte de vendaval lanza una ráfaga el doble de ancha en vez de dos.

**Comprobación.** Pasan las 13 suites automáticas, con una nueva para esto (`test_huecos.gd`). Las cuatro correcciones están sin probar jugando.

**Altar del olvido (programado el 13 de diciembre de 2026; jugado, confirmado el 23 de diciembre).** Está en la Entrada de los pisos 2, 4, 6 y 8 del bosque de prueba y se usa fuera de combate, una vez por altar. Las cartas nuevas no cambian al mirar varias mejoras antes de decidir, para que no sirva de cambio de cartas gratis. Salir sin elegir no lo gasta. De paso, el altar del Umbral tiene ya su pieza en la vista 3D: antes solo se veía el rótulo.

**Campaña (programado el 13 de diciembre de 2026; jugado, confirmado el 23 de diciembre).** Las expediciones nuevas del Guardián salen con huecos y rangos.

- El guardado recoge rangos, cambios de cartas gastados, oferta pendiente, altar usado, Segundo latido gastado y vida extra. Si no se puede guardar, la elección se deshace.
- Las expediciones ya empezadas terminan con sus ofertas de antes.
- El nivel del guardián, sus 3 de vida y su cambio de cartas llegan al subir a las Laderas, que cuentan como piso 2. Quien extrae en el Umbral no los necesita.
- En las Laderas los niveles llegan con 1 y 3 cristales, porque solo hay cuatro enemigos antes del Carnero. El altar del olvido está en el Mirador.
- Los enemigos de la campaña no se endurecen por piso: eso es solo del bosque de prueba.
- La prueba de hielo, que fija las dos primeras mejoras, no se aplica al Guardián. Queda para la primera expedición con otra especialización.
- **Límite actual:** las Laderas siguen apartadas de las expediciones normales. El usuario lo confirmó el 13 de diciembre: primero se termina de arreglar el primer piso. Sin ellas hay tres niveles para cuatro huecos, así que no se llega a subir rangos ni al altar. Antes se podían tener hasta cinco mejoras. El usuario prefiere dejarlo en tres por ahora y seguir puliendo al Guerrero.

**Problema señalado por el usuario (13 de diciembre).** Casi todas las mejoras van de la especialización (Espacio) y muy pocas del arma. Con el Guardián, la espada solo tiene una carta de nivel propia, la lanza dos y el mazo cuatro, frente a ocho de la especialización. Además, dos de cada tres cartas salían siempre de la especialización.

**Segunda tanda de mejoras de las armas (aprobada y programada el 13 de diciembre de 2026 y dada por buena por el usuario).** [Tablas](docs/superpowers/specs/2026-12-13-mejoras-huecos-rangos-design.md#mejoras-de-las-armas-segunda-tanda).

- Once mejoras con tres rangos: cinco de espada, cuatro de lanza y dos de mazo. Ninguna usa Espacio. No cuentan para las 30 propias de cada especialización.
- **Las cartas son al azar de verdad**, por decisión del usuario: pueden salir tres del arma, dos del arma y una de otro grupo, o cualquier otra mezcla. Cada carta sortea primero su grupo (especialización, arma o generales) con la misma probabilidad. Si se sorteara entre todas las mejoras juntas, las del arma volverían a quedar tapadas cuando la especialización llegue a 30. El altar del olvido usa el mismo sorteo.
- El Guerrero base, Contraataque y Berserker las reciben entre sus genéricas, a rango 1, hasta que pasen al sistema de huecos. Las expediciones ya empezadas no las reciben.
- Límites puestos al programarlo: Lastre frena como mucho a la mitad, y a élites y jefes la mitad de eso; su rango 3 no les impide saltar. Tampoco los aturden Doble tajo 3 ni Puntas hondas 3.
- A vigilar al jugar: Cadena viva con Paso de esgrima, y Lastre 3, que deja sin salto a un saltador mientras conserve seis puntas.
- El usuario las dio por buenas el 13 de diciembre de 2026.

**Estamina (13 de diciembre de 2026).** Al jugar, el usuario vio que la estamina estorbaba al ritmo: un combo de tres ligeros de espada duraba 1 s y pedía 2,6 s de espera para repetirlo.

- **Probado y descartado: ligeros sin coste.** Con su daño de siempre quitaban el sentido a los demás ataques. Con la mitad de daño, poción, maná e ira tampoco gustó: el usuario ve más fácil equilibrar el juego si el ataque básico gasta estamina. Los ligeros vuelven a costar 25 y a pegar como antes.
- **A prueba: la estamina vuelve un 50 % más rápido**, 45 por segundo en combate (antes 30) y 90 fuera (antes 60). Repetir ese combo pide ahora 1,8 s. Se prefirió a bajar el coste del ligero, porque así ligeros, pesados y defensa guardan la misma proporción. Es un solo número, `STAMINA_RECOVERY` en `combat_state.gd`.
- **La réplica tras un parry hace 20 con cualquier arma** (antes 12 con espada, 8 con lanza y 16 con mazo). El usuario pidió que quite al menos un tercio de la vida de un slime, como premio por parar bien; el más duro tiene 58.
- A vigilar: que el Berserker, que ya recuperaba un 40 % más rápido, no se quede sin límite.
- El usuario comprobó que el Guardián podía bloquear sin parar. Para compensarlo, la guardia rota (bloquear un golpe sin estamina suficiente) pasa de 0,62 s a **1,2 s** para todas las clases. Durante ese tiempo tampoco se recupera estamina. Es `GUARD_BREAK_TIME` en `combat_state.gd`.
- **Mazo largo a dos manos (18 de diciembre de 2026).** El usuario quería desde el principio un mazo largo a dos manos, con sensación de «mayor poderío y pesadez». Eligió, de tres enfoques, el mazazo vertical con barrido bajo de vuelta y pesado desde arriba, con más pausa al conectar y sacudida. Se descartaron conservar los gestos de la espada (no cambiaba la sensación) y un solo golpe sin combo (rompía Inercia, Mazo y parada y Choque). Hecho. Al jugarlo, el usuario vio que los ligeros interrumpían siempre al enemigo: se quitó el aturdimiento de 0,25 s del mazazo (21 de diciembre), y cortar ataques queda para el pesado. [Diseño](docs/superpowers/specs/2026-12-18-mazo-dos-manos-design.md).
- **Rangos de Contraataque y Berserker (18 de diciembre de 2026).** El usuario aprobó los rangos 2 y 3 de las diez mejoras de Contraataque y las cuatro del Berserker. Las tablas están en el diseño, en «Etapa 2». Programados el 21 de diciembre, con Contraataque y Berserker ya en huecos y rangos; los ajustes hechos al programarlos están en el [diseño](docs/superpowers/specs/2026-12-13-mejoras-huecos-rangos-design.md#etapa-2-rangos-de-contraataque-y-berserker). Jugados (confirmado el 23 de diciembre).

**Pendiente.** Jugar el altar y la campaña, y las otras dos especializaciones. Vigilar la pareja de escarabajo y escupidor, que ya no se tapan los disparos.

- **Primera tanda nueva del Berserker (22 de diciembre de 2026).** Aprobada y programada: seis mejoras (tres defensivas) y tres sinergias. Las defensivas roban vida, lo que sustituye al «ninguna cura» del 12 de diciembre; Mordisco y Acorralado tienen un tope de 8 PV por sala. [Diseño](docs/superpowers/specs/2026-12-22-berserker-tanda-1-design.md).
- **Ira del pesado del mazo (22 de diciembre de 2026).** El usuario notó que daba poca ira para lo lento que es. Pasa de 15 a 20 sin cargar y 35 a carga completa. Las demás armas siguen en 15. A prueba.
- **Segunda tanda del Berserker (23 de diciembre de 2026).** Aprobada tras tres correcciones: fuera «Pagar con ira» (no gustó), «Rematar» y «Desquite» (se parecían a mejoras que ya existen). Presencia es defensiva sin curar. [Diseño](docs/superpowers/specs/2026-12-23-berserker-tanda-2-design.md).
- **Tercera tanda del Berserker (23 de diciembre de 2026).** Aprobada tras cambiar dos: fuera «Testarudez» (no gustó) y «Embalado» (premiaba lo que ya se hace). [Diseño](docs/superpowers/specs/2026-12-23-berserker-tanda-3-design.md).
- **Cuarta tanda del Berserker y nota de sinergia (23 de diciembre de 2026).** Con ella el Berserker queda completo. Desbordamiento es un pulso que lleva los elementos que tengas, a propuesta del usuario; un popup junto a la carta explica la sinergia cuando ya tienes la pareja, también a propuesta suya (24 de diciembre). El 26 de diciembre, a petición suya, se repasaron las 23 sinergias y el popup pasó a cubrir también las combinaciones de elementos y lo que pone el arma. [Diseño](docs/superpowers/specs/2026-12-23-berserker-tanda-4-design.md).
- **Sinergias al final (26 de diciembre de 2026).** A petición del usuario, las sinergias del Guerrero se diseñan al terminar de diseñar todas sus mejoras. Las tandas de Contraataque y Guardián van solo con mejoras.
- **Un parry detiene toda su ventana (26 de diciembre de 2026).** A petición del usuario, lo que iba a ser el rango 3 de Ojo atento es la base del Contraataque: un parry acertado sigue parando los golpes que caigan en el resto de la ventana. Lo que gana el jugador (estamina, maná, racha) se cuenta una vez por parry.
- **Segunda tanda del Contraataque (26 de diciembre de 2026).** Aprobada tras cambiar «Paciencia» (no gustó) por «Golpe a tiempo» y el rango 3 de Anticipación dos veces. «Señuelo de tinta» gustó y queda para la tercera tanda. [Diseño](docs/superpowers/specs/2026-12-26-contraataque-tanda-2-design.md).
