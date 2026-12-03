# Mejoras de expedición del mazo — plan de implementación

> **Para agentes:** SUB-SKILL REQUERIDA: superpowers:executing-plans (el usuario eligió ejecutar en esta sesión). Los pasos usan casillas (`- [ ]`).

**Objetivo:** cinco mejoras de expedición propias del mazo (Choque, Inercia, Remolino, Temblor, Mazo y parada) y la sinergia «Parada contra el muro».

**Arquitectura:** las mejoras son ids nuevos en los grupos que ya existen de `run_upgrade.gd`. El sorteo de `run_progress.gd` las quita sin mazo o con versión < 9. Los efectos viven en `arena.gd`: en el bucle de impacto de `_resolve_attack`, en `_try_parry` y en un estado nuevo `tremor` que avanza cada cuadro. La vista 3D solo alarga la vida de las grietas mientras dura el temblor.

**Tecnología:** Godot 4.7.2, GDScript, tests headless propios (`check(cond, "texto")`).

**Spec:** [docs/superpowers/specs/2026-12-03-mazo-mejoras-design.md](../specs/2026-12-03-mazo-mejoras-design.md)

## Restricciones globales

- Nombres visibles: «Choque», «Inercia», «Remolino», «Temblor», «Mazo y parada»; sinergia «Parada contra el muro».
- Cifras: Choque +8 de daño y aturdimiento 0,4 s; Inercia 1/3 de carga; Remolino mitad exterior del área, acerca el 40 %; Temblor 3 s, 50 % de velocidad; Mazo y parada 48 px (`MACE_PUSH_SECOND`).
- Solo se ofrecen con el mazo. `RunProgress.VERSION := 9`; con versión < 9 las cinco salen de los grupos.
- Los ids nuevos se añaden **al final** de `LEVEL_NAMES` y `COUNTER_NAMES`: así, al quitarlos, el orden de `keys()` queda igual que antes y las ofertas guardadas se repiten idénticas.
- No hacer commit hasta que el usuario lo pida. Nunca añadir el audio de Sonniss ni los `.import` cambiados solo por fin de línea.
- Estilo D35: tinta ciruela `#281820`, hueso `#d9cbb0`.

**Ejecutar una suite** (desde `juego/`, con `G` = el ejecutable de Godot 4.7.2):
`timeout 200 "$G" --headless --path . -s tests/<suite>.gd -- --test-mode`
Una suite pasa cuando termina con «0 fallos» (la de arena dice «0 failures»).

## Foco de revisión

1. **Remolino junto a una roca:** un enemigo atraído que tiene una roca entre él y Caelan nunca termina dentro de la roca. Lo fija el test `remolino no mete en rocas` de la tarea 3.
2. **Choque en el borde de la sala:** si el empujón solo choca con el borde del campo (`FIELD`), sin roca ni enemigo, no hay Choque. Lo fija `choque no en el borde` de la tarea 2.
3. **Expedición guardada en versión 8 con mazo:** sus ofertas nunca contienen las mejoras nuevas, para que el sorteo repetido coincida. Lo fija la tarea 1.
4. **Inercia con carga guardada del Guardián mayor que 1/3:** no la baja. Lo fija la tarea 2.
5. **Temblor y runa:** un enemigo que pasa varios cuadros en las grietas recibe la runa una sola vez. Además, el temblor se borra al cambiar de sala. Lo fija la tarea 3.

---

### Tarea 1: Ids, nombres, textos, sinergia y sorteo

**Archivos:**
- Modificar: `juego/realtime/run_upgrade.gd` (constantes, `LEVEL_NAMES`, `COUNTER_NAMES`, `SYNERGIES`, descripciones)
- Modificar: `juego/realtime/run_progress.gd` (`VERSION`, `MACE_VERSION`, `MACE_ONLY`, `offer`, `_style_offer`)
- Test: `juego/tests/test_ofertas_estilos.gd`

**Interfaces:**
- Produce, en `run_upgrade.gd`:
  - `CRASH := "crash"`, `INERTIA := "inertia"`, `WHIRL := "whirl"`, `TREMOR := "tremor"`, `MACE_PARRY := "mace_parry"`
  - `CRASH_DAMAGE := 8`, `CRASH_STUN := 0.4`, `INERTIA_CHARGE := 1.0 / 3.0`, `WHIRL_PULL := 0.4`, `TREMOR_DURATION := 3.0`, `TREMOR_SLOW := 0.5`
  - Sinergia `"Parada contra el muro": [MACE_PARRY, CRASH]`
