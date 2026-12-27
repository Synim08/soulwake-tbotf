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
	STAGGER: "Tambaleo",
	KEEN_EYE: "Ojo atento",
	REFLEX: "Reflejo",
	SECOND_INTENT: "Segunda intención",
	STORM_RIPOSTE: "Réplica de rayo",
	DUELIST: "Racha de duelista",
	SAP_STEAL: "Savia robada",
	FAN_RIPOSTE: "Réplica en abanico",
	CLEAN_EXIT: "Salida limpia",
	CHALLENGE: "Desafío",
	ANTICIPATION: "Anticipación",
	DEFLECTION: "Desvío",
	RIPOSTE_WAKE: "Estela",
	CHARGED_PULSE: "Pulso cargado",
	TIMED_STRIKE: "Golpe a tiempo",
}
const COUNTER_BATCH2 := [CLEAN_EXIT, CHALLENGE, ANTICIPATION, DEFLECTION, RIPOSTE_WAKE, CHARGED_PULSE, TIMED_STRIKE]  # desde la versión 19
const COUNTER_V17 := [EMBER_HEAVY, CUT_AND_PARRY, SIDESTEP_PARRY, REMOTE_PULSE, TIDE_PARRY, FROST_PARRY, RETURN_SHOT, DUEL_MARK, MACE_PARRY, SPEAR_PARRY]  # las ofertas guardadas hasta la 17
const COUNTER_V7 := [EMBER_HEAVY, CUT_AND_PARRY, SIDESTEP_PARRY, REMOTE_PULSE]  # las ofertas guardadas hasta la versión 7 solo conocen estas
const TIDE_PARRY := "tide_parry"
const FROST_PARRY := "frost_parry"
const RETURN_SHOT := "return_shot"
const DUEL_MARK := "duel_mark"
const DUEL_MARK_TIME := 3.0
const DUEL_MARK_MULTIPLIER := 1.20
const STAGGER := "stagger"
const KEEN_EYE := "keen_eye"
const REFLEX := "reflex"
const SECOND_INTENT := "second_intent"
const STORM_RIPOSTE := "storm_riposte"
const DUELIST := "duelist_streak"
const SAP_STEAL := "sap_steal"
const FAN_RIPOSTE := "fan_riposte"
const CLEAN_EXIT := "clean_exit"
const CHALLENGE := "challenge"
const ANTICIPATION := "anticipation"
const DEFLECTION := "deflection"
const RIPOSTE_WAKE := "riposte_wake"
const CHARGED_PULSE := "charged_pulse"
const TIMED_STRIKE := "timed_strike"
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
const BITE := "bite"
const OPEN_WOUND := "open_wound"
const CORNERED := "cornered"
const BLOOD_BLOW := "blood_blow"
const AT_EDGE := "at_edge"
const AFTERMATH := "aftermath"
const BERSERKER_V11 := [RELENTLESS, SMOLDER, BLOODTHIRST, BURNING_FURY]  # las ofertas guardadas hasta la versión 13 solo conocen estas
const RED_ARMOR := "red_armor"
const WAR_DRINK := "war_drink"
const CHAIN := "chain"
const BOOM := "boom"
const ROAR := "roar"
const PRESENCE := "presence"
const REPRISAL := "reprisal"
const SURROUNDED := "surrounded"
const TERROR := "terror"
const FINAL_BLOW := "final_blow"
const FRENZY := "frenzy"
const OUTBURST := "outburst"
const DODGE := "dodge"
const SUNDER := "sunder"
const OVERFLOW := "overflow"
const RECKLESS := "reckless"
const NO_MERCY := "no_mercy"
const FACE_OFF := "face_off"
const WAR_SPOILS := "war_spoils"
const UNBRAKED := "unbraked"
const BERSERKER_V16 := BERSERKER_V15 + [REPRISAL, SURROUNDED, TERROR, FINAL_BLOW, FRENZY, OUTBURST]
const BERSERKER_V15 := BERSERKER_V14 + [RED_ARMOR, WAR_DRINK, CHAIN, BOOM, ROAR, PRESENCE]
const BERSERKER_V14 := BERSERKER_V11 + [BITE, OPEN_WOUND, CORNERED, BLOOD_BLOW, AT_EDGE, AFTERMATH]
const BERSERKER_NAMES := {
	RELENTLESS: "Sin respiro",
	SMOLDER: "Rescoldo",
	BLOODTHIRST: "Sed de sangre",
	BURNING_FURY: "Furia ardiente",
	BITE: "Mordisco",
	OPEN_WOUND: "Herida abierta",
	CORNERED: "Acorralado",
	BLOOD_BLOW: "Golpe de sangre",
	AT_EDGE: "Al límite",
	AFTERMATH: "Resaca",
	RED_ARMOR: "Coraza roja",
	WAR_DRINK: "Trago de guerra",
	CHAIN: "Cadena",
	BOOM: "Estruendo",
	ROAR: "Rugido",
	PRESENCE: "Presencia",
	REPRISAL: "Represalia",
	SURROUNDED: "Rodeado",
	TERROR: "Terror",
	FINAL_BLOW: "Golpe final",
	FRENZY: "Frenesí",
	OUTBURST: "Arrebato",
	DODGE: "Quiebro",
	SUNDER: "Quebrantar",
	OVERFLOW: "Desbordamiento",
	RECKLESS: "Temeridad",
	NO_MERCY: "Sin piedad",
	FACE_OFF: "Cara a cara",
	WAR_SPOILS: "Botín de guerra",
	UNBRAKED: "Sin freno",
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
	LIVING_CHAIN: "Cadena viva",  # la tanda de las armas: al final, por lo mismo
	WEAK_POINT: "Punto débil",
	DOUBLE_CUT: "Doble tajo",
	FENCER_STEP: "Paso de esgrima",
	SHOT_CUTTER: "Corta-proyectiles",
	DEEP_TIPS: "Puntas hondas",
	BALLAST: "Lastre",
	HARVEST: "Cosecha",
	RETURN_EDGE: "Vuelta afilada",
	IRON_BODY: "Cuerpo de hierro",
	AVALANCHE: "Avalancha",
}
const LIVING_CHAIN := "living_chain"
const WEAK_POINT := "weak_point"
const DOUBLE_CUT := "double_cut"
const FENCER_STEP := "fencer_step"
const SHOT_CUTTER := "shot_cutter"
const SWORD_V13 := [LIVING_CHAIN, WEAK_POINT, DOUBLE_CUT, FENCER_STEP, SHOT_CUTTER]
const DEEP_TIPS := "deep_tips"
const BALLAST := "ballast"
const HARVEST := "harvest"
const RETURN_EDGE := "return_edge"
const SPEAR_V13 := [DEEP_TIPS, BALLAST, HARVEST, RETURN_EDGE]
const IRON_BODY := "iron_body"
const AVALANCHE := "avalanche"
const MACE_V13 := [IRON_BODY, AVALANCHE]
const CRASH := "crash"
const INERTIA := "inertia"
const WHIRL := "whirl"
const TREMOR := "tremor"
const MACE_PARRY := "mace_parry"
const SPEAR_TIP := "spear_tip"
const PIERCE := "pierce"
const SPEAR_PARRY := "spear_parry"
const BARK := "bark"
const TOUGH_SKIN := "tough_skin"
const FIRM_SIP := "firm_sip"
const SECOND_BEAT := "second_beat"
const DEFENSE_NAMES := {BARK: "Corteza", TOUGH_SKIN: "Piel curtida", FIRM_SIP: "Trago firme", SECOND_BEAT: "Segundo latido"}
## Lo que añaden los rangos 2 y 3; se suman a lo anterior. Los usa arena.gd con _rank().
const RANKS := {
	EMBER_HEAVY: ["El pesado aplica dos cargas de quemadura.", "Además, quema a los enemigos pegados al atacante que paraste."],
	CUT_AND_PARRY: ["También puedes cortar con un parry tras el primer ligero.", "Además, ese parry no gasta estamina."],
	SIDESTEP_PARRY: ["El paso es más largo y no te pueden golpear mientras lo das.", "Además, el corte del paso hace un 50 % más de daño."],
	REMOTE_PULSE: ["El pulso desde el rival cuesta la mitad de maná.", "Además, ese pulso empuja."],
	TIDE_PARRY: ["Moja también a los que rodean al atacante.", "Además, cada tres parrys sale una ola que moja y empuja."],
	FROST_PARRY: ["La congelación dura el doble.", "Además, ralentiza a quien no esté mojado."],
	RETURN_SHOT: ["El proyectil devuelto hace un 50 % más de daño.", "Además, sigue hacia un segundo enemigo."],
	DUEL_MARK: ["El marcado recibe un 30 % más de daño.", "Además, dura 5 s y pasa a otro enemigo si muere el marcado."],
	STAGGER: ["Llega más lejos y aturde 0,8 s.", "Además, los empuja."],
	KEEN_EYE: ["La ventana dura un 50 % más.", "Además, al acertar, los enemigos cercanos van a la mitad de velocidad 1 s."],
	REFLEX: ["Se recarga cada 20 s.", "Además, das la réplica sola."],
	SECOND_INTENT: ["El reintento no gasta estamina.", "Además, si acierta, aturde el doble."],
	STORM_RIPOSTE: ["El rayo pega un 50 % más.", "Además, aturde 0,5 s a quien alcanza."],
	DUELIST: ["Hasta +125 %.", "Además, un golpe quita solo una marca."],
	SAP_STEAL: ["Recupera 10 de maná.", "Además, cura 1, hasta 8 por sala."],
	FAN_RIPOSTE: ["Corta en círculo.", "Además, si derrota a alguien, puedes dar otra enseguida."],
	CLEAN_EXIT: ["Dura 2 s.", "Además, cortas el ataque que preparaban los que atraviesas."],
	CHALLENGE: ["Te hacen la mitad de daño.", "Además, si derrotas en ese tiempo al que paraste, recuperas toda la estamina."],
	ANTICIPATION: ["Un 15 % por parry, hasta un 45 %.", "Además, a un tipo que ya tienes al máximo le haces un 30 % más de daño."],
	DEFLECTION: ["Recibe 18 de daño.", "Además, lo reciben todos los pegados."],
	RIPOSTE_WAKE: ["Dura 4 s y es más ancha.", "Además, lleva tus elementos: quema o moja."],
	CHARGED_PULSE: ["Hasta 3 cargas.", "Además, con las cargas llenas no cuesta maná."],
	TIMED_STRIKE: ["Además, te devuelve la estamina del pesado.", "Además, esa réplica hace el doble de daño."],
	MACE_PARRY: ["El parry además aturde 0,4 s más.", "Además, el empujado choca y daña a otros."],
	SPEAR_PARRY: ["El parry deja una punta clavada.", "Además, aturde 0,4 s más."],
	RELENTLESS: ["Funciona desde 35 de ira.", "Además, devuelve 8 de estamina."],
	SMOLDER: ["La ira no baja de 55.", "Además, no baja nada durante 3 s después de golpear."],
	BLOODTHIRST: ["35 de ira por enemigo derrotado.", "Además, cada derrota con Espacio cura 3 PV."],
	BURNING_FURY: ["Dos cargas de quemadura en cada quema.", "Además, deja el suelo ardiendo."],
	RED_ARMOR: ["El escudo absorbe 8.", "Además, si aguanta los 5 s, cura 3."],
	WAR_DRINK: ["Terminar de beber da 50 de ira.", "Además, durante 5 s cada golpe cura 1."],
	CHAIN: ["Cada tercer golpe.", "Además, el primer golpe que recibes no rompe la cadena."],
	BOOM: ["Llega más lejos.", "Además, los atrae hacia ti."],
	ROAR: ["18 de daño.", "Además, cada alcanzado devuelve 10 de estamina."],
	PRESENCE: ["Tardan un 40 % más.", "Además, te hacen un 25 % menos de daño."],
	REPRISAL: ["Además, los aturde 0,5 s.", "Además, la espera baja a 3 s."],
	SURROUNDED: ["12 % menos por enemigo, hasta 36 %.", "Además, con tres o más cerca la ira no baja."],
	TERROR: ["1,5 s y llega más lejos.", "Además, también al bajar de la mitad la vida de un élite o jefe, a los que lo rodean."],
	FINAL_BLOW: ["El doble de daño.", "Además, llega más lejos."],
	FRENZY: ["Hasta dos golpes extra.", "Además, al acabar te quedas con 25 de ira."],
	OUTBURST: ["Desde 50 de ira.", "Además, si así derrotas a alguien, recuperas la mitad de la ira gastada."],
	DODGE: ["Cuesta 20 de estamina.", "Además, apartas a los que atraviesas."],
	SUNDER: ["Hace un 40 % menos de daño.", "Además, alcanza a los que estén a su lado."],
	OVERFLOW: ["18 de daño.", "Además, sale una segunda onda detrás."],
	RECKLESS: ["30 % más de daño.", "Además, derrotar a alguien anula el daño extra que recibes durante 4 s."],
	NO_MERCY: ["40 % más de daño.", "Además, golpearlos da 5 de ira."],
	FACE_OFF: ["25 % más de daño.", "Además, con ese enemigo la ira se llena un 50 % más rápido."],
	WAR_SPOILS: ["El ascua da 25 de ira.", "Además, el ascua viene hacia ti si pasas cerca."],
	UNBRAKED: ["Atacar no te frena.", "Además, con 50 de ira te mueves un 10 % más rápido."],
	BITE: ["Cura con cada segundo golpe.", "Además, un pesado que acierta cura 2."],
	OPEN_WOUND: ["Recuperas hasta la mitad, durante 4 s.", "Además, si lo recuperas todo ganas 15 de ira."],
	CORNERED: ["La ira se llena el doble de rápido.", "Además, ahí abajo Espacio cura 2 por enemigo alcanzado, hasta 6."],
	BLOOD_BLOW: ["Además, llega más lejos.", "Además, si derrota, devuelve la ira gastada."],
	AT_EDGE: ["Los ligeros hacen +7.", "Además, con la barra llena tus golpes empujan."],
	AFTERMATH: ["Además, durante 3 s los ataques cuestan la mitad.", "Además, en esos 3 s la ira se llena el doble."],
	GUARD_EMBERS: ["El atacante recibe dos cargas de quemadura.", "Además, quema a los enemigos pegados al atacante."],
	WALL_STEP: ["Bloqueando te mueves al 85 % de tu velocidad.", "Además, avanzar bloqueando aparta a los que tocas."],
	GUARD_WAVE: ["La onda llega y empuja un 40 % más.", "Además, medio segundo después sale una segunda onda."],
	ROCK_STAMINA: ["Bloqueando sin moverte recuperas 15 de estamina por segundo.", "Además, si un golpe fuera a romperte la guardia, aguantas. Una vez cada 10 s."],
	TIDE_WALL: ["Moja también a los que rodean al atacante.", "Además, cada tres golpes parados sale una ola que moja y empuja."],
	FROST_SHIELD: ["La ralentización dura el doble.", "Congela en vez de ralentizar. A élites y jefes los sigue ralentizando."],
	WIND_WALL: ["El proyectil desviado hace un 50 % más de daño.", "Además, sigue hacia un segundo enemigo."],
	SHIELD_BASH: ["Tienes 2,5 s para usar el golpe tras soltar el bloqueo.", "Además, aturde a quien alcanza."],
	LIGHT_EDGE: ["+4 de daño en los ataques ligeros.", "Además, cada cuarto ligero acertado hace el doble de daño."],
	HEAVY_EDGE: ["+8 de daño en los ataques pesados.", "Además, derrotar a alguien con un pesado devuelve su estamina."],
	QUICK_STEP: ["Te mueves un 14 % más rápido.", "Además, derrotar a un enemigo te acelera otro 20 % durante 3 s."],
	STEADY_GUARD: ["Los bloqueos consumen un 35 % menos de estamina.", "Además, el primer golpe que paras no cuesta nada. Espera de 4 s."],
	EFFICIENT_PULSE: ["El pulso cuesta 8 puntos menos de maná.", "Además, si alcanza a dos o más enemigos devuelve la mitad de su coste."],
	SECOND_WIND: ["Regeneras estamina un 35 % más rápido.", "Además, por debajo de un cuarto de la barra se regenera al doble."],
	SAVIA_HUNTER: ["Recuperas 5 de maná al derrotar a un enemigo.", "Además, recuperas 1 de vida."],
	EMBER_PULSE: ["R añade dos cargas a los enemigos que ya están ardiendo.", "Además, R prende a los que aún no arden."],
	EMBER_SPREAD: ["Los enemigos prendidos por la explosión empiezan con dos cargas.", "Además, la explosión alcanza un 50 % más lejos."],
	WATER_PULSE: ["R moja a los enemigos durante 6 s.", "Además, ralentiza a los que ya estaban mojados."],
	GALE_CUT: ["La ráfaga llega un 50 % más lejos.", "Además, abarca el doble de ancho."],
	CRASH: ["El choque hace +14 de daño.", "Además, golpea a los que estén al lado."],
	INERTIA: ["El siguiente pesado empieza con media carga.", "También la da un pesado con carga completa que acierta."],
	WHIRL: ["Atrae a los enemigos de toda el área.", "Además, los atraídos quedan ralentizados."],
	TREMOR: ["Las grietas duran 5 s.", "Además, el suelo agrietado daña a quien lo pisa."],
	SPEAR_TIP: ["La punta hace +6 de daño.", "Además, ese golpe clava dos puntas."],
	PIERCE: ["La tercera estocada hace +3 de daño a los que haya detrás del primero.", "Además, atraviesan todas las estocadas."],
	LIVING_CHAIN: ["Cada remate seguido suma +3 de daño a tus ligeros, hasta +9.", "Además, cada tercer remate seguido hace el doble de daño."],
	WEAK_POINT: ["Con un enemigo marcado, el pesado cuesta la mitad de estamina.", "Además, si lo derrota, la marca pasa al enemigo más cercano."],
	DOUBLE_CUT: ["El segundo pesado no cuesta estamina.", "Además, si aciertan los dos, el aturdimiento dura el doble."],
	FENCER_STEP: ["El remate llega el doble de lejos.", "Además, atraviesas al enemigo y quedas a su espalda."],
	SHOT_CUTTER: ["También los destruyen los pesados, y cada proyectil cortado devuelve 10 de estamina.", "Además, el proyectil vuelve por donde vino."],
	DEEP_TIPS: ["Las puntas duran 10 s en vez de 6.", "Además, arrancar 6 o más a un enemigo lo aturde."],
	BALLAST: ["Cada punta lo frena un 8 %.", "Además, con 6 puntas no puede saltar, salvo élites y jefes."],
	HARVEST: ["Cada punta arrancada devuelve 5 de estamina.", "Además, arrancar 4 o más a la vez cura 1 de vida."],
	RETURN_EDGE: ["Las puntas que vuelven hacen el doble de daño.", "Además, dejan una punta clavada en cada enemigo que cruzan."],
	IRON_BODY: ["Cargando el pesado recibes un 50 % menos de daño.", "Además, cada golpe que recibes añade un tercio de carga."],
	AVALANCHE: ["El golpe de los caídos llega un 50 % más lejos.", "Además, los que mueren así también golpean."],
	BARK: ["+12 de vida máxima.", "Además, al bajar del 30 % de vida recibes la mitad de daño durante 4 s. Una vez por sala."],
	TOUGH_SKIN: ["Cada golpe que recibes te hace 2 de daño menos (mínimo 1).", "Además, el primer golpe que te hiere en cada sala hace la mitad."],
	FIRM_SIP: ["Además, bebes un 30 % más rápido.", "Además, mientras bebes recibes la mitad de daño."],
	SECOND_BEAT: ["Un golpe mortal te deja con un 25 % de la vida. Una vez por expedición.", "Además, se recarga cada tres pisos."],
}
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
	"Festín": [OPEN_WOUND, BLOODTHIRST],
	"Sangre hirviendo": [BLOOD_BLOW, BURNING_FURY],
	"Sin salida": [CORNERED, AT_EDGE],
	"Segunda piel": [RED_ARMOR, CORNERED],
	"Dominio": [PRESENCE, AT_EDGE],
	"Estruendo ardiente": [BOOM, BURNING_FURY],
	"Furia sin fin": [FRENZY, BLOODTHIRST],
	"Uno contra todos": [SURROUNDED, ROAR],
	"Todo o nada": [OUTBURST, FINAL_BLOW],
	"Ensañamiento": [NO_MERCY, BOOM],
	"Botín sangriento": [WAR_SPOILS, BITE],
	"Trago explosivo": [OVERFLOW, WAR_DRINK],
}

