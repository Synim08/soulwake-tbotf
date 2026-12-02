# Efectos elementales en 3D: plan de implementación

> **Para quien lo ejecute:** sub-skill obligatoria: superpowers:subagent-driven-development (recomendada) o superpowers:executing-plans. Los pasos usan casillas (`- [ ]`) para seguir el avance.

**Objetivo:** que en la vista 3D se lean de un vistazo los estados elementales de enemigos y de Caelan (quemadura, mojado, hielo, prisa de savia), y que los ataques elementales (vendaval, descarga, explosión de quemadura, salpicadura) tengan volumen con el estilo D35.

**Arquitectura:**
- `arena.gd` ya guarda y actualiza todo el estado elemental. No cambia ninguna regla.
- Un script nuevo de solo lectura, `estados_elementales.gd`, traduce ese estado a un resumen por enemigo y para Caelan, y se puede probar sin ventana.
- `vista_3d.gd` dibuja ese resumen y los efectos de ataque. Usa las mismas piezas que ya tiene para los golpes: `_borron`, `_confeti`, `_cinta` y los textos en pantalla.
- Los cuatro efectos que hoy se pintan planos en la textura del suelo (`_draw_fire_trial`) pasan a dibujarse con volumen y se quitan de ahí.

**Tecnología:** Godot 4.7.2 con GDScript. Los tests son scripts `SceneTree` con `_check`, como `tests/test_realtime_guardian.gd`.

**Diseño:** `docs/superpowers/specs/2026-12-02-herreria-design.md`, apartado «Efectos elementales en 3D». Es el paso 1 del orden de trabajo.

## Restricciones generales

- Godot 4.7.2. Las reglas viven en `arena.gd`; la vista solo lee.
- Estilo D35: diorama de teatrillo de papel con salpicaduras de tinta. Usar el ciruela `#281820` o `#2a1c22`, el hueso `#d9cbb0` y los colores elementales que ya usaba el 2D:
  - fuego `#ff9b58`;
  - agua `#91d8fa`;
  - hielo `#e4f9ff` si congela y `#8cc6e9` si solo ralentiza;
  - prisa de savia `#a0df8e`;
  - vendaval `Color(0.87, 0.98, 0.92)`;
  - descarga `Color(0.55, 0.85, 1.0)`;
  - explosión `Color(1.0, 0.57, 0.26)`.
- La quemadura de un enemigo tiene que distinguirse del fuego del suelo. La hierba ardiendo se queda como está, pintada en el suelo.
- Los 10 tests actuales deben seguir pasando.
- Sin commits: el usuario los pide cuando quiere.
- Comandos, siempre desde `juego/`:
  - Godot: `G=/c/Users/Synim/Documents/Codex/2026-11-09/es/work/godot-tools/engine/Godot_v4.7.2-stable_win64_console.exe`
  - Un test: `"$G" --headless --path . -s tests/<test>.gd -- --test-mode`
  - Todos los tests: `for t in tests/test_*.gd; do "$G" --headless --path . -s "$t" -- --test-mode; done`

## Qué revisar con más cuidado

1. **Varios estados a la vez** (quemado con 3 cargas y mojado, o congelado y con prisa): los marcadores se colocan uno junto a otro y no se tapan.
2. **Un enemigo que muere con estados activos:** sus marcadores y tintes desaparecen con él y no quedan flotando.
3. **Cambiar de sala con efectos en vuelo:** ninguna descarga, vendaval o explosión aparece en la sala nueva, y los índices de enemigos no se mezclan entre salas.
4. **Un mismo efecto no se pinta dos veces:** cada explosión, descarga o vendaval se dibuja una sola vez, aunque la vista lea su estado durante varios cuadros.
5. **El tinte del hielo o del mojado no se queda pegado** cuando acaba el estado, y no pisa el destello de golpe (`hit_flash`, el negativo de papel).

---

### Tarea 1: Resumen de estados elementales (lógica que se puede probar)

**Archivos:**
- Crear: `juego/realtime/estados_elementales.gd`
- Crear: `juego/tests/test_estados_elementales.gd`

**Interfaces:**
- Produce:
  - `static func de_enemigo(arena: Node, index: int) -> Dictionary` devuelve `{"quemadura": int (0..3), "mojado": bool, "hielo": float, "prisa": bool}`. En `hielo`, -1.0 significa sin hielo, 0.0 congelado y un valor entre 0 y 1 ralentizado; es el resultado de `arena._enemy_ice_rate(index)` cuando es menor que 1. Si `arena._enemy_available(index)` es falso, devuelve los valores vacíos: `{"quemadura": 0, "mojado": false, "hielo": -1.0, "prisa": false}`.
  - `static func de_caelan(arena: Node) -> Dictionary` devuelve `{"mojado": bool}`, que es verdadero cuando `arena.player_wet_time > 0.0`.
  - Fuentes de cada campo: `quemadura` sale de `int(arena.burns[index].stacks)` y `mojado` de `arena.wet_enemies.has(index)`. Ojo: `prisa` sale de `arena.sap_haste.has(index)`.