- Produce, en `run_progress.gd`: `MACE_VERSION := 9`, `VERSION := 9`, `MACE_ONLY := [Upgrade.CRASH, Upgrade.INERTIA, Upgrade.WHIRL, Upgrade.TREMOR, Upgrade.MACE_PARRY]`.

- [ ] **Paso 1: tests que fallan** en `test_ofertas_estilos.gd`, junto al test de `SWORD_ONLY` (línea ~89), con el mismo bucle de semillas y estilos:

```gdscript
var es_del_mazo := func(id: String) -> bool: return P.MACE_ONLY.has(id)
# con espada nunca salen
check(not P.offer(semilla, [], estilo[0], P.VERSION, false, estilo[1], [], false).any(es_del_mazo), "Mejoras del mazo: nunca con espada")
# versión 8 con mazo: el sorteo guardado no las conoce
check(not P.offer(semilla, [], estilo[0], 8, false, estilo[1], [], true).any(es_del_mazo), "Mejoras del mazo: no en ofertas de la versión 8")
# fuera del bucle: en 200 semillas con mazo aparecen las cinco al menos una vez
check(vistas_mazo.size() == 5, "Mejoras del mazo: las cinco se ofrecen con el mazo")
```

  Para el último, acumula en `vistas_mazo` (un `Dictionary` usado como conjunto) los ids de `MACE_ONLY` que salen con `mace=true` y versión `P.VERSION`, en los tres estilos. Mazo y parada solo sale en Contraataque. Añade también `check(U.SYNERGIES.has("Parada contra el muro"), ...)` y comprueba que `U.description(id)` no está vacío para los cinco ids.

- [ ] **Paso 2: ejecuta** `tests/test_ofertas_estilos.gd`. Esperado: falla en el parseo porque `MACE_ONLY` no existe.

- [ ] **Paso 3: implementa.**
  - En `run_upgrade.gd`, añade las constantes, los cuatro generales **al final** de `LEVEL_NAMES`, `MACE_PARRY` **al final** de `COUNTER_NAMES`, la sinergia y una descripción por id. Las descripciones siguen la tabla del spec, en una frase.
  - En `run_progress.gd`, añade `MACE_VERSION`, sube `VERSION` a 9 y define `MACE_ONLY`.
  - En `_style_offer`, cuando `not mace or version < MACE_VERSION`, quita `MACE_ONLY` de `own` y de `generic`. Hazlo en el mismo sitio donde hoy se quita `SWORD_ONLY`.
  - En la rama antigua de `offer` (versión < 6, línea ~40), quita `MACE_ONLY` de `remaining` y de `counter_pool`. Esas partidas tampoco las conocían.
  - Si hay alguna comprobación con `P.VERSION == 8` escrita a mano, actualízala.

- [ ] **Paso 4: ejecuta** `tests/test_ofertas_estilos.gd` y `tests/test_realtime_campaign.gd` (valida expediciones guardadas). Esperado: «0 fallos» en las dos.

---

### Tarea 2: Choque, Inercia y Mazo y parada

**Archivos:**
- Modificar: `juego/realtime/arena.gd` (bucle de impacto ~2661-2667, `second_light_connected` ~2708, `_try_parry` ~4495)
- Test: `juego/tests/test_realtime_arena.gd` (junto a `_test_mace_lights`)

**Interfaces:**
- Consume (tarea 1): `Upgrade.CRASH`, `CRASH_DAMAGE`, `CRASH_STUN`, `INERTIA`, `INERTIA_CHARGE`, `MACE_PARRY`.
- Produce: `func _mace_push(index: int, from: Vector2, distance: float, defeated_now: Array[int]) -> void` en `arena.gd`. Empuja al enemigo `index` alejándolo de `from` con `_slide`. Si el jugador tiene Choque y hay choque, aplica Choque.

**Cuándo hay choque** (decisión de esta tarea; el spec deja elegirla):
- Hay choque con roca si `_path_blocked(antes, antes + empuje, ENEMY_RADIUS)` es verdadero, o sea, una roca o el tronco frenan el empujón.
- Hay choque con enemigo si, tras deslizar, otro enemigo disponible y vivo queda a menos de `2 * ENEMY_RADIUS`.
- Llegar al borde de `FIELD` **no** cuenta: `_slide` lo recorta, pero `_path_blocked` no lo ve.

**Qué aplica Choque:**
- El empujado recibe `CRASH_DAMAGE` (pasa por `_float_damage`; si llega a 0 de vida, va a `defeated_now`) y `CRASH_STUN`.
- Si chocó con un enemigo, ese enemigo recibe lo mismo.
- El aturdimiento nunca acorta uno más largo: `time = maxf(time, CRASH_STUN)`, con `phase = "stun"`.
- Deja una chispa de tinta: `impact_sparks.append({"position": ..., "time": INTERRUPT_FLASH_DURATION, "heavy_interrupt": true})`.