## Lo que hace cada sinergia: el popup junto a la carta que la completa.
const SYNERGY_TEXT := {
	"Onda de ascuas": "La onda de guardia quema a quien alcanza.",
	"Onda de marea": "La onda de guardia moja a quien alcanza.",
	"Onda helada": "La onda de guardia congela a los mojados.",
	"Onda de vendaval": "La onda de guardia empuja el doble.",
	"Escudo de vapor": "Parar el golpe de un enemigo mojado lo aturde.",
	"Viento de brasas": "El proyectil que desvías quema.",
	"Golpe tras la onda": "El golpe de escudo hace un 50 % más a los aturdidos.",
	"Brasas del duelo": "La quemadura del marcado hace daño el doble de rápido.",
	"Devolución ardiente": "El proyectil que devuelves quema.",
	"Parada contra el muro": "El atacante que apartas al parar puede chocar, con el daño de Choque.",
	"Parada a la punta": "La réplica del parry cuenta como golpe de punta.",
	"Festín": "Derrotar a alguien recupera de golpe toda la vida pendiente.",
	"Sangre hirviendo": "El Golpe de sangre además quema.",
	"Sin salida": "Por debajo del 30 % de vida, Al límite actúa desde 60 de ira.",
	"Segunda piel": "Por debajo del 30 % de vida, el escudo absorbe el doble.",
	"Dominio": "Con la barra llena, Presencia llega el doble de lejos.",
	"Estruendo ardiente": "Estruendo quema a quien aturde.",
	"Furia sin fin": "Cada golpe extra de Espacio devuelve 10 de estamina.",
	"Uno contra todos": "El Rugido hace +4 de daño por cada alcanzado.",
	"Todo o nada": "El último golpe de Espacio pega entero aunque no llenaras la barra.",
	"Ensañamiento": "El aturdimiento de Estruendo dura el doble.",
	"Botín sangriento": "Cada ascua cura 1, hasta 8 por sala.",
	"Trago explosivo": "Terminar de beber lanza el pulso de Desbordamiento.",
}

