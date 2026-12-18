extends RefCounted
## Huecos, rangos y pisos de las mejoras. Lo usan las expediciones del Guardián y el bosque de prueba, que no guarda partida.
## Diseño: docs/superpowers/specs/2026-12-13-mejoras-huecos-rangos-design.md

const Upgrade = preload("res://realtime/run_upgrade.gd")
const MAX_RANK := 3
const MAX_FLOOR := 10
const START_SLOTS := 4
const MAX_SLOTS := 8
const CARDS := 3
const START_REROLLS := 2
const BOSS_HEALTH := 3
const BARK_HEALTH := [0, 6, 12, 12]
const BEAT_HEALTH := 0.25
const BEAT_FLOORS := 3
# Experiencia de los niveles de cada piso; el último nivel lo da siempre el jefe.
const THRESHOLDS := [[5, 10, 15], [7, 14], [9]]
# Las Laderas, el piso 2 de la campaña, solo tienen tres o cuatro enemigos antes del Carnero.
const SLOPE_THRESHOLDS := [1, 3]
# Solo de los pisos de prueba: lo que suben los enemigos por piso.
const TEST_HEALTH := 0.20
const TEST_DAMAGE := 0.08
const TEST_GUARD := 0.04


## Empieza en `floor_number` con los niveles de los pisos anteriores por elegir.
static func fresh(version: int, floor_number: int) -> Dictionary:
	return {"v": version, "xp": 0, "choices": [], "drops": [], "ranks": {}, "floor": floor_number, "level": 0,
		"earned": levels_before(floor_number), "rerolls": START_REROLLS + floor_number - 1, "seen": [], "beat_floor": 0, "altar_floor": 0}


static func thresholds(floor_number: int) -> Array:
	return THRESHOLDS[mini(floor_number, THRESHOLDS.size()) - 1]


## Los del piso en que se está: el bosque de prueba (`test`) repite el Sendero y reparte más experiencia que las Laderas.
static func floor_thresholds(progress: Dictionary) -> Array:
	return SLOPE_THRESHOLDS if int(progress.floor) == 2 and not progress.has("test") else thresholds(progress.floor)


static func levels_before(floor_number: int) -> int:
	var total := 0
	for previous in range(1, floor_number):
		total += thresholds(previous).size() + 1
	return total


static func slots(floor_number: int) -> int:
	return mini(MAX_SLOTS, START_SLOTS + (floor_number - 1) / 2)


static func next_threshold(progress: Dictionary) -> int:
	for threshold: int in floor_thresholds(progress):
		if int(progress.xp) < threshold:
			return threshold
	return 0


static func collect(progress: Dictionary, previous_xp: int) -> void:
	for threshold: int in floor_thresholds(progress):
		if previous_xp < threshold and int(progress.xp) >= threshold:
			progress.earned += 1


## Tras el jefe: cada piso da siempre sus niveles, aunque quedaran cristales sin recoger.
static func next_floor(progress: Dictionary) -> Dictionary:
	var next := progress.duplicate(true)
	next.floor += 1
	next.earned = levels_before(next.floor)
	next.rerolls += 1
	next.merge({"xp": 0, "drops": [], "seen": []}, true)
	return next


## Con un hueco libre, tres nuevas al azar; con los huecos llenos, subidas de rango.
## `pools` son los grupos (especialización, arma y generales) sin las que ya se llevan.
static func offer(seed_value: int, progress: Dictionary, pools: Array) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, progress.floor, progress.level, progress.seen.size()])
	if progress.choices.size() >= slots(progress.floor):
		return _draw(rng, progress.choices.filter(func(id: String) -> bool: return int(progress.ranks[id]) < MAX_RANK), CARDS, progress.seen)
	var shuffled := pools.map(func(pool: Array) -> Array: return _draw(rng, pool, pool.size(), []))
	var seen: Array = progress.seen
	var cards := _mix(rng, shuffled.map(func(pool: Array) -> Array: return pool.filter(func(id: String) -> bool: return not seen.has(id))), CARDS)
	return cards + _mix(rng, shuffled.map(func(pool: Array) -> Array: return pool.filter(func(id: String) -> bool: return seen.has(id))), CARDS - cards.size())


