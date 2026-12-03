# Armas en su propio archivo — plan de implementación

> **Para agentes:** SUB-SKILL REQUERIDA: superpowers:executing-plans (el usuario trabaja en esta sesión, sin subagentes). Los pasos usan casillas (`- [ ]`).

**Objetivo:** sacar la espada y el mazo de `arena.gd` a un archivo por arma, cada una con su propia máquina de ataque, **sin cambiar cómo se juega**.

**Arquitectura:** `arena.weapon` sigue siendo el texto guardado (`"sword"`, `"mace"`). Al asignarlo se crea `arena.arma`, la instancia del script del arma. La arena conserva lo común:
- el búfer de entrada;
- el cobro de estamina y las mejoras comunes (Impulso, Eco, réplica, Brasas);
- el bucle de golpear enemigos;
- los elementos, el parry y el bloqueo, y el guardado.

En cada costura llama al arma.

**Tecnología:** Godot 4.7.2, GDScript, tests headless propios.

**Spec:** [docs/superpowers/specs/2026-12-03-armas-separadas-design.md](../specs/2026-12-03-armas-separadas-design.md)

## Restricciones globales

- **Mover, no reescribir.** Mismas cifras, tiempos, ventanas y orden de cálculo. Un cuerpo de función se traslada copiado y solo cambia `x` por `arena.x` o `arma.x`.
- **Los tests no cambian lo que comprueban,** solo dónde leen:
  - las cifras: `arena.MACE_LIGHT_REACH` pasa a `Mazo.LIGHT_REACH`, con `const Mazo = preload("res://realtime/armas/mazo.gd")` en el test;
  - el estado: `arena.light_combo_step` pasa a `arena.arma.light_combo_step`.
- **`arena.weapon = "mace"`** sigue funcionando en los tests y en el guardado: el setter crea el arma.
- **El guardado no cambia:** sigue el campo `weapon` con `"sword"` o `"mace"`. Las ofertas guardadas validan igual.
- No hacer commit hasta que el usuario lo pida. Nunca añadir el audio de Sonniss ni los `.import` cambiados solo por fin de línea.

**Ejecutar las suites** (desde `juego/`, con `G` = el ejecutable de Godot 4.7.2):

```
for t in tests/test_*.gd; do timeout 200 "$G" --headless --path . -s "$t" -- --test-mode; done
```

Pasa si cada suite dice «0 fallos» o «0 failures» **y no hay ningún `SCRIPT ERROR`**. Un error de script corta el test en silencio sin contarlo como fallo, así que hay que buscarlo siempre con `grep -c "SCRIPT ERROR"`.

**Línea base:** antes de empezar, anota el número de comprobaciones de cada suite. Arena: 675; las demás, las que salgan. Ese número no puede bajar en ninguna tarea.

## Foco de revisión

1. **El ritmo de la espada:** la ventana del combo, el remate que pide dos aciertos y el segundo pesado en su ventana de 0,20 s salen igual. Lo cubren los tests del combo que ya existen (`_test_sword_combo`): deben pasar sin tocar sus valores.
2. **Cambiar de arma en mitad de una partida** (la herrería o `restore_run`): el arma nueva empieza sin restos del combo ni de la carga de la anterior. Lo fija la tarea 1.
3. **El mazo cargando al volver de una pausa o al perder la guardia:** se cancela la carga como antes (`_cancel_mace_charge` en los mismos sitios). Lo cubren los tests de carga que ya existen.
4. **Las poses y la estela del arma en la vista 3D:** ningún test las mira. Por eso cada tarea termina con la captura de la espada y la del mazo, comparadas con las de `main`.
5. **Expediciones guardadas con ofertas de las versiones 6 a 9:** validan igual con el id del arma en vez de `mace: bool`. Lo cubren `test_ofertas_estilos` y `test_realtime_campaign`.

---

## Interfaz del arma (la fija la tarea 1; las demás la usan)