## Lo que pone el arma también combina: cuenta como una pieza más.
const ARMA := "arma:"
const ARMA_NAMES := {"arma:fire": "el Fuego del arma", "arma:water": "el Agua del arma", "arma:wind": "el Viento del arma"}
const WIND_SOURCES := [GALE_CUT, "arma:wind"]
const BURN_SOURCES := [EMBER_HEAVY, GUARD_EMBERS, BURNING_FURY, "arma:fire"]
const SOAK_SOURCES := [WATER_PULSE, TIDE_WALL, TIDE_PARRY, "arma:water"]
## Combinaciones de elementos sin nombre propio: [elemento, un lado, el otro, qué hace].
const REACTIONS := [
	["Rayo", WIND_SOURCES, BURN_SOURCES, "El corte de vendaval sobre quien arde descarga un rayo que salta entre mojados."],
	["Hielo", WIND_SOURCES, SOAK_SOURCES, "El corte de vendaval congela a los mojados."],
	["Fuego", [OVERFLOW], [BURNING_FURY, EMBER_PULSE, "arma:fire"], "El pulso de Desbordamiento quema."],
	["Agua", [OVERFLOW], [WATER_PULSE, "arma:water"], "El pulso de Desbordamiento moja."],
	["Rayo", [OVERFLOW], WIND_SOURCES, "El pulso de Desbordamiento descarga un rayo sobre quien ya arde o está mojado."],
	["Fuego", [EMBER_PULSE], BURN_SOURCES, "Pulso de ascuas aviva con R a quien ya arde."],
	["Fuego", [EMBER_SPREAD], BURN_SOURCES, "Brasa viajera hace que esa quemadura estalle más lejos y se contagie."],
	["Hielo", [FROST_SHIELD], SOAK_SOURCES, "Escudo escarchado frena a quien paras estando mojado."],
	["Hielo", [FROST_PARRY], SOAK_SOURCES, "Parry gélido congela a quien ya está mojado."],
	["Rayo", [STORM_RIPOSTE], SOAK_SOURCES, "La réplica descarga un rayo si paraste a alguien mojado."],
	["Estela de brasas", [RIPOSTE_WAKE], BURN_SOURCES, "Con el rango 3, la estela quema."],
	["Estela de agua", [RIPOSTE_WAKE], SOAK_SOURCES, "Con el rango 3, la estela moja."],
]

