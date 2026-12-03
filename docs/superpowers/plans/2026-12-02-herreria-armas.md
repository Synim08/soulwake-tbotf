# Herrería por arma: plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Dar al mazo su sitio en la herrería: se desbloquea, tiene sus propias runas, huecos y temple, y se elige el arma de la expedición con «Llevar en la expedición».

**Architecture:**
- **Guardado:** los campos de la espada (`addons`, `weapon_addons`, `slots`) no cambian. El mazo tiene los mismos tres con el prefijo `mace_`, más `mace` (desbloqueado) y `weapon` (el arma elegida).
- **Herrería:** las funciones de `campaign.gd` (fabricar, poner, templar y sincronizar) leen y escriben a través de `Forge.key(forge_tab, campo)`, así que el mismo menú sirve para la pestaña que esté abierta.
- **Combate:** Fuego y Viento se reinterpretan en `arena.gd` cuando el arma es el mazo.

**Tech Stack:** Godot 4.7.2, GDScript. Las pruebas son scripts headless en `juego/tests/`.

**Spec:** `docs/superpowers/specs/2026-12-02-herreria-armas-design.md`

## Global Constraints

- Desbloquear el mazo cuesta **3 de mineral** (`bank_ore`).
- Cada runa se fabrica para un arma, al mismo precio que hoy (`ADDON_COST`, `STAT_WOOD_COST`, `STAT_ORE_COST`). El temple también tiene los costes de hoy (`TEMPER_COSTS`) y es independiente en cada arma.
- **Fuego** en el mazo: solo el pesado con carga completa (`attack_charge >= 1.0`) quema, y deja **dos cargas** por enemigo.
- **Viento** en el mazo: el segundo ligero empuja ×2. Nunca lanza el Corte de vendaval.
- Un guardado sin los campos nuevos carga tal cual y sale con espada, mazo bloqueado y `mace_slots = 1`.
- Al reanudar una expedición, el arma y las runas son las de la expedición, nunca las de la herrería.
- No se commitean los `.import` que solo cambian por los saltos de línea ni el audio de Sonniss.
- Estilo D35: ciruela `#281820` y hueso `#d9cbb0`. Al terminar, las 12 suites tienen que pasar.

## Review Focus

- **Pestaña Mazo bloqueada:** fabricar, poner o templar con el mazo sin desbloquear falla y no cobra. Lo prueba la tarea 2.
- **Elegir el mazo sin tenerlo:** `choose_weapon("mace")` sin `mace` falla, y un guardado con `weapon = "mace"` y `mace = false` se rechaza. Lo prueban las tareas 1 y 2.
- **Cambiar de pestaña a mitad de un martillazo:** el dibujo queda con los huecos y runas de la pestaña nueva, sin restos del arma anterior. Lo prueba la tarea 4 (`set_forge_tab` llama a `_stop_hammer`).
- **Expedición activa:** con una expedición en curso no se desbloquea ni se cambia de arma. Lo prueba la tarea 2.
- **Guardado antiguo con runas de la espada:** sigue saliendo con espada y sus runas. Lo prueban las tareas 1 y 2.

---

### Task 1: Guardado y reglas de la herrería por arma

**Files:**
- Modify: `juego/realtime/forge.gd`
- Modify: `juego/realtime/expedition_store.gd`, en `fresh()` (línea 89), `_valid_state` (líneas 114-126) y `_decode_state` (líneas 151-155)
- Test: `juego/tests/test_realtime_campaign.gd`, función nueva `_test_forge_store()`

**Interfaces:**
- Produces:
  - `Forge.MACE_COST := 3`
  - `Forge.WEAPONS := ["sword", "mace"]`
  - `static func key(weapon: String, field: String) -> String`: devuelve `field` para `"sword"` y `"mace_" + field` para `"mace"`. Los campos son `"addons"`, `"weapon_addons"` y `"slots"`.
  - `static func description(weapon: String, id: String) -> String`: con el mazo cambia Fuego y Viento y deja las otras cuatro como están.
    - Fuego: «El pesado cargado del todo quema dos veces a todo lo que alcanza.»
    - Viento: «El segundo ligero empuja el doble.»
  - Claves nuevas del estado: `mace: bool`, `mace_addons: Array`, `mace_weapon_addons: Array`, `mace_slots: int` y `weapon: String`.

