# Soulwake — Expediciones en tiempo real 0.6.0-dev

Proyecto editable para **Godot 4.7.2**, GDScript y renderizador Compatibility.

## Primera expedición en tiempo real

Abre `project.godot` en Godot y pulsa **F5**. Puedes salir desde el botón del pueblo o acercarte al cartel y pulsar **E**.

**Vista diorama 3D (prueba, D34).** Las expediciones se ven en 3D: escenario 3D con Caelan y los enemigos en pixel art. Pulsa **F3** para cambiar entre la vista 3D y la 2D; las reglas son las mismas. La cámara 3D sigue a Caelan; los avisos, salidas y textos son los mismos del 2D. El ratón apunta sobre el suelo 3D. Detalles en [ESTUDIO-COMBATE-3D.md](../ESTUDIO-COMBATE-3D.md).

En el pueblo, abre la **Botica de campaña** desde su botón o acercándote al edificio. Reconstruirla cuesta **3 maderas del almacén** y habilita dos kits para la próxima salida. La poción **concentrada** tiene dos cargas que curan un **35 % de la vida máxima** cada una y la **fraccionada**, tres cargas del **20 %**. La curación se redondea al PV más cercano. Las cargas se recuperan acertando golpes, hasta el máximo del kit. La elección se conserva entre salidas y al reanudar. Las expediciones iniciadas antes de la Botica conservan el kit concentrado y las cargas que tenían.

1. Vence al primer grupo de slimes para llevar **1 madera en riesgo** y elegir una mejora temporal. En una expedición nueva son tres y sus posiciones varían por semilla. Puedes rodear el tronco de la Entrada o romperlo con un golpe pesado.
2. Toma el cartel **«Seguir por el Sendero»** al este de la entrada. Cruza el **Claro**, la **Arboleda**, el **Paso del tronco caído** y el **Claro de los mojones**. Entonces elige **Ribera** o **Linde** desde sus carteles. Espera a estar fuera de combate para avanzar o extraer. La estamina se recupera a 90 puntos por segundo fuera de combate y a 45 durante el combate. Las expediciones guardadas recuperan sus planos y encuentros originales.
3. Busca el campamento en el **Claro de raíces** si necesitas curación o una pista. En el **Claro de los mojones**, un pulso dirigido al mojón abre un nicho de savia.
4. En **Ribera**, busca la fuente tras cruzar el río por el puente, el vado o el rodeo. Si aparece vigilada, vence al slime para usarla. En **Linde**, despeja el claro rocoso o la garganta para obtener la recompensa. Sigue al **Umbral del guardián** o busca el cartel de las **Ruinas del sendero**. Usa **E** en los carteles cuando estés fuera de combate.
5. En las expediciones nuevas, despejar el **Umbral del guardián** añade una madera a la mochila y abre la subida a las **Laderas de la Gran Montaña**. Puedes extraer en el Umbral o seguir con la vida, las pociones, las mejoras, el pacto y la madera que llevas. Las salidas guardadas antes de esta versión conservan su final original.
6. En las Laderas puedes extraer al este cuando estés fuera de combate. Vencer al Centinela de pizarra y a los escupidores añade una madera más. Consulta el resultado y el almacén al regresar. Una caída o el abandono desde pausa pierde la madera transportada.

En expediciones nuevas, acércate a los cristales verdes que dejan los enemigos para recoger experiencia. El HUD muestra el nivel y el siguiente umbral. Al subir, elige una de dos mejoras temporales. Con el **Guardián** son tres cartas al azar de la especialización, del arma o generales, hasta cuatro huecos y tres rangos por mejora, y puedes cambiar las cartas dos veces por expedición. Puedes reanudar con la elección pendiente y recuperar las mejoras que ya elegiste durante esa expedición.

**Contraataque.** Elígelo en el Ayuntamiento antes de iniciar una expedición. Pulsa **Espacio** o **LB** justo antes del impacto. El parry cubre todas las direcciones, apuntes donde apuntes. Cada intento cuesta 12 de estamina y la ventana dura 220 ms. Al acertar aparece «¡PARRY!» y puedes volver a parar inmediatamente. Si fallas, debes esperar 300 ms para volver a intentarlo. Anula el daño y aturde a un atacante cuerpo a cuerpo durante 840 ms. El ligero que des justo después es una réplica y hace 20 de daño. Si paras el golpe del Centinela, su flanco queda expuesto durante 1,33 s. Los proyectiles se desvían y los embates del Guardián y del Carnero dejan una apertura de 532 ms. El salto del Guardián y las piedras del Carnero se esquivan moviéndote. Las ofertas de nivel pueden incluir Corte y parada, Paso de costado y Pulso desde el rival.

