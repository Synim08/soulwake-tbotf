# Combo de la espada · Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Remate (tercer ligero si aciertan los dos primeros) y pesado en dos tiempos para la espada, en los tres estilos.

**Architecture:** Las reglas viven en `arena.gd` (`_queue_attack`, `_advance_combo`, `_start_attack`, `_advance_attack`, `_resolve_attack`). Un número de golpe único, `swing_step()`, sustituye a las tres copias de `0 if attack_heavy else maxi(1, light_combo_step)` y alimenta poses, estela y vista 3D. Sin arte nuevo: el remate y el segundo pesado reutilizan poses con otra trayectoria de la hoja.

**Tech Stack:** Godot 4.7.2, GDScript, pruebas `extends SceneTree` en `juego/tests/`.

**Spec:** `docs/superpowers/specs/2026-12-02-combo-espada-design.md`

## Global Constraints

- Remate: 18 de daño, alcance algo mayor que el segundo ligero (68), coste de un ligero, ventana = la de hoy para encadenar (`COMBO_WINDOW`, últimos 180 ms del golpe anterior). Solo si el primer y el segundo ligero acertaron.
- Segundo pesado: 22 de daño, la mitad de `Combat.HEAVY_COST`, aturde y cuenta como pesado para todo; no pide que el primero acierte.
- Corte de vendaval, Corte de ruptura, Corte y parada e Impulso siguen en el **segundo** ligero. Contraataque de brasas e Impulso solo en el primer pesado.
- Rama `feat/combo-espada` desde `main`. Commits solo cuando el usuario los pida.

## Review Focus

- Primer ligero falla y segundo acierta (o al revés): pulsar ligero en la ventana del segundo no lanza remate ni encola un primer ligero.
- Sin estamina para el segundo pesado: el combo termina limpio, sin quedarse en `heavy_combo_step == 1`.
- Rotura de guardia, daño o beber a mitad de combo: `heavy_combo_step` vuelve a 0 donde hoy vuelve `light_combo_step`.
- Pulsar ligero durante el primer pesado no lanza el segundo pesado, ni pesado durante el remate.
- La vista 3D y la estela usan el mismo `swing_step()` que la lógica (el remate no se dibuja como segundo ligero).

---

### Task 1: Reglas del remate y del segundo pesado

**Files:**
- Modify: `juego/realtime/arena.gd` (constantes cerca de la línea 235; `_queue_attack` 1728; cola de combo 2104–2114; `_start_attack` 2273; `_advance_attack` 2354; `_resolve_attack` 2379; resets de `light_combo_step`)
- Test: `juego/tests/test_realtime_arena.gd` (`_test_sword_combo`)

**Interfaces:**
- Produces: `light_combo_step == 3` es el remate; `var heavy_combo_step := 0` (0 nada, 1 primer pesado, 2 segundo); `var first_light_connected := false`; `var heavy_queued := false`; `func swing_step() -> int` (1, 2, 3 ligeros; 0 primer pesado; 4 segundo pesado).
- Constantes: `FINISHER_DAMAGE := 18`, `FINISHER_REACH := 76.0`, `FINISHER_AIM_THRESHOLD := 0.80`, `FINISHER_DURATION := 0.40`, `FINISHER_IMPACT := 0.13`, `FINISHER_PREPARATION := 0.06`, `FINISHER_SWEEP_TIME := 0.12`; `HEAVY_SECOND_DAMAGE := 22`, `HEAVY_SECOND_COST_RATIO := 0.5`, `HEAVY_COMBO_WINDOW := 0.20`, `HEAVY_SECOND_DURATION := 0.60`, `HEAVY_SECOND_IMPACT := 0.24`.
- `_start_attack(heavy: bool, second_light := false, follow_up := false) -> bool`: `follow_up` es el remate (ligero) o el segundo pesado (pesado).

