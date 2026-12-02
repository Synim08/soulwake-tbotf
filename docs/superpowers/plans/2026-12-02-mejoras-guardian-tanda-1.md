# Mejoras de especialización · tanda 1 · Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Ofertas de expedición con tres estilos y sin guion elemental, y las cuatro primeras mejoras del Guardián.

**Architecture:** `run_progress.gd` decide las ofertas; recibe el estilo y, desde la versión 6, reparte al azar con las mejoras dependientes de un elemento cerradas hasta tener su fuente. `run_upgrade.gd` guarda ids, nombres y cifras. `arena.gd` aplica los efectos; el HUD y los mensajes leen los nombres.

**Tech Stack:** Godot 4.7.2, GDScript, pruebas `extends SceneTree` en `juego/tests/`.

**Spec:** `docs/superpowers/specs/2026-12-02-mejoras-especializaciones-design.md`

## Global Constraints

- Las expediciones guardadas con versión anterior conservan sus ofertas exactas (las pruebas de `LEGACY_VERSION` y de versiones 2–5 no cambian).
- El estilo base (ni Guardián ni Contraataque) conserva sus ofertas de hoy en las versiones antiguas.
- Paso de muralla 70 %; Onda de guardia sin maná y 4 s de espera; Aguante de roca 10 de estamina por segundo bloqueando quieto.
- Textos al jugador en español.
- Commits solo cuando el usuario los pida.

## Review Focus

- Guardado en `ice_trial` con versión 5: hoy se rechaza si `v < VERSION`; al subir `VERSION` a 6 no debe rechazarse.
- Contraataque nunca recibe Guardia firme (como hoy) y Guardián nunca recibe mejoras de Contraataque, ni al revés.
- Una oferta nunca repite una mejora ya elegida ni ofrece dos veces la misma.
- Onda de guardia no sale si se suelta el bloqueo sin haber parado nada, ni dos veces seguidas en menos de 4 s.
- Aguante de roca no recupera si Caelan se mueve, ni pasa del máximo.

---

### Task 1: Ofertas por estilo y sin guion

**Files:**
- Modify: `juego/realtime/run_upgrade.gd` (ids y nombres del Guardián)
- Modify: `juego/realtime/run_progress.gd:7-60`
- Modify: `juego/realtime/arena.gd:1430,1452` (pasar el estilo; nombre en el mensaje)
- Modify: `juego/realtime/prototype_hud.gd:169,281` (nombres)
- Modify: `juego/realtime/expedition_store.gd:250-370` (validar con el estilo)
- Test: `juego/tests/test_ofertas_estilos.gd` (nuevo)

**Interfaces:**
- Produces: `Upgrade.GUARD_EMBERS = "guard_embers"`, `WALL_STEP = "wall_step"`, `GUARD_WAVE = "guard_wave"`, `ROCK_STAMINA = "rock_stamina"`; `Upgrade.GUARDIAN_NAMES` (Escudo de ascuas, Paso de muralla, Onda de guardia, Aguante de roca); `Upgrade.display_name(id) -> String` que busca en los cuatro diccionarios.
- Produces: `RunProgress.offer(seed, choices, counter_style := false, version := VERSION, ice_trial := false, guardian_style := false) -> Array`; `RunProgress.STYLE_VERSION := 6`, `ICE_VERSION := 5`, `VERSION := 6`.
- Fuentes de fuego: `EMBER_HEAVY`, `GUARD_EMBERS`. Fuentes de agua: `WATER_PULSE`. Dependen del fuego: `EMBER_PULSE`, `EMBER_SPREAD`. `GALE_CUT` pide fuego o agua.

