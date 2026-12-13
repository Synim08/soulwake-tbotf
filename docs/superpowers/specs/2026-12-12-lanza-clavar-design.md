# La lanza: clavar y arrancar

Diseño aprobado por el usuario el 12 de diciembre de 2026. Cambia la mecánica principal de la [lanza](2026-12-03-lanza-design.md).

## Por qué

Los enemigos casi nunca se ponen en fila, así que atravesar no se aprovecha y la lanza se queda atrás cuando hay varios (diagnóstico del usuario tras jugarla con el Berserker). La mecánica nueva no depende de dónde estén.

## Cómo se juega

Picas a uno, a otro y a otro, y cobras de todos a la vez con el pesado.

| Golpe | Qué hace |
|---|---|
| **Ligeros** | Como hoy (8, 9 y 12 de daño, al primero de la línea). Cada estocada que acierta deja una **punta clavada**. |
| **Pesado** | Conserva el barrido de 16 alrededor y el salto atrás, y además **arranca todas las puntas de la sala**: 8 de daño por punta a cada enemigo. |
| **Espacio** (idea del usuario) | Sustituye a las cinco estocadas: **lanza 6 lanzas seguidas** hacia donde apuntas. Cada una hace 6 y deja una punta en cada enemigo que cruza. No las arranca: eso lo haces tú con el pesado. |

## Reglas

- **Puntas:** hasta 6 por enemigo. Duran 6 segundos, y cada punta nueva renueva el tiempo. Se pierden al cambiar de sala o reiniciar y no se guardan.
- **Arrancar:** alcanza a todos los que lleven puntas, estén donde estén y aunque haya rocas en medio. No empuja ni aturde a distancia; eso solo lo hace el barrido.
- **Con el pesado ya en marcha no caducan:** si pagaste el pesado barato, arrancas.
- **Estamina:** el pesado cuesta la mitad (25) si hay puntas que arrancar. Los tres ligeros gastan 75 y el pesado normal 50: sin la rebaja, no cabrían en una barra.
- **Daño de arrancar:** lo sube la ira, pero no las mejoras de daño ni el Filo, porque se multiplicarían por cada punta.
- **Arrancar cuenta como un solo golpe** para la ira, la poción y el maná, aunque alcance a varios.
- **Lanzas de Espacio:** llegan a 260 px, atraviesan enemigos y paran en las rocas. Puedes mover el ratón entre una y otra para repartirlas. No empujan ni aturden.
- **De cerca** la estocada sigue pegando un 40 % menos, pero también clava.
- **Élites y jefes:** se les clavan y arrancan igual.

## Lo que cambia alrededor

- **Ira:** el +80 % de la lanza vuelve al +30 % de las demás. Era un parche para esto mismo.
- **Furia ardiente:** sus tres cargas salen con la 1.ª, la 3.ª y la 6.ª lanza, a quien alcancen.
- **Réplica tras el parry y Atravesar:** siguen atravesando, y clavan una punta en cada uno. Con el combo sí compensan, porque una fila suelta ya no es lo único que las aprovecha.
- **Punta certera, Lanza y parada y las runas:** sin cambios.
- **Guardián y Contraataque:** tienen su propia forma de clavar y de arrancar, en [la lanza en cada especialización](2026-12-12-lanza-especializaciones-design.md).

## Cuentas

Contra un enemigo, sin mejoras ni ira. La espada hace 43 de daño por segundo con sus ligeros.

| Secuencia | Daño | Por segundo |
|---|---|---|
| Tres ligeros y arrancar | 29 + 24 = 53 | 35 |
| Seis ligeros y arrancar | 58 + 48 = 106 | 45 |
| Espacio y arrancar | 36 + 48 = 84 a cada uno de los que cruza | — |

Un slime tiene unos 50 de vida: cae con un combo completo y arrancar. Derrumbe hace 70 y Torbellino 48, sin necesitar otro golpe. Si el barrido también alcanza, suma 16.

## Cómo se ve

- Cada punta es un asta corta de tinta con filo hueso, clavada en el enemigo, para contarlas a simple vista. Nada de rojos ni naranjas, que son del fuego.
- **El pesado que arranca es un golpe al suelo** con la base del asta (idea del usuario, 2026-12-12): Caelan alza la lanza de pie, la planta y la tierra se agrieta, justo en el radio del barrido. Sin puntas que arrancar, sigue siendo el barrido de siempre.
- Al arrancar, vuelan hacia Caelan dejando un trazo de tinta.
- Las lanzas de Espacio cruzan el suelo con la misma forma.

## Lo que no debe pasar

- Que convenga no arrancar nunca, o arrancar cada punta suelta.
- Que el pesado mate a un enemigo fuera de pantalla sin que se entienda por qué.
- Que cambie la espada o el mazo.

## Enfoques

- **Clavar y arrancar (elegido por el usuario)**, como Kalista en League of Legends.
- **Lanzar y recuperar**, como en Hades: deja a Caelan sin arma un momento y lleva más trabajo.
- **Crítico con la punta**, como en Curse of the Dead Gods: no resuelve los grupos.

## Pruebas

Clavar (un objetivo, tope y caducidad), arrancar a distancia y a varios, coste con y sin puntas, las seis lanzas con rocas y cambio de apuntado, jefe y cambio de sala. Las 12 suites siguen pasando.
