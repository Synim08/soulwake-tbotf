extends RefCounted
## Resumen de los estados elementales que guarda arena.gd, para que la vista 3D los dibuje.
## Solo lee: las reglas siguen en la arena.


## {quemadura: cargas 0..3, mojado, hielo: -1 sin hielo / 0 congelado / 0..1 ralentizado, prisa, lento}
static func de_enemigo(arena: Node, index: int) -> Dictionary:
	if not arena._enemy_available(index):
		return {"quemadura": 0, "mojado": false, "hielo": -1.0, "prisa": false, "lento": false}
	var ritmo: float = arena._enemy_ice_rate(index)
	return {
		"quemadura": int(arena.burns[index].stacks) if arena.burns.has(index) else 0,
		"mojado": arena.wet_enemies.has(index),
		"hielo": ritmo if ritmo < 1.0 else -1.0,
		"prisa": arena.sap_haste.has(index),
		"lento": arena.slowed.has(index),
	}


static func de_caelan(arena: Node) -> Dictionary:
	return {"mojado": arena.player_wet_time > 0.0}