- [ ] **Step 1: Escribir la prueba que falla**

`_test_forge_store()`, llamada desde el arranque igual que `_test_forge`:

```gdscript
var s := Store.fresh()
_check(s.mace == false and s.mace_addons == [] and s.mace_weapon_addons == [] and s.mace_slots == 1 and s.weapon == "sword", "Mazo: estado nuevo con el mazo bloqueado y la espada elegida")
_check(Forge.key("sword", "slots") == "slots" and Forge.key("mace", "slots") == "mace_slots", "Herrería: cada arma tiene sus campos")
var viejo := Store.fresh()
for k in ["mace", "mace_addons", "mace_weapon_addons", "mace_slots", "weapon"]:
	viejo.erase(k)
_check(store._valid_state(viejo), "Mazo: un guardado sin los campos del mazo sigue valiendo")
var malo := Store.fresh()
malo.weapon = "mace"
_check(not store._valid_state(malo), "Mazo: no se puede elegir sin desbloquearlo")
malo = Store.fresh()
malo.mace_addons = ["fire"]
_check(not store._valid_state(malo), "Mazo: sin desbloquear no tiene runas")
malo = Store.fresh(); malo.forge = true; malo.mace = true; malo.mace_addons = ["fire"]; malo.mace_weapon_addons = ["water"]
_check(not store._valid_state(malo), "Mazo: solo lleva puestas runas fabricadas para él")
malo.mace_weapon_addons = ["fire"]; malo.weapon = "mace"
_check(store._valid_state(malo), "Mazo: un estado con el mazo forjado y elegido vale")
malo.mace = true; malo.forge = false
_check(not store._valid_state(malo), "Mazo: sin herrería no hay mazo")
_check(Forge.description("mace", "fire") != Forge.description("sword", "fire") and Forge.description("mace", "edge") == Forge.description("sword", "edge"), "Herrería: Fuego cambia en el mazo y Filo no")
```

- [ ] **Step 2: Comprobar que falla**

Run, desde `juego/`: `"$G" --headless --path . -s tests/test_realtime_campaign.gd -- --test-mode`

Expected: falla porque `Forge.key` no existe.

- [ ] **Step 3: Implementar**

- En `forge.gd`, las constantes y funciones de Interfaces.
- En `fresh()`, añadir `"mace": false, "mace_addons": [], "mace_weapon_addons": [], "mace_slots": 1, "weapon": "sword"`.
- En `_valid_state`:
  - Comprobar `mace is bool` y que `mace` implica `forge`.
  - Aplicar las reglas de `addons`, `slots` y `weapon_addons` también a los campos `mace_*`, con la condición «sin `mace`, ni runas ni `mace_slots > 1`».
  - Comprobar `weapon in Forge.WEAPONS` y que `weapon == "mace"` implica `mace`.
  - Repetir las reglas con un bucle sobre `Forge.WEAPONS` y `Forge.key`, sin copiar el bloque.
- En `_decode_state`, rellenar los valores por defecto y convertir `mace_slots` a `int`.

- [ ] **Step 4: Comprobar que pasa**

Run: el mismo comando.

Expected: «Campaña en tiempo real: N comprobaciones, 0 fallos.»

- [ ] **Step 5: Commit**

`git add juego/realtime/forge.gd juego/realtime/expedition_store.gd juego/tests/test_realtime_campaign.gd && git commit -m "Herrería: guardado de runas, huecos y temple por arma"`

---

### Task 2: La herrería trabaja sobre la pestaña abierta y elige el arma

**Files:**
- Modify: `juego/realtime/campaign.gd`:
  - `temper_forge`, `_temper_cost`, `craft_addon`, `equip_addon`, `_press_addon`, `_press_temper`, `_stop_hammer`, `_strike` y `_sync_forge_card`
  - el bloque de la herrería en el sync del pueblo (líneas 739-773)
  - `depart` (líneas 813-818)
  - quitar `mace_toggle` (líneas 35, 179-183 y 737-738)
