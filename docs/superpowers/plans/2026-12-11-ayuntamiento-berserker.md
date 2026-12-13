# Plan: ayuntamiento y Berserker

**Objetivo:** elegir la especialización en un edificio del pueblo y añadir el Berserker con su ira y un ataque por arma.

**Diseño:** [2026-12-11-ayuntamiento-berserker-design.md](../specs/2026-12-11-ayuntamiento-berserker-design.md). Se trabaja en esta sesión, sin subagentes. El usuario juega al final de cada tarea.

**Límites:** Godot 4.7.2; los guardados antiguos cargan y conservan sus ofertas; la ira no existe fuera del Berserker.

## Tarea 1: ayuntamiento

Archivos: `realtime/estilos.gd` (nuevo), `pueblo.gd`, `pueblo_3d.gd`, `campaign.gd`, `expedition_store.gd`; pruebas `test_realtime_campaign.gd` y `test_realtime_forest_room.gd`; captura `capture_guardian.gd`.

- `Estilos.STYLES`: id → nombre y descripción (`base`, `guardian`, `counter`).
- El guardado lleva `style`; sin él vale `base`; uno desconocido se rechaza.
- `campaign.select_style(id) -> bool`: guarda la elección; falso con una expedición activa o un id desconocido.
- Al salir, `counter_style` y `guardian_style` salen de `state.style`. Los interruptores desaparecen.
- Pruebas: elegir, guardar y releer; salir con el estilo elegido; rechazar con expedición activa; partida antigua sin `style`; chocar con el edificio y llegar a su cartel.

## Tarea 2: ira

Archivos: `estilos.gd`, `arena.gd`, `campaign.gd`, `expedition_store.gd`, `run_progress.gd`, HUD.

- `berserker_style` en la expedición, igual que los otros dos. `rage` de 0 a 100, sin guardar.
- +8 ligero y +15 pesado por golpe que acierta, +20 al recibir; daño hasta +30 %, reducción hasta 40 %; tras 3 s baja 15/s; a cero al cambiar de sala.
- Sin bloqueo. Mientras ataca, los golpes no lo mueven. Guardia firme no se ofrece.
- Pruebas: cada cifra, que las otras especializaciones no cambian, y que un golpe de 1 sigue haciendo al menos 1.

## Tarea 3: ataques de Espacio

Archivos: `arma.gd`, `espada.gd`, `mazo.gd`, `lanza.gd`, `arena.gd`, `vista_3d.gd`.

- Solo con `rage` a 100; la gasta al empezar y conserva la reducción hasta acabar.
- Torbellino 48, Derrumbe 70, cinco estocadas de 9 que atraviesan.
- Bloqueo resonante y Pacto de represalia se activan al acertar con él.
- Pruebas: 99 de ira no lanza; un enemigo, varios, detrás de una roca, élite y jefe; salto del mazo junto a paredes; muerte de Caelan o cambio de sala a mitad del ataque; que no llena ira.
