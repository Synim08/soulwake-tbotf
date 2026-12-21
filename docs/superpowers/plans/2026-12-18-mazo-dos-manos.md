# Mazo largo a dos manos — plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Turn the mace into a long two-handed weapon: overhead slam, low back-sweep and overhead charged heavy, with more weight on impact.

**Architecture:** `mazo.gd` stops borrowing the sword's light timing.
- It gets its own `_swing_duration`, `_swing_pose` and `_swing_action`, the way `lanza.gd` already does.
- The body gets three new animations from the atlas generator.
- Hit weight goes through one new hook in `espada.gd` (`impact_feel`), and a shake that `vista_3d.gd` applies to the camera.

**Tech Stack:** Godot 4.7.2 (GDScript). Python 3 + PIL for `tools/caelan_titere_atlas.py`.

**Spec:** `docs/superpowers/specs/2026-12-18-mazo-dos-manos-design.md`

## Global Constraints

- Only the mace changes. Sword and spear timing, hitstop and poses stay as they are; their existing tests must pass untouched.
- **Mace upgrades:** Inertia, Mace and parry, Crash, Whirl, Tremor, Avalanche, Iron body and Derrumbe keep their behavior.
- **Stamina:** unchanged (`MACE_STAMINA_RATIO` 1.35).
- **Second light:** unchanged except reach 95.
- **Heavy:** numbers unchanged.
- **Style:** D35, paper and ink, plum `#281820`, bone `#d9cbb0`. Atlas cells stay 64 px.
- **Never commit:** `.import` files, `project.godot` when it changed only by EOL, capture PNGs, Sonniss audio.
- **Run all 13 suites:** `bash C:/Users/Synim/AppData/Local/Temp/claude/s/408080669777/scratchpad/suites.sh`. Expected: every line "0 fallos" / "0 failures".

## Review Focus

1. **Slam misses entirely:** no stun, no shake and no hitstop. A miss must feel like a miss. Test in Task 2.
2. **Elites and bosses hit by the slam:** they take damage but are not stunned. Test in Task 1.
3. **Slam step forward next to a rock or the room edge:** Caelan stops at the obstacle and does not pass through it. Test in Task 1.
4. **Charging, then guard break or restart:** the shake and the raised pose do not linger. `restart()` clears the shake. Test in Task 2.
5. **Wind add-on on the slam:** it doesn't push, because the slam never pushes. The sweep still pushes double. Test in Task 1 (rewrite of the existing wind check).

---

### Task 1: Mace timing, reach, slam effects and own pose

**Files:**
- Modify: `juego/realtime/armas/mazo.gd`, `juego/realtime/armas/espada.gd`, `juego/realtime/arena.gd`
- Test: `juego/tests/test_realtime_arena.gd`

**Interfaces:**
- Produces in `mazo.gd`:
  - Constants: `MACE_LIGHT_FIRST_DURATION := 0.75`, `MACE_LIGHT_FIRST_IMPACT := 0.40`, `MACE_SLAM_REACH := 105.0`, `MACE_SLAM_AIM := 0.80`, `MACE_SWEEP_REACH := 95.0`, `MACE_SLAM_LIGHT_STUN := 0.25`, `MACE_SLAM_STEP := 10.0`, `MACE_SLAM_FALL := 0.12` (seconds before impact the head drops), `MACE_LENGTH_RATIO := 1.1`.
  - `MACE_LIGHT_FIRST_DAMAGE` becomes 22. `MACE_PUSH_FIRST` is removed.
  - `func _swing_duration(step: int) -> float`: 1 → 0.75, 2 → 0.69, otherwise `super`.
  - `func _swing_action(step: int) -> String`: 1 → `"mace_slam"`, 2 → `"mace_sweep"`, 0 → `"mace_heavy"`, otherwise `super`.
  - `func _swing_pose(step: int, elapsed: float) -> Dictionary`: same keys as the sword pose, plus `"lift": float` (0 = head on the ground plane, 1 = straight up).
- Removes the earlier `pose_time` remap:
  - Delete `pose_time` from `mazo.gd` and `espada.gd`.
  - Restore `arena.gd` `swing_elapsed()` and the sprite `progress = swing_progress()` line to their pre-remap form.
  - The mace's own `_swing_duration` now matches `attack_duration`.

