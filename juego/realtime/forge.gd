extends RefCounted
## Herrería: la casa del patio, el temple (huecos) y los añadidos de la espada.

const FORGE_COST := 5  # madera
const ADDON_COST := 10  # esencias del elemento del añadido
const ELEMENTS := ["fire", "water", "wind"]
const ADDONS := {"fire": "Fuego", "water": "Agua", "wind": "Viento", "edge": "Filo", "stamina": "Aguante", "sap": "Savia"}
const STAT_WOOD_COST := 4  # Filo, Aguante y Savia
const STAT_ORE_COST := 3
const MAX_SLOTS := 3
const TEMPER_COSTS := [2, 4]  # mineral para abrir el 2.º y el 3.er hueco
const STAMINA_RATIO := 0.8  # Aguante
const SAP_MANA := 3.0  # Savia, por golpe que acierta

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
