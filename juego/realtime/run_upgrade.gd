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
	TIDE_PARRY: "Parry de marea",
	FROST_PARRY: "Parry gélido",
	RETURN_SHOT: "Devolución",
	DUEL_MARK: "Marca de duelo",
	MACE_PARRY: "Mazo y parada",  # del mazo: al final, para que las ofertas guardadas no cambien
	SPEAR_PARRY: "Lanza y parada",  # de la lanza: detrás de las del mazo, por lo mismo
}
const COUNTER_V7 := [EMBER_HEAVY, CUT_AND_PARRY, SIDESTEP_PARRY, REMOTE_PULSE]  # las ofertas guardadas hasta la versión 7 solo conocen estas
const TIDE_PARRY := "tide_parry"
const FROST_PARRY := "frost_parry"
const RETURN_SHOT := "return_shot"
const DUEL_MARK := "duel_mark"
const DUEL_MARK_TIME := 3.0
const DUEL_MARK_MULTIPLIER := 1.20
const GUARD_EMBERS := "guard_embers"
const WALL_STEP := "wall_step"
const GUARD_WAVE := "guard_wave"
const ROCK_STAMINA := "rock_stamina"
const TIDE_WALL := "tide_wall"
const FROST_SHIELD := "frost_shield"
const WIND_WALL := "wind_wall"
const SHIELD_BASH := "shield_bash"
const GUARDIAN_V6 := [GUARD_EMBERS, WALL_STEP, GUARD_WAVE, ROCK_STAMINA]  # las ofertas guardadas en la versión 6 solo conocen estas
const GUARDIAN_NAMES := {
	GUARD_EMBERS: "Escudo de ascuas",
	WALL_STEP: "Paso de muralla",
	GUARD_WAVE: "Onda de guardia",
	ROCK_STAMINA: "Aguante de roca",
	TIDE_WALL: "Muralla de marea",
	FROST_SHIELD: "Escudo escarchado",
	WIND_WALL: "Muro de viento",
	SHIELD_BASH: "Golpe de escudo",
}
const RELENTLESS := "relentless"
const SMOLDER := "smolder"
const BLOODTHIRST := "bloodthirst"
const BURNING_FURY := "burning_fury"
const BERSERKER_NAMES := {
	RELENTLESS: "Sin respiro",
	SMOLDER: "Rescoldo",
	BLOODTHIRST: "Sed de sangre",
	BURNING_FURY: "Furia ardiente",
}
const RELENTLESS_RAGE := 50.0
const RELENTLESS_STAMINA := 5.0
const SMOLDER_RAGE := 40.0
const BLOODTHIRST_RAGE := 25.0
const BLOODTHIRST_KILLS := 3  # por ataque: así uno nunca paga entero el siguiente
const WALL_STEP_PACE := 0.70
const GUARD_WAVE_COOLDOWN := 4.0
const GUARD_WAVE_RADIUS := 90.0
const GUARD_WAVE_PUSH := 40.0
const ROCK_STAMINA_RATE := 10.0
const WIND_WALL_REACH := 260.0
const SHIELD_BASH_WINDOW := 1.5
const STEAM_STUN := 1.0
const GALE_WAVE_MULTIPLIER := 2.0
const BASH_AFTER_WAVE_MULTIPLIER := 1.5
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
	CRASH: "Choque",  # del mazo: al final, para que las ofertas guardadas no cambien
	INERTIA: "Inercia",
	WHIRL: "Remolino",
	TREMOR: "Temblor",
	SPEAR_TIP: "Punta certera",  # de la lanza: detrás de las del mazo, por lo mismo
	PIERCE: "Atravesar",
}
const CRASH := "crash"
const INERTIA := "inertia"
const WHIRL := "whirl"
const TREMOR := "tremor"
const MACE_PARRY := "mace_parry"
const SPEAR_TIP := "spear_tip"
const PIERCE := "pierce"
const SPEAR_PARRY := "spear_parry"
const SPEAR_UPGRADES := [SPEAR_TIP, PIERCE, SPEAR_PARRY]
const SPEAR_TIP_DAMAGE := 3
const SPEAR_TIP_FROM := 2.0 / 3.0  # el último tercio del alcance
const CRASH_DAMAGE := 8
const CRASH_STUN := 0.4
const INERTIA_CHARGE := 1.0 / 3.0
const WHIRL_PULL := 0.4
const TREMOR_DURATION := 3.0
const TREMOR_SLOW := 0.5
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