- [ ] **Paso 1: tests que fallan** (nueva `_test_mace_upgrades(arena)`, llamada junto a `_test_mace_lights`; usa `_combo_setup` y `arena.weapon = "mace"`):
  - `choque contra roca`: pon `arena.route_obstacles = [Rect2(foe.position + Vector2(20, -40), Vector2(40, 80))]` y `choices = [U.CRASH]`, y dispara el primer ligero. Comprueba `foe.hp == 200 - MACE_LIGHT_FIRST_DAMAGE - U.CRASH_DAMAGE` y `foe.phase == "stun"`.
  - `choque contra enemigo`: pon `enemies[1]` a 30 px detrás de `foe`, en la línea del empujón, con hp 200. Los dos reciben `CRASH_DAMAGE` y quedan aturdidos.
  - `choque no en el borde`: pon `foe` a 5 px del borde derecho de `FIELD`, sin rocas. Comprueba `foe.hp == 200 - MACE_LIGHT_FIRST_DAMAGE`.
  - `choque solo con la mejora`: el caso de la roca sin `CRASH` no añade daño.
  - `inercia`: con `[U.INERTIA]`, acierta el segundo ligero y comprueba `is_equal_approx(arena.mace_stored_charge, U.INERTIA_CHARGE)`. Con `mace_stored_charge = 0.66` antes, sigue en `0.66`.
  - `mazo y parada`: con `counter_style` y `[U.MACE_PARRY]`, llama a `arena._try_parry(foe, false)` con `parry_time > 0`. Comprueba que `foe` se alejó ≥ `MACE_PUSH_SECOND - 1` y que con espada no se mueve.
  - `parada contra el muro`: con `[U.MACE_PARRY, U.CRASH]` y una roca detrás, el parry quita `CRASH_DAMAGE`. Con solo `MACE_PARRY` no lo quita.

- [ ] **Paso 2: ejecuta** `tests/test_realtime_arena.gd`. Esperado: fallan los checks nuevos.

- [ ] **Paso 3: implementa.**
  - Sustituye el `_slide` del retroceso, en la rama `mace_light and not heavy_effects`, por `_mace_push(index, player, push, defeated_now)`. Las demás armas y el pesado siguen con su `_slide` de siempre.
  - Inercia: justo donde se pone `second_light_connected`, si es verdadero, `is_mace()` y `_level_upgrade(Upgrade.INERTIA)`, haz `mace_stored_charge = maxf(mace_stored_charge, Upgrade.INERTIA_CHARGE)`.
  - Mazo y parada: en `_try_parry`, tras aturdir al atacante, si `is_mace()`, `_level_upgrade(Upgrade.MACE_PARRY)` y `marcado >= 0` y no es piedra, llama a `_mace_push(marcado, player, MACE_PUSH_SECOND, defeated)`. Si `defeated` no queda vacío, pásalo al mismo camino de derrotas que usa el ataque. La sinergia sale sola porque `_mace_push` mira `CRASH`.

- [ ] **Paso 4: ejecuta** `tests/test_realtime_arena.gd`. Esperado: «0 failures».

---

### Tarea 3: Remolino y Temblor

**Archivos:**
- Modificar: `juego/realtime/arena.gd` (bucle de impacto del pesado, nuevo estado `tremor`, movimiento de enemigos ~3292, reinicios en ~773, ~867 y `_enter_zone`, dibujo del arrastre)
- Modificar: `juego/realtime/vista_3d.gd` (~1200-1240: duración de las grietas)
- Test: `juego/tests/test_realtime_arena.gd` (`_test_mace_upgrades`)

**Interfaces:**
- Consume (tarea 1): `WHIRL`, `WHIRL_PULL`, `TREMOR`, `TREMOR_DURATION`, `TREMOR_SLOW`.
- Produce en `arena.gd`:
  - `var tremor: Dictionary = {}`. Vale `{position: Vector2, radius: float, time: float, touched: Array[int]}` mientras dura y `{}` cuando no hay temblor.
  - `func _advance_tremor(delta: float) -> void`, llamada junto a las dos llamadas a `_advance_hit_effects(delta)`.
  - `func _enemy_time_rate(index: int) -> float`, que devuelve `_enemy_ice_rate(index) * (Upgrade.TREMOR_SLOW si está dentro del temblor, si no 1.0)`. Sustituye a `_enemy_ice_rate` **solo** en el `delta` del bucle de movimiento (~3292). Las comprobaciones de congelado siguen con `_enemy_ice_rate`.
  - `var whirl_trails: Array[Dictionary]` con `{from, to, time}`. Se dibuja en `_draw_ground_marks_back` como un trazo de tinta ciruela que se desvanece en 0,4 s.

