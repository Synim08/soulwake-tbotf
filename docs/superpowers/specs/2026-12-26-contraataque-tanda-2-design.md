# Contraataque: segunda tanda

Aprobada, programada y jugada el 26 de diciembre de 2026. Solo mejoras: las sinergias se diseñan al terminar todas las del Guerrero. Las cifras son de prueba.

## Mejoras

| Mejora (id) | Tipo | Rango 1 | Rango 2 | Rango 3 |
|---|---|---|---|---|
| Salida limpia (`clean_exit`) | Defensiva | Tras un parry, 1 s te mueves un 30 % más rápido y atraviesas enemigos | Dura 2 s | Además cortas el ataque que preparaban los que atraviesas |
| Desafío (`challenge`) | Defensiva | Tras un parry, 3 s los demás enemigos te hacen un 30 % menos de daño | La mitad | Además, derrotar en ese tiempo al que paraste devuelve toda la estamina |
| Anticipación (`anticipation`) | Defensiva | Cada parry reduce un 10 % el daño de ese tipo de enemigo en la sala, hasta un 30 % | 15 % por parry, hasta 45 % | Además, a un tipo al máximo le haces un 30 % más de daño |
| Desvío (`deflection`) | Ofensiva | Al parar cuerpo a cuerpo, otro enemigo pegado recibe 10 de daño | 18 | Además, lo reciben todos los pegados |
| Estela (`riposte_wake`) | Elemental | La réplica deja una estela 2 s que hace 6 de daño a quien la cruza | Dura 4 s y es más ancha | Además lleva tus elementos: quema o moja |
| Pulso cargado (`charged_pulse`) | Pulso | Cada parry carga el pulso (hasta 2); cada carga suma 8 de daño y alcance | Hasta 3 cargas | Además, con las cargas llenas no cuesta maná |
| Golpe a tiempo (`timed_strike`) | Ofensiva | Un pesado que corta el ataque que un enemigo preparaba cuenta como parry | Además devuelve la estamina del pesado | Además, esa réplica hace el doble de daño |

## Decisiones al programar

- **Anticipación** cuenta también los proyectiles parados, con el tipo de quien los lanzó, y se muestra en el mensaje como «Anticipas 2/3».
- **Desafío** reduce solo golpes de enemigos (incluido el jefe y los proyectiles), no caídas.
- **Golpe a tiempo** funciona con el pesado de cualquier arma; lo que ganas tú se cuenta una vez por pesado, aunque corte a varios.
- **Estela** hiere una vez a cada enemigo; con el rango 3 se tiñe según lleve fuego o agua.
- **Pulso cargado** suma un 15 % de alcance por carga.
- Los contadores (cargas, lo aprendido) se ponen a cero al cambiar de sala y no se guardan.
- Las expediciones empezadas conservan su reparto (versión 19 del guardado).

## Lo descartado

- Paciencia (esperar sin atacar): no gustó.
- Anticipación, rango 3 «no se olvida al cambiar de sala» y «el ataque destella»: no convencieron.

## Para la tercera tanda

Señuelo de tinta (gustó, 26 de diciembre): tras un parry dejas una figura de tinta que atrae a los enemigos cercanos 2 s, con espera de 8 s. Rango 2: 3,5 s. Rango 3: al romperse salpica, aturde y quema o moja según tus elementos.
