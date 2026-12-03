# Mejoras de expedición del mazo

Diseño acordado el 3 de diciembre de 2026. Rama de trabajo: `feat/mazo-mejoras`. Es lo que quedaba del [diseño del mazo](2026-12-02-mazo-design.md), y llega después del balance del pesado (PR 17).

## Por qué

Con el mazo, el juego deja de ofrecer las mejoras propias de la espada: Corte de vendaval entre las generales y Corte y parada en Contraataque. Además, el mazo no tenía mejoras que reforzaran lo que lo hace distinto: colocarse, mover a los enemigos y controlar la zona.

## Las cinco mejoras (elegidas por el usuario)

| Mejora | Grupo | Qué hace |
|---|---|---|
| **Choque** | general | Si un ligero del mazo empuja a un enemigo contra una pared, un obstáculo u otro enemigo, el empujado recibe **+8 de daño** y queda aturdido **0,4 s**. Si choca con otro enemigo, el segundo también. |
| **Inercia** | general | Si aciertas el segundo ligero, el siguiente pesado empieza con **un tercio de carga**. Usa la misma carga guardada que el Guardián, y se pierde igual al cambiar de sala. |
| **Remolino** | general | El pesado con carga completa atrae hacia Caelan a los enemigos de la **mitad exterior** del área. Los acerca un **40 %** de la distancia que los separa, sin atravesar paredes. |
| **Temblor** | general | El pesado con carga completa deja el suelo agrietado **3 s** en todo su radio. Las grietas de la onda se quedan visibles ese tiempo y luego se secan. Dentro del área, los enemigos sufren lo propio del pesado: van al **50 %** de su velocidad; si empiezan un ataque avisado (un salto o un escupitajo), **el temblor lo interrumpe** como lo haría el pesado y los aturde; y si el mazo lleva una runa de elemento, **cada enemigo la recibe una vez** al pisar las grietas (Fuego: una carga de quemadura; Agua: mojado). |
| **Mazo y parada** | Contraataque | Un parry acertado aparta al atacante como el segundo ligero (**48 px**), además de lo que ya hace. |

**Sinergia «Parada contra el muro»** (Mazo y parada + Choque; propuesta del usuario): el empujón del parry cuenta como un empuje del mazo, así que si estrella al atacante contra una pared u otro enemigo, se activa Choque. Entra en `SYNERGIES` como las demás, que se anuncian al completarse.

Las cifras son de prueba y se ajustan jugando.

## Reglas

- Las cinco solo se ofrecen **con el mazo**. Con la espada nunca salen, y las propias de la espada siguen sin salir con el mazo (`SWORD_ONLY`).
- Se añaden a los grupos que ya existen: las cuatro primeras a las mejoras generales y Mazo y parada a las de Contraataque. El sorteo de ofertas no cambia.
- **Versión de las ofertas:** una expedición guardada valida sus ofertas repitiendo el sorteo. Para que una partida con mazo ya empezada siga siendo válida:
  - se sube `RunProgress.VERSION` a 9;
  - con versión menor que 9, las mejoras nuevas se quitan de los grupos.
- **Combinaciones:**
  - Remolino y Temblor solo actúan con carga completa: el golpe automático y el de Contraataque tras el parry cuentan, el pesado a medias no.
  - Inercia nunca deja la carga guardada por debajo de lo que ya tenía.
  - Temblor no aturde por estar dentro, solo al cortar un aviso: aturdir sin parar dejaría al grupo sin poder moverse. Cada enemigo recibe la runa una sola vez por cada temblor.

## Lo que no debe pasar

- Que una expedición guardada antes de este cambio deje de cargar.
- Que Remolino meta a los enemigos dentro de una pared.
- Que Choque se active solo por haber llegado al borde de la sala, sin chocar con nada.

## Enfoques considerados

- **Solo tres generales** (propuesta inicial mía): Choque, Inercia y Remolino. El usuario prefirió las cinco.
- **Mejoras nuevas en un grupo aparte** para el mazo: se descartó porque cambia el reparto de ofertas, que hoy da una del estilo y una general, y obliga a tocar el sorteo.

## Lo que decide quien lo construya

- Cómo detectar el choque. Propuesta: el empuje recorre menos del 70 % de lo previsto porque `_slide` lo frena, o la posición final queda a menos de dos radios de otro enemigo.
- Cómo se aplica la lentitud de Temblor al movimiento de cada tipo de enemigo.
- Los avisos visuales, en estilo D35: una chispa de tinta al chocar y el arrastre del Remolino.
