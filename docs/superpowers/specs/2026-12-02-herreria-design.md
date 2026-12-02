# Herrería, armas del Guerrero y especialización Guardián

Diseño acordado el 2 de diciembre de 2026. Rama de trabajo: `prueba/estilo-25d`.

## Por qué

El mineral ya se recoge en las Laderas y se guarda en el almacén (`bank_ore`), pero no sirve para nada. La herrería le da uso y es la segunda construcción del pueblo, después de la botica. El usuario quiere **una mezcla de progresión y elección**:

- **Progresión:** las armas especiales de cada clase se desbloquean y se mejoran con lo que se trae de las expediciones.
- **Elección:** antes de salir eliges arma y añadidos, y con eso decides cómo vas a pelear.

Las armas tienen que **cambiar cómo se juega**, no solo los números. Se diseñan pensando en las especializaciones de la clase.

## Objetivos

- Dos especializaciones del Guerrero que se distingan por cómo se defiende Caelan: **Guardián** aguanta y **Contraataque** responde.
- Tres armas del Guerrero, cada una con su forma de jugar y una respuesta propia en cada especialización: seis combinaciones.
- La herrería en el pueblo: desbloquear armas, templarlas para ganar huecos y fabricar añadidos para esos huecos.
- Esencias elementales que salen de cómo juegas y alimentan los añadidos elementales.
- Efectos elementales visibles en la vista 3D. Hoy no se ve ninguno, y sin ellos los añadidos elementales serían invisibles.

## Fuera de alcance

- Armas de Asesino y Mago. Llegarán con esas clases, pero la herrería guarda las armas **por clase** desde el principio para poder añadirlas.
- La tierra como elemento de añadido, hasta que el sistema elemental le dé un papel.
- El balance fino. Todas las cifras de este documento son valores de prueba que se ajustarán jugando.

## Lo que no debe pasar

- **Que el poder se dispare.** Los huecos son pocos, los añadidos se intercambian sin acumularse y el temple solo abre huecos, no da daño. Es la regla del roadmap: las mejoras permanentes dan variedad y preparación, y el poder queda acotado.
- **Que un arma sea solo «la misma con otros números».** Si un arma no cambia cómo se juega, no está terminada.
- **Que Guardián y Contraataque se confundan.** Guardián nunca exige precisión de tiempo, y Contraataque nunca es un bloqueo sin riesgo.

## Especializaciones del Guerrero

Se eligen en el pueblo antes de salir. Sustituyen al interruptor actual «Contraataque · prueba» (`counter_toggle` en `campaign.gd`, `counter_style` en `arena.gd`).

**Guardián** sustituye al bloqueo frontal actual, que desaparece. Hoy ese bloqueo deja pasar el 40 % del daño (`BLOCK_DAMAGE_RATIO` en `combat_state.gd`) y solo protege por delante.

- Mientras se mantiene el bloqueo, para **todo el daño en 360°, también el elemental**.
- Cada golpe parado cuesta estamina, en la cantidad que marque el arma.
- Al quedarse sin estamina se rompe la guardia (`guard_break`, «Sin guardia»), como ahora.
- Mientras bloquea, Caelan se mueve despacio.

**Contraataque** es el parry actual en 360°: hay que acertar el momento y se responde al instante. Por defecto no detiene el daño elemental, como ya está acordado en el roadmap.

## Armas del Guerrero

| Arma | Cómo se juega | Con Guardián | Con Contraataque |
|---|---|---|---|
| **Espada y escudo** (inicial) | Dos ligeros y, si ambos aciertan, un tercer ligero de remate. Es la única que **cancela** un ataque para bloquear o hacer parry. Hace el menor daño por golpe, pero golpea más veces y es la que más aplica el elemento del arma. | Coste **bajo** por golpe parado. Cada golpe parado es una **carga**, hasta 3. El remate las descarga: cada carga es un golpe extra rápido que también aplica el elemento. | La réplica asistida actual: tras el parry, un ligero responde. |
| **Mazo** | Lento y amplio. Los ligeros rompen la guardia y el pesado golpea el suelo con una onda corta que aturde, emparentada con el pulso de tierra. Gasta más estamina. Sin cancelación. | Coste **alto** por golpe parado. Cada bloqueo **empuja** y aleja al enemigo. | Tras el parry, el pesado sale mucho más rápido y aturde el doble. |
| **Lanza** | Alcance largo: tres estocadas en línea, y un pesado que barre en círculo para cuando te rodean. Torpe cuerpo a cuerpo. Sin cancelación. | Coste **medio**. Mientras se bloquea, la punta **frena** al enemigo que embiste antes de que llegue. | Tras el parry, una estocada que **atraviesa** a todos los enemigos en línea. |

