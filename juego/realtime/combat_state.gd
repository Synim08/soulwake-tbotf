extends RefCounted
const Kits = preload("res://realtime/potion_kit.gd")
## Reglas de la prueba en tiempo real. El escenario resuelve impactos y persistencia.

const HEALTH_MAX := 38
const RETALIATION_PACT := "retaliation"
const PACT_HEALTH_RATIO := 0.80
const PACT_DAMAGE_MULTIPLIER := 1.30
const STAMINA_MAX := 100.0
const LIGHT_COST := 25.0
const HEAVY_COST := 50.0
const MANA_MAX := 100.0
const MANA_FLOOR := 30.0
const MANA_RECOVERY := 18.0
const PULSE_COST := 25.0
const POTION_MAX := 2
const HITS_PER_CHARGE := 4
const POTION_DRINK_TIME := 0.45 # La curación solo se aplica al terminar de beber.
const GUARD_BREAK_TIME := 1.2  # antes 0.62: con la estamina más rápida, quedarse sin ella al bloquear tiene que doler
const HURT_PROTECTION := 0.20
const SECOND_BEAT_PROTECTION := 1.0
const STAMINA_RECOVERY := 45.0  # antes 30: menos espera sin tocar el equilibrio entre ataques
const STAMINA_REST_RECOVERY := 90.0
const STAMINA_DELAY := 0.55
const BLOCK_DAMAGE_RATIO := 0.40
const BLOCK_STAMINA_RATIO := 0.60 # el bloqueo gasta un 40 % menos de lo que pide cada golpe

var hp: int = HEALTH_MAX
var bonus_hp := 0  # jefes vencidos y Corteza; estos cuatro los fija la arena según las mejoras y no se guardan
var steady_drink := false  # Trago firme: un golpe no corta la poción
var drink_duration := POTION_DRINK_TIME
var second_beat := 0  # Segundo latido: vida que deja un golpe mortal; 0, ninguna
var pact := ""
var pact_charged := false
var stamina: float = STAMINA_MAX
var mana: float = MANA_MAX
var potions: int = POTION_MAX
var potion_kit := Kits.CONCENTRATED
var charge: int = 0
var defeated: Array[int] = []
var status: String = "active"
var guard_break: float = 0.0
var shield := 0  # Coraza roja: absorbe daño; lo pone y lo quita la arena
var invulnerable: float = 0.0
var drink_time: float = 0.0
var message: String = ""

var _stamina_delay := 0.0

func spend_attack(heavy: bool, heavy_cost: float = HEAVY_COST, light_cost: float = LIGHT_COST) -> bool:
	if status != "active" or guard_break > 0.0 or is_drinking():
		return false
	var cost := heavy_cost if heavy else light_cost
	if stamina < cost:
		message = "Estamina insuficiente."
		return false
	_spend_stamina(cost)
	return true

func spend_parry(cost: float) -> bool:
	if not can_block() or stamina < cost:
		return false
	_spend_stamina(cost)
	return true

func tick(delta: float, guarding: bool = false, attacking: bool = false, resting: bool = false, stamina_multiplier: float = 1.0) -> void:
	if status != "active" or delta <= 0.0:
		return
	var recovery_time := maxf(0.0, delta - maxf(_stamina_delay, guard_break))
	_stamina_delay = maxf(0.0, _stamina_delay - delta)
	guard_break = maxf(0.0, guard_break - delta)
	invulnerable = maxf(0.0, invulnerable - delta)
	if is_drinking():
		drink_time = maxf(0.0, drink_time - delta)
		if drink_time <= 0.0:
			var heal_percent: int = Kits.KITS[potion_kit].heal_percent
			var healed := mini(roundi(max_hp() * heal_percent / 100.0), max_hp() - hp)
			hp += healed
			message = "Poción: recuperas %d PV." % healed
	if not guarding and not attacking:
		var recovery_rate := STAMINA_REST_RECOVERY if resting else STAMINA_RECOVERY
		stamina = minf(STAMINA_MAX, stamina + recovery_time * recovery_rate * stamina_multiplier)

