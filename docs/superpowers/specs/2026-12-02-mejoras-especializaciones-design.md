# Mejoras de expedición de Guardián y Contraataque

Amplía [la herrería](2026-12-02-herreria-design.md): antes de la herrería, cada especialización del Guerrero tiene su propio juego de mejoras de expedición, para que se pueda juzgar si da para un estilo entero.

## Intención

- **Guardián** premia aguantar y plantarse; **Contraataque**, acertar el momento. Cada mejora propia empuja hacia eso.
- Los elementos llegan **al azar**, sin guion (decidido por el usuario). La forma segura de llevar un elemento será el añadido elemental de la herrería; en la expedición, el elemento es una sorpresa.
- **Anti-objetivo:** que las mejoras rompan lo acordado en la herrería: Guardián nunca exige precisión de tiempo y Contraataque nunca es un bloqueo sin riesgo.

## Estilos

Hoy las ofertas distinguen «Contraataque sí o no» (`counter_style`). Pasan a tres estilos: **base**, **Contraataque** y **Guardián** (`guardian_style`, el interruptor del pueblo). Ambos interruptores apagados es el Guerrero base, que conserva sus ofertas actuales.

## Mejoras del Guardián (14)

| Mejora | Efecto |
|---|---|
| Escudo de ascuas | Al parar un golpe cuerpo a cuerpo, el atacante recibe una carga de quemadura. Fuente de fuego. |
| Muralla de marea | Cada golpe parado moja al atacante. Fuente de agua. |
| Paso de muralla | Bloqueando te mueves al 70 % en vez del 45 %. |
| Onda de guardia | Al soltar el bloqueo tras parar al menos un golpe, una onda corta empuja a los cercanos. Sin maná; espera de 4 s. |
| Aguante de roca | Bloqueando quieto recuperas estamina despacio (10 por segundo). |
| Escudo escarchado | Parar el golpe de un enemigo mojado lo ralentiza. Necesita agua. |
| Espinas de tinta | Quien golpea tu bloqueo cuerpo a cuerpo recibe 3 de daño. |
| Provocación | Mientras bloqueas, los enemigos cercanos van a por ti. |
| Pulso tras la guardia | Puedes lanzar el pulso sin soltar el bloqueo. |
| Último bastión | Con menos del 30 % de vida, los bloqueos cuestan la mitad. |
| Pies de raíz | Al bloquear no te empujan hacia atrás. |
| Brotes de savia | Cada tres golpes parados recuperas 2 de vida. |
| Muro de viento | Los proyectiles parados salen desviados hacia el enemigo más cercano. |
| Golpe de escudo | El primer ligero tras soltar el bloqueo hace daño de pesado. |

## Mejoras de Contraataque (10 nuevas, más las 4 que ya tiene)

| Mejora | Efecto |
|---|---|
| Parry de marea | El atacante queda mojado. Fuente de agua. |
| Parry gélido | Un parry a un enemigo mojado lo congela. Necesita agua. |
| Réplica de rayo | Si el atacante está mojado, la réplica lanza una descarga entre mojados. Necesita agua. |
| Devolución | Un parry a un escupitajo o una piedra la devuelve a quien la lanzó. |
| Racha de duelista | Cada parry encadenado en menos de 2 s da +25 % de daño a la réplica, hasta tres veces. |
| Marca de duelo | El enemigo del parry recibe un 20 % más de daño de todos tus golpes durante 3 s. |
| Tambaleo | El parry aturde 1 s al atacante; a los grandes, 0,5 s. |
| Savia robada | Cada parry acertado devuelve 6 de maná. |
| Ojo atento | La ventana de parry dura un 30 % más, pero cada parry cuesta más estamina. |
| Réplica en abanico | La réplica corta en arco amplio y alcanza a todos los enemigos cercanos. |

Siguen las cuatro de hoy: Contraataque de brasas (fuente de fuego), Corte y parada, Paso de costado y Pulso desde el rival.

## Ofertas