`realtime/armas/arma.gd` (`class_name` no; se carga con `preload`) define `extends RefCounted` y `var arena`. Las funciones virtuales, con su comportamiento por defecto:

| Función | Cuándo la llama la arena | Sustituye a |
|---|---|---|
| `queue(action: String) -> bool` | En `_buffered_attack_step`, con un ataque en curso. `true` si el arma consumió la pulsación. | Las ramas de `combo_queued` y `heavy_queued` (líneas 2211-2226) |
| `begin(heavy: bool) -> bool` | Desde parado. | `_start_attack(heavy)` y `_begin_mace_charge()` |
| `busy() -> bool` | Si el arma ocupa a Caelan sin `attack_time`. | `mace_charging` en los `if` de la arena |
| `step(delta: float) -> void` | Cada cuadro. | `_mace_charge_step` |
| `cancel() -> void` | Pausa, rotura de guardia, reinicio, cambio de sala. | `_cancel_mace_charge` |
| `timing(heavy: bool, second: bool, follow_up: bool) -> Vector2` | En `_start_attack`. Devuelve (duración, impacto). | Las líneas 2473-2481 |
| `stamina_ratio() -> float` | En `_start_attack`. | `MACE_STAMINA_RATIO` |
| `chain() -> bool` | Al acabar un ataque. `true` si empezó el siguiente golpe del combo. | Las líneas 2540-2549 |
| `strike() -> Dictionary` | Al empezar `_resolve_attack`. Devuelve `{reach, aim, damage, push, stun, slam}`, con los mismos valores que hoy calcula la arena. | El cálculo de alcance, cono, daño y empuje |
| `hit(index: int, golpe: Dictionary, defeated: Array[int]) -> void` | Por enemigo golpeado, en lugar del empuje. | `_slide` del retroceso, `_mace_push`, Remolino |
| `after_hits(golpe: Dictionary, hits: int) -> void` | Tras el bucle. | Inercia |
| `guard_cost_ratio() -> float` | En `_apply_enemy_hit`. | `MACE_GUARD_COST_RATIO` |
| `on_block() -> void` / `on_parry(index: int, projectile: bool) -> void` | Al parar un golpe o hacer parry. | Carga guardada, Mazo y parada |
| `finisher_ready() -> bool` | Para el búfer y la vista. | `_finisher_ready` |
| `static excluded_upgrades() -> Array` | En las ofertas. | `SWORD_ONLY` y `MACE_ONLY` |
| `draw_ground(lienzo: Node2D) -> void` | En `_draw_ground_marks_back`. | `_draw_mace_reach` |
| `draw_3d(vista, mano: Vector3, dir: Vector2, largo: float) -> void` | En `vista_3d._arma`. | La rama `is_mace()` y `_mazo` |

**Registro:** `realtime/armas/armas.gd` tiene `const SCRIPTS := {"sword": preload("espada.gd"), "mace": preload("mazo.gd")}` y `static func create(id: String, arena) -> RefCounted` (un id desconocido crea la espada).

**Cambio de arma:** el setter `var weapon := "sword": set(v)` asigna el texto y crea `arma = Armas.create(v, self)`. El estado del combo y de la carga vive en el arma, así que el arma nueva empieza limpia.

**Poses:** las funciones de pose de la espada (`_light_swing_pose`, `_heavy_swing_pose`, `_swing_pose`, `sword_sample`, `sword_trail_window` y sus ayudantes, ~5044-5296) pasan a `arma.gd` como base. El mazo las hereda tal cual, como hoy, y la lanza podrá sustituirlas. La arena las llama con `arma.`.

---

### Tarea 1: Base, registro y espada (punto de control)

**Archivos:**
- Crear: `juego/realtime/armas/arma.gd`, `armas.gd`, `espada.gd`
- Modificar: `juego/realtime/arena.gd` (máquina de ataque, constantes de la espada, poses), `juego/realtime/vista_3d.gd` y `caelan_sprite.gd` (si leen poses o constantes de la arena)
- Test: `juego/tests/test_realtime_arena.gd` y cualquier test o captura que lea constantes o estado de la espada (búscalos con `grep -rn "arena\.\(LIGHT_\|HEAVY_\|FINISHER_\|COMBO_\|light_combo_step\|heavy_combo_step\|combo_queued\|heavy_queued\|first_light_connected\|second_light_connected\)" tests`)

