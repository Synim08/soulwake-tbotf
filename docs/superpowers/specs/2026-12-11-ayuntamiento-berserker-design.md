# Ayuntamiento y Berserker

Fecha: 2026-12-11. Estado: **aprobado** por el usuario el 2026-12-11, con sus tres cambios incluidos.

## Qué y por qué

El Guerrero recibe su tercera especialización, el **Berserker**: meterse en medio y no parar. Después vendrán las otras clases, así que el pueblo necesita un sitio donde elegir con qué se juega: el **ayuntamiento**.

Decidido por el usuario:

- Thaleon será el Guerrero del juego. Hasta tener las clases listas, **Caelan es el personaje de prueba** de todas.
- La ira sube el daño y el aguante. Espacio gasta la barra entera en un ataque especial.
- El ataque especial **depende del arma**, como el resto de especializaciones.

## Ayuntamiento

- Un edificio nuevo en el pueblo, sin coste ni reconstrucción.
- Su menú muestra la clase (Guerrero) y sus especializaciones: base, Guardián, Contraataque y, cuando exista, Berserker. Cada una con una línea que la explica.
- Sustituye a los dos interruptores de prueba, que desaparecen.
- La elección se guarda con la partida. Una partida antigua empieza con la base.
- Una expedición en curso conserva la especialización con la que salió.
- Personajes y otras clases no aparecen hasta que existan.

## Ira

**Solo del Berserker.** Las demás especializaciones no la tienen ni ven la barra.

Cifras de prueba, para ajustar jugando. La barra va de 0 a 100.

| Regla | Valor |
|---|---|
| Acertar un ligero / un pesado | +8 / +15, una vez por golpe aunque alcance a varios |
| Recibir un golpe | +20 |
| Daño de los ataques, según la ira | de +0 % a +30 % |
| Reducción del daño recibido, según la ira | de 0 % a 40 % |
| Siempre | la estamina del Berserker se recupera un 40 % más rápido, para sostener los golpes que pide la ira (a prueba desde el 2026-12-12) |
| Barra llena | otro 40 % sobre eso, casi el doble que las demás especializaciones (pedido el 2026-12-12) |
| Sin golpear ni recibir durante 2 s, también fuera de combate | baja 5 por segundo (pedido el 2026-12-12; antes, 3 s y 15 por segundo) |
| Cambiar de sala | se conserva lo que quede (a prueba desde el 2026-12-12) |
| Reanudar o reiniciar | vuelve a 0 |
| Fuego de la hierba | no da ira; el aguante sí reduce su daño |

- Hoy ningún golpe corta el ataque de Caelan, pero sí lo empuja. Al Berserker, mientras ataca, **no lo mueve**.
- No tiene bloqueo ni parry.
- La barra se ve en la HUD y destaca al llenarse.

## Espacio: un ataque por arma

Solo sale con la **barra completa** y la gasta entera (decidido por el usuario). Si no está llena, no sale y la barra parpadea. Si hay un golpe en curso, espera a que acabe, y mientras espera la ira no baja. La reducción de daño que tenías dura hasta que termina el ataque.

| Arma | Ataque | Qué hace | Daño |
|---|---|---|---|
| Espada | **Torbellino** | Tres vueltas seguidas a tu alrededor, con un golpe cada una (pedido el 2026-12-12; antes, una); puedes moverte mientras giras. La última empuja. | 16 cada una (48) |
| Mazo | **Derrumbe** | Salto hacia donde apuntas; al caer golpea en área y aturde. | 70 |
| Lanza | **Seis lanzas** | Seis lanzas arrojadas seguidas hacia donde apuntas (idea del usuario, 2026-12-12; antes, cinco estocadas). Cada una cruza la línea y deja una [punta clavada](2026-12-12-lanza-clavar-design.md) en cada enemigo. | 6 cada una (36), más lo que arranques |

- Las estocadas no pasan a través de rocas ni paredes. El Derrumbe nunca cae dentro de un obstáculo ni fuera de la sala.
- A élites y jefes les hace daño, pero no los empuja ni los aturde.
- Los ataques no llenan ira con sus propios aciertos.
- Su daño es fijo: no le suman la ira, las mejoras de daño ni el Filo de la herrería, porque las seis lanzas lo multiplicarían por seis. La runa de Agua sí moja; la de Fuego no prende.
- Cada ataque cuenta como un solo golpe para la poción y el maná, aunque dé seis.
- Interrumpen a los enemigos comunes como un pesado, menos las lanzas arrojadas; el Derrumbe los aturde el doble (1,2 s).

## Mejoras

- El Berserker empieza **sin mejoras propias**: sus ofertas son dos genéricas, como las de la base. Las propias se diseñan después de jugarlo.
- No se le ofrece Guardia firme, que solo sirve al bloquear.
- Bloqueo resonante y el Pacto de represalia hablan de bloquear: para él se activan al acertar con Espacio, y su texto lo dice.

## Formas de hacerlo

- **Ataque de Espacio:** igual para todas las armas (más rápido, pero no aprovecha cada arma), **uno por arma (elegido por el usuario)**, o uno a elegir en el ayuntamiento (más menú antes de saber si divierte).
- **Dónde elegir:** un tercer interruptor de prueba (habría que tirarlo con las clases) o **el ayuntamiento primero (propuesta)**.

## Orden

1. Ayuntamiento con las tres opciones actuales.
2. Ira: barra, daño y aguante.
3. Los tres ataques, uno a uno: espada, mazo y lanza.

Se juega al final de cada paso.

## Fuera de esta entrega

Asesino, Mago, otros personajes y su arte, mejoras propias del Berserker y costes de desbloqueo.

## Restricciones

- Godot 4.7.2, estilo D35. Las reglas viven en `arena.gd` y cada arma en su archivo.
- Los guardados antiguos siguen cargando y conservan sus ofertas.
- Las 12 suites siguen pasando. Pruebas nuevas: elección y guardado, subida y bajada de la ira, límites de daño y reducción, barra completa para Espacio, y cada ataque con enemigos, paredes y jefes.

## Lo que decide quien lo construya

Posición exacta del ayuntamiento en la maqueta, alcances, duraciones, dibujo de los ataques y aspecto de la barra.