- Cada oferta son dos mejoras, como ahora: una propia de la especialización y una genérica. El estilo base sigue con las suyas.
- **Sin guion elemental:** las fuentes de elemento (las de fuego y agua de cada especialización, y Pulso de marea) salen al azar como cualquier otra.
- **Las que dependen de un elemento solo se ofrecen si ya tienes su fuente:** Pulso de ascuas y Brasa viajera piden fuego; Escudo escarchado, Parry gélido y Réplica de rayo piden agua. Cuando exista la herrería, el añadido elemental del arma también cuenta como fuente.
- La prueba del hielo (`ice_trial`) mantiene sus ofertas fijas.
- Las expediciones guardadas con una versión anterior conservan sus ofertas: las nuevas van con una versión nueva del progreso.

## Sinergias

Se activan solas al tener las dos mejoras (decidido por el usuario), sin ocupar hueco en las ofertas; al completar el par, el mensaje de la mejora añade «Sinergia: …». La Onda de guardia, además, corta el ataque que el enemigo esté preparando (aturde como un pesado).

| Sinergia | Pide | Efecto |
|---|---|---|
| Onda de ascuas | Onda + Escudo de ascuas | La onda da una carga de quemadura a cada empujado. |
| Onda de marea | Onda + Muralla de marea | Moja a los empujados. |
| Onda helada | Onda + Escudo escarchado | Congela a los empujados que ya estaban mojados. |
| Onda de vendaval | Onda + Corte de vendaval | Empuje el doble de largo. |
| Escudo de vapor | Escudo de ascuas + Muralla de marea | Parar a un mojado lo ciega 1 s. |
| Viento de brasas | Muro de viento + Escudo de ascuas | Los proyectiles desviados queman. |
| Raíz de roca | Aguante de roca + Pies de raíz | Quieto bloqueando, frenas a quien te golpea. |
| Golpe tras la onda | Onda + Golpe de escudo | El primer ligero contra un aturdido por la onda es crítico. |
| Brasas del duelo | Contraataque de brasas + Marca de duelo | El marcado arde el doble de rápido. |
| Devolución ardiente | Devolución + Contraataque de brasas | El proyectil devuelto quema. |
| Tormenta del duelo | Réplica de rayo + Racha de duelista | Con racha máxima, la descarga salta a un mojado más. |

Cada sinergia se hace en la tanda de su segunda mejora.

## Orden de trabajo

1. Los tres estilos, el reparto sin guion y las cuatro primeras del Guardián (Escudo de ascuas, Paso de muralla, Onda de guardia, Aguante de roca).
2. Muralla de marea, Escudo escarchado, Muro de viento y Golpe de escudo, con sus sinergias (decidido por el usuario: las otras seis del Guardián esperan a ver si hacen falta). Versión 7 del progreso.
3. Parry de marea, Parry gélido, Devolución y Marca de duelo, con Brasas del duelo y Devolución ardiente (Devolución + Contraataque de brasas: el proyectil devuelto quema). Las otras seis esperan. Versión 8 del progreso; las versiones anteriores conservan sus cuatro mejoras de Contraataque.

Cada tanda se prueba jugando antes de la siguiente.

## Decisiones del constructor (cifras de prueba)

- El bloqueo gasta el 60 % del coste de cada golpe (pedido por el usuario: se perdía demasiado rápido).
- Golpe de escudo, como la Onda, pide haber parado algún golpe; dura 1,5 s tras soltar. El ligero sigue siendo ligero (alcance, animación, maná) pero cuenta como pesado para el daño y lo que cuelga de él: Peso contundente, el filo de raíz, la Represalia, el empuje y la pausa del golpe; no aturde (decidido por el usuario).
- Escudo de vapor «ciega» aturdiendo 1 s; no afecta a élites ni jefes. Golpe tras la onda vale contra cualquier aturdido.

Las cifras de la tabla que el usuario no fijó son valores de prueba: 70 % de Paso de muralla, 4 s de espera de la Onda, 10 por segundo de Aguante de roca, y las de Contraataque. Se ajustan al jugar.