- Test: `juego/tests/test_realtime_campaign.gd`, que reescribe `_test_mace()` y añade `_test_forge_weapons()`

**Interfaces:**
- Consumes: `Forge.key`, `Forge.MACE_COST` y `Forge.description` (Task 1).
- Produces:
  - `var forge_tab := "sword"`
  - `func set_forge_tab(weapon: String) -> void`: cambia la pestaña, para el martillo y sincroniza.
  - `func unlock_mace() -> bool`: cuesta `MACE_COST` de mineral. Necesita `_can_prepare()`, `state.forge` y que el mazo no esté desbloqueado ya.
  - `func choose_weapon(weapon: String) -> bool`: necesita `_can_prepare()`. Para elegir el mazo hace falta `state.mace`. Guarda `state.weapon`.
  - `func _f(field: String) -> String`: devuelve `Forge.key(forge_tab, field)`.

- [ ] **Step 1: Escribir las pruebas que fallan**

En `_test_forge_weapons()`, con herrería construida, 10 esencias de fuego, 3 de mineral y ninguna expedición:

```gdscript
campaign.set_forge_tab("mace")
_check(not campaign.craft_addon("fire") and campaign.state.bank_essences.fire == Forge.ADDON_COST, "Mazo: bloqueado no fabrica ni cobra")
_check(not campaign.temper_forge() and not campaign.choose_weapon("mace"), "Mazo: bloqueado no se templa ni se elige")
_check(campaign.unlock_mace() and campaign.state.mace and campaign.state.bank_ore == 0, "Mazo: se forja por 3 de mineral")
_check(not campaign.unlock_mace(), "Mazo: se forja una sola vez")
_check(campaign.craft_addon("fire") and campaign.state.mace_addons == ["fire"] and campaign.state.addons == [], "Runas: el Fuego del mazo no es de la espada")
_check(campaign.equip_addon("fire") and campaign.state.mace_weapon_addons == ["fire"] and campaign.state.weapon_addons == [], "Runas: se ponen en el mazo")
campaign.set_forge_tab("sword")
_check(not campaign.equip_addon("fire"), "Runas: la espada no puede ponerse el Fuego del mazo")
_check(campaign.choose_weapon("mace") and store.read().weapon == "mace", "Mazo: se elige para la expedición")
_depart()
_check(campaign.route.weapon == "mace" and campaign.route.weapon_addons == ["fire"], "Mazo: la expedición sale con el mazo y sus runas")
_check(not campaign.choose_weapon("sword") and not campaign.unlock_mace(), "Herrería: con expedición activa no se cambia de arma")
```

- `_test_mace()` deja de usar `mace_toggle` y pasa a usar `unlock_mace()` y `choose_weapon("mace")`.
- `_test_forge()` no se toca: usa la pestaña Espada, que es la de partida, y tiene que seguir pasando igual.

- [ ] **Step 2: Comprobar que fallan**

Run: `"$G" --headless --path . -s tests/test_realtime_campaign.gd -- --test-mode`

Expected: falla porque `set_forge_tab` no existe.

- [ ] **Step 3: Implementar**

- Sustituir cada `state.addons`, `state.weapon_addons` y `state.slots` de las funciones listadas por `state[_f("addons")]`, `state[_f("weapon_addons")]` y `state[_f("slots")]`. En las copias, igual: `candidate[_f(...)]`.
- `craft_addon`, `equip_addon` y `temper_forge` fallan si `forge_tab == "mace"` y no hay `state.mace`.
- `_sync_forge_card` usa `Forge.description(forge_tab, id)`. Las pistas dicen «el mazo» o «la espada» según la pestaña.
- `forge_button.text` lista el arma elegida y sus runas puestas, por ejemplo «Herrería · Mazo · Fuego».
- En `depart`:
  - `next.weapon = state.get("weapon", "sword")`
  - `next.weapon_addons = state[Forge.key(next.weapon, "weapon_addons")].duplicate()`