**Prueba elemental del Sendero.** Inicia una expedición nueva con Contraataque y elige **Contraataque de brasas** al llegar al primer nivel. Tras acertar un parry, pulsa el pesado antes de que se cierre la ventana de respuesta. El golpe aplica una carga de quemadura al enemigo y puede prender hierba a su alcance. Tres cargas causan una explosión que alcanza a enemigos cercanos. Las cargas se mantienen. Cada enemigo puede volver a explotar tras 2 segundos si sigue con tres cargas. Aplicar quemadura refresca su duración de 3 segundos. La hierba arde durante unos segundos, puede prender la hierba vecina y quema también a Caelan. El charco corta el fuego al borde del agua. Al reanudar se conservan la mejora, la geometría y el daño guardado. Las llamas, las cargas activas y el estado mojado se reinician.

**Primeras builds elementales.** Con Contraataque de brasas, en el segundo nivel elige **Pulso de ascuas** para aplicar una carga más con R a enemigos que ya arden, o **Brasa viajera** para que la explosión llegue más lejos, prenda a los enemigos cercanos y renueve la quemadura de los que ya arden. **Pulso de marea** aparece en el tercer nivel con Contraataque de brasas o en el segundo si saliste sin esa mejora. R moja durante 4 s a los enemigos alcanzados y apaga las llamas del suelo en el arco del pulso. El agua del Sendero también moja a los enemigos. Una gota azul indica el estado mojado. Mientras está activo, reduce 10 puntos porcentuales las resistencias elementales, con un mínimo del 0 %. El escupidor del primer claro pasa de 30 % a 20 % de resistencia al fuego. Esto afecta al daño de las cargas de quemadura y a su explosión. Las expediciones en curso conservan las ofertas de su versión.

**Primera descarga eléctrica.** Empieza una expedición nueva, elige Contraataque de brasas en el primer nivel y Corte de vendaval en el cuarto. El segundo ligero lanza una ráfaga que genera electricidad si alcanza a un enemigo que ya está ardiendo. Pulso de marea permite mojar al grupo antes de provocar la descarga. En esta prueba la descarga puede alcanzar hasta cuatro objetivos por ráfaga. Salta entre enemigos mojados y puede alcanzar a los que estén dentro del charco. El estado mojado conserva el tiempo que le quedaba.

**Prueba de hielo.** En la próxima expedición nueva, la primera mejora de nivel es Pulso de marea y la segunda Corte de vendaval. Moja al enemigo con R y acierta el segundo ligero para congelarlo durante 2 s. El siguiente golpe ligero o pesado sobre ese enemigo inflige un 30 % más de daño y rompe el hielo. Los élites y jefes se ralentizan durante 2 s. El hielo consume Mojado y tiene una espera de 4 s por enemigo tras congelar y de 3 s tras ralentizar. Si el objetivo está ardiendo y mojado, Vendaval da prioridad a la descarga eléctrica. Después de la expedición de prueba se retoman las ofertas normales.

**Bosque de prueba.** Desde el editor, usa uno de los carteles **«Prueba · piso 1, 4 o 7»** del pueblo. Repite el Sendero hasta 10 pisos con el Guardián y las mejoras con huecos y rangos. En la Entrada de los pisos 2, 4, 6 y 8 está el **altar del olvido**: fuera de combate, con E, cambia una mejora por otra con un rango menos, una sola vez. No guarda partida ni da materiales.

**Escupidores.** Sus disparos atraviesan a los demás enemigos. En expediciones nuevas, cada sala que incluía un escupidor tiene dos. Pueden anunciar el siguiente tiro mientras su compañero se recupera. Cuando se hinchan y les brilla la boca, preparan el disparo.

**Brote de savia.** Aparece en algunas Arboledas y en el claro abierto del Paso del tronco caído. Durante el combate, su pulso verde cura a los enemigos cercanos un 20 % de su vida máxima y los acelera un 30 % durante 2,5 segundos. Emite el primer pulso después de 1 segundo y luego cada 4 segundos. Persíguelo hasta que se canse para eliminarlo y detener sus pulsos.

**Prueba del Paso del tronco caído.** En los argumentos de ejecución del proyecto en Godot, añade `-- --sendero-seed=0` para probar el paso estrecho o `-- --sendero-seed=1` para el claro con los enemigos separados. Inicia una expedición nueva y sigue el recorrido normal hasta el Paso. Si reanudas una expedición, se carga el plano que ya tenía guardado.