## Sinergias: se activan solas al tener las dos mejoras.
const SYNERGIES := {
	"Onda de ascuas": [GUARD_WAVE, GUARD_EMBERS],
	"Onda de marea": [GUARD_WAVE, TIDE_WALL],
	"Onda helada": [GUARD_WAVE, FROST_SHIELD],
	"Onda de vendaval": [GUARD_WAVE, GALE_CUT],
	"Escudo de vapor": [GUARD_EMBERS, TIDE_WALL],
	"Viento de brasas": [WIND_WALL, GUARD_EMBERS],
	"Golpe tras la onda": [GUARD_WAVE, SHIELD_BASH],
	"Brasas del duelo": [EMBER_HEAVY, DUEL_MARK],
	"Devolución ardiente": [RETURN_SHOT, EMBER_HEAVY],
	"Parada contra el muro": [MACE_PARRY, CRASH],
	"Parada a la punta": [SPEAR_PARRY, SPEAR_TIP],
}

## Nombres de las sinergias que completa `choice` con las ya elegidas, o "".
static func synergy_completed(choices: Array, choice: String) -> String:
	var nombres: PackedStringArray = []
	for nombre in SYNERGIES:
		var par: Array = SYNERGIES[nombre]
		if par.has(choice) and choices.has(par[0]) and choices.has(par[1]):
			nombres.append(nombre)
	return ", ".join(nombres)

static func display_name(id: String) -> String:
	for nombres in [NAMES, LEVEL_NAMES, COUNTER_NAMES, GUARDIAN_NAMES, BERSERKER_NAMES]:
		if nombres.has(id):
			return nombres[id]
	return id

