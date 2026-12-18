extends SceneTree
## Ofertas de mejoras por estilo (base, Contraataque, Guardián) desde la versión 6, sin guion elemental.

const P = preload("res://realtime/run_progress.gd")
const U = preload("res://realtime/run_upgrade.gd")
const Store = preload("res://realtime/expedition_store.gd")
const Armas = preload("res://realtime/armas/armas.gd")
const SEMILLAS := 200

var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(label)

func _todas(choices: Array, counter: bool, guardian: bool, addons: Array = []) -> Array:
	var ofertas := []
	for semilla in SEMILLAS:
		ofertas.append(P.offer(semilla, choices, counter, P.VERSION, false, guardian, addons))
	return ofertas

func _nunca(ofertas: Array, ids: Array) -> bool:
	for oferta in ofertas:
		for id in oferta:
			if ids.has(id):
				return false
	return true

func _alguna(ofertas: Array, id: String) -> bool:
	return ofertas.any(func(oferta: Array) -> bool: return oferta.has(id))

func _run() -> void:
	var guardian := _todas([], false, true)
	var bien := true
	for oferta in guardian:
		bien = bien and oferta.size() == 2 and oferta[0] != oferta[1] and (U.GUARDIAN_NAMES.has(oferta[0]) or U.GUARDIAN_NAMES.has(oferta[1]))
	_check(bien, "Guardián: dos mejoras distintas y una es propia")
	_check(_nunca(guardian, U.COUNTER_NAMES.keys()), "Guardián nunca recibe mejoras de Contraataque")
	var primeras := {}
	for oferta in guardian:
		primeras[oferta[0]] = true
	_check(primeras.size() > 1, "Sin guion: la primera oferta del Guardián cambia con la semilla")
	var counter := _todas([], true, false)
	_check(_nunca(counter, U.GUARDIAN_NAMES.keys() + [U.STEADY_GUARD]), "Contraataque nunca recibe mejoras del Guardián ni Guardia firme")
	var berserker := []
	var berserker_v10 := []
	var berserker_fuego := []
	var berserker_agotado := []
	for semilla in SEMILLAS:
		berserker.append(P.offer(semilla, [], false, P.VERSION, false, false, [], "sword", true))
		berserker_v10.append(P.offer(semilla, [], false, P.SPEAR_VERSION, false, false, [], "sword", true))
		berserker_fuego.append(P.offer(semilla, [U.BURNING_FURY], false, P.VERSION, false, false, [], "sword", true))
		berserker_agotado.append(P.offer(semilla, U.BERSERKER_NAMES.keys(), false, P.VERSION, false, false, [], "sword", true))
	var ajenas: Array = U.GUARDIAN_NAMES.keys() + U.COUNTER_NAMES.keys() + [U.STEADY_GUARD]
	_check(_nunca(berserker, ajenas) and berserker.all(func(oferta: Array) -> bool: return U.BERSERKER_NAMES.has(oferta[0]) and U.LEVEL_NAMES.has(oferta[1])), "Berserker: una propia y una genérica, sin Guardia firme")
	for id: String in U.BERSERKER_NAMES:
		_check(_alguna(berserker, id) and not U.description(id).is_empty(), "El Berserker recibe %s, con su texto" % U.display_name(id))
	_check(_nunca(berserker_v10, ajenas + U.BERSERKER_NAMES.keys()), "Las expediciones guardadas del Berserker siguen con dos genéricas")
	_check(_alguna(berserker_fuego, U.EMBER_PULSE), "Con Furia ardiente ya se ofrece Pulso de ascuas")
	_check(_nunca(berserker_agotado, U.BERSERKER_NAMES.keys()) and berserker_agotado.all(func(oferta: Array) -> bool: return oferta.size() == 2 and oferta[0] != oferta[1]), "Con las cuatro elegidas, dos genéricas")
	var base := _todas([], false, false)
	_check(_nunca(guardian + counter + base, U.BERSERKER_NAMES.keys()), "Nadie más recibe mejoras del Berserker")
	_check(_nunca(base, U.GUARDIAN_NAMES.keys() + U.COUNTER_NAMES.keys()), "El base no recibe mejoras de especialización")
	for ofertas in [guardian, counter, base]:
		_check(_nunca(ofertas, [U.EMBER_PULSE, U.EMBER_SPREAD, U.GALE_CUT]), "Sin fuente de elemento no salen las mejoras que dependen de él")
	var con_fuego := _todas([U.GUARD_EMBERS], false, true)
	_check(_alguna(con_fuego, U.EMBER_PULSE), "Con Escudo de ascuas ya se ofrece Pulso de ascuas")
	_check(_nunca(con_fuego, [U.GUARD_EMBERS]), "Nunca se ofrece una mejora ya elegida")
	_check(_alguna(_todas([U.WATER_PULSE], false, false), U.GALE_CUT), "Con agua ya se ofrece Corte de vendaval")
	_check(_alguna(_todas([], false, false, ["fire"]), U.EMBER_PULSE), "El añadido de fuego cuenta como fuente de fuego")
	_check(_alguna(_todas([], true, false, ["water"]), U.FROST_PARRY), "El añadido de agua cuenta como fuente de agua")
	_check(_nunca(_todas([U.WATER_PULSE], false, false, ["wind", "edge"]), [U.GALE_CUT]), "Con el añadido de viento no se ofrece Corte de vendaval")
	var v6 := []
	for semilla in SEMILLAS:
		v6.append(P.offer(semilla, [], false, P.STYLE_VERSION, false, true))
	_check(_nunca(v6, [U.TIDE_WALL, U.FROST_SHIELD, U.WIND_WALL, U.SHIELD_BASH]), "Las expediciones de la versión 6 no reciben la tanda 2")
	_check(_alguna(guardian, U.TIDE_WALL) and _alguna(guardian, U.SHIELD_BASH), "La versión 7 ofrece la tanda 2 al Guardián")
	_check(_nunca(guardian, [U.FROST_SHIELD]) and _alguna(_todas([U.TIDE_WALL], false, true), U.FROST_SHIELD), "Escudo escarchado espera a tener agua")
	var c7 := []
	for semilla in SEMILLAS:
		c7.append(P.offer(semilla, [], true, P.GUARDIAN_VERSION))
	_check(_nunca(c7, [U.TIDE_PARRY, U.FROST_PARRY, U.RETURN_SHOT, U.DUEL_MARK]), "Las expediciones de la versión 7 no reciben la tanda 3")
	_check(_alguna(counter, U.TIDE_PARRY) and _alguna(counter, U.DUEL_MARK) and _nunca(counter, [U.FROST_PARRY]), "La versión 8 ofrece la tanda 3 y Parry gélido espera al agua")
	_check(_alguna(_todas([U.TIDE_PARRY], true, false), U.FROST_PARRY), "Con Parry de marea ya se ofrece Parry gélido")
	_check(P.offer(19, [], true, 5) == ["ember_heavy", "savia_hunter"] and P.offer(19, [], false, 5) == ["light_edge", "quick_step"],
		"Las versiones antiguas conservan sus ofertas")
	var helada := {"v": 5, "xp": 0, "choices": [], "drops": [], "ice_trial": true}
	var vacio: Array[int] = []
	_check(Store._valid_progress(helada, 19, vacio, false), "Una expedición de la prueba del hielo guardada en la versión 5 sigue valiendo")
	var semilla_fuego: int = range(SEMILLAS).filter(func(s: int) -> bool: return P.offer(s, [], false, P.VERSION, false, false, ["fire"]).has(U.EMBER_PULSE))[0]
	var con_pulso := {"v": P.VERSION, "xp": P.THRESHOLDS[0], "choices": [U.EMBER_PULSE], "drops": []}
	var cuatro: Array[int] = [0, 1, 2, 3]
	_check(Store._valid_progress(con_pulso, semilla_fuego, cuatro, false, false, ["fire"]), "El guardado acepta una mejora que solo ofrece el añadido")
	_check(not Store._valid_progress(con_pulso, semilla_fuego, cuatro, false, false), "Sin el añadido esa misma mejora se rechaza")
	_check(U.display_name(U.GUARD_WAVE) == "Onda de guardia" and U.display_name(U.EMBER_HEAVY) == "Contraataque de brasas", "Nombres de todas las mejoras")
	# Mazo: nunca ofrece mejoras propias de la espada; con espada, nada cambia.
	var mazo_limpio := true
	var espada_igual := true
	for semilla in 30:
		for estilo in [[false, false], [true, false], [false, true]]:
			var con_mazo: Array = P.offer(semilla, [], estilo[0], P.VERSION, false, estilo[1], [], "mace")
			if con_mazo.any(func(id: String) -> bool: return Armas.SCRIPTS.sword.own_upgrades().has(id)):
				mazo_limpio = false
			if P.offer(semilla, [], estilo[0], P.VERSION, false, estilo[1], [], "sword") != P.offer(semilla, [], estilo[0], P.VERSION, false, estilo[1]):
				espada_igual = false
	_check(mazo_limpio, "Mazo: las ofertas no traen mejoras propias de la espada")
	_check(espada_igual, "Espada: las ofertas no cambian")
	var desconocida := true
	for semilla in 30:
		if P.offer(semilla, [], false, P.VERSION, false, true, [], "inexistente") != P.offer(semilla, [], false, P.VERSION, false, true, [], "sword"):
			desconocida = false
	_check(desconocida, "Un arma desconocida ofrece lo mismo que la espada")
	# Mejoras propias del mazo: solo con el mazo y solo desde la versión 9.
	var es_del_mazo := func(id: String) -> bool: return Armas.SCRIPTS.mace.own_upgrades().has(id)
	var sin_espada := true
	var sin_v8 := true
	var vistas_mazo := {}
	for semilla in SEMILLAS:
		for estilo in [[false, false], [true, false], [false, true]]:
			if P.offer(semilla, [], estilo[0], P.VERSION, false, estilo[1], [], "sword").any(es_del_mazo):
				sin_espada = false
			if P.offer(semilla, [], estilo[0], P.COUNTER_VERSION, false, estilo[1], [], "mace").any(es_del_mazo):
				sin_v8 = false
			for id in P.offer(semilla, [], estilo[0], P.VERSION, false, estilo[1], [], "mace"):
				if Armas.SCRIPTS.mace.own_upgrades().has(id):
					vistas_mazo[id] = true
	_check(sin_espada, "Mejoras del mazo: nunca con espada")
	_check(sin_v8, "Mejoras del mazo: no en ofertas de la versión 8")
	_check(vistas_mazo.size() == 7, "Mejoras del mazo: las siete se ofrecen con el mazo")
	_check(U.SYNERGIES.get("Parada contra el muro", []) == [U.MACE_PARRY, U.CRASH], "Sinergia Parada contra el muro")
	_check(Armas.SCRIPTS.mace.own_upgrades().all(func(id: String) -> bool: return U.description(id) != "" and U.display_name(id) != id), "Mejoras del mazo: nombre y descripción")
	# Lanza: recibe Corte y parada (le salta en la tercera estocada), pero no Corte de vendaval
	# ni las del mazo. Corte de ruptura e Impulso son de la historia: no salen en este sorteo.
	var del_combo := [U.CUT_AND_PARRY]
	var vistas_lanza := {}
	var lanza_limpia := true
	for semilla in SEMILLAS:
		for estilo in [[false, false], [true, false], [false, true]]:
			for id in P.offer(semilla, [], estilo[0], P.VERSION, false, estilo[1], ["fire"], "spear"):
				if del_combo.has(id):
					vistas_lanza[id] = true
				if id == U.GALE_CUT or es_del_mazo.call(id):
					lanza_limpia = false
	_check(vistas_lanza.size() == 1, "Lanza: se le ofrece Corte y parada")
	_check(lanza_limpia, "Lanza: nunca Corte de vendaval ni mejoras del mazo")
	# Mejoras propias de la lanza: solo con la lanza y solo desde la versión 10.
	var nuevas_lanza: Array = U.SPEAR_UPGRADES + U.SPEAR_V13
	var vistas_nuevas := {}
	var lanza_solo := true
	var sin_v9 := true
	var sin_v12 := true
	for semilla in SEMILLAS:
		for estilo in [[false, false], [true, false], [false, true]]:
			for arma in ["sword", "mace"]:
				if P.offer(semilla, [], estilo[0], P.VERSION, false, estilo[1], [], arma).any(func(id: String) -> bool: return nuevas_lanza.has(id)):
					lanza_solo = false
			if P.offer(semilla, [], estilo[0], P.MACE_VERSION, false, estilo[1], [], "spear").any(func(id: String) -> bool: return nuevas_lanza.has(id) or id == U.CUT_AND_PARRY):
				sin_v9 = false
			for arma in ["sword", "mace", "spear"]:
				if P.offer(semilla, [], estilo[0], P.SLOTS_VERSION, false, estilo[1], [], arma).any(func(id: String) -> bool: return id in U.SWORD_V13 + U.SPEAR_V13 + U.MACE_V13):
					sin_v12 = false
			for id in P.offer(semilla, [], estilo[0], P.VERSION, false, estilo[1], [], "spear"):
				if nuevas_lanza.has(id):
					vistas_nuevas[id] = true
	_check(vistas_nuevas.size() == 7, "Mejoras de la lanza: las siete se ofrecen con la lanza")
	_check(lanza_solo, "Mejoras de la lanza: nunca con espada ni mazo")
	_check(sin_v9, "Mejoras de la lanza: ni ellas ni Corte y parada en ofertas de la versión 9")
	_check(sin_v12, "La segunda tanda de las armas: no en expediciones de la versión 12")
	_check(U.SYNERGIES.get("Parada a la punta", []) == [U.SPEAR_PARRY, U.SPEAR_TIP], "Sinergia Parada a la punta")
	_check(nuevas_lanza.all(func(id: String) -> bool: return U.description(id) != "" and U.display_name(id) != id and Armas.SCRIPTS.spear.own_upgrades().has(id)), "Mejoras de la lanza: nombre, descripción y propias de la lanza")
	print("Ofertas por estilo: %d comprobaciones, %d fallos." % [checks, failures])
	quit(1 if failures else 0)
