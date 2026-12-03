extends "res://realtime/armas/espada.gd"
## La lanza: pelea a distancia. Tres estocadas en línea que pegan solo al primero (tras el parry
## atraviesan a todos) y no pegan de cerca; el pesado barre lo pegado y salta hacia atrás.
## Hereda de la espada el combo, el remate y las poses. Las cifras son de prueba.

const SPEAR_REACH := 96.0
const SPEAR_MIN_REACH := 35.0 # punta muerta: más cerca, la estocada no pega
const SPEAR_AIM := 0.93 # ≈ ±21°: una línea
const SPEAR_WIND_RATIO := 1.25
const SPEAR_FIRST_DAMAGE := 8
const SPEAR_SECOND_DAMAGE := 9
const SPEAR_FINISHER_DAMAGE := 12
# Más rápidas que los cortes de la espada; las poses heredadas se cortan antes de acabar.
const SPEAR_FIRST_DURATION := 0.22
const SPEAR_FIRST_IMPACT := 0.075
const SPEAR_SECOND_DURATION := 0.28
const SPEAR_SECOND_IMPACT := 0.085
const SPEAR_FINISHER_DURATION := 0.32
const SPEAR_FINISHER_IMPACT := 0.10


## Sus mejoras propias llegarán en otro PR; sin esto heredaría las de la espada.
static func own_upgrades() -> Array:
	return []


func timing(heavy: bool, second: bool, follow_up: bool) -> Array:
	if heavy:
		return super(heavy, second, follow_up)
	if follow_up:
		return [SPEAR_FINISHER_DURATION, SPEAR_FINISHER_IMPACT]
	return [SPEAR_SECOND_DURATION, SPEAR_SECOND_IMPACT] if second else [SPEAR_FIRST_DURATION, SPEAR_FIRST_IMPACT]


func strike(heavy_effects: bool) -> Dictionary:
	var golpe := super(heavy_effects)
	if arena.attack_heavy:
		return golpe
	var finisher := light_combo_step == 3
	golpe.reach = SPEAR_REACH * (SPEAR_WIND_RATIO if arena.weapon_addons.has("wind") else 1.0)
	golpe.aim = SPEAR_AIM
	if not heavy_effects:
		golpe.damage = SPEAR_FINISHER_DAMAGE if finisher else (SPEAR_SECOND_DAMAGE if light_combo_step == 2 else SPEAR_FIRST_DAMAGE)
	golpe.fire = arena.weapon_addons.has("fire") and finisher
	golpe.min_reach = SPEAR_MIN_REACH
	golpe.single = not arena.attack_riposte
	return golpe


## El Viento alarga la estocada; no lanza el Corte de vendaval.
func wind_cuts() -> bool:
	return false
