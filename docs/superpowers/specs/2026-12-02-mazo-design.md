# Mazo: la segunda arma del Guerrero

Diseño acordado el 2 de diciembre de 2026. Rama de trabajo: `feat/mazo`. Parte del [diseño de la herrería](2026-12-02-herreria-design.md), que ya fijaba el carácter del mazo; aquí se concreta y se corrige con lo decidido después.

## Por qué

El mazo no resuelve una situación concreta: es **otra forma de jugar** para quien la prefiera. Más lento y más fuerte, abre otras estrategias, sobre todo **controlar una zona** en vez de entrar y salir. La espada gana golpeando muchas veces y con precisión; el mazo gana **colocándose y moviendo a los enemigos** a donde le conviene.

## Objetivos

- Dos ligeros que **empujan** y un **pesado que se carga** y golpea el suelo.
- Una respuesta propia en cada estilo: base, Guardián y Contraataque.
- Que se pueda jugar y ajustar cuanto antes, antes de construir su sitio en la herrería.

## Lo que no debe pasar

- Que sea «la espada lenta con más daño». Si el empuje y la carga no cambian cómo se pelea, no está terminado.
- Que quien prefiera la espada sienta que pierde algo, o al revés.
- Que la carga permita quedarse esperando con el mazo en alto: tiene límite y el golpe sale solo.

## Enfoques considerados

- **A. Todo en un PR** (arma, herrería, runas por arma, elección antes de salir). Completo, pero grande, y si el mazo no se siente bien hay que rehacer la herrería encima.
- **B. Dos pasos (elegido por el usuario):** primero el mazo jugable con un interruptor de prueba; cuando se sienta bien, su lugar en la herrería. Es como se hicieron el Guardián y el combo de la espada.
- **C. La herrería primero.** Descartado: menús para un arma que aún no se ha sentido.

## Paso 1: el mazo jugable

### El combo

Cifras de prueba, para ajustar jugando.

| Golpe | Daño | Forma | Empuje | Otros |
|---|---|---|---|---|
| Primer ligero | ~16 | arco ancho (más que el segundo ligero de la espada) | corto | más lento de preparar que la espada |
| Segundo ligero | ~20 | arco ancho, de vuelta | largo | encadena en la ventana final del primero, como la espada; **sin remate** |
| Pesado pulsado | ~30 | onda circular pequeña alrededor de Caelan | — | aturdimiento corto |
| Pesado cargado del todo | ~50 | onda del **doble de radio** | — | aturde ~1,2 s |

- **Empujar** (decidido): los ligeros apartan a los enemigos golpeados en la dirección del golpe. Sirve para abrir espacio, acorralar contra paredes y separar grupos. Los jefes se empujan menos o nada (decisión de quien construya).
- **La carga** (decidido): se mantiene el pesado y la onda crece; al soltar, golpea con lo cargado.
  - Completa a los **0,8 s**; a partir de ahí no crece.
  - **Límite** (decidido): como mucho **0,6 s más** en alto, con aviso visible (Caelan tiembla, el mazo brilla en tinta). Si no se suelta, **el golpe sale solo** con la carga completa.
  - Mientras carga, Caelan anda muy despacio y no puede bloquear.
- **Estamina:** cada golpe cuesta más que su equivalente con la espada.
- **Sin cancelación:** el mazo no corta un ataque para bloquear o hacer parry. Equivocarse se paga.
- Hoy el pesado salta al **pulsar** (`arena.gd`, `event.is_action_pressed("heavy")`); hay que añadir mantener y soltar.

### Con cada estilo

- **Base:** el mismo bloqueo frontal que la espada (`BLOCK_DAMAGE_RATIO`).
- **Guardián: bloquear carga el pesado** (decidido por el usuario, para probarlo y ajustarlo jugando). Cada golpe parado suma carga al pesado, sin mantener el botón: unos **3 golpes parados** lo llenan. El siguiente pesado sale con esa carga, y si además se mantiene, sigue cargando desde ahí (con el mismo límite y golpe automático). Cada golpe parado cuesta estamina **alta**. Descartadas antes: empujar al bloquear, cargar mientras se bloquea, anclarse y muro que avanza.
- **Contraataque:** tras un parry, el pesado sale **cargado del todo al instante**. Es la forma con carga de «sale más rápido y aturde el doble» del diseño original.