- [ ] **Paso 1: Escribir el test que falla.** Usa el montaje de `test_realtime_guardian.gd`: instanciar `exploration.tscn` con `campaign_route = true` y `set_physics_process(false)`. Comprobaciones:
  - Un enemigo vivo sin estados devuelve `{"quemadura": 0, "mojado": false, "hielo": -1.0, "prisa": false}`.
  - Con `arena.burns[0] = {"stacks": 3, "tick": 0.5, "time": 3.0}`, el campo `quemadura` vale 3.
  - Con `arena.wet_enemies[0] = 4.0`, `mojado` vale true.
  - Con `arena.chilled_enemies[0] = {"time": 1.0, "lock": 3.0, "rate": 0.0}`, `hielo` vale 0.0. Con `"rate": 0.5`, `hielo` vale 0.5.
  - Con `arena.sap_haste[0] = 2.0`, `prisa` vale true.
  - Con los cuatro estados a la vez se devuelven los cuatro campos activos. Esto cubre el punto 1 de «Qué revisar».
  - Con el enemigo marcado como derrotado (`arena.combat.mark_defeated(0, arena.enemies.size(), false)`) y sus estados todavía en los diccionarios, devuelve los valores vacíos. Esto cubre el punto 2.
  - Con `arena.player_wet_time = 1.0`, `de_caelan` devuelve `{"mojado": true}`, y con 0.0 devuelve `{"mojado": false}`.
  - Al final, imprimir `"Estados elementales: %d comprobaciones, %d fallos." % [checks, failures]` y salir con `quit(1 if failures > 0 else 0)`.
- [ ] **Paso 2: Comprobar que falla.** Ejecutar `"$G" --headless --path . -s tests/test_estados_elementales.gd -- --test-mode`. Tiene que fallar porque `estados_elementales.gd` todavía no existe.
- [ ] **Paso 3: Implementar** `de_enemigo` y `de_caelan` en `estados_elementales.gd` (`extends RefCounted`, solo funciones estáticas).
- [ ] **Paso 4: Comprobar que pasa.** Repetir el comando del paso 2. Debe terminar con `0 fallos.`

### Tarea 2: Marcadores y tintes sobre enemigos y Caelan

**Archivos:**
- Modificar: `juego/realtime/vista_3d.gd`: `_enemigos` (hacia la línea 788), `_dibujar_textos` (hacia la 1377) y la constante `EstadosElementales = preload("res://realtime/estados_elementales.gd")` junto a las demás.
- Crear: `juego/tests/capture_elementos.gd`

**Interfaces:**
- Consume: `EstadosElementales.de_enemigo` y `EstadosElementales.de_caelan` de la tarea 1.
- Produce: `func _dibujar_estados() -> void` en `vista_3d.gd`, que se llama desde `_dibujar_textos` justo después de `_dibujar_gotas()`.

- [ ] **Paso 1: Marcadores en pantalla.** Se dibujan en `textos`, sobre la cabeza de cada enemigo vivo, en `_en_pantalla(enemigo.position, alto)` con la misma altura que ya usa el «!» de alerta en `_dibujar_textos`. Cada marcador es una gota de tinta: círculo hueso de radio 7, ciruela de radio 5,5 y el color del estado dentro, igual que `_dibujar_gotas`. Se colocan en fila, centrados, con 16 px entre uno y otro, en este orden:
  - quemadura: una gota de fuego por carga, de 1 a 3;
  - mojado: una gota de agua;
  - hielo: una gota del color del hielo;
  - prisa: una gota verde.

  Caelan mojado lleva una gota de agua sobre su cabeza.
- [ ] **Paso 2: Tinte del cuerpo.** En `_enemigos`, antes de guardar el tono base (`tonos[index] = cuerpo.modulate`), multiplicar `cuerpo.modulate` así:
  - congelado: `Color("#e4f9ff")` con brillo 1,3;
  - ralentizado: `Color("#8cc6e9")`;
  - mojado: `Color(0.8, 0.9, 1.05)`.

  El destello de golpe (`golpeado`) sigue teniendo prioridad, como ahora. El tono base guardado en `tonos` no debe incluir el tinte, para que no se quede pegado; esto cubre el punto 5. Si el cuerpo usa `material_override` con un parámetro `tinte`, el tinte se aplica también a ese parámetro, como hace `_caer`.
- [ ] **Paso 3: Script de captura.** Escribir `tests/capture_elementos.gd` copiando el montaje de `tests/capture_carteles.gd`: sala ENTRY con vista 3D y enemigos vivos. Pone al enemigo 0 con 3 cargas de quemadura y mojado, y al enemigo 1 congelado y con prisa. Pone a Caelan mojado (`player_wet_time = 3.0`). Guarda `capturas/efectos/elementos-estados.png`.
- [ ] **Paso 4: Comprobar.** Ejecutar `"$G" --path . -s tests/capture_elementos.gd`, en ventana y sin `--headless`. En la imagen tienen que verse las gotas en fila, sin taparse, y los cuerpos teñidos. La salida no debe tener líneas `SCRIPT ERROR`.

### Tarea 3: Ataques elementales con volumen