func gain_mana(amount: float) -> void:
	mana = minf(MANA_MAX, mana + amount)

func recover_mana(delta: float) -> void:
	if status == "active" and mana < MANA_FLOOR:
		mana = minf(MANA_FLOOR, mana + delta * MANA_RECOVERY)

func spend_pulse(cost: float = PULSE_COST) -> bool:
	if mana < cost or status != "active" or guard_break > 0.0 or is_drinking():
		return false
	mana -= cost
	return true

func can_block() -> bool:
	return status == "active" and guard_break <= 0.0 and stamina > 0.0 and not is_drinking()

static func health_limit(active_pact: String = "", bonus: int = 0) -> int:
	return roundi((HEALTH_MAX + bonus) * PACT_HEALTH_RATIO) if active_pact == RETALIATION_PACT else HEALTH_MAX + bonus

func max_hp() -> int:
	return health_limit(pact, bonus_hp)

func accept_retaliation_pact() -> void:
	pact = RETALIATION_PACT
	hp = mini(hp, max_hp())

## `full`: el bloqueo del Guardián, que para todo el daño (también el del golpe que rompe la guardia).
func receive_hit(damage: int, block_cost: float, blocking: bool, full: bool = false) -> Dictionary:
	if status != "active" or invulnerable > 0.0 or damage <= 0:
		return {"damage": 0, "blocked": false, "broken": false, "ignored": true}

	var blocked := false
	var broken := false
	var incoming := damage
	if blocking and can_block():
		blocked = true
		incoming = 0 if full else maxi(1, int(ceil(damage * BLOCK_DAMAGE_RATIO)))
		_spend_stamina(block_cost * BLOCK_STAMINA_RATIO)
		if stamina <= 0.0:
			broken = true
			guard_break = GUARD_BREAK_TIME

	var absorbed := mini(shield, incoming)
	shield -= absorbed
	incoming -= absorbed
	var applied := mini(hp, incoming)
	hp -= applied
	if not blocked:
		invulnerable = HURT_PROTECTION
	var saved := hp == 0 and second_beat > 0
	if saved:
		hp = second_beat
		second_beat = 0
		invulnerable = SECOND_BEAT_PROTECTION
	var interrupted := is_drinking() and applied > 0 and not steady_drink
	if interrupted:
		drink_time = 0.0
	if hp == 0:
		drink_time = 0.0
		status = "lost"
		message = "Has caído."
	elif saved:
		message = "Segundo latido: sigues en pie."
	elif broken:
		message = "¡Guardia rota!"
	elif blocked:
		message = "Golpe bloqueado."
		if pact == RETALIATION_PACT:
			pact_charged = true
			message = "Represalia lista: tu próximo pesado se potencia."
	elif interrupted:
		message = "Poción interrumpida."
	elif absorbed > 0 and applied == 0:
		message = "La coraza aguanta."
	else:
		message = "Recibes %d de daño." % applied
	return {"damage": applied, "blocked": blocked, "broken": broken, "ignored": false, "saved": saved}

func register_effective_attack() -> void:
	if status != "active" or potions >= potion_capacity():
		return
	charge += 1
	if charge >= HITS_PER_CHARGE:
		potions += 1
		charge = 0
		message = "Poción recuperada."

func prepare_kit(kit: String) -> void:
	potion_kit = kit
	potions = potion_capacity()
	charge = 0

func potion_capacity() -> int:
	return Kits.KITS[potion_kit].charges

func is_drinking() -> bool:
	return drink_time > 0.0

func drink() -> bool:
	# Inicia la animación; el tick completa la curación tras 0,45 segundos.
	if status != "active" or is_drinking():
		return false
	if potions <= 0:
		message = "Acierta golpes para recuperar la poción."
		return false
	if hp >= max_hp():
		message = "Ya tienes toda la vida."
		return false
	drink_time = drink_duration
	potions -= 1
	message = "Bebiendo poción..."
	return true

func mark_defeated(index: int, total: int, finish: bool = true) -> void:
	if status != "active" or index < 0 or index >= total or defeated.has(index):
		return
	defeated.append(index)
	if finish and defeated.size() == total:
		status = "won"
		message = "Claro despejado."