**Interfaces:** produce la tabla de arriba, completa en `arma.gd`. `espada.gd` implementa todo menos lo del mazo.

- [ ] **Paso 1: línea base.** Ejecuta las 12 suites y anota las comprobaciones por suite. Haz las capturas de `capture_mazo.gd` y de una espada atacando y guárdalas como referencia.
- [ ] **Paso 2: test nuevo que falla.** En `test_realtime_arena.gd`, `_test_weapon_switch`:
  - `arena.weapon = "sword"`, empieza un ligero y pasa al segundo en la ventana;
  - `arena.weapon = "mace"`;
  - comprueba `arena.arma.light_combo_step == 0`, `not arena.arma.busy()` y que `arena.arma` es instancia de `Armas.SCRIPTS["mace"]`.
- [ ] **Paso 3: ejecuta la suite de la arena.** Esperado: `SCRIPT ERROR` porque no existe `arma`.
- [ ] **Paso 4: implementa.**
  - Crea los tres archivos.
  - Mueve a `espada.gd` las constantes de la espada (`LIGHT_*`, `HEAVY_*`, `FINISHER_*` y `COMBO_*` propias del arma; quitan el prefijo si queda claro, por ejemplo `Espada.FINISHER_DAMAGE`).
  - Mueve también su estado (`light_combo_step`, `heavy_combo_step`, `combo_queued`, `heavy_queued`, `first_light_connected`, `second_light_connected`) y las funciones de la tabla.
  - La arena llama a `arma.` en cada costura.
  - Las mejoras comunes que leen el paso del combo, como Corte de ruptura (`light_second`) o Impulso, lo leen de `golpe` o de `arma.`.
  - El mazo sigue en la arena en esta tarea, pero detrás de `arma` (un `mazo.gd` mínimo que delega en las funciones de la arena), para que la tabla sea la única entrada.
- [ ] **Paso 5: actualiza los tests** para que lean de `Espada.X` y `arena.arma.X`. No cambies ningún valor esperado ni ninguna condición.
- [ ] **Paso 6: ejecuta las 12 suites.** Esperado: el mismo número de comprobaciones que en la línea base (+3 del test nuevo), 0 fallos y 0 `SCRIPT ERROR`.
- [ ] **Paso 7: captura** la espada atacando y compárala con la referencia del paso 1: misma pose, estela y largo.
- [ ] **Paso 8: punto de control con el usuario.** Enséñale:
  - las suites;
  - `wc -l` de `arena.gd` antes y después, y de `espada.gd`;
  - cuántas llamadas a `arma.` hay en la arena;
  - la captura.

  El usuario decide si se sigue con la B o se vuelve a la A. Este es el único alto del plan.

---

### Tarea 2: El mazo en su archivo

**Archivos:**
- Modificar: `juego/realtime/armas/mazo.gd` (pasa de mínimo a completo), `juego/realtime/arena.gd`, `juego/realtime/vista_3d.gd`
- Test: `juego/tests/test_realtime_arena.gd`, `juego/tests/capture_mazo*.gd` (búscalos con `grep -rn "arena\.\(MACE_\|mace_\|_mace\|_begin_mace\|_release_mace\|_cancel_mace\|mace_slam_damage\)" tests`)

**Interfaces:** consume la tabla de la tarea 1.

Pasan a `mazo.gd`:
- `MACE_*` y su estado: `mace_charging`, `mace_charge_time`, `mace_charge_paid`, `mace_stored_charge`;
- `mace_charge()`, `mace_slam_damage()`, `_mace_push` con `_crash_hit`;
- Choque, Inercia y Mazo y parada;
- las runas del mazo: Fuego con carga completa y Viento ×2;
- `_draw_mace_reach` (que pasa a ser `draw_ground`) y `_mazo` de la vista (que pasa a ser `draw_3d`).

