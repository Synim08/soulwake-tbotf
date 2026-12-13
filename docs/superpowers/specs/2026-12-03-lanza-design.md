# La lanza, tercera arma

Diseño acordado el 3 de diciembre de 2026. Se construye después de [separar las armas](2026-12-03-armas-separadas-design.md), como un archivo de arma más. La propuse durante el diseño de la herrería, pero no quedó escrita entonces.

**Desde el 2026-12-12** su mecánica principal es [clavar y arrancar](2026-12-12-lanza-clavar-design.md): cada estocada deja una punta y el pesado las arranca todas. Guardián y Contraataque [la juegan a su manera](2026-12-12-lanza-especializaciones-design.md).

## Su papel

- La espada es la equilibrada.
- El mazo controla la zona: es lento y pega en área.
- **La lanza pelea a distancia.** Va de uno en uno, elige objetivo y castiga a quien se le pega.

Lo que pierde a cambio del alcance está fijado desde el principio, para no repetir lo del mazo, que salió mejor que la espada y hubo que bajarlo.

## Ataques

- **Ligeros:** tres estocadas rápidas en línea, de largo alcance. Se encadenan como el combo de la espada, dentro de su ventana. La tercera, el remate, hace más daño y solo sale si las dos primeras acertaron.
- **Punta muerta** (decisión del usuario, opción A): a menos de unos **35 px** la estocada no pega. Para salir de ahí hay que retroceder o usar el pesado. **Cambiado por el usuario el 2026-12-12:** de cerca sí pega, con un 40 % menos de daño; la réplica de Parada a la punta sigue contando como punta.
- **Un objetivo** (decisión del usuario): cada estocada pega solo al **primer** enemigo de la línea.
- **Pesado:**
  - un barrido corto en círculo, del radio del asta, que pega a los que están pegados a Caelan;
  - no se carga ni hace onda, para no pisar al mazo;
  - justo después, **Caelan salta hacia atrás** (decisión del usuario), en sentido contrario a donde apunta, y cae a la distancia de la punta, unos 40–50 px;
  - el salto no atraviesa rocas;
  - **no da invulnerabilidad** (decisión del usuario): sirve para recolocarse, no para esquivar.

## Con cada especialización

- **Guardián:** si bloqueas mirando a un enemigo que salta o carga hacia ti, la punta lo **detiene a su distancia** y no te alcanza. Bloquear gasta una estamina media: más que la espada y el escudo, menos que el mazo.
- **Contraataque:** tras el parry, el siguiente ligero es una estocada que **atraviesa a todos** los enemigos de la línea. Es la única forma de perforar sin mejoras.

## Herrería

- Una tercera pestaña, «Lanza», que se forja con **3 de mineral**, como el mazo. Tiene sus propias runas, huecos y temple.
- **Fuego:** el remate deja una carga de quemadura.
- **Agua:** cada golpe moja.
- **Viento:** la estocada llega un **25 %** más lejos.

## Mejoras de expedición

- Las que dependen del combo de la espada no se ofrecen con la lanza: Corte de ruptura, Impulso, Corte de vendaval y Corte y parada.
- Las del mazo tampoco.
- Sus mejoras propias van en otro PR, como con el mazo.

## Arte

El arma se dibuja con trazos de tinta desde la mano, no está en el sprite de Caelan. La estocada es la lanza fija hacia delante, que sale y vuelve, sobre las poses de ataque que ya existen. Las poses de estocada propias llegarán cuando la lanza esté validada jugando.

## Lo que no debe pasar

- Que la lanza pegue a varios enemigos en línea sin el parry.
- Que el salto atrás sirva para esquivar golpes, o que meta a Caelan en una roca.
- Que sea mejor que la espada en todo. Tiene que perder de cerca.

## Lo que decide quien lo construya

- Las cifras exactas de daño, alcance, tiempos y estamina. Son de prueba y se ajustan jugando.
- Cómo se ve la punta muerta y el salto atrás, en estilo D35.
- Qué cuenta como «enemigo que salta o carga» para el bloqueo del Guardián, según cada tipo de enemigo.