- Quitar `mace_toggle` del todo.

- [ ] **Step 4: Comprobar que pasan**

Run: el mismo comando.

Expected: 0 fallos.

- [ ] **Step 5: Commit**

`git add juego/realtime/campaign.gd juego/tests/test_realtime_campaign.gd && git commit -m "Herrería: pestaña de cada arma, forjar el mazo y llevarlo en la expedición"`

---

### Task 3: Fuego y Viento en el mazo

**Files:**
- Modify: `juego/realtime/arena.gd`:
  - `_level_upgrade`, línea 1571 (Viento como Corte de vendaval)
  - `_resolve_attack`: el cálculo de `embers` (línea 2593), el empuje de `mace_light` y el bucle de `burned`
- Test: `juego/tests/test_realtime_arena.gd`, función nueva `_test_mace_runes()`

**Interfaces:**
- Consumes: `is_mace()`, `attack_charge`, `_mace_slam(...)` (helper de prueba del paso 1) y `MACE_PUSH_SECOND`.

- [ ] **Step 1: Escribir las pruebas que fallan**

```gdscript
# Viento: el segundo ligero empuja el doble y nunca lanza vendaval
arena.weapon = "mace"; arena.weapon_addons = ["wind"]
_check(not arena._level_upgrade(Upgrade.GALE_CUT), "Viento en el mazo: no da el Corte de vendaval")
# un enemigo delante, primer y segundo ligero: se mide cuánto lo mueve el segundo
_check(is_equal_approx(desplazado, 2.0 * arena.MACE_PUSH_SECOND), "Viento en el mazo: el segundo ligero empuja el doble")
# Fuego: carga completa → dos cargas; carga parcial → ninguna
arena.weapon_addons = ["fire"]
_mace_slam(1.0)  # carga completa
_check(int(arena.burns[i].stacks) == 2, "Fuego en el mazo: el pesado cargado deja dos cargas")
_mace_slam(0.5)  # en otro enemigo limpio
_check(not arena.burns.has(j), "Fuego en el mazo: sin carga completa no quema")
arena.weapon = "sword"; arena.weapon_addons = ["wind"]
_check(arena._level_upgrade(Upgrade.GALE_CUT), "Viento en la espada: sigue dando el vendaval")
```

Para medir el empuje y lanzar el mazazo, usa la misma preparación de enemigos que `_test_mace_lights` y `_mace_slam`.

- [ ] **Step 2: Comprobar que fallan**

Run: `"$G" --headless --path . -s tests/test_realtime_arena.gd -- --test-mode`

Expected: fallan las comprobaciones de Viento y de Fuego en el mazo.

- [ ] **Step 3: Implementar**

- Línea 1571: `weapon_addons.has("wind") and not is_mace()`.
- `embers`: con el mazo, `weapon_addons.has("fire") and attack_heavy and attack_charge >= 1.0`. La espada queda como está.
- Con el mazo cargado, cada índice de `burned` llama dos veces a `_apply_burn`.
- El empuje del segundo ligero del mazo se multiplica ×2 con Viento.

- [ ] **Step 4: Comprobar que pasan**

Run: el mismo comando.

Expected: «Realtime arena: N checks, 0 failures».

- [ ] **Step 5: Commit**

`git add juego/realtime/arena.gd juego/tests/test_realtime_arena.gd && git commit -m "Mazo: Fuego quema dos veces con el pesado cargado y Viento empuja el doble"`

---

### Task 4: Pestañas, botones y el mazo dibujado en la herrería

**Files:**
- Modify: `juego/realtime/espada_herreria.gd`: `var mace := false`, `var locked := false`, y `_draw`, `slot_center`, `slot_radius`, `_tip` y `_hilt`
- Modify: `juego/realtime/campaign.gd`: `_build_forge_menu`, `_open_forge` y el sync de la herrería
- Modify: `juego/tests/capture_mazo.gd`, o crea `juego/tests/capture_herreria_mazo.gd` siguiendo el patrón de las capturas de la herrería si ya existe una
- Test: `juego/tests/test_realtime_campaign.gd`, dentro de `_test_forge_weapons()`