## Texto del popup: todo lo que `id` combina con lo que llevas, con qué y qué hace; "" si nada.
static func synergy_popup(held: Array, id: String) -> String:
	var lines: PackedStringArray = []
	for nombre: String in SYNERGIES:
		var par: Array = SYNERGIES[nombre]
		if not par.has(id):
			continue
		var other: String = par[1] if par[0] == id else par[0]
		if _holds(held, other):
			lines.append("◆ %s (con %s)\n%s" % [nombre, display_name(other) if held.has(other) else ARMA_NAMES["arma:wind"], SYNERGY_TEXT[nombre]])
	for reaction: Array in REACTIONS:
		for side in 2:
			if not reaction[1 + side].has(id):
				continue
			var partners: Array = reaction[2 - side].filter(func(other: String) -> bool: return held.has(other))
			if not partners.is_empty():
				lines.append("◆ %s (con %s)\n%s" % [reaction[0], " y ".join(partners.map(display_name)), reaction[3]])
	return "\n\n".join(lines)

static func _holds(held: Array, id: String) -> bool:
	return held.has(id) or (id == GALE_CUT and held.has("arma:wind"))

static func synergy_completed(choices: Array, choice: String) -> String:
	var nombres: PackedStringArray = []
	for nombre in SYNERGIES:
		var par: Array = SYNERGIES[nombre]
		if par.has(choice) and _holds(choices, par[0]) and _holds(choices, par[1]):
			nombres.append(nombre)
	return ", ".join(nombres)

