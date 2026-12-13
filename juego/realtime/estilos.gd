extends RefCounted
## Las especializaciones del Guerrero que se eligen en el ayuntamiento.

const BASE := "base"
const GUARDIAN := "guardian"
const COUNTER := "counter"
const BERSERKER := "berserker"
const STYLES := {
	BASE: {"name": "Guerrero", "text": "Bloquea de frente y recibe menos daño."},
	GUARDIAN: {"name": "Guardián", "text": "Su bloqueo para todo el daño por cualquier lado, pero gasta estamina."},
	COUNTER: {"name": "Contraataque", "text": "Cambia el bloqueo por un parry. Si aciertas, tu réplica castiga al atacante."},
	BERSERKER: {"name": "Berserker", "text": "Sin bloqueo. Pelear sube su ira: más daño y aguante. Llena, Espacio la descarga."},
}