- [ ] **Step 1: Pruebas que fallan** en `_test_sword_combo(arena)`:
  - Primer y segundo ligero aciertan + pulsación en la ventana del segundo → al terminar, `light_combo_step == 3` y un enemigo a 70 px delante pierde `FINISHER_DAMAGE`.
  - Primer ligero falla (enemigo fuera de alcance) y segundo acierta → la pulsación no lanza remate: al terminar el segundo, `light_combo_step == 0`.
  - Pesado + pulsación de pesado en los últimos 0,20 s → `heavy_combo_step == 2`, estamina gastada = `HEAVY_COST * 0.5`, el enemigo pierde 22 y queda en `"stun"`.
  - Sin estamina para el segundo pesado → `heavy_combo_step == 0` al terminar.
  - Pulsar ligero durante el primer pesado no lanza el segundo pesado.
  - `swing_step()` devuelve 3 durante el remate y 4 durante el segundo pesado.
- [ ] **Step 2:** Correr `test_realtime_arena.gd`. Esperado: fallo de análisis por `heavy_combo_step` / `swing_step`.
- [ ] **Step 3:** Implementar. `first_light_connected` se fija al resolver el primer ligero con aciertos (como `second_light_connected`). La cola de ligeros acepta la pulsación en `light_combo_step == 2` solo si ambos acertaron; `_advance_attack` lanza el remate igual que hoy lanza el segundo. El pesado encola en `heavy_combo_step == 1` dentro de `HEAVY_COMBO_WINDOW`; el segundo pesado paga `Combat.HEAVY_COST * HEAVY_SECOND_COST_RATIO`, sin Impulso ni brasas. `_resolve_attack` usa daño, alcance y cono del remate en el paso 3 y 22 de daño en el segundo pesado. Donde hoy se pone `light_combo_step = 0` y `combo_queued = false`, también `heavy_combo_step = 0` y `heavy_queued = false`. El HUD de depuración (línea 4309) muestra «Ligero 3/3 · remate» y «Pesado 2/2».
- [ ] **Step 4:** Correr las 12 suites. Esperado: todas en verde.

### Task 2: Dibujo del remate y del segundo pesado

**Files:**
- Modify: `juego/realtime/arena.gd` (`_light_swing_pose`, `_heavy_swing_pose`, `_swing_action`, `_swing_duration`, `_blade_length`, `sword_trail_window`, `_pose_sword`, `_update_caelan_visual`)
- Modify: `juego/realtime/vista_3d.gd:1718` (usar `arena.swing_step()`)
- Test: `juego/tests/test_realtime_arena.gd` (en `_test_sword_combo`)

**Interfaces:**
- Consumes: `swing_step()`, constantes `FINISHER_*` y `HEAVY_SECOND_*` de Task 1.

- [ ] **Step 1: Pruebas que fallan:**
  - `sword_sample(3, 0.0, FINISHER_PREPARATION + FINISHER_SWEEP_TIME)` apunta casi recto (`absf(direction.angle()) < 0.3`) y es más larga que el segundo ligero.
  - En el segundo pesado la hoja barre al revés: el ángulo de `sword_sample(4, 0.0, t)` al principio del barrido es positivo y al final negativo (el primer pesado va de negativo a positivo).
  - `sword_trail_window(3, …)` y `(4, …)` devuelven grosor > 0.
- [ ] **Step 2:** Correr. Esperado: fallos (el paso 3 se dibuja como primer ligero; el 4 no existe).
- [ ] **Step 3:** Implementar. Remate: estocada; la hoja va de un ángulo pequeño a 0 con extensión que se alarga, acción del títere `"light_first"`. Segundo pesado: `_heavy_swing_pose` con los ángulos invertidos y la duración `HEAVY_SECOND_DURATION`, acción `"heavy"`. Las tres copias de `0 if attack_heavy else maxi(1, light_combo_step)` pasan a `swing_step()`.
- [ ] **Step 4:** Correr las 12 suites. Esperado: todas en verde.

### Task 3: Prueba del usuario

- [ ] El usuario juega: remate tras dos ligeros acertados, ningún remate si uno falla, pesado doble, y cómo se ven la estocada y el barrido de vuelta.