static func description(id: String) -> String:
	match id:
		RESONANT_GUARD: return "Recupera %d de maná al bloquear sin que se rompa la guardia." % int(GUARD_MANA)
		BREAKING_CUT: return "El segundo ligero (con la lanza, la tercera estocada) interrumpe los saltos que aún están en aviso."
		IMPULSE: return "Si aciertas el segundo ligero (con la lanza, la tercera estocada), tu próximo pesado cuesta %d de estamina." % int(IMPULSE_HEAVY_COST)
		SAP_ECHO: return "Si el pulso alcanza a un enemigo, tu próximo ligero inflige un 50 % más de daño."
		LIGHT_EDGE: return "+2 de daño en los ataques ligeros."
		HEAVY_EDGE: return "+4 de daño en los ataques pesados."
		QUICK_STEP: return "Te mueves un 8 % más rápido."
		STEADY_GUARD: return "Los bloqueos consumen un 20 % menos de estamina."
		EFFICIENT_PULSE: return "El pulso cuesta 5 puntos menos de maná."
		SECOND_WIND: return "Regeneras estamina un 20 % más rápido."
		SAVIA_HUNTER: return "Recuperas 3 de maná al derrotar a un enemigo."
		CUT_AND_PARRY: return "Tras acertar el segundo ligero (con la lanza, la tercera estocada), puedes cortar la recuperación con un parry."
		SIDESTEP_PARRY: return "Tras un parry, mantén una dirección lateral y usa un ligero para dar un paso y cortar."
		EMBER_HEAVY: return "Tras un parry, tu siguiente pesado aplica quemadura y prende la hierba a su alcance. Con la lanza, arrancar puntas con el parry también quema."
		EMBER_PULSE: return "R añade una carga a los enemigos que ya están ardiendo."
		EMBER_SPREAD: return "La explosión de quemadura prende a los enemigos cercanos que aún no arden."
		GALE_CUT: return "El segundo ligero lanza una ráfaga. Si alcanza fuego en un enemigo, genera una descarga que salta entre enemigos mojados."
		WATER_PULSE: return "R moja a los enemigos durante 4 s y apaga las llamas del suelo a su alcance."
		GUARD_EMBERS: return "Al parar un golpe cuerpo a cuerpo, el atacante recibe una carga de quemadura."
		WALL_STEP: return "Bloqueando te mueves al %d %% de tu velocidad en vez del 45 %%." % roundi(WALL_STEP_PACE * 100.0)
		GUARD_WAVE: return "Al soltar el bloqueo tras parar algún golpe, una onda empuja a los enemigos cercanos. Espera de %d s." % int(GUARD_WAVE_COOLDOWN)
		ROCK_STAMINA: return "Bloqueando sin moverte recuperas %d de estamina por segundo." % int(ROCK_STAMINA_RATE)
		TIDE_WALL: return "Cada golpe cuerpo a cuerpo que paras moja al atacante."
		FROST_SHIELD: return "Parar el golpe de un enemigo mojado lo ralentiza."
		WIND_WALL: return "Los proyectiles que paras salen desviados hacia el enemigo más cercano. Con la lanza, le clavan dos puntas."
		SHIELD_BASH: return "Tras parar algún golpe, el primer ligero al soltar el bloqueo pega como un pesado y activa sus mejoras."
		RELENTLESS: return "Con %d de ira o más, cada golpe que acierta devuelve %d de estamina." % [int(RELENTLESS_RAGE), int(RELENTLESS_STAMINA)]
		SMOLDER: return "La ira deja de bajar sola al llegar a %d." % int(SMOLDER_RAGE)
		BLOODTHIRST: return "Cada enemigo que derrotas con Espacio devuelve %d de ira, hasta %d por ataque." % [int(BLOODTHIRST_RAGE), int(BLOODTHIRST_RAGE) * BLOODTHIRST_KILLS]
		BURNING_FURY: return "Espacio prende la hierba y quema tres veces a cada enemigo: al primer golpe, a mitad del ataque y al final."
		TIDE_PARRY: return "Tras un parry cuerpo a cuerpo, el atacante queda mojado."
		FROST_PARRY: return "Un parry a un enemigo mojado lo congela."
		RETURN_SHOT: return "Un parry a un proyectil se lo devuelve a quien lo lanzó."
		DUEL_MARK: return "El enemigo del parry recibe un 20 % más de daño de tus golpes durante 3 s."
		CRASH: return "Si un ligero del mazo estrella a un enemigo contra una roca u otro enemigo, los dos reciben +%d de daño y quedan aturdidos." % CRASH_DAMAGE
		INERTIA: return "Si aciertas el segundo ligero, el siguiente pesado empieza con un tercio de carga."
		WHIRL: return "El pesado con carga completa atrae hacia ti a los enemigos de la mitad exterior de su área."
		TREMOR: return "El pesado con carga completa agrieta el suelo %d s: frena a los enemigos, corta sus avisos y les pasa la runa del mazo." % int(TREMOR_DURATION)
		MACE_PARRY: return "Un parry con el mazo aparta al atacante como el segundo ligero."
		SPEAR_TIP: return "La estocada que acierta con el último tercio de la lanza hace +%d de daño." % SPEAR_TIP_DAMAGE
		PIERCE: return "La tercera estocada atraviesa: alcanza a todos los enemigos de su línea, no solo al primero."
		SPEAR_PARRY: return "Un parry con la lanza aleja al atacante hasta la punta."
		REMOTE_PULSE: return "Tras un parry cuerpo a cuerpo, el pulso sale del atacante en la dirección que apuntes."
	return ""