- [ ] **Step 1: Pruebas que fallan** en `test_ofertas_estilos.gd`, recorriendo semillas 0..199:
  - Guardián v6: cada oferta tiene 2 ids distintos; uno está en `GUARDIAN_NAMES`; ninguno en `COUNTER_NAMES`.
  - Contraataque v6: ninguno en `GUARDIAN_NAMES`; nunca `STEADY_GUARD`.
  - Base v6: ninguno de los dos diccionarios de especialización.
  - Sin fuente de fuego en `choices`, nunca `EMBER_PULSE` ni `EMBER_SPREAD`; sin fuego ni agua, nunca `GALE_CUT`.
  - Con `choices = [GUARD_EMBERS]` alguna semilla ofrece `EMBER_PULSE`.
  - En 200 semillas, la primera oferta del Guardián no es siempre la misma (sin guion).
  - Nunca se ofrece una mejora ya en `choices`.
  - `offer(19, [], true, 5)` es igual que antes del cambio (guardar el valor actual antes de tocar el código).
  - `ExpeditionStore._valid_progress` acepta `{"v": 5, "ice_trial": true, ...}` válido.
- [ ] **Step 2:** Correr la prueba. Esperado: fallo de análisis por `GUARDIAN_NAMES`.
- [ ] **Step 3:** Implementar. Para `version >= STYLE_VERSION` y sin `ice_trial`: oferta = [propia, genérica] si el estilo tiene mejoras propias libres; si no, dos genéricas. Las genéricas son `LEVEL_NAMES` más `WATER_PULSE`, quitando las elegidas, las cerradas por elemento y `STEADY_GUARD` en Contraataque. El camino de versiones antiguas queda igual. `arena` pasa `guardian_style`; `expedition_store` lo lee de la expedición y lo pasa a `_valid_progress`; la comprobación de `ice_trial` usa `ICE_VERSION`. El HUD y el mensaje usan `display_name`.
- [ ] **Step 4:** Correr la prueba nueva y las 11 suites. Esperado: todas en verde.

### Task 2: Las cuatro mejoras del Guardián

**Files:**
- Modify: `juego/realtime/run_upgrade.gd` (descripciones y cifras)
- Modify: `juego/realtime/arena.gd` (`_apply_enemy_hit`, `_physics_process` cerca de la línea 1696, ritmo de bloqueo)
- Test: `juego/tests/test_realtime_arena.gd` (`_test_guardian_upgrades`)

**Interfaces:**
- Consumes: ids de Task 1; `_level_upgrade(id)`; `_apply_burn(index)`; `_slide(pos, motion, ENEMY_RADIUS)`.
- Produces: `Upgrade.WALL_STEP_PACE := 0.70`, `GUARD_WAVE_COOLDOWN := 4.0`, `GUARD_WAVE_RADIUS := 90.0`, `GUARD_WAVE_PUSH := 40.0`, `ROCK_STAMINA_RATE := 10.0`; en `arena`: `guard_parries: int` (golpes parados en el bloqueo actual), `guard_wave_cooldown: float`.

- [ ] **Step 1: Pruebas que fallan** en `_test_guardian_upgrades`:
  - Escudo de ascuas: Guardián bloqueando, golpe cuerpo a cuerpo de `enemies[0]` → `burns[0].stacks == 1`; con proyectil (`projectile = true`) no quema.
  - Paso de muralla: el ritmo de bloqueo pasa de 0.45 a 0.70 (comprobar la función que devuelva el multiplicador, `_guard_pace() -> float`).
  - Onda de guardia: tras parar un golpe y soltar, un enemigo a 60 px se aleja; soltar sin parar nada no empuja; un segundo soltar antes de 4 s no empuja.
  - Aguante de roca: bloqueando quieto 1 s sube unos 10 de estamina sin pasar del máximo; moviéndose no sube.
- [ ] **Step 2:** Correr. Esperado: fallos por funciones y constantes que no existen.
- [ ] **Step 3:** Implementar. La Onda se lanza en el flanco de bajada de `guarding` si `guard_parries > 0` y `guard_wave_cooldown <= 0`; `guard_parries` sube con cada `result.blocked` del Guardián y vuelve a 0 al soltar. La vista muestra la onda con el borrón de tinta ya existente sobre Caelan.
- [ ] **Step 4:** Correr las 11 suites. Esperado: todas en verde.

### Task 3: Prueba del usuario

- [ ] El usuario juega una expedición con Guardián y comprueba las ofertas y las cuatro mejoras. F9 no sirve aquí; las mejoras salen al subir de nivel.