### Arte

- **La espada no está pintada en el sprite de Caelan.** Se dibuja aparte, como una cinta 3D construida a partir del punto de agarre de cada fotograma (`caelan_simple_grips.gd`) y de una longitud (`vista_3d.gd`, sección «Espada y estela»). Por eso cambiar la forma, la longitud o el color del arma cuesta poco.
- **Escudo:** un recortable aparte, colocado en la otra mano según la dirección en que mira Caelan. No obliga a rehacer sus poses.
- **Mazo:** reutiliza las poses del pesado con otro ritmo.
- **Lanza:** necesita poses nuevas de estocada, generadas con `tools/animate_caelan_simple.py`. Es la pieza más cara del lote.

## La herrería

**Construcción**
- Ocupa la casa en ruinas que queda libre en el pueblo: `HOUSES.patio` en `pueblo.gd`, que hoy no tiene función.
- Coste de prueba: 5 de madera.
- Usa la misma cinemática de obra que la botica (`rebuild_botica` y `obra_terminada`).
- Al acercarse aparece «E · Herrería» en el hueco fijo de carteles del pueblo.

**Desbloquear armas**
- La espada y escudo se tiene desde el principio.
- El mazo y la lanza cuestan **3 de mineral** cada uno, un valor de prueba.
- El mineral solo sale de las Laderas, así que es la razón para subir al segundo piso.

**Temple: la progresión permanente**
- Cada arma empieza con **1 hueco** de añadido.
- Templar con mineral abre un 2.º hueco y luego un 3.º. Costes de prueba: 2 y 4 de mineral.
- El temple solo abre huecos; no sube números.

**Añadidos: la elección**
- Se fabrican una vez y quedan para siempre.
- Se ponen y quitan de los huecos libremente en la herrería, sin coste.
- Un mismo añadido puede estar puesto en varias armas a la vez.
- Primer catálogo, con costes de prueba:
  - **Fuego, Agua, Viento.** El arma aplica ese elemento en sus golpes. Cuestan esencia de su elemento, por ejemplo 3.
  - **Filo** (más daño por golpe), **Aguante** (menos estamina por ataque) y **Savia** (más maná por golpe). Cuestan madera y mineral.
- **Un arma con un añadido elemental cuenta como fuente de ese elemento** para la regla de ofertas que ya existe: una oferta elemental solo aparece si la configuración puede hacer ese daño. Así se sale del pueblo con un plan y la expedición lo amplía.

**Antes de salir**
- Se eligen especialización, arma y kit de la botica.
- La expedición guarda con qué salió, igual que hoy guarda el kit de pociones, y lo conserva al reanudar.

### Así se ve la herrería

```
┌ Herrería ─────────────────────────────┐
│ [Espada y escudo] [Mazo] [Lanza 🔒 3⛏] │
│ Espada y escudo · Temple 2             │
│  Hueco 1: Fuego    Hueco 2: Aguante    │
│  Hueco 3: 🔒 templar · 4⛏              │
│ Añadidos: Fuego · Agua · Filo · ...    │
└───────────────────────────────────────┘
```

El menú sigue el estilo de la botica: un panel de tinta sobre la maqueta, con el HUD oculto mientras está abierto.

## Mejoras de expedición con las armas nuevas

Las mejoras de expedición (`run_upgrade.gd`) se pensaron para la espada y el bloqueo frontal. Se reparten en dos grupos, como decidió el usuario.

**Genéricas, para cualquier arma.** Se redactan sin depender del combo:
- Filo ligero, Peso contundente, Paso ágil, Pulso eficiente, Segundo aliento, Cazador de savia y Eco de savia («el siguiente ligero»).
- Las elementales: Pulso de ascuas, Brasa viajera, Pulso de marea y Corte de vendaval.
- Las de Contraataque que parten del parry: Contraataque de brasas, Paso de costado y Pulso desde el rival.
- Guardia firme y Bloqueo resonante pasan a funcionar con el bloqueo del Guardián.
- El Pacto de represalia cambia «tras un bloqueo frontal» por «tras bloquear con Guardián».

**Propias de la espada y escudo**, porque dependen de su combo y de que pueda cancelar:
- Corte de ruptura y Corte y parada.
- Impulso: al acertar el segundo ligero, el pesado cuesta menos.

**Ofertas filtradas por arma.** Las ofertas solo muestran mejoras compatibles con el arma equipada, igual que ya se filtran por elemento. El mazo y la lanza traerán 2 o 3 mejoras propias cada uno; se diseñan en sus propios pasos.

**Expediciones ya empezadas.** Una expedición guardada que ya tenga una mejora de espada la conserva, porque esa expedición sale con espada y escudo.

## Esencias