- [ ] **Step 1: Rewrite the mace light tests in `test_realtime_arena.gd`**

Replace the two `pose_time` checks (around line 1840) and the push checks (around lines 1844 and 2716):

```gdscript
check(foe.position.x - 295.0 < 1.0 and foe.phase == "stun" and is_equal_approx(foe.time, Mazo.MACE_SLAM_LIGHT_STUN), "Mazo: el mazazo no empuja y aturde")
check(arena.arma._swing_duration(1) == Mazo.MACE_LIGHT_FIRST_DURATION and arena.arma._swing_duration(2) == Mazo.MACE_LIGHT_SECOND_DURATION, "Mazo: la pose dura lo que el golpe")
check(arena.arma._swing_action(1) == "mace_slam" and arena.arma._swing_action(2) == "mace_sweep" and arena.arma._swing_action(0) == "mace_heavy", "Mazo: animaciones propias")
check(arena.arma._swing_pose(1, Mazo.MACE_LIGHT_FIRST_IMPACT - Mazo.MACE_SLAM_FALL).lift > 0.9 and arena.arma._swing_pose(1, Mazo.MACE_LIGHT_FIRST_IMPACT).lift < 0.1, "Mazo: arriba antes de caer, abajo en el impacto")
```

- **Cone:** with the foe at 50° off aim inside 105, the slam does not hit. At 30°, it hits.
- **Reach:** the slam hits at 104 and misses at 107. The sweep hits at 94.
- **Elite:** set `spec.elite = true` (or use the test's boss helper); the slam damages it and leaves `phase != "stun"`.
- **Step forward:**
  - In an open room, `player.x` grows by `MACE_SLAM_STEP ± 0.5` across the fall.
  - With a rock 4 units ahead, it stops short of the rock.
- **Wind:** the slam pushes 0; the sweep pushes `MACE_PUSH_SECOND * 2`.
- **Arc test (around line 1863):** "el arco del ligero es ancho" now belongs to the sweep. Move the foe placement to the second light.

- [ ] **Step 2: Run the suites. Expected:** `test_realtime_arena.gd` reports the new checks failing.

- [ ] **Step 3: Implement in `mazo.gd`**

`strike()`:
- Slam (`light_combo_step == 1`): reach `MACE_SLAM_REACH`, aim `MACE_SLAM_AIM`.
- Sweep: reach `MACE_SWEEP_REACH`, aim `MACE_LIGHT_AIM_THRESHOLD`.
- Slam also sets `arena.mace_wave = {"position": arena.player + arena.attack_direction * MACE_SLAM_REACH * 0.8, "radius": 30.0}` for the small visual wave. Check that no gameplay code reads `mace_wave` (grep). If something does, use a separate key.

`knockback()`, non-heavy:
- Slam: no push. Call `arena._stun_enemy(index, MACE_SLAM_LIGHT_STUN)` unless `arena._elite_or_boss(index)`.
- Sweep: push as today.

`step()`:
- During the slam, from `impact - MACE_SLAM_FALL` to impact, slide the player `MACE_SLAM_STEP * dt / MACE_SLAM_FALL` along `attack_direction` with `arena._slide`, as Derrumbe does.

`_swing_pose`:
- **Slam:** `lift` eases 0 → 1 over 0 to `impact - MACE_SLAM_FALL`, holds, then drops 1 → 0 by impact. `blade_offset` stays 0. `extension` goes 0 → 1 with the drop.
- **Sweep:** call `super(2, elapsed * COMBO_SECOND_DURATION / MACE_LIGHT_SECOND_DURATION)` with `lift` 0. This scales the sword's back-sweep onto 0.69 s. Check that the scaled sword impact (0.11 × 0.69 / 0.36 ≈ 0.21) is close enough to 0.29. If it isn't, shift it the way the removed `pose_time` did.
- **Heavy (step 0):** `lift` rises to 1 by `HEAVY_PREPARATION`, drops to 0 by `arena.HEAVY_IMPACT_TIME`, then stays 0. `blade_offset` stays 0.

Override `sword_trail_window(step, elapsed)`: return alpha 0 for steps 0 and 1. The slam and the heavy show the wave, not a trail.

- [ ] **Step 4: Run the suites. Expected:** all 13 pass.

- [ ] **Step 5: Commit**

```bash
git add juego/realtime/armas/mazo.gd juego/realtime/armas/espada.gd juego/realtime/arena.gd juego/tests/test_realtime_arena.gd
git commit -m "Mazo: mazazo vertical, barrido bajo y tiempos propios"
```

### Task 2: Impact weight — hitstop and screen shake

**Files:**
- Modify: `juego/realtime/armas/espada.gd`, `juego/realtime/armas/mazo.gd`, `juego/realtime/arena.gd`, `juego/realtime/vista_3d.gd`
- Test: `juego/tests/test_realtime_arena.gd`

**Interfaces:**
- `espada.gd`: `func impact_feel(heavy_effects: bool, golpe: Dictionary) -> float` returns the hitstop. Its body is exactly today's expression from `arena.gd:2898`: `HITSTOP_HEAVY if heavy_effects and not quick else HITSTOP_LIGHT`.
- `arena.gd`:
  - Line 2898 becomes `hitstop_remaining = maxf(hitstop_remaining, arma.impact_feel(heavy_effects, golpe))`.
  - New vars `shake_time := 0.0`, `shake_total := 0.0`, `shake_pixels := 0.0`.
  - New `func shake(pixels: float, seconds: float) -> void` keeps the stronger of the current and the new shake.
  - `shake_time` counts down in the same tick as `hitstop_remaining`, and also during the hitstop.
  - `restart()` and the line-692 reset clear all three vars.
- `mazo.gd`:
  - Constants: `MACE_HITSTOP_LIGHT := 0.08`, `MACE_HITSTOP_HEAVY := 0.10`.
  - `impact_feel` calls `arena.shake(3.0, 0.12)` on lights, or `arena.shake(lerpf(3.0, 6.0, arena.attack_charge), 0.2)` on the heavy, and returns the mace hitstop.
  - Choque keeps `HITSTOP_CRASH` (unchanged line 315).
- `vista_3d.gd`:
  - Each frame, after the camera follows Caelan, set `camara.h_offset` and `camara.v_offset` to a random offset of `shake_pixels * (shake_time / shake_total)` pixels, converted to world units with `K` as the rest of the file does.
  - Set them to 0 when `shake_time <= 0`.

- [ ] **Step 1: Write the tests**

```gdscript
check(is_equal_approx(arena.hitstop_remaining, Mazo.MACE_HITSTOP_LIGHT) and arena.shake_time > 0.0, "Mazo: el ligero que conecta pausa más y sacude")
check(arena.hitstop_remaining == 0.0 and arena.shake_time == 0.0, "Mazo: el mazazo que falla no pausa ni sacude")
check(is_equal_approx(arena.hitstop_remaining, arena.HITSTOP_LIGHT) and arena.shake_time == 0.0, "Espada: el ligero conserva su pausa y no sacude")
arena.restart()
check(arena.shake_time == 0.0, "Reiniciar quita la sacudida")
```

- **Fully charged heavy that connects:** `shake_pixels == 6.0` and `hitstop_remaining == MACE_HITSTOP_HEAVY`.

- [ ] **Step 2: Run the suites. Expected:** the new checks fail.

- [ ] **Step 3: Implement as in Interfaces.**

- [ ] **Step 4: Run the suites. Expected:** all 13 pass.

- [ ] **Step 5: Commit**

```bash
git add juego/realtime/armas/espada.gd juego/realtime/armas/mazo.gd juego/realtime/arena.gd juego/realtime/vista_3d.gd juego/tests/test_realtime_arena.gd
git commit -m "Mazo: pausa más larga y sacudida al conectar"
```

### Task 3: Two-handed look — atlas poses, long haft, raised head

**Files:**
- Modify: `tools/caelan_titere_atlas.py`, `juego/realtime/caelan_simple_frames.tres`, `juego/realtime/caelan_simple_grips.gd` (generated), `juego/realtime/assets/caelan_simple/caelan_action_poses.png` (generated), `juego/realtime/caelan_sprite.gd`, `juego/realtime/armas/mazo.gd`, `juego/realtime/arena.gd`
- Test: `juego/tests/test_realtime_arena.gd`. Visual check with a new `juego/tests/capture_mazo.gd`, modeled on `capture_huecos.gd`.

**Interfaces:**
- **New body animations:** `mace_slam_{right,left,front,back}`, `mace_sweep_{…}` and `mace_heavy_{…}`, each 7 frames at speed 14.
- `caelan_sprite.gd` `FRAME_STARTS`:
  - `"mace_slam": [0.0, 0.2, 0.4, 0.53, 0.6, 0.75, 0.88]`, with the strike frame at 0.53 = 0.40 / 0.75.
  - `"mace_sweep": [0.0, 0.1, 0.25, 0.42, 0.55, 0.72, 0.87]`, with the strike frame at 0.42 = 0.29 / 0.69.
  - `"mace_heavy": [0.0, 0.15, 0.33, 0.46, 0.6, 0.75, 0.9]`, with the strike frame at 0.46 = 0.32 / 0.69.
- **Generator:**
  - New poses in `POSES` and `PLANO`, in the existing dict format: `alzar` (both arms up, mace overhead), `mazazo` (both arms down-forward, torso bent forward), `barrido_bajo` (arms low across the body, knees bent).
  - Both arms hold the haft: the back arm's hand sits near the front hand.
  - `GOLPE` gains `"mace_slam": 3, "mace_sweep": 3, "mace_heavy": 3`.
  - `poses_de` builds them with `tramo` from `reposo → alzar → mazazo/barrido_bajo → reposo`.
  - Grips are exported for the three new actions.
  - Missing clips are appended to `caelan_simple_frames.tres`, idempotently: new `AtlasTexture` sub-resources in new rows below y = 2176. The atlas grows to 1024 × 2816.
- `mazo.gd` `draw_3d`:
  - Haft length is `view.sword_length * MACE_LENGTH_RATIO`.
  - The head point is `mano + vista._en_suelo(dir, largo * (1.0 - lift)) + Vector3.UP * largo * lift * vista.K`.
  - `lift` comes from `_swing_pose(swing_step(), arena.swing_elapsed()).lift` while attacking, and 1.0 while `mace_charging`.
- `arena.gd` `_update_caelan_visual`: while `arma.busy()` (mace charging), show body action `arma._swing_action(0)` at progress `arma.HEAVY_PREPARATION / arma._swing_duration(0)`, so Caelan holds the mace overhead.

- [ ] **Step 1: Test.** `CaelanVisual.FRAME_STARTS` has the three keys. `Grips.FRAMES` has `mace_slam_right`, `mace_sweep_front` and `mace_heavy_back`. While charging, the displayed animation name starts with `mace_heavy`.

- [ ] **Step 2: Run the suites. Expected:** the new checks fail.

- [ ] **Step 3: Implement the generator.** Run `python tools/caelan_titere_atlas.py`. It must print "suelo en la fila …" without an assertion error.

- [ ] **Step 4: Implement the sprite, the mace drawing and the arena changes. Run the suites. Expected:** all 13 pass.

- [ ] **Step 5: Visual check.**
  - Write `capture_mazo.gd` to capture the slam (raised, at impact), the sweep and the charged heavy, facing right and facing front.
  - Look at the PNGs: two hands on the haft, the head above Caelan when raised, D35 ink outline.
  - Adjust the poses until they read correctly.
  - Then run `git checkout -- capturas/` and `git clean -fq capturas/` for the capture output.

- [ ] **Step 6: Commit.** Include the generator, `.tres`, grips, atlas PNG, sprite, mazo, arena, test and the capture script. Commit message: `Mazo: poses a dos manos y mango largo`.

### Task 4: Docs

- [ ] **Update the docs:**
  - `CONTINUIDAD.md`: what the mace is now, with numbers, and what to watch.
  - `juego/LEEME.md`: the mace paragraph.
  - `DECISIONES.md` D39: the user chose approach A on 18 December 2026 for "mayor poderío y pesadez".
  - `ROADMAP.md` row 5b: "Hecho (fecha). Falta jugarlo."
- [ ] **Commit.** Include them together with the uncommitted docs already on the branch: the approved ranks in the huecos spec, D39, and the roadmap row 6.