**Archivos:**
- Modificar: `juego/realtime/vista_3d.gd`: añadir una sección `# --- Ataques elementales ---` cerca de `_impactos` (hacia la línea 1212) y llamarla desde `_process` junto a `_impactos(delta)`.
- Modificar: `juego/realtime/arena.gd`: en `_draw_fire_trial`, quitar solo los cuatro bloques de `gale_flash`, `lightning_arcs`, `splash_time` y `fire_blasts`. La hierba, el brote y el pulso de savia se quedan.
- Modificar: `juego/tests/capture_elementos.gd`.

**Interfaces:**
- Consume: `arena.fire_blasts` (`{position, time}`), `arena.lightning_arcs` (`{from, to, time}`), `arena.gale_flash` (`{position, angle, time}`) y `arena.splash_time` con `arena.fire_water`. También las constantes `FIRE_BLAST_RADIUS` (64), `GALE_REACH` (124), `SPLASH_RADIUS` (78), `WATER_RADIUS` (32) y `ELEMENT_FLASH_TIME` (0.24).
- Produce:
  - `func _ataques_elementales(delta: float) -> void`, que se llama en `_process` **después** de `_arma()`.
  - `var rayos: ImmediateMesh`, creado en `_ready` igual que `arma` y con el mismo material sin sombreado y con color por vértice.
  - Las cintas de la descarga y el vendaval se dibujan así:
    1. vaciar `vertices_arma`, que para entonces `_arma()` ya ha volcado;
    2. llamar a `_cinta`;
    3. volcar los vértices en `rayos` con el mismo bucle `surface_begin`/`surface_end` que usa `_arma`.

    Si no hay nada que dibujar, `rayos.clear_surfaces()`.

- [ ] **Paso 1: Explosión de quemadura.** Por cada entrada de `fire_blasts` que no tenga la clave `"vista"`:
  - marcarla con `"vista"`, para pintarla una sola vez (punto 4);
  - llamar a `_borron` en `a_3d(position, 0.45)` con `tinta` = color de explosión y un tamaño que cubra `FIRE_BLAST_RADIUS`. Para eso, añadir a `_borron` un parámetro opcional `color := Color("#2a1c22")` y otro `tam := 0.0`, donde 0 conserva el tamaño actual;
  - lanzar `_confeti` con pétalos naranja.
- [ ] **Paso 2: Descarga.** Por cada arco nuevo de `lightning_arcs`, una cinta en zigzag a la altura del cuerpo (0,45), con los mismos tres puntos de quiebre que usaba el 2D (`from.lerp(to, 0.32) ± lado * 8`). Se dibuja con `_cinta`, 5 px, con el color de descarga, y su opacidad baja con `time / ELEMENT_FLASH_TIME`. Se redibuja cada cuadro mientras dure el arco, sin crear nodos nuevos.
- [ ] **Paso 3: Vendaval.** Mientras `gale_flash` no esté vacío, un arco de cinta de ±0,7 rad alrededor de `angle`, a la altura de 0,45. Su radio crece de 24 a `GALE_REACH` según `1 - time / ELEMENT_FLASH_TIME`. Se dibuja con `_cinta` de 6 px, con el color de vendaval y la misma opacidad que bajaba en el 2D.
- [ ] **Paso 4: Salpicadura.** Cuando `splash_time` pasa de 0 a positivo, un `_borron` de agua en `fire_water` del tamaño de `SPLASH_RADIUS`, más `_confeti` con gotas azules.
- [ ] **Paso 5: Al cambiar de sala.** En `_montar_sala`, vaciar todo lo que la sección guarde por su cuenta. Así no aparece ningún efecto de la sala anterior (punto 3). Los arcos y el vendaval no guardan nodos; las explosiones y salpicaduras son nodos que ya se liberan solos con `_borron` y `_confeti`.
- [ ] **Paso 6: Quitar del suelo** los cuatro bloques de `_draw_fire_trial` en `arena.gd` indicados arriba.
- [ ] **Paso 7: Captura.** Ampliar `capture_elementos.gd`:
  - Añadir una explosión con `arena.fire_blasts.append({"position": <enemigo 0>, "time": 0.28})`, una descarga entre los enemigos 0 y 1 con `time` 0.24, y `gale_flash` delante de Caelan.
  - Guardar `capturas/efectos/elementos-ataques.png` a los 2 cuadros.
- [ ] **Paso 8: Comprobar.** Ejecutar la captura: tienen que verse la mancha naranja, el zigzag, el arco y ningún trazo plano en el suelo. Después, todos los tests: los 10 existentes y `test_estados_elementales.gd` tienen que acabar con `0 fallos` o `0 failures`.

### Tarea 4: Validación jugando

- [ ] **Paso 1: Preparar la partida.** El usuario juega una expedición con mejoras elementales, como Contraataque de brasas o Pulso de marea, hasta el cuarto nivel.
- [ ] **Paso 2: Lo que tiene que ver:**
  - se distingue la quemadura de un enemigo del fuego del suelo;
  - mojado y hielo se leen en plena pelea;
  - los efectos de ataque no tapan a Caelan.

  Sus comentarios se aplican antes de pasar al paso 2 del diseño, el Guardián.