func snapshot() -> Dictionary:
	var data := {
		"hp": hp,
		"stamina": stamina,
		"mana": mana,
		"potions": potions,
		"potion_kit": potion_kit,
		"charge": charge,
		"defeated": defeated.duplicate(),
		"status": status,
	}
	if not pact.is_empty():
		data["pact"] = pact
		data["pact_charged"] = pact_charged
	return data

func restore(data: Dictionary, enemy_total: int, allow_cleared_active: bool = false, bonus: int = 0) -> bool:
	if enemy_total <= 0:
		return false
	var saved_pact: Variant = data.get("pact", "")
	var saved_pact_charge: Variant = data.get("pact_charged", false)
	if saved_pact not in ["", RETALIATION_PACT] or not saved_pact_charge is bool or (saved_pact_charge and saved_pact == ""):
		return false
	if not _whole_in_range(data.get("hp"), 0, health_limit(saved_pact, bonus)):
		return false
	var saved_stamina: Variant = data.get("stamina")
	if not _number_in_range(saved_stamina, 0.0, STAMINA_MAX):
		return false
	var saved_mana: Variant = data.get("mana", MANA_MAX)
	if not _number_in_range(saved_mana, 0.0, MANA_MAX):
		return false
	var saved_kit: Variant = data.get("potion_kit", Kits.CONCENTRATED)
	if not saved_kit is String or not Kits.KITS.has(saved_kit):
		return false
	var capacity: int = Kits.KITS[saved_kit].charges
	if not _whole_in_range(data.get("potions"), 0, capacity):
		return false
	if not _whole_in_range(data.get("charge"), 0, HITS_PER_CHARGE - 1):
		return false
	if data.potions == capacity and data.charge > 0:
		return false
	var saved_status: Variant = data.get("status")
	if not saved_status is String or not saved_status in ["active", "won", "lost"]:
		return false
	var saved_defeated: Variant = data.get("defeated")
	if not saved_defeated is Array or saved_defeated.size() > enemy_total:
		return false
	var normalized_defeated: Array[int] = []
	for id in saved_defeated:
		if not _whole_in_range(id, 0, enemy_total - 1) or normalized_defeated.has(int(id)):
			return false
		normalized_defeated.append(int(id))
	if (saved_status == "lost") != (data.hp == 0):
		return false
	var cleared := normalized_defeated.size() == enemy_total
	if (saved_status == "won") != cleared and not (allow_cleared_active and cleared and saved_status == "active"):
		return false

	hp = int(data.hp)
	bonus_hp = bonus
	pact = saved_pact
	pact_charged = saved_pact_charge
	stamina = float(saved_stamina)
	mana = float(saved_mana)
	potions = int(data.potions)
	potion_kit = saved_kit
	charge = int(data.charge)
	defeated = normalized_defeated
	status = saved_status
	guard_break = 0.0
	invulnerable = 0.0
	drink_time = 0.0
	_stamina_delay = STAMINA_DELAY
	message = ""
	return true

func hud_data(enemy_total: int, player_mode: String) -> Dictionary:
	return {
		"hp": hp,
		"max_hp": max_hp(),
		"stamina": stamina,
		"max_stamina": STAMINA_MAX,
		"mana": mana,
		"max_mana": MANA_MAX,
		"potions": potions,
		"max_potions": potion_capacity(),
		"charge": charge,
		"hits_per_charge": HITS_PER_CHARGE,
		"enemies_alive": maxi(0, enemy_total - defeated.size()),
		"enemy_total": enemy_total,
		"status": status,
		"message": message,
		"player_mode": player_mode,
	}

func _spend_stamina(cost: float) -> void:
	stamina = maxf(0.0, stamina - cost)
	_stamina_delay = STAMINA_DELAY

static func _number_in_range(value: Variant, low: float, high: float) -> bool:
	if not (value is int or value is float):
		return false
	var number := float(value)
	return number >= low and number <= high

static func _whole_in_range(value: Variant, low: int, high: int) -> bool:
	return _number_in_range(value, low, high) and floorf(float(value)) == float(value)
