# Herrería por arma: el mazo en la herrería

Diseño acordado el 2 de diciembre de 2026. Rama de trabajo: `feat/herreria-armas`. Es el paso 2 del [diseño del mazo](2026-12-02-mazo-design.md). El paso 1, el mazo jugable con un interruptor de prueba, ya está en `main` (PR 15).

## Por qué

El mazo ya se ha probado en partida. Ahora necesita su sitio en la herrería: se desbloquea, se mejora por separado de la espada, y desde allí se elige con qué arma sale cada expedición. Así desaparece el interruptor «Mazo · prueba».

## Objetivos

- Una pestaña **Espada** y otra **Mazo** en la herrería, cada una con el dibujo de su arma y sus huecos.
- El **mazo se desbloquea** por **3 de mineral**.
- Cada arma tiene **sus propias runas, huecos y temple**. Una runa se fabrica para un arma y no se comparte con la otra.
- Un botón **«Llevar en la expedición»** en cada pestaña elige el arma de la próxima salida y sustituye al interruptor.
- **Las seis runas sirven en el mazo:**
  - Agua, Filo, Aguante y Savia hacen lo mismo que en la espada.
  - **Fuego** (decidido): el pesado del mazo con **carga completa** quema a todo lo que alcanza, y deja **dos cargas** de quemadura de golpe en vez de una. Lo pidió el usuario para compensar que solo ese golpe aplica fuego. Con tres cargas, el límite (`FIRE_STACK_LIMIT`), el enemigo estalla. Por eso dos mazazos seguidos bastan.
  - **Viento** (decidido): el **segundo ligero empuja el doble**.

## Lo que queda fuera

- **Las mejoras propias del mazo**, que la spec del mazo preveía de 2 a 3. Propuesta mía: dejarlas para un PR aparte. Son diseño de combate nuevo y no herrería.
- El Berserker.

## Lo que no debe pasar

- Que un guardado antiguo deje de cargar, o que pierda las runas, los huecos o el temple de la espada.
- Que el Corte de vendaval salga con el mazo por llevar Viento. Hoy `_level_upgrade(GALE_CUT)` da verdadero con solo tener Viento puesto.
- Que una expedición en curso cambie de arma al tocar la herrería. El arma se fija al salir.

## Enfoques considerados

- **A. Campos paralelos con prefijo `mace_` (elegido, mi propuesta):**
  - `addons`, `weapon_addons` y `slots` siguen siendo los de la espada, sin migración.
  - Se añaden `mace` (desbloqueado), `mace_addons`, `mace_weapon_addons` y `mace_slots`.
  - Se añade `weapon`, el arma elegida, `"sword"` o `"mace"`.
  - Ventajas: los guardados antiguos valen tal cual, y la validación se repite con otros nombres.
- **B. Un diccionario por arma** (`weapons: {sword: {...}, mace: {...}}`):
  - Es más limpio si llega una tercera arma.
  - Obliga a migrar los guardados y a reescribir la validación y los tests de la herrería.
  - Descartado mientras haya dos armas.

## Cómo se construye

- **Guardado** (`expedition_store.gd`):
  - Los campos nuevos se validan con las mismas reglas que los de la espada.
  - Si `mace` es falso, no puede haber runas ni temple del mazo.
  - `weapon == "mace"` exige `mace`.
  - Los guardados sin estos campos salen con espada, sin mazo y con un hueco.
- **Herrería** (`campaign.gd` y `forge.gd`):
  - Arriba, dos pestañas.
  - Sin desbloquear, la pestaña Mazo muestra el mazo con candado y un botón «Forjar el mazo · 3 mineral».
  - Ya desbloqueado, el menú es idéntico al de la espada, pero sobre los campos del arma de la pestaña.
  - El catálogo, el temple, el martillo, las pinceladas y la salpicadura son los mismos.
  - Fabricar o templar en una pestaña solo afecta a esa arma.
  - «Llevar en la expedición» guarda `weapon`. En la pestaña del arma elegida se lee «La llevas» y queda desactivado.
  - El botón de la herrería en el pueblo muestra el arma elegida y sus runas.
- **Dibujo** (`espada_herreria.gd`):
  - Una propiedad `mace` dibuja el mazo: mango corto y cabeza gorda.
  - Con el mazo, los tres huecos van **en la cabeza**.
  - `slot_center` y `slot_radius` siguen siendo la única fuente de dónde van los huecos, así que el martillo y la runa expulsada funcionan sin cambios.
- **Salida** (`campaign.gd`):
  - Se quita `mace_toggle`.
  - Una salida nueva toma `weapon` del guardado y lleva las runas puestas de esa arma.
  - Al reanudar no cambia nada: la expedición ya guarda su arma y sus runas.
- **Combate** (`arena.gd`):
  - **Fuego:** el pesado del mazo con `attack_charge >= 1` cuenta como ascuas para la quemadura y llama dos veces a `_apply_burn` por enemigo.
  - **Viento:** el segundo ligero del mazo empuja el doble.
  - El Corte de vendaval solo se activa por Viento si el arma es la espada.
  - Las descripciones de las runas cambian según la pestaña.
- **Pruebas:**
  - Guardados antiguos siguen valiendo, y los guardados con mazo validan.
  - Las runas de un arma no aparecen en la otra.
  - Fuego y Viento hacen su efecto en el mazo, y Viento no lanza vendaval con el mazo.
  - La salida usa el arma elegida.
  - Las 12 suites siguen pasando.

## Lo que decide quien lo construya

- La forma exacta del mazo en la herrería, en estilo D35.
- Cómo se ven las pestañas, siempre con las pinceladas del menú actual.
- Dónde va el botón «Llevar en la expedición» dentro del panel izquierdo.
