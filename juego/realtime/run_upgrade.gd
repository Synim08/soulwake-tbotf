extends RefCounted

const RESONANT_GUARD := "resonant_guard"
const BREAKING_CUT := "breaking_cut"
const IMPULSE := "impulse"
const SAP_ECHO := "sap_echo"
const GUARD_MANA := 8.0
const CUT_STUN := 0.35
const IMPULSE_HEAVY_COST := 35.0
const ECHO_DAMAGE_MULTIPLIER := 1.50
const ROOT_EDGE_DAMAGE := 3
const LIGHT_EDGE := "light_edge"
const HEAVY_EDGE := "heavy_edge"
const QUICK_STEP := "quick_step"
const STEADY_GUARD := "steady_guard"
const EFFICIENT_PULSE := "efficient_pulse"
const SECOND_WIND := "second_wind"
const SAVIA_HUNTER := "savia_hunter"
const CUT_AND_PARRY := "cut_and_parry"
const SIDESTEP_PARRY := "sidestep_parry"
const REMOTE_PULSE := "remote_pulse"
const EMBER_HEAVY := "ember_heavy"
const COUNTER_NAMES := {
	EMBER_HEAVY: "Contraataque de brasas",
	CUT_AND_PARRY: "Corte y parada",
	SIDESTEP_PARRY: "Paso de costado",
	REMOTE_PULSE: "Pulso desde el rival",
}
const LIGHT_EDGE_DAMAGE := 2
const HEAVY_EDGE_DAMAGE := 4
const QUICK_STEP_MULTIPLIER := 1.08
const STEADY_GUARD_MULTIPLIER := 0.80
const EFFICIENT_PULSE_DISCOUNT := 5.0
const SECOND_WIND_MULTIPLIER := 1.20
const SAVIA_HUNTER_MANA := 3.0
const EMBER_PULSE := "ember_pulse"
const EMBER_SPREAD := "ember_spread"
const WATER_PULSE := "water_pulse"
const GALE_CUT := "gale_cut"
const LEVEL_NAMES := {
	EMBER_PULSE: "Pulso de ascuas",
	EMBER_SPREAD: "Brasa viajera",
	WATER_PULSE: "Pulso de marea",
	GALE_CUT: "Corte de vendaval",
	LIGHT_EDGE: "Filo ligero",
	HEAVY_EDGE: "Peso contundente",
	QUICK_STEP: "Paso ágil",
	STEADY_GUARD: "Guardia firme",
	EFFICIENT_PULSE: "Pulso eficiente",
	SECOND_WIND: "Segundo aliento",
	SAVIA_HUNTER: "Cazador de savia",
}
const LEGACY_OFFER := [RESONANT_GUARD, BREAKING_CUT]
const NAMES := {
	RESONANT_GUARD: "Bloqueo resonante",
	BREAKING_CUT: "Corte de ruptura",
	IMPULSE: "Impulso",
	SAP_ECHO: "Eco de savia",
}

static func offer_for_seed(layout_seed: int, equipped: String = "") -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = layout_seed ^ (0x6D415641 if equipped.is_empty() else 0x5275494E)
	var pool := NAMES.keys()
	pool.erase(equipped)
	var first: String = pool.pop_at(rng.randi_range(0, pool.size() - 1))
	return [first, pool[rng.randi_range(0, pool.size() - 1)]]

static func description(id: String) -> String:
	match id:
		RESONANT_GUARD: return "Recupera %d de maná al bloquear sin que se rompa la guardia." % int(GUARD_MANA)
		BREAKING_CUT: return "El segundo ligero interrumpe los saltos que aún están en aviso."
		IMPULSE: return "Si aciertas el segundo ligero, tu próximo pesado cuesta %d de estamina." % int(IMPULSE_HEAVY_COST)
		SAP_ECHO: return "Si el pulso alcanza a un enemigo, tu próximo ligero inflige un 50 % más de daño."
		LIGHT_EDGE: return "+2 de daño en los ataques ligeros."
		HEAVY_EDGE: return "+4 de daño en los ataques pesados."
		QUICK_STEP: return "Te mueves un 8 % más rápido."
		STEADY_GUARD: return "Los bloqueos consumen un 20 % menos de estamina."
		EFFICIENT_PULSE: return "El pulso cuesta 5 puntos menos de maná."
		SECOND_WIND: return "Regeneras estamina un 20 % más rápido."
		SAVIA_HUNTER: return "Recuperas 3 de maná al derrotar a un enemigo."
		CUT_AND_PARRY: return "Tras acertar el segundo ligero, puedes cortar la recuperación con un parry."
		SIDESTEP_PARRY: return "Tras un parry, mantén una dirección lateral y usa un ligero para dar un paso y cortar."
		EMBER_HEAVY: return "Tras un parry, tu siguiente pesado aplica quemadura y prende la hierba a su alcance."
		EMBER_PULSE: return "R añade una carga a los enemigos que ya están ardiendo."
		EMBER_SPREAD: return "La explosión de quemadura prende a los enemigos cercanos que aún no arden."
		GALE_CUT: return "El segundo ligero lanza una ráfaga. Si alcanza fuego en un enemigo, genera una descarga que salta entre enemigos mojados."
		WATER_PULSE: return "R moja a los enemigos durante 4 s y apaga las llamas del suelo a su alcance."
		REMOTE_PULSE: return "Tras un parry cuerpo a cuerpo, el pulso sale del atacante en la dirección que apuntes."
	return ""
