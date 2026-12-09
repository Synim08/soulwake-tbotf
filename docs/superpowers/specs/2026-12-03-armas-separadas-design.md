# Armas en su propio archivo

Diseño acordado el 3 de diciembre de 2026. Rama de trabajo: `feat/armas-separadas`. Es el paso previo a la [lanza](2026-12-03-lanza-design.md).

## Por qué

Van a llegar muchas armas más (decisión del usuario). Hoy lo propio de cada arma está repartido por `arena.gd`, que tiene 5 516 líneas:

- unas 60 constantes (`LIGHT_*`, `HEAVY_*`, `FINISHER_*`, `MACE_*`);
- unas 30 ramas `is_mace()`, `mace_light` y `mace_slam`;
- el combo de la espada y la carga del mazo;
- la manera de dibujar cada arma en `vista_3d.gd`.

Cada arma nueva haría crecer todo eso.

**Objetivo:** que añadir un arma sea escribir **un archivo** y darla de alta en la herrería, sin abrir la máquina de la arena.

## Enfoque elegido: cada arma lleva su máquina de ataque (B)

Se probó en una rama, por decisión del usuario. Cada arma controla su secuencia de golpes, cargas y combos. La arena le pasa la entrada y le ofrece las piezas comunes.

**Enfoques considerados:**

- **A · El arma da los datos y unos ganchos.** La arena conserva la máquina del ataque. Es menos riesgo, pero no admite armas que funcionen distinto, como un arco o un látigo. **Es la vuelta atrás:** si la B no sale, se sigue con la A, que es una parte de la B, así que no se pierde trabajo.
- **C · Dibujar primero poses nuevas.** Descartado: es caro y no resuelve cómo crece el código.

## Reglas

- **Mover, no reescribir.** El combo de la espada y la carga del mazo se trasladan tal como están, con las mismas cifras, tiempos, ventanas y orden de cálculo. Son el resultado de muchas pruebas jugando.
- **Punto de control:** primero se separa **solo la espada**. Si el código queda peor que antes o las suites no pasan sin cambiar lo que comprueban, se para y se sigue con la A. Si queda bien, se separa el mazo y después llega la lanza.
- **Lo que se queda en la arena** es todo lo que no depende del arma:
  - el búfer de entrada y la estamina;
  - el bucle que busca y golpea enemigos (`_sweep_contacts`, bloqueos de rocas y escarabajos, armadura de piedra, marcas de duelo, hielo, números de daño, chispas, pausa de impacto, derrotas);
  - los estados elementales, el pulso, el parry y el bloqueo como mecánica;
  - el Temblor y el Remolino como efectos en el suelo;
  - el guardado.
- **Lo que pasa al arma:**
  - sus cifras;
  - su secuencia de ataque, con el estado del combo o de la carga;
  - qué hace al golpear a cada enemigo: empuje, Choque, caída del daño hacia el borde, aturdimiento propio;
  - qué significa cada runa con esa arma;
  - el coste de bloquear y lo que pasa al bloquear o tras el parry;
  - qué mejoras de expedición no se le ofrecen;
  - sus poses y cómo se dibuja: la muestra del arma para Caelan, el trazo en 3D y las marcas en el suelo, como el área de carga del mazo.
- **Las mejoras propias de un arma** (Choque, Inercia, Mazo y parada…) se van con el arma. Remolino y Temblor dejan en la arena solo el efecto común: atraer y agrietar.
- **Registro de armas:** una sola lista (id → script). De ella leen la herrería (`Forge.WEAPONS` y `NAMES`), el guardado y las ofertas. Las ofertas dejan de recibir `mace: bool` y pasan a recibir el id del arma. Las versiones de las ofertas guardadas siguen validando igual.
- **Guardado:** `weapon` sigue siendo el mismo texto (`"sword"`, `"mace"`). Las expediciones y almacenes guardados cargan sin cambios.

## Cuándo se da por buena

- Las 12 suites pasan con las mismas comprobaciones. Solo cambia dónde leen las cifras y el estado: hoy los tests leen 121 constantes como `arena.MACE_*` o `arena.LIGHT_*`.
- El usuario juega con la espada y con el mazo y no nota ninguna diferencia.
- La lanza se añade después sin tocar la máquina de la arena.

## Lo que no debe pasar

- Que la espada o el mazo cambien de ritmo, alcance o daño, aunque sea poco.
- Que un guardado antiguo deje de cargar, o que una expedición guardada valide sus ofertas de otra manera.
- Que la vista 3D o las capturas dejen de encontrar lo que leían de la arena.

## Lo que decide quien lo construya

- Los nombres y las firmas: la clase base del arma, sus métodos y la forma del «golpe» que el arma pide a la arena (alcance, cono, daño, empuje, modo de objetivos).
- Dónde viven los archivos. Propuesta: `realtime/armas/arma.gd`, `espada.gd`, `mazo.gd`.
- Cómo leen los tests el arma. Propuesta: `arena.arma.X`, para las cifras y el estado.