- Hay **una esencia por elemento: fuego, agua y viento**.
- Cada enemigo suelta la esencia del estado en el que muere:
  - quemado (`burns`): fuego;
  - mojado (`wet_enemies`): agua;
  - derrotado por el vendaval: viento.
- Si muere en varios estados a la vez, suelta la de cada uno.
- Viajan en la mochila **en riesgo**, igual que la madera:
  - si se extrae o se gana, van al almacén;
  - si Caelan cae, se pierden.
- La mochila del HUD las muestra junto a la madera y el mineral (`_compact_hud_state`, `materials`).
- Al volver al pueblo vuelan al almacén como la madera (`_madera_al_almacen`).

## Efectos elementales en 3D (requisito previo)

Hoy la vista 3D no dibuja ningún estado elemental; solo existían en el dibujo 2D, que ya se ha quitado. El estado sigue en `arena.gd` y lo actualiza la lógica de combate:

- `burns`
- `wet_enemies`
- `chilled_enemies`
- `gale_flash`
- `lightning_arcs`
- `fire_grass`
- `grass_fires`
- `fire_blasts`
- `splash_time`
- `player_wet_time`
- `sap_haste`

Hay que dibujarlos en `vista_3d.gd` con el estilo D35: tinta, acuarela y papel. Cada estado tiene que leerse de un vistazo y la quemadura de un enemigo tiene que distinguirse del fuego en el suelo. La hierba ardiendo ya se pinta en la textura de suelo (`_draw_fire_trial`).

## Orden de trabajo

**Orden revisado** (decidido por el usuario el 2 de diciembre, tras hacer los pasos 1 y 2):

- El Guardián no sustituye al bloqueo frontal: hay tres estilos (base, Contraataque, Guardián) y los guardados antiguos salen como base.
- Los elementos de las expediciones llegan al azar; el añadido elemental del arma es la forma segura de llevar uno.
- Siguiente: el [combo de la espada](2026-12-02-combo-espada-design.md) (remate y pesado en dos tiempos). Después, la herrería con **un hueco** y solo los añadidos **Fuego, Agua y Viento**, pagados con **esencias** desde el principio. Fuego: carga de quemadura en el remate y en el segundo pesado. Agua: todo golpe moja. Viento: el segundo ligero lanza el Corte de vendaval y cuenta como tenerlo. Cada añadido, 3 esencias; la casa, 5 de madera.
- Más tarde: temple, Filo, Aguante y Savia, y las armas nuevas.

Orden original:

Cada paso tiene su propio plan, se juega y se valida antes de empezar el siguiente.

1. Efectos elementales en 3D.
2. Guardián, que sustituye al bloqueo frontal.
3. Herrería: la casa, la obra, el menú y la elección de arma. Incluye la espada y escudo completa: remate, cancelación, cargas en guardia y escudo dibujado.
4. Mazo.
5. Esencias, temple y añadidos, incluida la regla de ofertas condicionadas por el elemento del arma.
6. Lanza, que necesita poses nuevas.

## Restricciones

- Godot 4.7.2. La vista 3D (`vista_3d.gd`, `pueblo_3d.gd`) representa las reglas de `arena.gd`, que siguen siendo 2D.
- Los guardados antiguos tienen que seguir cargando. Un guardado sin arma ni especialización sale con espada y escudo y Guardián, porque el bloqueo frontal desaparece.
- Las cifras de este documento son de prueba y se ajustan jugando.
- Los 10 tests existentes deben seguir pasando, y cada paso añade sus propias pruebas de reglas.

## Decisiones menores (propuestas, el usuario puede cambiarlas)

- **Cambiar de configuración:** la especialización y el arma se eligen libremente antes de cada expedición y no cambian durante ella.
- **Requisitos de la herrería:** técnicamente es independiente de la botica. Por la historia, la botica se construye primero, pero ese orden se resuelve en la narrativa, fuera de este diseño.
- **Cargas en guardia:** se mantienen mientras Caelan siga en la misma sala y se pierden al cambiar de sala (decidido por el usuario).
- **Esencia de viento:** la suelta el enemigo que muere por el daño de Corte de vendaval o del vendaval que provoca.
- **Guardián y proyectiles:** «todo el daño» incluye los escupitajos y las piedras del carnero.
- **Movimiento al bloquear con Guardián:** 45 % de la velocidad normal, como valor de prueba.

## Lo que decide quien lo construya

- La forma visual de cada efecto elemental, dentro del estilo D35.
- Las cifras exactas de daño, estamina, tiempos y alcances de cada arma.
- Cómo guardar armas, temple, añadidos y esencias en `expedition_store.gd`, por clase y con validación como el resto del estado.
- El aspecto del escudo, el mazo y la lanza.
