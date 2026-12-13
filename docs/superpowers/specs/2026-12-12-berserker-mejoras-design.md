# Mejoras propias del Berserker

Amplía [ayuntamiento y Berserker](2026-12-11-ayuntamiento-berserker-design.md). **Aprobado por el usuario el 2026-12-12; programado, pendiente de jugar.**

## Intención

El Berserker es «meterse en medio y no parar». Es el único estilo sin mejoras propias. Las suyas hacen que cada expedición tire hacia **mantener** la barra alta o hacia **gastarla** a menudo con Espacio.

**Anti-objetivo:** que sea casi imposible morir. Por eso ninguna cura, ni sube más el daño o el aguante.

## Las cuatro mejoras

Cifras de prueba, para ajustar jugando.

| Mejora | Lado | Efecto |
|---|---|---|
| **Sin respiro** | Mantener | Con 50 de ira o más, cada golpe que acierta devuelve 5 de estamina. |
| **Rescoldo** | Mantener | La ira deja de bajar sola al llegar a 40. |
| **Sed de sangre** | Gastar | Cada enemigo derrotado con Espacio devuelve 25 de ira, hasta 75 por ataque. |
| **Furia ardiente** | Gastar | Espacio da tres cargas de quemadura a cada enemigo (primer golpe, mitad y final) y prende la hierba. Fuente de fuego. |

## Reglas

- **Sin respiro:** una vez por golpe, aunque alcance a varios. Cuenta la ira que había antes de golpear. Espacio no devuelve estamina.
- **Rescoldo:** no sube la ira, solo frena la bajada. Espacio la sigue dejando a 0 y reanudar la partida también.
- **Sed de sangre:** el tope de 75 evita que un Espacio pague entero el siguiente. Solo cuentan las derrotas por el golpe, no las que cause después el fuego.
- **Furia ardiente:** tres cargas por enemigo, repartidas por el ataque (cambio pedido por el usuario tras jugarla; antes era una). Con la lanza, a quien alcancen la 1.ª, la 3.ª y la 6.ª que arroja; con la espada, una por vuelta; con el mazo, al golpe, a mitad de lo que queda y al final. La tercera hace estallar al enemigo. La runa de Fuego de la herrería sigue sin prender con Espacio.

## Indicador de ira en el personaje

Elegido por el usuario el 12 de diciembre, con el Boost de Octopath Traveler 2 como referencia. Se descartaron unas llamas que subían desde los pies.

- El filo de papel de Caelan pasa de rojo oscuro a naranja.
- Una luz roja tiñe el suelo a su alrededor y crece con la ira; con la barra llena, late.
- Desde el 30 % saltan chispas de su contorno por todos los lados, cada vez más.
- Solo en combate y en la vista 3D.

## Ofertas

- Cada nivel ofrece una propia y una genérica, como en Guardián y Contraataque. Cuando ya tenga las cuatro, dos genéricas.
- Con Furia ardiente ya pueden salir Pulso de ascuas, Brasa viajera y Corte de vendaval.
- Versión nueva del progreso (11): las expediciones guardadas conservan sus ofertas.

## Enfoques

- **Solo mantener la ira:** Espacio perdería atractivo, porque gastar la barra saldría caro.
- **Solo gastarla:** entre un Espacio y otro se pelearía igual que ahora.
- **Mezcla, dos de cada (elegido por el usuario).**

## Fuera de esta entrega

Sinergias con nombre, mejoras que dependan del arma y una segunda tanda: se deciden después de jugar estas cuatro.

## Restricciones

Las reglas viven en `arena.gd`, los textos en `run_upgrade.gd` y el reparto en `run_progress.gd`. Cada mejora lleva su prueba, y las 12 suites siguen pasando.