**Reglas:**
- Las dos piden `mace_slam and attack_charge >= 1.0`, igual que `mace_fire`.
- **Remolino:** en el bucle de impacto, después del retroceso, a cada enemigo golpeado cuya distancia original esté entre `reach * 0.5` y `reach`, haz `enemy.position = _slide(enemy.position, enemy.position.direction_to(player) * enemy.position.distance_to(player) * WHIRL_PULL, ENEMY_RADIUS)`. `_slide` impide entrar en rocas. La piedra y el jefe en `dash` siguen la misma excepción que el retroceso. Añade la entrada a `whirl_trails`.
- **Temblor:** al resolver el golpe, `tremor = {position: player, radius: reach, time: TREMOR_DURATION, touched: []}`. En cada cuadro, `_advance_tremor`, para cada enemigo disponible y vivo dentro del radio:
  - si `_heavy_interrupts(enemy)` es verdadero, `_stun_enemy(index, MACE_SLAM_STUN_MAX)` y la chispa de interrupción;
  - si no está en `touched`, añádelo, y aplica `_apply_burn` una vez con la runa `fire` o `wet_enemies[index] = WET_DURATION` con `water`.
  Los enemigos golpeados por el mismo pesado ya recibieron su runa en el impacto (Fuego ya da dos cargas), así que entran directamente en `touched`.
- `tremor = {}` en los mismos tres sitios donde se pone `mace_stored_charge = 0.0`.

- [ ] **Paso 1: tests que fallan** (usa `_mace_slam(arena, arena.MACE_CHARGE_FULL)` para la carga completa):
  - `remolino atrae`: con `[U.WHIRL]` y `foe` a 100 px, tras el golpe está más cerca que `100 + KNOCKBACK_HEAVY`, es decir, lo atrajo. Con `_mace_slam(arena, 0.4)` no lo atrae.
  - `remolino no mete en rocas`: pon una roca entre `foe` y Caelan, pegada a `foe`, pero sin tapar la línea de golpe. Tras el golpe, `foe.position` no está dentro de ninguna `route_obstacles[i].grow(ENEMY_RADIUS - 1)`.
  - `temblor ralentiza`: con `[U.TREMOR]`, tras el golpe `arena.tremor.time == U.TREMOR_DURATION` y `_enemy_time_rate(i) == 0.5` para un enemigo dentro. Tras `_advance_tremor(U.TREMOR_DURATION + 0.01)` es `{}` y la tasa vuelve a `1.0`.
  - `temblor corta avisos`: pon `enemies[1]` dentro y fuera del golpe original con `phase = "tell"` y `time = 0.8`, y tras `_advance_tremor(0.016)` está en `"stun"`. Uno en `"chase"` dentro no se aturde.
  - `temblor runa una vez`: con `weapon_addons = ["fire"]`, mete `enemies[1]` dentro tras el golpe. Llama a `_advance_tremor(0.016)` cinco veces y comprueba `burns[1].stacks == 1`.
  - `temblor se borra al cambiar de sala`: tras el golpe, `arena._enter_zone(...)` con una sala válida (copia la que usa el test del Guardián para `mace_stored_charge`) deja `tremor.is_empty()`.

- [ ] **Paso 2: ejecuta** `tests/test_realtime_arena.gd`. Esperado: fallan los checks nuevos.

- [ ] **Paso 3: implementa** según las reglas de arriba.
  - En `vista_3d.gd`, cuando la ola es la del mazo y `arena.tremor` no está vacío, mantén `ola.visible` y el `alfa` a 1 hasta `TREMOR_DURATION - 0.5`. Después se seca con el mismo `smoothstep` hasta `TREMOR_DURATION`.
  - El frente de la ola (`frente`) no sigue creciendo mientras dura el temblor: usa como tope `alcance`.

- [ ] **Paso 4: ejecuta** las 12 suites con el bucle `for t in tests/test_*.gd`. Esperado: todas con 0 fallos.

- [ ] **Paso 5: captura.** Copia `tests/capture_mazo.gd` en `tests/capture_mazo_mejoras.gd`, eligiendo `[U.TREMOR, U.WHIRL]` y un pesado cargado. Ejecútala con ventana y mira la imagen: deben verse las grietas a 1,5 s del golpe y el trazo del remolino. Envía la imagen al usuario.

---

## Fin

El usuario prueba el juego. Commit y PR solo cuando lo pida.