La regla de cuándo se disparan Remolino y Temblor va al mazo. El efecto común se queda en la arena (`tremor`, `whirl_trails`, `_advance_tremor` y `_enemy_time_rate`), y el mazo lo llama.

- [ ] **Paso 1: test que falla.** En `_test_weapon_switch`, tras cargar el mazo a medias (`arena.arma.step(0.4)` con `heavy` pulsado), `arena.weapon = "sword"` y vuelta a `"mace"`. Comprueba que `arena.arma.mace_charge() == 0.0` y `arena.arma.mace_stored_charge == 0.0`.
- [ ] **Paso 2: ejecuta.** Esperado: falla o `SCRIPT ERROR`.
- [ ] **Paso 3: implementa** el traslado. No debe quedar ningún `is_mace()` en `arena.gd` ni en `vista_3d.gd`; compruébalo con `grep -c "is_mace()"`, que debe dar 0. `is_mace()` puede seguir existiendo como atajo de lectura para la herrería, si la usa.
- [ ] **Paso 4: actualiza los tests** a `Mazo.X` y `arena.arma.X`, sin cambiar valores.
- [ ] **Paso 5: ejecuta las 12 suites.** Esperado: mismo número de comprobaciones (+1), 0 fallos y 0 `SCRIPT ERROR`.
- [ ] **Paso 6: captura** con `capture_mazo.gd` y `capture_mazo_mejoras.gd` y compara con `main`: área de carga, cabeza, grietas y trazo del remolino.

---

### Tarea 3: Ofertas y herrería leen el registro

**Archivos:**
- Modificar: `juego/realtime/run_progress.gd`, `juego/realtime/expedition_store.gd`, `juego/realtime/forge.gd`, `juego/realtime/arena.gd` (la llamada a `offer`)
- Test: `juego/tests/test_ofertas_estilos.gd`

**Interfaces:**
- Consume: `Armas.SCRIPTS` y `static excluded_upgrades()` de la tarea 1.
- Produce: `RunProgress.offer(..., addons: Array = [], weapon: String = "sword")`. El último parámetro pasa de `mace: bool` a `weapon: String`.

Reglas:
- `_style_offer` quita `Armas.SCRIPTS[weapon].excluded_upgrades()`.
- `Espada.excluded_upgrades()` devuelve las cinco del mazo.
- `Mazo.excluded_upgrades()` devuelve las cuatro de la espada.
- Con versión < `MACE_VERSION`, las del mazo se quitan siempre, como hoy.
- `Forge.WEAPONS` y `Forge.NAMES` se leen del registro: cada script de arma da `const ID` y `const NOMBRE` («Espada», «Mazo»).
- Un `weapon` desconocido en un guardado se trata como `"sword"`, igual que hoy trata `mace` ausente.

- [ ] **Paso 1: test que falla.** En `test_ofertas_estilos.gd`, cambia las llamadas con `true`/`false` del mazo a `"mace"`/`"sword"`. Añade que `P.offer(s, [], ..., [], "inexistente") == P.offer(s, [], ..., [], "sword")` para 30 semillas.
- [ ] **Paso 2: ejecuta.** Esperado: falla, porque `offer` aún espera un `bool`.
- [ ] **Paso 3: implementa.** Borra `SWORD_ONLY` y `MACE_ONLY` de `run_progress.gd` después de llevarlos a los scripts de arma. Actualiza los demás llamadores de `offer` (`grep -rn "\.offer(" realtime`).
- [ ] **Paso 4: ejecuta las 12 suites.** Esperado: 0 fallos y 0 `SCRIPT ERROR`. En `test_realtime_campaign` debe dar el mismo número de comprobaciones: valida expediciones guardadas.
- [ ] **Paso 5: fin.** El usuario juega con la espada y con el mazo. Commit y PR solo cuando lo pida.
