extends RefCounted
## Registro de armas: el id que se guarda → su script. Un id desconocido da la espada.
## Para un arma nueva: su script aquí, su nombre y su artículo para la herrería.

const SCRIPTS := {
	"sword": preload("res://realtime/armas/espada.gd"),
	"mace": preload("res://realtime/armas/mazo.gd"),
	"spear": preload("res://realtime/armas/lanza.gd"),
}
const IDS := ["sword", "mace"]  # el orden de las pestañas de la herrería; la lanza entra al generalizarla
const NAMES := {"sword": "Espada", "mace": "Mazo", "spear": "Lanza"}
const ARTICLED := {"sword": "la espada", "mace": "el mazo", "spear": "la lanza"}


static func create(id: String, arena) -> RefCounted:
	return SCRIPTS.get(id, SCRIPTS["sword"]).new(arena)


## Las mejoras propias de las demás armas: con esta no se ofrecen.
static func excluded_upgrades(id: String) -> Array:
	var own: String = id if SCRIPTS.has(id) else "sword"
	var excluded := []
	for other: String in SCRIPTS:
		if other != own:
			excluded += SCRIPTS[other].own_upgrades()
	return excluded
