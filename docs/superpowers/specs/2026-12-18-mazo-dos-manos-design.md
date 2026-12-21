# Mazo largo a dos manos

Fecha: 18 de diciembre de 2026. Estado: diseño, pendiente de aprobación. Fila 5b del roadmap.

## Intención

El mazo se pensó desde el principio como un mazo largo a dos manos. Hoy es un mango corto en una mano que copia los gestos de la espada. El usuario quiere cambiar **cómo se ve y cómo se siente al pegar**, con una sensación de **mayor poderío y pesadez**: que cueste levantarlo y que se note cuando cae.

## Objetivos

- Que se vea a dos manos, con un mango largo.
- Que el primer ligero sea un mazazo vertical: sube por encima de la cabeza y cae de frente.
- Que cada golpe que conecta se note: pausa al impactar, sacudida de pantalla y un paso adelante.

## Fuera de alcance

- No se rehace el equilibrio general del mazo ni sus mejoras. Sus números solo cambian donde lo pide el golpe nuevo.
- Las otras armas no cambian.
- No se añade una opción para desactivar la sacudida (no hay menú de opciones). Queda anotado como riesgo.

## Lo que no debe pasar

- Que se sienta lento sin sentirse fuerte: la espera tiene que pagarse con un impacto claro.
- Que el mazo pierda el combo de dos ligeros: de él dependen Inercia, Mazo y parada y Choque.
- Que la pose y el daño vuelvan a desincronizarse.

## Enfoques

| | Qué | A favor | En contra |
|---|---|---|---|
| **A (elegido)** | Mazazo vertical, barrido bajo de vuelta y pesado cargado desde arriba, con más peso en el impacto. | Cambia de verdad la sensación y el aspecto, y conserva el combo. | Pide poses nuevas en el atlas y reajustar números. |
| B | Mismos gestos con mango largo, más alcance, pausa y sacudida. | Barato; no toca el equilibrio. | El gesto sigue siendo el de una espada. |
| C | Un solo mazazo enorme, sin combo. | Lo que más pesa. | Pierde el ritmo y rompe las mejoras que usan el segundo ligero. |

El usuario eligió **A** el 18 de diciembre de 2026.

## Cómo funciona

Los números son propuesta del diseño. Se ajustarán jugando.

### Primer ligero: mazazo

- Sube por encima de la cabeza y cae de frente.
- **Ritmo:** dura 0,75 s (antes 0,60). El daño cae a los 0,40 s (antes 0,24). Casi todo el tiempo antes del impacto es levantarlo; la caída es rápida.
- **Alcance:** 105 (antes 86), en un cono estrecho de unos ±37°. Antes era de ±72°.
- **Daño:** 22 (antes 16).
- **Al caer:**
  - No empuja (antes 22): aplasta. No aturde ni interrumpe (aturdía 0,25 s; se quitó el 21 de diciembre tras jugarlo).
  - Deja en el suelo una onda pequeña, solo visual, donde golpea la cabeza del mazo.
- **Paso adelante:** durante la caída avanza 10 unidades, frenando contra rocas y bordes, como Derrumbe.

### Segundo ligero: barrido bajo

- Barrido horizontal de vuelta, a la altura de las rodillas.
- **Sin cambios:** tiempos (0,69 s, impacto a 0,29), daño (20), empuje (48) y ángulo (±72°).
- **Alcance:** 95 (antes 86), por el mango largo.

### Pesado cargado

- Mientras carga, el mazo se queda en alto, por encima de la cabeza. Al soltar, cae de frente y sale la onda circular.
- Daño, radio, aturdimiento, carga y mejoras no cambian.

### Peso del impacto

- **Pausa al conectar:**

  | Golpe | Antes | Ahora |
  |---|---|---|
  | Ligeros del mazo | 45 ms | 80 ms |
  | Pesado del mazo | 60 ms | 100 ms |
  | Choque | 100 ms | sin cambios |

- **Sacudida de pantalla:** es nueva, y solo la usa el mazo, al conectar.
  - Ligeros: 3 píxeles durante 0,12 s.
  - Pesado: de 3 a 6 píxeles según la carga, durante 0,2 s.
  - Si no conecta, no hay sacudida.
- **Estamina:** el coste no cambia (×1,35 sobre ligero y pesado).

### Aspecto

- **Mango:** de 1,1 veces el largo de la espada (antes 0,7), con la cabeza gorda de siempre.
- **Cuerpo:** Caelan sujeta el mango con las dos manos. Hacen falta tres animaciones nuevas del cuerpo, con las cuatro direcciones, en `tools/caelan_titere_atlas.py`: mazazo, barrido bajo y pesado del mazo.
- **Altura del arma:** el mazazo y la carga levantan el arma por encima de la cabeza. La vista 3D tiene que poder dibujar el arma con altura, no solo sobre el plano del suelo.

### Mejoras del mazo

Siguen igual:
- **Inercia:** usa el segundo ligero.
- **Mazo y parada:** aparta como el segundo ligero.
- **Choque:** usa los empujes, que ahora solo da el barrido.
- **Remolino, Temblor, Avalancha y Cuerpo de hierro:** usan el pesado.
- **Derrumbe** (Berserker): ya es un salto con mazazo.

Choque queda solo con el segundo ligero porque el mazazo ya no empuja. Es intencionado: el mazazo aplasta y el barrido aparta.

## Lo que decidió el usuario

- Mazo largo a dos manos, en aspecto y en sensación (18 de diciembre de 2026).
- La sensación buscada: mayor poderío y pesadez.
- El enfoque A.

## Lo que queda al constructor

- **Atlas:** cómo encajar las animaciones nuevas.
  - Opción 1: añadir clips a `caelan_simple_frames.tres` con sus regiones en el atlas.
  - Opción 2: generar un atlas aparte para el mazo.
  - Elegir lo que menos rompa el contrato actual de nombres y cuadros.
- **Altura del arma en `vista_3d.gd`:** cómo dibujarla para el mazazo y la carga.
- **Sacudida:** dónde vive. Probablemente un desplazamiento de la cámara en `vista_3d.gd`, alimentado por la arena.
- **Onda del mazazo:** cómo dibujarla, reusando la onda del pesado con un radio pequeño.

## Riesgos

- La sacudida puede molestar. Por eso es corta y solo al conectar. Si molesta, se baja o se quita.
- Un mazazo de 0,75 s puede resultar demasiado lento frente a enemigos rápidos. El cono estrecho castiga fallar; jugarlo dirá si hay que abrirlo.
- Dibujar el arma en alto puede tapar a Caelan en la vista 3D.

## Pruebas

- Los tiempos, el alcance, el cono, el daño del mazazo; el alcance nuevo del barrido.
- El mazazo no empuja, y ningún ligero interrumpe el ataque que prepara el enemigo.
- El paso adelante para contra una roca.
- La pausa al conectar del mazo es la nueva; las de la espada y la lanza siguen igual.
- Sin conectar no hay sacudida.
- La pose impacta cuando cae el daño en los dos ligeros y en el pesado.
- Las mejoras del mazo siguen pasando sus pruebas.