**Prueba directa de las Laderas.** Al ejecutar desde el editor de Godot, acércate al cartel **«Laderas · prueba»**, cerca del centro del pueblo, y pulsa **E**. Puedes salir por extracción o desde el menú de pausa. La prueba usa el kit seleccionado y deja intactos el almacén y cualquier expedición suspendida.

El **Centinela de pizarra** amortigua a la mitad los ataques frontales con las losas cerradas. Cuando levanta el brazo, el arco marca la dirección del golpe (0,72 s de aviso). Puedes salir del arco, bloquear de frente o interrumpir el aviso con el pulso de **R**. Tanto después del impacto como al interrumpirlo con R, la abertura turquesa indica que puedes hacerle daño completo durante 0,95 s, incluso desde el frente. El Centinela y el escupidor se turnan para anunciar sus ataques.

**Mirador.** Al sureste de las Laderas, usa el cartel **«Subir al mirador»** cuando estés fuera de combate. En la terraza alta, **E** en **«Mirador · buscar alijo»** revela si la madera está en el puesto abandonado o en la terraza inferior. Recoge la madera junto al alijo y abre el atajo del puesto para volver cerca de la extracción. También puedes regresar por donde entraste. Al reanudar se mantienen la ubicación del alijo, la pista, la recogida y el estado del atajo.

- **Mojón y veta.** Junto al puesto, apunta al mojón y pulsa **R** para abrir el nicho. Recoge **1 mineral** con **E** junto a la veta. Se guarda en el almacén al extraer y se pierde si caes o abandonas.
- **Derrumbe.** En el sendero de entrada al mirador, el polvo delimita la caída de piedras. Espera a que despeje el paso o bordéalo.
- **Vigía del risco.** En las expediciones nuevas y en la prueba directa, huye más rápido que Caelan. Luego se detiene para apuntar y disparar. Puedes alcanzarlo mientras apunta o durante los 0,78 s que tarda en volver a correr. Conserva sus 36 PV.
- **Carnero del risco.** En las expediciones nuevas y en la prueba directa, sigue el cartel **«Arena del Carnero»** al este del mirador. Puedes usar el atajo a la extracción antes de entrar. La embestida tiene un carril fijo y chocar con una pared deja al Carnero aturdido. Su pisotón anuncia tres caídas de piedras con polvo. Vencerlo termina la expedición y asegura los materiales de la mochila, con **1 mineral adicional**.

En el sendero, usa **WASD** para moverte, **ratón** para apuntar, **clic izquierdo** para ligero, **clic derecho o F** para pesado, **Espacio** para bloquear, **Q** para beber y **R** para el pulso. El pulso cuesta 25 de maná y alcanza 120 px. Con mando, usa los sticks para moverte y apuntar, X/Y para atacar, LB para bloquear, B para beber, RB para el pulso, A para extraer y Start para la pausa. La navegación del pueblo se prueba con teclado y ratón.

La campaña utiliza `user://soulwake_realtime_slot_v1.json`. Al volver a abrir el juego, **Continuar expedición** restaura el último punto seguro, la vida, la estamina, el maná, las pociones, el botín, el tronco y la vida de los enemigos. Si aceptaste el pacto del altar, conserva también el pacto y la represalia pendiente. Provisionalmente, los enemigos vivos vuelven a sus puestos y reinician su alerta y animación.

El primer combate ofrece **dos de estas cuatro mejoras**, elegidas por la semilla de la expedición.

- **Bloqueo resonante.** Recuperas 8 de maná al bloquear un impacto sin romper la guardia.
- **Corte de ruptura.** El segundo ligero puede interrumpir un salto anunciado y aturdir al slime durante 0,35 s.
- **Impulso.** Acertar el segundo ligero hace que tu próximo pesado cueste 35 de estamina en vez de 50.
- **Eco de savia.** Si el pulso alcanza a un enemigo, tu siguiente ligero inflige un 50 % más de daño. Lanzar ese ligero gasta el Eco aunque falle.

Impulso y Eco de savia pueden guardar una carga cada uno cuando están equipados. Al reanudar se conservan las dos opciones, la elección y cualquier carga pendiente. Las expediciones creadas antes de este cambio conservan las dos opciones originales. La mejora termina al volver al pueblo.

En las expediciones nuevas, las **Ruinas del sendero** están señaladas al este de la Ribera y de la Linde. Puedes tomar el atajo directo al Umbral o entrar a las Ruinas y enfrentarte a un saltador y un escupidor entre dos coberturas de piedra. Tras vencerlos, elige una **segunda mejora** entre dos que te faltan y avanza al Umbral. Las dos mejoras funcionan a la vez y al reanudar conservas ambas, cada carga pendiente y las bajas del encuentro.