### Probarlo

- Un interruptor «Mazo · prueba» en el pueblo, junto a los de Contraataque y Guardián (`campaign.gd`). La expedición guarda con qué arma salió y la conserva al reanudar, igual que el estilo.
- Las mejoras de expedición propias de la espada (Corte de ruptura, Corte y parada, Impulso, Corte de vendaval) no se ofrecen con el mazo. Las genéricas sí, según el reparto del diseño de la herrería.
- Las runas de la espada **no** se aplican al mazo (ver paso 2).

### Arte

- Reutiliza las poses del pesado de Caelan con otro ritmo, sin poses nuevas.
- El mazo se dibuja como la espada: una cinta 3D desde el agarre (`vista_3d.gd`, «Espada y estela»), más corta, con una **cabeza gorda** en la punta.
- La onda del pesado y la carga se ven en la vista 3D en estilo D35 (tinta y papel). El aviso del límite tiene que leerse de un vistazo.

## Paso 2: el mazo en la herrería

Se diseña en detalle cuando el paso 1 esté jugado. Lo ya decidido:

- **Desbloqueo:** 3 de mineral.
- **Runas por arma** (corrección del usuario al diseño de la herrería): cada runa se fabrica **para un arma** y no se comparte. Fuego para el mazo se paga aparte de Fuego para la espada.
- **Huecos y temple por arma:** cada arma empieza con 1 hueco y se templa por separado.
- **Herrería con pestañas** Espada y Mazo, con el dibujo de cada arma y sus huecos (el mazo con los huecos en la cabeza). El martillo, las pinceladas y la salpicadura del menú actual sirven igual.
- **Elegir arma:** un botón «Llevar en la expedición» en la pestaña del arma sustituye al interruptor de prueba.
- **Guardados:** las runas, huecos y temple actuales pasan a ser los de la espada.
- **Mejoras propias del mazo:** 2 o 3, se diseñan en este paso.

## Decisiones menores (propuestas, el usuario puede cambiarlas)

- El segundo ligero encadena aunque el primero falle, como en la espada.
- El pesado no tiene segundo tiempo: la carga ocupa ese lugar.
- La estamina del pesado se paga al empezar a cargar, igual cargue poco o mucho.
- El pesado cargado cuenta como pesado para todo: Peso contundente, la Represalia y el aturdido le valen.
- Con Contraataque, el pesado cargado al instante está disponible durante la misma ventana que hoy tiene la réplica de la espada tras el parry (`PARRY_FOLLOWUP`).
- El pulso de maná no cambia con el mazo.
- La carga ganada bloqueando se guarda hasta usar el pesado o cambiar de sala, y se ve en el mazo (brilla más cuanto más cargado).

## Para después: el Berserker, tercera especialización

Idea del usuario, apartada del mazo para convertirla en una **especialización propia** junto a Guardián y Contraataque. Una pelea directa: meterse en medio y no parar.

- **Aguantar mientras atacas:** lo que se recibe en pleno ataque quita vida, pero reducida (por ejemplo, la mitad), y no interrumpe el ataque.
- **Furia:** cada golpe aguantado mientras se ataca llena una barra (unos 5 golpes). Llena, durante unos 5 s los golpes salen más rápido y el pesado carga en la mitad de tiempo. Baja poco a poco si no se aguanta nada en unos 3 s y se pierde al cambiar de sala.
- Se diseñará con cada arma cuando llegue su turno.

## Restricciones

- Godot 4.7.2. Las reglas viven en `arena.gd` (2D) y la vista 3D las representa.
- Los guardados antiguos siguen cargando y salen con espada.
- Las 12 suites siguen pasando, y el paso 1 añade pruebas de reglas: empuje, carga y su límite, el golpe automático y cada estilo.

## Lo que decide quien lo construya

- Cifras exactas de daño, empuje, radios, tiempos y estamina.
- Cómo empuja: distancia, si atraviesa a varios, qué pasa contra una pared, y cuánto se empuja a cada tipo de enemigo y a los jefes.
- La forma del aviso de carga y de la onda, dentro del estilo D35.
- La longitud y forma de la cinta del mazo.