**Interfaces:**
- Consumes: `set_forge_tab`, `unlock_mace`, `choose_weapon` y `forge_tab` (Task 2).
- Produces:
  - Nodos con nombre, para las pruebas: `ForgeTabSword` y `ForgeTabMace` (Button), `ForgeUnlockMace` (Button) y `ForgeCarry` (Button).

- [ ] **Step 1: Escribir las pruebas que fallan**

```gdscript
var tab_mace: Button = campaign.find_child("ForgeTabMace", true, false)
tab_mace.pressed.emit()
_check(campaign.forge_tab == "mace" and campaign.forge_sword.mace, "Herrería: la pestaña Mazo dibuja el mazo")
var unlock: Button = campaign.find_child("ForgeUnlockMace", true, false)
_check(unlock.visible and unlock.text.contains("3 mineral"), "Herrería: el mazo bloqueado ofrece forjarlo")
var carry: Button = campaign.find_child("ForgeCarry", true, false)
# tras unlock_mace() y choose_weapon("mace"):
_check(carry.disabled and carry.text == "La llevas", "Herrería: el arma elegida lo dice")
campaign.forge_sword.hammer_slot = 1
campaign.set_forge_tab("sword")
_check(campaign.forge_sword.hammer_slot == -1 and not campaign.forge_sword.mace and campaign.forge_sword.slots == int(campaign.state.slots), "Herrería: cambiar de pestaña corta el martillo y dibuja la espada")
```

- [ ] **Step 2: Comprobar que fallan**

Run: `"$G" --headless --path . -s tests/test_realtime_campaign.gd -- --test-mode`

Expected: falla porque `ForgeTabMace` no se encuentra.

- [ ] **Step 3: Implementar**

- **Pestañas:** dos botones sobre el dibujo, en el sitio del subtítulo «Espada y escudo» (`Rect2(34, 66, 360, 26)`). La pestaña activa lleva la pincelada dorada de `_brush`, igual que la fila elegida (`_mark_row`).
- **Botón de forjar:** `ForgeUnlockMace` dice «Forjar el mazo · 3 mineral» y ocupa el sitio del botón de templar (`Rect2(40, 450, 320, 44)`) mientras el mazo esté bloqueado.
- **Botón de llevar:** `ForgeCarry` va debajo, en `Rect2(40, 500, 320, 40)`. Si ya es el arma elegida dice «La llevas» y queda desactivado; si no, «Llevar en la expedición». Hay que bajar `forge_store` lo que haga falta para que no se pisen.
- **Catálogo:** con el mazo bloqueado, el catálogo se oculta igual que hoy sin herrería.
- **Dibujo del mazo:** con `mace`, `_draw` pinta un mango corto (`7a5238` con borde ciruela) y una cabeza gorda de color hueso (`BONE`) con contorno ciruela. Los tres huecos van en fila sobre la cabeza, y `slot_center` los coloca ahí. Con `locked`, la cabeza lleva el `_candado`.
- **Captura:** abre la herrería en la pestaña Mazo, bloqueada y desbloqueada con una runa puesta, y guarda `capturas/efectos/herreria-mazo.png`. Míralo antes de dar la tarea por terminada.

- [ ] **Step 4: Comprobar que pasan, junto con las 12 suites**

Run: `for t in tests/test_*.gd; do timeout 150 "$G" --headless --path . -s "$t" -- --test-mode; done`

Expected: todas con 0 fallos.

- [ ] **Step 5: Commit**

`git add juego/realtime/espada_herreria.gd juego/realtime/campaign.gd juego/tests/ capturas/efectos/herreria-mazo.png docs/superpowers/specs/2026-12-02-herreria-armas-design.md docs/superpowers/plans/2026-12-02-herreria-armas.md && git commit -m "Herrería: pestañas Espada y Mazo, forjar y llevar el mazo"`
