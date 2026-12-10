# Mejoras de expedición de la lanza

Diseño acordado el 9 de diciembre de 2026. Rama: `feat/lanza-mejoras`.

## Por qué

La idea del juego es que cada arma tenga expediciones distintas. La espada tiene 4 mejoras propias y el mazo 5; la lanza solo tenía 3 prestadas de la espada (Corte de ruptura, Impulso y Corte y parada, que le saltan en la tercera estocada). Al usuario le gusta cómo se pelea con la lanza: las mejoras refuerzan su papel (pegar a distancia, de uno en uno, castigar a quien se acerca) sin cambiar su balance base.

## Las tres mejoras (aprobadas por el usuario)

| Mejora | Grupo | Qué hace |
|---|---|---|
| **Punta certera** | general | La estocada que acierta con el último tercio del alcance (a **2/3 del alcance** o más) hace **+3 de daño**. Con Viento, el tercio se mide sobre el alcance alargado. |
| **Atravesar** | general | El remate (tercera estocada) deja de ser de un solo objetivo: alcanza a **todos los enemigos de su línea**, como la réplica tras el parry. |
| **Lanza y parada** | Contraataque | Un parry cuerpo a cuerpo **aparta al atacante hasta la punta (60 px)**, con el mismo empujón con que la lanza para a quien carga contra el Guardián. Jefes y élites no se apartan. |

**Sinergia «Parada a la punta»** (Lanza y parada + Punta certera): la réplica tras el parry siempre cuenta como acierto de punta, porque el paso de la réplica vuelve a acercar a Caelan.

Las cifras son de prueba y se ajustan jugando.

## Reglas

- Solo se ofrecen con la lanza; las tres se suman a las del combo de la espada en `own_upgrades()` de la lanza.
- Entran al final de `LEVEL_NAMES` y `COUNTER_NAMES`, para que las ofertas de la espada y el mazo no cambien.
- **Versión de las ofertas:** `RunProgress.VERSION` sube a 10 (`SPEAR_VERSION`). Con versión menor, se quitan las tres nuevas y, con la lanza, también Corte y parada (que se añadió en esta misma rama), para que una expedición con lanza guardada siga siendo válida.

## Lo que no debe pasar

- Que una expedición guardada antes del cambio deje de cargar.
- Que las ofertas de la espada o el mazo cambien.
- Que Lanza y parada aparte a un jefe o élite, o al tirador de un proyectil.

## Enfoques considerados

- **Mejorar el salto atrás del pesado:** descartado; es la parte que funciona y cambiaría todas las expediciones con lanza.
- **Cinco mejoras como el mazo:** descartado; las dos de más serían de relleno.

## Decisiones mías (a revisar)

- Atravesar alcanza a **todos** los de la línea, no solo al segundo: reutiliza lo que ya hace la réplica y en la práctica rara vez hay más de dos.