## Cada carta sortea su grupo, todos con la misma probabilidad: así un grupo con muchas mejoras no tapa a los demás,
## y pueden salir tres del mismo. Dentro del grupo respeta el orden.
static func _mix(rng: RandomNumberGenerator, pools: Array, count: int) -> Array:
	var cards := []
	var left := pools.map(func(pool: Array) -> Array: return pool.duplicate())
	while cards.size() < count:
		left = left.filter(func(pool: Array) -> bool: return not pool.is_empty())
		if left.is_empty():
			break
		cards.append(left[rng.randi_range(0, left.size() - 1)].pop_front())
	return cards


## Primero las que aún no se han visto en este nivel; las vistas solo si no quedan otras.
static func _draw(rng: RandomNumberGenerator, pool: Array, count: int, seen: Array) -> Array:
	var order := pool.duplicate()
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swapped: String = order[i]
		order[i] = order[j]
		order[j] = swapped
	var unseen := order.filter(func(id: String) -> bool: return not seen.has(id))
	return (unseen + order.filter(func(id: String) -> bool: return seen.has(id))).slice(0, count)


static func choose(progress: Dictionary, id: String) -> void:
	if not progress.choices.has(id):
		progress.choices.append(id)
	progress.ranks[id] = int(progress.ranks.get(id, 0)) + 1
	progress.level += 1
	progress.seen = []


static func reroll(progress: Dictionary, cards: Array) -> bool:
	if int(progress.rerolls) <= 0:
		return false
	progress.rerolls -= 1
	progress.seen.append_array(cards)
	return true


## Altar del olvido: en los pisos pares. El de la campaña está en el Mirador. `altar_floor` es el último piso en que se usó.
static func has_altar(progress: Dictionary) -> bool:
	return int(progress.floor) % 2 == 0 and int(progress.floor) < MAX_FLOOR


static func altar_ready(progress: Dictionary) -> bool:
	return has_altar(progress) and int(progress.altar_floor) != int(progress.floor)


## Tres al azar, como `offer`. El orden es fijo en cada piso: mirar varias mejoras antes de decidir no baraja las cartas.
static func altar_offer(seed_value: int, progress: Dictionary, pools: Array) -> Array:
	var order := func(a: String, b: String) -> bool: return hash([seed_value, progress.floor, a]) < hash([seed_value, progress.floor, b])
	for pool: Array in pools:
		pool.sort_custom(order)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, progress.floor, "altar"])
	return _mix(rng, pools, CARDS)


static func altar_rank(progress: Dictionary, forgotten: String) -> int:
	return maxi(1, int(progress.ranks[forgotten]) - 1)


static func swap(progress: Dictionary, forgotten: String, id: String) -> void:
	var rank := altar_rank(progress, forgotten)
	progress.choices[progress.choices.find(forgotten)] = id
	progress.ranks.erase(forgotten)
	progress.ranks[id] = rank
	progress.altar_floor = progress.floor


static func bonus_health(progress: Dictionary) -> int:
	return BOSS_HEALTH * (int(progress.floor) - 1) + int(BARK_HEALTH[int(progress.ranks.get(Upgrade.BARK, 0))])


## Vida con la que Segundo latido te deja en pie; 0 si no está listo.
static func second_beat(progress: Dictionary, max_hp: int) -> int:
	var rank := int(progress.ranks.get(Upgrade.SECOND_BEAT, 0))
	var used := int(progress.beat_floor)
	if rank == 0 or (used > 0 and (rank < MAX_RANK or int(progress.floor) - used < BEAT_FLOORS)):
		return 0
	return 1 if rank == 1 else roundi(max_hp * BEAT_HEALTH)