- **Ribera.** Desde el cartel del norte puedes seguir hasta la fuente de savia. Fuera de combate, pulsa **E** junto a ella y elige recuperar hasta **12 PV** o **30 de maná**. La fuente se agota al usarla.
- **Linde.** El cartel del sur anuncia el encuentro. El **paso estrecho** tiene un saltador y el **claro abierto** tiene un escupidor. En el **claro disputado** los dos slimes combaten juntos y escalonan los avisos de sus ataques. En ambos claros hay una roca que bloquea proyectiles. El escupidor se hincha durante los 0,55 s de preparación y le brilla la boca al fijar la dirección. Puedes esquivar, bloquear de frente o interrumpirlo con el pulso o el pesado. Completar el encuentro concede **Pulso de savia**, que baja el coste de R de **25 a 20** de maná. Recoges **1 madera en riesgo** en un encuentro individual o **2 maderas** al derrotar a los dos slimes del claro disputado. Puedes asegurar la madera extra antes del jefe.

Los dos desvíos son excluyentes por expedición. Al reanudar se conserva el camino elegido, el uso de la fuente y la recompensa de la Linde. Las expediciones iniciadas en el mapa continuo conservan su recorrido original.

Al salir del pueblo, la expedición asigna una de dos variantes de la Ribera (**puente** o **rodeo rocoso**) y una de tres variantes de la Linde (**claro abierto**, **paso estrecho** o **claro disputado**). El primer encuentro, la extracción y el guardián conservan sus posiciones. Puedes asegurar hasta seis maderas al limpiar el claro disputado, vencer al guardián, superar el encuentro de las Laderas, recoger el alijo del mirador y extraer.

La semilla y la variante se guardan al iniciar la expedición, antes de llegar a los carteles. La Linde tiene como máximo dos pasos estrechos consecutivos. Cada cambio de mapa guarda la zona de llegada. Al reanudar conservas las variantes, la zona activa, el último punto seguro, las bajas y las recompensas obtenidas.

En el **Umbral del guardián**, puedes abrir el **altar de sacrificio** con **E** o **A** fuera de combate. El **Pacto de represalia** reduce la vida máxima un 20 % (de 38 a 30 PV) y limita la vida actual a ese nuevo máximo. Las pociones se calculan sobre 30 PV mientras dure el pacto. Un bloqueo frontal sin ruptura carga el siguiente pesado con un 30 % más de daño. Solo puedes guardar una carga y el pesado la consume aunque falle. Puedes seguir sin pacto o extraer. El pacto termina al volver al pueblo.

El **slime guardián** alterna un embate y un salto fuerte. El embate avisa con un corredor recto durante 0,48 s. Puedes salir de lado o cubrirte de frente. Consume 28 de estamina al bloquearlo. El salto fuerte tiene un aviso circular de 1,4 s y fija su destino durante los últimos 0,42 s. Puedes salir del círculo o interrumpirlo antes de que despegue con el pesado, el pulso o el segundo ligero si elegiste Corte de ruptura.

Las pruebas de campaña cubren salida, reanudación, extracción, victoria, derrota y reintento de guardado. Las compilaciones de Windows y web de la carpeta `compilaciones/` corresponden al piloto por turnos, ya retirado del proyecto.

### Animaciones de Caelan

En `realtime/Caelan.tscn`, selecciona **AnimatedSprite2D > Sprite Frames** para revisar las poses de cuerpo entero. Las secuencias incluyen arranque, frenado, giro, carrera frontal y de espalda, retroceso y paso lateral, ambos ligeros, pesado, bloqueo fijo y en movimiento, ruptura, poción, pulso, daño y caída. `caelan_sprite.gd` vincula los fotogramas a los tiempos de cada acción y `caelan_grips.gd` marca el agarre de la espada. Las ocho secuencias de reposo y carrera usan la misma hoja de cuerpo entero que las acciones. Los nombres run_front y run_back corresponden a las secuencias que se ven al jugar.

## Piloto por turnos y versión 0.2 (retirados)

El piloto por turnos (0.3–0.5) y la versión incremental 0.2 se retiraron del proyecto (D36). Sus compilaciones, donde se conserven, están en `../compilaciones/expediciones-0.5/` (carpeta fuera de git), y su código está en el historial de git, hasta el commit `7579a61`. El guardado de la campaña en tiempo real, que antes se apoyaba en el del piloto, vive entero en `realtime/expedition_store.gd`.
