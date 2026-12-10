# Mejoras de la lanza — plan

**Spec:** `docs/superpowers/specs/2026-12-09-lanza-mejoras-design.md`

## Tarea 1: ofertas
- `run_upgrade.gd`: `SPEAR_TIP` "Punta certera", `PIERCE` "Atravesar" (al final de `LEVEL_NAMES`), `SPEAR_PARRY` "Lanza y parada" (al final de `COUNTER_NAMES`), `SPEAR_UPGRADES`, `SPEAR_TIP_DAMAGE := 3`, `SPEAR_TIP_FROM := 2/3`, descripciones, sinergia «Parada a la punta».
- `lanza.gd` `own_upgrades()` = combo + `SPEAR_UPGRADES`.
- `run_progress.gd`: `SPEAR_VERSION := 10`, `VERSION := 10`; en `_style_offer` con versión < 10 excluir `SPEAR_UPGRADES` (+ `CUT_AND_PARRY` con la lanza); en el sorteo antiguo, quitar `SPEAR_UPGRADES` como las del mazo.
- Test (`test_ofertas_estilos.gd`): las tres se ofrecen con la lanza; nunca con espada ni mazo; no en versión 9; con versión 9 la lanza no recibe Corte y parada; nombre y descripción.

## Tarea 2: combate (`lanza.gd`)
- `strike`: `golpe.tip` = `reach * SPEAR_TIP_FROM` con Punta certera (0 en la réplica con la sinergia), -1 si no; el remate con Atravesar no es `single`.
- `damage_at`: +`SPEAR_TIP_DAMAGE` si `distance >= tip`.
- `on_parry`: con Lanza y parada, cuerpo a cuerpo y sin jefe/élite, aparta al atacante a `SPEAR_HOLD_DISTANCE` (helper compartido con `on_block`).
- Tests (`test_realtime_arena.gd`, `_test_spear_upgrades`): punta a 90 px suma 3 y a 60 px no; Atravesar pega a los dos en el remate y no en la primera estocada; parry aparta a 60 px, con espada no, con proyectil no; sinergia da +3 a la réplica de cerca.

## Tarea 3: las 12 suites en verde.