## Sinergias que se pierden al dejar `id`.
static func synergies_with(choices: Array, id: String) -> Array:
	return SYNERGIES.keys().filter(func(nombre: String) -> bool:
		return SYNERGIES[nombre].has(id) and SYNERGIES[nombre].all(func(pieza: String) -> bool: return _holds(choices, pieza)))

static func display_name(id: String) -> String:
	for nombres in [ARMA_NAMES, NAMES, LEVEL_NAMES, COUNTER_NAMES, GUARDIAN_NAMES, BERSERKER_NAMES, DEFENSE_NAMES]:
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
		EMBER_SPREAD: return "La explosión de quemadura llega más lejos, prende a los cercanos y renueva a los que ya arden."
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
		RED_ARMOR: return "Al acabar Espacio, un escudo absorbe 4 de daño durante 5 s."
		WAR_DRINK: return "Terminar de beber da 30 de ira."
		CHAIN: return "Cada cuarto golpe seguido sin recibir daño da 10 de ira extra."
		BOOM: return "Al lanzar Espacio, un estallido aturde a los enemigos cercanos."
		ROAR: return "El pulso es un rugido: con 30 de ira o más, gasta 20 y hace 10 de daño."
		PRESENCE: return "Con 50 de ira o más, los enemigos cercanos tardan un 25 % más en atacar."
		REPRISAL: return "Con 50 de ira o más, al recibir un golpe empujas a los enemigos cercanos. Espera de 6 s."
		SURROUNDED: return "Cada enemigo cercano te hace recibir un 8 % menos de daño, hasta un 24 %."
		TERROR: return "Al derrotar a un enemigo, los comunes cercanos retroceden y no atacan durante 1 s."
		FINAL_BLOW: return "El último golpe de Espacio hace un 50 % más de daño."
		FRENZY: return "Si Espacio derrota a alguien, ganas un golpe extra."
		OUTBURST: return "Puedes usar Espacio desde 70 de ira, con menos daño según lo que falte."
		DODGE: return "Sin ira para Espacio, su tecla da un salto corto sin recibir daño. Cuesta 30 de estamina."
		SUNDER: return "El enemigo que golpeas con un pesado te hace un 25 % menos de daño durante 4 s."
		OVERFLOW: return "Al llenarse la ira sale un pulso que hace 10 de daño y lleva tus elementos. Espera de 8 s."
		RECKLESS: return "Haces un 20 % más de daño y recibes un 15 % más."
		NO_MERCY: return "+25 % de daño a los enemigos aturdidos."
		FACE_OFF: return "Con un solo enemigo cerca, +15 % de daño."
		WAR_SPOILS: return "Quien derrotas sin Espacio deja un ascua; al pisarla ganas 15 de ira."
		UNBRAKED: return "Con 50 de ira o más, atacar te frena la mitad."
		BITE: return "Con 50 de ira o más, cada tercer golpe que acierta te cura 1. Hasta 8 por sala."
		OPEN_WOUND: return "Tras recibir un golpe, durante 3 s cada golpe tuyo recupera 1 de vida, hasta un tercio del daño."
		CORNERED: return "Por debajo del 30 % de vida, la ira se llena un 50 % más rápido."
		BLOOD_BLOW: return "Con 50 de ira o más, el pesado que acierta gasta 20 y hace un 50 % más de daño."
		AT_EDGE: return "Con la barra de ira llena, los ligeros hacen +4."
		AFTERMATH: return "Al acabar Espacio recuperas toda la estamina."
		TIDE_PARRY: return "Tras un parry cuerpo a cuerpo, el atacante queda mojado."
		FROST_PARRY: return "Un parry a un enemigo mojado lo congela."
		RETURN_SHOT: return "Un parry a un proyectil se lo devuelve a quien lo lanzó."
		DUEL_MARK: return "El enemigo del parry recibe un 20 % más de daño de tus golpes durante 3 s."
		STAGGER: return "Tu parry aturde 0,5 s a los que están pegados al atacante."
		KEEN_EYE: return "La ventana del parry dura un 30 % más, pero cuesta 16 de estamina."
		REFLEX: return "Una vez por sala, un golpe que ibas a recibir se para solo."
		SECOND_INTENT: return "Si fallas un parry, puedes volver a intentarlo una vez sin espera."
		STORM_RIPOSTE: return "Si el atacante está mojado, la réplica descarga un rayo que salta entre mojados."
		DUELIST: return "+25 % a la réplica por cada parry sin recibir daño, hasta +75 %."
		SAP_STEAL: return "Cada parry acertado devuelve 6 de maná."
		FAN_RIPOSTE: return "La réplica corta en arco amplio y alcanza a todos."
		CLEAN_EXIT: return "Tras un parry, durante 1 s te mueves un 30 % más rápido y atraviesas a los enemigos."
		CHALLENGE: return "Tras un parry, durante 3 s los demás enemigos te hacen un 30 % menos de daño."
		ANTICIPATION: return "Cada parry reduce un 10 % el daño que te hace ese tipo de enemigo en la sala, hasta un 30 %."
		DEFLECTION: return "Al parar un golpe cuerpo a cuerpo, otro enemigo pegado al atacante recibe 10 de daño."
		RIPOSTE_WAKE: return "La réplica deja una estela 2 s en el suelo que hace 6 de daño a quien la cruza."
		CHARGED_PULSE: return "Cada parry carga tu próximo pulso, hasta 2 veces: cada carga le suma 8 de daño y alcance."
		TIMED_STRIKE: return "Un pesado que corta el ataque que un enemigo preparaba cuenta como parry."
		CRASH: return "Si un ligero del mazo estrella a un enemigo contra una roca u otro enemigo, los dos reciben +%d de daño y quedan aturdidos." % CRASH_DAMAGE
		INERTIA: return "Si aciertas el segundo ligero, el siguiente pesado empieza con un tercio de carga."
		WHIRL: return "El pesado con carga completa atrae hacia ti a los enemigos de la mitad exterior de su área."
		TREMOR: return "El pesado con carga completa agrieta el suelo %d s: frena a los enemigos, corta sus avisos y les pasa la runa del mazo." % int(TREMOR_DURATION)
		MACE_PARRY: return "Un parry con el mazo aparta al atacante como el segundo ligero."
		SPEAR_TIP: return "La estocada que acierta con el último tercio de la lanza hace +%d de daño." % SPEAR_TIP_DAMAGE
		PIERCE: return "La tercera estocada atraviesa: alcanza a todos los enemigos de su línea, no solo al primero."
		SPEAR_PARRY: return "Un parry con la lanza aleja al atacante hasta la punta."
		LIVING_CHAIN: return "Tras acertar el remate, el combo sigue desde el segundo ligero."
		WEAK_POINT: return "El remate marca al enemigo 4 s: tu próximo pesado le hace un 50 % más de daño."
		DOUBLE_CUT: return "El segundo pesado hace +10 de daño a quien ya recibió el primero."
		FENCER_STEP: return "El remate te lleva hasta el enemigo al que apuntas."
		SHOT_CUTTER: return "Tus ligeros destruyen los proyectiles que tocan."
		DEEP_TIPS: return "Caben 9 puntas en cada enemigo en vez de 6."
		BALLAST: return "Cada punta clavada frena un 5 % al enemigo, hasta la mitad. A élites y jefes los frena la mitad."
		HARVEST: return "Cada punta que arrancas devuelve 3 de estamina."
		RETURN_EDGE: return "Las puntas arrancadas hieren a los enemigos que cruzan al volver a tu mano."
		IRON_BODY: return "Mientras cargas el pesado recibes un 30 % menos de daño."
		AVALANCHE: return "Quien muere por tu pesado golpea a los enemigos que tiene cerca, con la mitad de daño."
		BARK: return "+6 de vida máxima."
		TOUGH_SKIN: return "Cada golpe que recibes te hace 1 de daño menos (mínimo 1)."
		FIRM_SIP: return "Un golpe ya no te corta la poción."
		SECOND_BEAT: return "Un golpe mortal te deja con 1 de vida. Una vez por expedición."
		REMOTE_PULSE: return "Tras un parry cuerpo a cuerpo, el pulso sale del atacante en la dirección que apuntes."
	return ""
