extends RefCounted
## Herrería: la casa del patio, el temple (huecos) y los añadidos de la espada.
const Armas = preload("res://realtime/armas/armas.gd")

const FORGE_COST := 5  # madera
const ADDON_COST := 10  # esencias del elemento del añadido
const ELEMENTS := ["fire", "water", "wind"]
const ADDONS := {"fire": "Fuego", "water": "Agua", "wind": "Viento", "edge": "Filo", "stamina": "Aguante", "sap": "Savia"}
const STAT_WOOD_COST := 4  # Filo, Aguante y Savia
const STAT_ORE_COST := 3
const MAX_SLOTS := 3
const TEMPER_COSTS := [2, 4]  # mineral para abrir el 2.º y el 3.er hueco
const UNLOCK_COST := 3  # mineral para forjar un arma que no sea la espada
const WEAPONS := Armas.IDS
const NAMES := Armas.NAMES
const ARTICLED := Armas.ARTICLED
const MACE_DESCRIPTIONS := {
	"fire": "El pesado cargado del todo quema dos veces a todo lo que alcanza.",
	"wind": "El segundo ligero empuja el doble.",
}
const SPEAR_DESCRIPTIONS := {
	"fire": "El remate deja una carga de quemadura.",
	"water": "Todo golpe de lanza moja al enemigo.",
	"wind": "La estocada llega un 25 % más lejos.",
}
const WEAPON_DESCRIPTIONS := {"mace": MACE_DESCRIPTIONS, "spear": SPEAR_DESCRIPTIONS}
const STAMINA_RATIO := 0.8  # Aguante
const SAP_MANA := 3.0  # Savia, por golpe que acierta
const ADDON_COLORS := {"fire": Color("ff9b58"), "water": Color("5bb8ec"), "wind": Color("c9dccb"), "edge": Color("edca89"), "stamina": Color("9cc98a"), "sap": Color("7fd0c0")}
const DESCRIPTIONS := {
	"fire": "El remate y el segundo pesado dejan una carga de quemadura.",
	"water": "Todo golpe de espada moja al enemigo.",
	"wind": "El segundo ligero lanza el Corte de vendaval y cuenta como tenerlo.",
	"edge": "+2 de daño en los ligeros y +4 en los pesados.",
	"stamina": "Ligeros y pesados cuestan un 20 % menos de estamina.",
	"sap": "+3 de maná por cada golpe que acierta.",
}

## El campo del guardado de cada arma: los de la espada no llevan prefijo (guardados antiguos).
static func key(weapon: String, field: String) -> String:
	return field if weapon == "sword" else weapon + "_" + field

static func description(weapon: String, id: String) -> String:
	return WEAPON_DESCRIPTIONS.get(weapon, {}).get(id, DESCRIPTIONS[id])


## La espada viene de serie; las demás, una vez forjadas (el estado guarda su id a true).
static func owned(state: Dictionary, weapon: String) -> bool:
	return weapon == "sword" or state.get(weapon, false) == true

## Los añadidos puestos de una expedición; las de la herrería de un hueco guardaban un texto.
static func run_addons(run: Dictionary) -> Array:
	var addons: Variant = run.get("weapon_addons", [])
	if addons is Array:
		if not addons.is_empty():
			return addons
	var legacy: Variant = run.get("weapon_addon", "")
	return [legacy] if legacy is String and not legacy.is_empty() else []

static func valid_addon_list(value: Variant, maximum: int) -> bool:
	if not value is Array or value.size() > maximum:
		return false
	for index in value.size():
		if not ADDONS.has(value[index]) or value.find(value[index]) != index:
			return false
	return true
