extends Node2D

signal route_changed
signal heavy_hint_requested

const Combat = preload("res://realtime/combat_state.gd")
const Sonido = preload("res://realtime/sonido.gd")
const Store = preload("res://realtime/run_store.gd")
const Hud = preload("res://realtime/prototype_hud.gd")
const CompactHud = preload("res://hud/compact_hud.tscn")
const CaelanVisual = preload("res://realtime/caelan_sprite.gd")
const Upgrade = preload("res://realtime/run_upgrade.gd")
const Fork = preload("res://realtime/route_fork.gd")
const RouteLayout = preload("res://realtime/route_layout.gd")
const Zones = preload("res://realtime/route_zones.gd")
const ForestRoom = preload("res://realtime/forest_room.gd")
const BranchLayout = preload("res://realtime/branch_layout.gd")
const EntryLayout = preload("res://realtime/entry_layout.gd")
const SenderoEvents = preload("res://realtime/sendero_events.gd")
const RunProgress = preload("res://realtime/run_progress.gd")
const Forge = preload("res://realtime/forge.gd")
const Vista3D = preload("res://realtime/vista_3d.gd")
const WET_DURATION := 4.0
const ICE_FREEZE_DURATION := 1.0
const ICE_SLOW_DURATION := 2.0
const ICE_SLOW_MULTIPLIER := 0.55
const ICE_REAPPLY_DELAY := 3.0
const ICE_SHATTER_DAMAGE_MULTIPLIER := 1.30
const WET_RESISTANCE_REDUCTION := 10
const FOREST_SPITTER_FIRE_RESISTANCE := 30
const ELEMENT_FIRE := &"fire"
const ELEMENT_LIGHTNING := &"lightning"
const FIRE_STACK_LIMIT := 3
const BURN_DURATION := 3.0
const BURN_BLAST_COOLDOWN := 2.0
const BURN_TICK := 0.65
const FIRE_DURATION := 3.2
const FIRE_SPREAD_DELAY := 0.55
const GRASS_RADIUS := 22.0
const WATER_RADIUS := 32.0
const SPLASH_RADIUS := 78.0
const SPLASH_DURATION := 0.35
const KIND_JUMPER := &"jumper"
const KIND_SPITTER := &"spitter"
const KIND_WEAVER := &"weaver"
const KIND_SENTINEL := &"sentinel"
const KIND_WATCH := &"watch"
const KIND_RAM := &"ram"
const KIND_GUARDIAN := &"guardian"
# Roles de encuentro: daño identifica a los atacantes principales.
const ENEMY_ROLES := {
	&"jumper": [&"damage"],
	&"spitter": [&"damage", &"ranged"],
	&"beetle": [&"damage", &"tank", &"support"],
	&"heron": [&"damage"],
	&"weaver": [&"support", &"ranged", &"terrain"],
	&"sap_bud": [&"support"],
	&"sentinel": [&"damage", &"tank"],
	&"watch": [&"damage", &"ranged"],
	&"ram": [&"damage", &"tank"],
	&"guardian": [&"damage", &"tank"],
}
const FORMATION_RETREAT_DISTANCE := 54.0
const FORMATION_RETREAT_SPEED := 84.0
const FORMATION_RETREAT_TRIGGER := 0.23
const FORMATION_RETREAT_COOLDOWN := 3.2
const BEETLE_PLATE_RADIUS := 25.0
const BEETLE_HEADBUTT_RANGE := 73.0
const HERON_POKE_RANGE := 145.0
const HERON_POKE_RADIUS := 10.0
const HERON_STRIKE_TIME := 0.16
const WEAVER_MIN_DISTANCE := 170.0
const WEAVER_PREFERRED_DISTANCE := 210.0
const WEAVER_MAX_DISTANCE := 270.0
const MAX_WEAVER_THREADS := 3
const WEAVER_THREAD_TRIP := 0.50
const WEAVER_TUG_RANGE := 102.0
const SAP_PULSE_RADIUS := 175.0
const SAP_PULSE_FIRST_DELAY := 1.0
const SAP_PULSE_INTERVAL := 4.0
const SAP_PULSE_HEAL := 0.20
const SAP_HASTE_SPEED := 1.30
const SAP_HASTE_DURATION := 2.5
const SAP_PULSE_FLASH := 0.45
const SAP_BUD_RADIUS := 12.0
const DETECTION_RANGE_MULTIPLIER := 1.20
const SAP_BUD_ALERT_RANGE := 145.0 * DETECTION_RANGE_MULTIPLIER
const SAP_BUD_SPEED := 170.0
const SAP_BUD_FLEE_DURATION := 1.65
const SAP_BUD_REST_DURATION := 1.45
const FRIENDLY_SPIT_STUN := 0.46
const GALE_REACH := 124.0
const LIGHTNING_JUMP_REACH := 88.0
const LIGHTNING_TARGET_LIMIT := 4
const ELEMENT_FLASH_TIME := 0.24
const FIRE_BLAST_RADIUS := 64.0
const PARRY_WINDOW := 0.220
const PARRY_RECOVERY := 0.30
const PARRY_FEEDBACK_DURATION := 0.55
const PARRY_COST := 12.0
const PARRY_STUN_MULTIPLIER := 1.40
const PARRY_STUN := 0.60 * PARRY_STUN_MULTIPLIER
const PARRY_BOSS_STUN := 0.38 * PARRY_STUN_MULTIPLIER
const PARRY_FOLLOWUP := 0.85
const PARRY_STEP_DISTANCE := 34.0
const RIPOSTE_ADVANCE_DISTANCE := 70.5 # Amplía de 115 a 149,5 la distancia inicial de réplica.
const RIPOSTE_AIM_THRESHOLD := 0.57 # Aproximadamente 55 grados a cada lado.
const RIPOSTE_STOP_DISTANCE := 52.0
const ForestArt = preload("res://realtime/forest_room_art.gd")
const STONE_GUARD = preload("res://realtime/assets/centinela/guardia.png")
const STONE_LIFT = preload("res://realtime/assets/centinela/aviso.png")
const STONE_IMPACT = preload("res://realtime/assets/centinela/impacto.png")
const STONE_OPEN = preload("res://realtime/assets/centinela/flanco.png")
const FONT = preload("res://hud/assets/fonts/AtkinsonHyperlegible-Bold.ttf")
# Rediseño 0.1.20: variante A (aventurero clásico), adaptado a la arena.
# Sprites editados en resolución nativa: 36 x 54, paleta limitada y contorno
# definido. Se conserva un pequeño bolso de viaje; fuente gráfica provisional
# para futuras animaciones completas. La versión anterior queda respaldada.
const CAELAN_FRONT = preload("res://realtime/assets/caelan_front.png")
const CAELAN_SIDE_LEFT = preload("res://realtime/assets/caelan_side.png")
const CAELAN_SIDE_RIGHT = preload("res://realtime/assets/caelan_side_right.png")
const CAELAN_BACK = preload("res://realtime/assets/caelan_back.png")
# 0.1.21: «Explorador ligero». Hojas de fotogramas nativos, sin cortes
# por celdas durante reposo/carrera. 4 idle + 8 carrera × 4 orientaciones.
const CAELAN_IDLE_FRONT = preload("res://realtime/assets/caelan_animations/front_idle.png")
const CAELAN_IDLE_BACK = preload("res://realtime/assets/caelan_animations/back_idle.png")
const CAELAN_IDLE_LEFT = preload("res://realtime/assets/caelan_animations/left_idle.png")
const CAELAN_IDLE_RIGHT = preload("res://realtime/assets/caelan_animations/right_idle.png")
const CAELAN_RUN_FRONT = preload("res://realtime/assets/caelan_animations/front_run.png")
const CAELAN_RUN_BACK = preload("res://realtime/assets/caelan_animations/back_run.png")
const CAELAN_RUN_LEFT = preload("res://realtime/assets/caelan_animations/left_run.png")
const CAELAN_RUN_RIGHT = preload("res://realtime/assets/caelan_animations/right_run.png")
const CAELAN_IDLE_FRAMES := 4
const CAELAN_RUN_FRAMES := 8
# 0.1.23.1: la fuente idle/base es 36x54 y la de carrera normalizada es 40x54.
# Ambas usan una altura visual de 72, con pies anclados a player.y + 5.
# El cuadro de carrera permite zancadas y capa sin recortarlas.
const CAELAN_SPRITE_HEIGHT := 72.0
const CAELAN_GRID_COLUMNS := 12
const CAELAN_GRID_ROWS := 18
const CAELAN_WEAPON_Y := -24.0 # empuñadura a la altura de los brazos ampliados
const CAELAN_POTION_Y_SHIFT := -10.0 # acompaña la nueva altura de la cabeza
const FIELD := Rect2(54, 85, 1044, 486)
const ENTRANCE := Vector2(120, 390)
const TRUNK := Rect2(488, 300, 152, 38)
const ENEMIES := [
	{"position": Vector2(700, 248), "hp": 48, "damage": 8, "guard_cost": 35.0, "color": Color("85a56c")},
	{"position": Vector2(850, 417), "hp": 58, "damage": 12, "guard_cost": 55.0, "color": Color("81a8a1")},
]
const ENCOUNTER_SPAWNS := [Vector2(330, 420), Vector2(440, 500), Vector2(800, 215), Vector2(895, 322)]
const EXIT_POINT := Vector2(1052, 191)
const EXTRACTION_POINT := Vector2(690, 425)
const RIVER_SIGN := Vector2(537, 216)
const EDGE_SIGN := Vector2(552, 476)
const SPRING_POINT := Vector2(642, 187)
const ALTAR_POINT := Vector2(300, 334)
const EDGE_ENCOUNTER := Vector2(740, 520)
const SIGN_RADIUS := 42.0
const EXIT_RADIUS := 52.0
const BOSS_INDEX := 3
const MIXED_JUMPER := 4
const MIXED_OVERLAP := 0.18
const BOSS_HP := 84
const BOSS_DASH_TELL := 0.48
const BOSS_DASH_TIME := 0.18
const BOSS_DASH_RANGE := 142.0
const BOSS_DASH_RADIUS := 25.0
const BOSS_DASH_DAMAGE := 9
const BOSS_DASH_GUARD_COST := 28.0
const BOSS_LEAP_TELL := 1.40
const BOSS_LEAP_LOCK := 0.42
const BOSS_LEAP_TIME := 0.27
const STONE_TELL := 0.72
const STONE_IMPACT_TIME := 0.12
const STONE_RECOVERY := 0.95
const STONE_STRIKE_RANGE := 96.0
const STONE_STRIKE_HALF_ANGLE := PI * 0.26
const STONE_ARMOR_RATIO := 0.50
const STONE_STRIKE_DAMAGE := 14
const STONE_GUARD_COST := 38.0
const LOOKOUT_DUST_TIME := 0.82
const LOOKOUT_ROCK_TIME := 0.18
const LOOKOUT_FALL_COOLDOWN := 2.0
const LOOKOUT_FALL_DAMAGE := 7
const WATCH_ESCAPE_SPEED := 286.0
const WATCH_ESCAPE_TIME := 0.72
const WATCH_SHOT_RANGE := 300.0
const WATCH_SHOT_TELL := 0.64
const WATCH_SHOT_RECOVER := 0.78
const RAM_TELL := 0.68
const RAM_RANGE := 325.0
const RAM_RADIUS := 28.0
const RAM_SPEED := 580.0
const RAM_STAGGER := 1.45
const RAM_DUST_TIME := 1.05
const RAM_FALL_RADIUS := 49.0
const SIGHT_RANGE := 225.0
const PURSUIT_SIGHT_RANGE := 320.0
const SIGHT_THRESHOLD := 0.5
const DETECTION_TIME := 0.30
const ALERT_RADIUS := ForestRoom.GROUP_ALERT_DISTANCE
const LEASH_RANGE := 360.0
const SEARCH_TIME := 1.10
const COMBAT_END_DELAY := 1.25
const MANA_REST_DELAY := 2.5
const ENEMY_HEAL_DELAY := 3.0
const ENEMY_HEAL_RATE := 4.0
const PULSE_DURATION := 0.26
const PULSE_REACH := 120.0
const SPIT_RANGE := 285.0
const SPIT_TELL := 0.55
const SPIT_RECOVERY := 0.56
const SLIME_SHORT_LEAP_RANGE := 84.0
const SLIME_SHORT_LEAP_TELL := 0.48
const SLIME_SHORT_LEAP_FLIGHT := 0.14
const SLIME_SHORT_LEAP_RADIUS := 33.0
const SLIME_SHORT_LEAP_RECOVERY := 0.55
const SLIME_LONG_LEAP_RECOVERY := 0.88
const SLIME_SPIT_STRAFE_DISTANCE := 54.0
const SLIME_SPIT_STRAFE_SPEED := 110.0
const WATCH_PROJECTILE_SPEED := 310.0
const SPIT_SPEED := 434.0
const SPIT_AIM_LOCK := 0.16
const SPIT_STRAIGHT_CONFIRM := 0.12
const SPIT_STRAIGHT_TOLERANCE := 20.0 # unidades/s: ≈5° de desvío a la velocidad de Caelan
const SPIT_MAX_STRAIGHT_LEAD := 128.0
const SPIT_RADIUS := ForestRoom.SHOT_RADIUS
const SPIT_LIFETIME := 1.05
const SPIT_DAMAGE := 7
const SPIT_GUARD_COST := 22.0
const PLAYER_RADIUS := 12.0
const ENEMY_RADIUS := 19.0
const PLAYER_SPEED := 242.4
const SLIME_JUMP_DURATION := 0.23 / 1.2
const INPUT_BUFFER := 0.20 # segundos que se recuerda un ataque pulsado antes de poder usarse
const COMBO_WINDOW := 0.18 # últimos 180 ms del primer ligero para preparar el segundo
const COMBO_SECOND_DURATION := 0.36 # segundo ligero con una recuperación algo mayor
const COMBO_SECOND_IMPACT := 0.11
const COMBO_SECOND_DAMAGE := 15
# Remate: tercer ligero, solo si los dos primeros acertaron. Estocada recta.
const FINISHER_DAMAGE := 18
const FINISHER_REACH := 76.0
const FINISHER_AIM_THRESHOLD := 0.80
const FINISHER_DURATION := 0.40
const FINISHER_IMPACT := 0.13
const FINISHER_PREPARATION := 0.06
const FINISHER_SWEEP_TIME := 0.12
# Segundo pesado: barrido de vuelta encadenado en la ventana final del primero.
const HEAVY_SECOND_DAMAGE := 22
const HEAVY_SECOND_COST_RATIO := 0.5
const HEAVY_COMBO_WINDOW := 0.20
const HEAVY_SECOND_DURATION := 0.60
const HEAVY_SECOND_IMPACT := 0.24
const HEAVY_SECOND_PREPARATION := 0.10
const HEAVY_SECOND_SWEEP_TIME := 0.18
# Animación ligera: opción 3 (apertura corta + barrido amplio) con el acabado
# técnico de la opción 4 (anticipación breve y recuperación controlada).
# Las fases cambian solo la animación; los momentos de impacto se conservan.
# Cada ligero tiene su propia zona de impacto. La estela deriva de estos valores:
# el primero abre con un corte realmente corto, el segundo barre un área mayor.
const LIGHT_FIRST_DAMAGE := 12
const LIGHT_FIRST_AIM_THRESHOLD := 0.78 # ≈ ±39°: cono compacto del primer ligero
const LIGHT_SECOND_AIM_THRESHOLD := 0.52 # ≈ ±59°: barrido amplio del segundo
const LIGHT_FIRST_REACH := 60.0 # alcance del filo; el radio del slime cuenta aparte
const LIGHT_SECOND_REACH := 68.0
const LIGHT_FIRST_SWEEP_RADIUS := LIGHT_FIRST_REACH - 4.0
const LIGHT_SECOND_SWEEP_RADIUS := LIGHT_SECOND_REACH - 1.0
const HEAVY_DAMAGE := 28 # antes 23: el combo ligero (12 + 15) ya superaba al pesado por estamina
const DRINK_INPUT_WINDOW := 0.12 # en los últimos 0,12 s de la bebida ya se recuerda un ataque
const LIGHT_FIRST_PREPARATION := 0.040
const LIGHT_SECOND_PREPARATION := 0.052
const LIGHT_FIRST_SWEEP_TIME := 0.112
const LIGHT_SECOND_SWEEP_TIME := 0.132
# Opción 2 corporal: impulso dibujado, NO desplazamiento del jugador.
# El segundo ligero adelanta un poco más el torso; los pies se quedan detrás
# parte del movimiento para sugerir apoyo e inercia sin mover las colisiones.
const LIGHT_FIRST_BODY_PUSH := 5.0
const LIGHT_SECOND_BODY_PUSH := 7.0
const LIGHT_BODY_BACKSWING := 1.8
const LIGHT_FOOT_LAG_FACTOR := 0.42
# Reposo · opción 2 «Cambio de peso»: solo se mueve el dibujo.
# Los pies quedan anclados y el movimiento alterna suavemente entre las piernas.
const IDLE_WEIGHT_CYCLE := 3.2 # segundos para completar izquierda-centro-derecha-centro
const IDLE_WEIGHT_SHIFT := 2.6 # desplazamiento horizontal máximo del torso en píxeles
const IDLE_BLEND_TIME := 0.24 # transición entre caminar y reposar, sin modificar físicas
# Carrera · opción 1 «Equilibrada»: zancadas simétricas, torso estable y
# pequeño vaivén de brazos/ropa. Sin sprint, aceleración ni cambios físicos.
const RUN_CYCLE_DISTANCE := 150.0 # px recorridos por ciclo (~0,62 s a la velocidad habitual)
const RUN_BLEND_TIME := 0.14 # tiempo para entrar/salir sin saltos de postura
const RUN_LEG_STRIDE := 3.1 # 1 píxel lógico aprox. en cada dirección
const RUN_ARM_SWING := 1.8
const RUN_BODY_BOB := 1.35
# Transiciones de locomoción · opción 3 «Ágil y reactiva».
# Respuesta inmediata a las teclas: SOLO se desplazan los píxeles del dibujo
# durante 0,12 s; no hay aceleración, frenada o retardo de control.
const MOTION_TRANSITION_TIME := 0.12
const MOTION_TURN_DOT := 0.75 # diferencias mayores a ~41° cuentan como giro
const MOTION_LEAN_START := 2.4
const MOTION_LEAN_STOP := 2.2
const MOTION_LEAN_TURN := 1.8
# Estelas temporales: cada segmento representa una posición anterior del filo.
# Historia = longitud de cola; fade = tiempo que persiste después del barrido.
const TRAIL_FIRST_HISTORY := 0.064
const TRAIL_SECOND_HISTORY := 0.088
const TRAIL_HEAVY_HISTORY := 0.155
const TRAIL_FIRST_FADE := 0.060
const TRAIL_SECOND_FADE := 0.092
const TRAIL_HEAVY_FADE := 0.155
const TRAIL_SEGMENTS := 12
# El golpe pesado conserva su duración (0,69 s) y contacto (0,32 s).
# Solo se anima la espada para que la estela acompañe un barrido real.
const HEAVY_PREPARATION := 0.225
const HEAVY_SWEEP_TIME := 0.185
const HEAVY_VISUAL_RADIUS := 90.0
# Beber poción · opción 2 «rápido desde el cinturón».
const DRINK_MOVE_MULTIPLIER := 0.32 # movimiento reducido mientras bebe
# 0.1.18: reacción mínima al daño (solo visual, no desplaza al jugador).
const HURT_VISUAL_DURATION := 0.10 # 100 ms, sin aturdimiento nuevo
const FALL_VISUAL_DURATION := 0.46
const GUARD_RAISE_TIME := 0.14
const HURT_TORSO_SHIFT := 1.8 # desplazamiento máximo del torso en píxeles
const HURT_HEAD_SHIFT := 1.05 # la cabeza se mueve menos que el torso
const HITSTOP_LIGHT := 0.045 # 45 ms: congela jugador, enemigos y acciones al conectar
const HITSTOP_HEAVY := 0.06 # 60 ms para el ataque pesado
const HITSTOP_CRASH := 0.10 # Choque: el golpe contra algo se nota más que el pesado
const CRASH_MARGIN := 14.0 # Choque: mira un poco más allá de donde llega el empujón
const CRASH_BOUNCE := 10.0 # Choque: el empujado rebota hacia atrás
const HIT_FLASH_DURATION := 0.10 # destello blanco, también visible tras el freno
const KNOCKBACK_LIGHT := 11.0
# Mazo (prueba): dos ligeros anchos que empujan, sin remate; cifras para ajustar jugando.
const MACE_LIGHT_FIRST_DAMAGE := 16
const MACE_LIGHT_SECOND_DAMAGE := 20
const MACE_LIGHT_AIM_THRESHOLD := 0.30 # ≈ ±72°
const MACE_LIGHT_REACH := 86.0
const MACE_PUSH_FIRST := 22.0
const MACE_PUSH_SECOND := 48.0
const MACE_LIGHT_FIRST_DURATION := 0.60  # 30 % más lentos que la primera prueba (0.42 y 0.48)
const MACE_LIGHT_FIRST_IMPACT := 0.24
const MACE_LIGHT_SECOND_DURATION := 0.69
const MACE_LIGHT_SECOND_IMPACT := 0.29
const MACE_STAMINA_RATIO := 1.35
const MACE_CHARGE_FULL := 0.8 # carga completa
const MACE_CHARGE_HOLD := 0.6 # lo que aguanta en alto antes de que el golpe salga solo
const MACE_SLAM_DAMAGE_MIN := 30
const MACE_SLAM_DAMAGE_MAX := 50
const MACE_SLAM_RADIUS_MIN := 70.0
const MACE_SLAM_RADIUS_MAX := 110.0  # antes 140: limpiaba la sala entera
const MACE_SLAM_EDGE_RATIO := 0.1  # baja en línea del centro (100 %) al borde (10 %); aturde igual
const MACE_SLAM_STUN_MIN := 0.6
const MACE_SLAM_STUN_MAX := 1.2
const MACE_CHARGE_PACE := 0.35
const MACE_GUARD_COST_RATIO := 1.6 # Guardián con mazo: parar cuesta más...
const MACE_STORED_PER_BLOCK := 1.0 / 3.0 # ...y cada golpe parado carga el pesado
const KNOCKBACK_HEAVY := 24.0
const HEAVY_IMPACT_TIME := 0.32
const HEAVY_HINT_DURATION := 5.0
const INTERRUPT_FLASH_DURATION := 0.28
const HEAVY_STUN := 0.6 # aturdimiento del slime al recibir un ataque pesado
const TELL_LOCK := 0.3 # el círculo de aviso se fija estos segundos antes del salto
const TELL_TRACK_SPEED := 190.0 # velocidad a la que el círculo sigue al jugador (menor que PLAYER_SPEED)
const LEAP_RANGE := 190.0 # distancia máxima del salto mientras el círculo sigue al jugador
const RECOVER_TIME := 0.72
const OVERLAP_WINDOW := 0.45 # un slime puede empezar su aviso cuando al aviso del otro le quedan estos segundos o menos (0 = turnos estrictos)

@export var exploration := false
var campaign_route := false
var layout_seed := -1
var forest_room: Dictionary = {}
var forest_crossing: Dictionary = {}
var sendero_rooms: Dictionary = {}
var branch_layout: Dictionary = {}
var entry_layout: Dictionary = {}
var sendero_events: Dictionary = {}
var run_progress: Dictionary = {}
var counter_style := false
var guardian_style := false  # Guardián: el bloqueo para todo el daño en 360°
var weapon := "sword"  # "sword" o "mace" (mazo · prueba)
var weapon_addons: Array = []  # añadidos de la herrería puestos en la espada (ids de Forge.ADDONS)
var guard_parries := 0  # golpes parados en el bloqueo actual (Onda de guardia)
var guard_wave_cooldown := 0.0
var shield_bash_time := 0.0  # Golpe de escudo: ventana para el ligero reforzado
var guard_wave: Dictionary = {}  # {position}; la vista lo marca con "vista" al pintarlo
var mace_wave: Dictionary = {}  # {position, radius}: la onda del pesado del mazo, igual que guard_wave
var tremor: Dictionary = {}  # Temblor: {position, radius, time, touched}; las grietas del pesado cargado
var whirl_trails: Array[Dictionary] = []  # Remolino: {from, to, time}, el arrastre de tinta
const WHIRL_TRAIL_TIME := 0.4
const GUARDIAN_PACE := 0.45
const GUARDIAN_FIRE_COST := 8.0
const GUARDIAN_PROJECTILE_COST_RATIO := 1.3  # parar proyectiles en 360° no puede salir gratis
var heavy_hint_seen := false
var heavy_hint_time := 0.0
var parry_time := 0.0
var parry_recovery := 0.0
var attack_has_embers := false
var fire_grass: Array[Vector2] = []
var fire_water := Vector2.INF
var splash_time := 0.0
var player_wet_time := 0.0
var formation_retreat_left := Vector2.ZERO
var formation_retreat_charge := 0.0
var formation_retreat_cooldown := 0.0
var weaver_threads: Array[Dictionary] = []
var web_trip_time := 0.0
var sap_bud := Vector2.INF
var sap_bud_flee_time := 0.0
var sap_bud_rest_time := 0.0
var last_player_velocity := Vector2.ZERO
var straight_heading := Vector2.ZERO # velocidad con la que empezó el tramo recto actual
var straight_motion_time := 0.0
var sap_escape_path := PackedVector2Array()
var sap_pulse_time := SAP_PULSE_FIRST_DELAY
var sap_pulse_origin := Vector2.ZERO
var sap_pulse_flash := 0.0
var sap_haste: Dictionary[int, float] = {}
var grass_fires: Dictionary = {}
var burns: Dictionary = {}
# Esencias de la expedición: caen solas según el estado en que muere cada enemigo y viajan en riesgo.
const ESSENCE_NAMES := {"fire": "fuego", "water": "agua", "wind": "viento"}
const ESSENCE_COLORS := {"fire": Color("ff9b58"), "water": Color("5bb8ec"), "wind": Color("d9cbb0")}
var essences := {"fire": 0, "water": 0, "wind": 0}
const GALE_ESSENCE_WINDOW := 1.5
var gale_marks: Dictionary = {}  # índice → segundos desde que lo alcanzó la ráfaga del vendaval que aún cuentan para soltar viento
var burn_blast_cooldowns: Dictionary = {}
var wet_enemies: Dictionary = {}
var chilled_enemies: Dictionary = {}
var fire_pulse := 0.0
var fire_blasts: Array[Dictionary] = []
var lightning_arcs: Array[Dictionary] = []
var gale_flash: Dictionary = {}
var parry_followup := 0.0
var parry_flash := 0.0
var parry_facing := Vector2.RIGHT
var parry_target: Dictionary = {}
var duel_marks: Dictionary = {}  # Marca de duelo: índice del enemigo -> segundos que le quedan
var second_light_connected := false
var remote_pulse_origin := Vector2.INF
var sendero_enemies: Array[Dictionary] = []
var paired_spitter_rooms: Array[String] = []
var spitter_enabled := false
var mixed_linde := false
var projectiles: Array[Dictionary] = []
var zone := ""
var route_variants := Vector2i.ZERO
var route_obstacles: Array[Rect2] = []
var enemy_paths := AStar2D.new()
var paths_dirty := true
var paths_trunk_broken := false
var route_outcome := ""
var save_error := ""
var checkpoint := ENTRANCE
var combat: Combat = Combat.new()
var store = Store.new()
var hud: Control  # menús y ventanas (pausa, mejoras, fuente, altar)
var compact_hud: Control  # la HUD del juego: ficha de Caelan, objetivo, estado y mochila
@onready var caelan_view: Node2D = $Caelan
var caelan_scene_active := false
var visual_movement := Vector2.ZERO
var visual_facing := Vector2.RIGHT
var guard_visual_time := 0.0
var guard_visual_distance := 0.0
var fall_visual_time := 0.0
var player := ENTRANCE
var aim := Vector2.RIGHT
var attack_direction := Vector2.RIGHT
var enemies: Array[Dictionary] = []
var next_attacker := 0
var boss_dash_next := true
var guarding := false
var attack_heavy := false
var attack_time := 0.0
var attack_impact := 0.0
var attack_duration := 0.0
var attack_riposte := false
var riposte_target := -1
var attack_resolved := false
var mace_charging := false
var mace_charge_time := 0.0 # segundos mantenidos, incluido el límite
var mace_charge_paid := 0.0 # estamina pagada al empezar, por si una pausa la cancela
var mace_stored_charge := 0.0 # 0-1: carga ganada bloqueando (Guardián); se pierde al cambiar de sala
var attack_charge := 0.0 # 0-1: con cuánta carga sale el pesado del mazo en curso
var light_combo_step := 0 # 0: sin combo, 1: primer ligero, 2: segundo ligero, 3: remate
var heavy_combo_step := 0 # 0: sin pesado, 1: primer pesado, 2: segundo pesado
var heavy_queued := false
var first_light_connected := false
var combo_queued := false # solo se permite encadenar una vez
var hitstop_remaining := 0.0
var ground_labels: Array[Dictionary] = []  # rótulos de suelo que la vista 3D escribe en pantalla
var impact_sparks: Array[Dictionary] = []
var pending_attack := ""
var pending_time := 0.0
var potion_buffer := 0.0
var run_upgrade := ""
var upgrade_offer: Array = Upgrade.LEGACY_OFFER
var upgrade_charged := false
var trial_enabled := false
var ascent_enabled := false
## El paso a las Laderas está cerrado mientras se termina el bosque (D35); las reglas siguen igual.
var ascent_gate_open := false
var ascent_practice := false
var lookout_seen := false
var lookout_collected := false
var lookout_shortcut_open := false
var lookout_niche_open := false
var lookout_mined := false
var lookout_watch := false
var ridge_ram := false
var lookout_fall_phase := ""
var lookout_fall_time := 0.0
var second_upgrade := ""
var second_upgrade_charged := false
var attack_has_echo := false
var branch := ""
var spring_choice := ""
var spring_open := false
var altar_open := false
var quiet_time := COMBAT_END_DELAY
var pulse_time := 0.0
var pulse_direction := Vector2.RIGHT
var trunk_broken := false
var grove_trunk_broken := false
var grove_cache_found := false
var paused := false
var pad_aim := false
var floating_text: Array[Dictionary] = []
var damage_numbers := true
var charge_numbers := false
var save_enabled := true
var save_pending := false
var save_timer := 0.0
var hud_timer := 0.0
var idle_elapsed := 0.0
var idle_blend := 0.0
var run_distance := 0.0
var run_blend := 0.0
var motion_was_moving := false
var motion_last_direction := Vector2.ZERO
var motion_event := "" # "start", "stop", "turn" o ""
var motion_event_elapsed := 0.0
var motion_from_direction := Vector2.ZERO
var motion_to_direction := Vector2.ZERO
var hurt_visual_time := 0.0
var hurt_visual_direction := Vector2.ZERO
var vista: Node3D # D34: la vista diorama representa estas reglas; no existe en --test-mode
var lienzo: CanvasItem # dónde se dibujan las marcas de suelo: lo fija vista_3d.gd antes de cada _draw_*

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if campaign_route:
		exploration = true
	save_enabled = not campaign_route and not exploration and not OS.get_cmdline_user_args().has("--test-mode")
	get_tree().auto_accept_quit = false
	_register_inputs()
	hud = Hud.new()
	add_child(hud)
	compact_hud = CompactHud.instantiate()
	add_child(compact_hud)
	move_child(compact_hud, hud.get_index())  # los menús quedan por encima
	# bajo un Node2D las anclas no siguen a la ventana: las dos interfaces toman su tamaño a mano
	var encajar := func():
		for interfaz: Control in [hud, compact_hud]:
			interfaz.set_anchors_preset(Control.PRESET_TOP_LEFT)
			interfaz.size = get_viewport_rect().size
	encajar.call()
	get_viewport().size_changed.connect(encajar)
	for panel in ["Hero", "Objective", "Status"]:  # un clic sobre la HUD no debe lanzar un ataque
		compact_hud.get_node(panel).mouse_filter = Control.MOUSE_FILTER_STOP
	compact_hud.potion_requested.connect(_queue_potion)
	compact_hud.menu_requested.connect(func():
		if combat.status == "active": _toggle_pause())
	hud.resume_requested.connect(_toggle_pause)
	hud.restart_requested.connect(restart)
	hud.upgrade_chosen.connect(choose_upgrade)
	hud.spring_chosen.connect(choose_spring)
	hud.pact_accepted.connect(accept_altar_pact)
	hud.altar_closed.connect(_close_altar)
	hud.show_damage_changed.connect(func(enabled: bool):
		damage_numbers = enabled
		if not enabled: floating_text.clear()
		_save())
	hud.show_charge_numbers_changed.connect(func(enabled: bool):
		charge_numbers = enabled
		_save())
	for saved in store.candidates() if save_enabled else []:
		if combat.restore(saved.combat, ENEMIES.size()):
			trunk_broken = saved.get("broken_trunk", false) == true
			damage_numbers = saved.get("damage_numbers", true) == true
			charge_numbers = saved.get("charge_numbers", false) == true
			if combat.status == "active":
				combat.message = "Has vuelto a la entrada. Los slimes vivos se recuperaron."
			break
	hud.set_preferences(damage_numbers, charge_numbers)
	_reset_positions()
	_sync()
	caelan_view.modulate.a = 0.0  # vista_3d.gd copia su fotograma; el nodo 2D no se ve
	if campaign_route and not OS.get_cmdline_user_args().has("--test-mode"):
		vista = Vista3D.new(self)
		add_child(vista)

func _reset_positions() -> void:
	route_variants = RouteLayout.variants(layout_seed) if _has_procedural_layout() else Vector2i.ZERO
	if mixed_linde:
		route_variants.y = RouteLayout.MIXED_LINDE
	_configure_zone()
	player = ENTRANCE
	checkpoint = ENTRANCE
	aim = Vector2.RIGHT
	enemies.clear()
	next_attacker = 0
	boss_dash_next = true
	var enemy_count := ENCOUNTER_SPAWNS.size() if exploration else ENEMIES.size()
	if mixed_linde:
		enemy_count += 1
	var trial_first := enemy_count
	if trial_enabled:
		enemy_count += Zones.TRIAL_SPAWNS.size()
	var slope_first := enemy_count
	if ascent_enabled:
		enemy_count += Zones.SLOPE_SPAWNS.size()
	var watch_index := enemy_count
	if lookout_watch:
		enemy_count += 1
	var ram_index := enemy_count
	if ridge_ram:
		enemy_count += 1
	var forest_first := enemy_count
	if not forest_room.is_empty():
		enemy_count += ForestRoom.HEALTH.size()
	var crossing_index := enemy_count
	if not forest_crossing.is_empty():
		enemy_count += ForestRoom.CROSSING_HEALTH.size()
	var expanded_first := enemy_count
	_setup_sendero_enemies()
	enemy_count += sendero_enemies.size()
	for index in enemy_count:
		var spec: Dictionary = ENEMIES[index % ENEMIES.size()]
		var position_at: Vector2 = spec.position
		var kind := KIND_JUMPER
		if index >= expanded_first:
			var added := sendero_enemies[index - expanded_first]
			position_at = added.position
			spec = ENEMIES[1 if added.spitter else 0].duplicate()
			spec.hp = added.hp
			if added.spitter:
				kind = KIND_SPITTER
			if added.get("weaver", false):
				spec.weaver = true
				kind = KIND_WEAVER
			if added.has("prototype"):
				spec.prototype = added.prototype
				spec.friendly_spit_stun_immune = added.get("friendly_spit_stun_immune", false)
				kind = added.prototype
		elif not forest_crossing.is_empty() and index == crossing_index:
			var spawn: Array = forest_crossing.spawns[0]
			position_at = Vector2(spawn[0], spawn[1])
			spec = ENEMIES[1].duplicate()
			spec.hp = ForestRoom.CROSSING_HEALTH[0]
			kind = KIND_SPITTER
		elif not forest_room.is_empty() and index >= forest_first:
			var forest_index := index - forest_first
			var spawn: Array = forest_room.spawns[forest_index]
			position_at = Vector2(spawn[0], spawn[1])
			spec = ENEMIES[forest_index].duplicate()
			spec.hp = ForestRoom.HEALTH[forest_index]
			if forest_index == 1:
				spec.elemental_resistances = {ELEMENT_FIRE: FOREST_SPITTER_FIRE_RESISTANCE}
				kind = KIND_SPITTER
		elif ridge_ram and index == ram_index:
			position_at = Zones.RAM_SPAWN
			spec = ENEMIES[1].duplicate()
			spec.hp = Zones.RAM_HP
			kind = KIND_RAM
		elif lookout_watch and index == watch_index:
			position_at = Zones.LOOKOUT_WATCH_SPAWN
			spec = ENEMIES[0].duplicate()
			spec.hp = Zones.LOOKOUT_WATCH_HP
			kind = KIND_WATCH
		elif ascent_enabled and index >= slope_first:
			var slope_index := index - slope_first
			position_at = Zones.SLOPE_SPAWNS[slope_index]
			spec = ENEMIES[slope_index].duplicate()
			spec.hp = Zones.SLOPE_HEALTH[slope_index]
			kind = [KIND_SPITTER, KIND_SENTINEL][slope_index]
		elif trial_enabled and index >= trial_first:
			var trial_index := index - trial_first
			position_at = Zones.TRIAL_SPAWNS[trial_index]
			spec = ENEMIES[trial_index].duplicate()
			spec.hp = Zones.TRIAL_HEALTH[trial_index]
			if trial_index == 0:
				kind = KIND_SPITTER
		elif index == MIXED_JUMPER:
			position_at = RouteLayout.MIXED_JUMPER_SPAWN
			if not branch_layout.is_empty():
				position_at = BranchLayout.edge_enemy(branch_layout.edge) + Vector2(-78, -90)
			spec = spec.duplicate()
			spec.hp = RouteLayout.MIXED_JUMPER_HP
		elif exploration:
			position_at = ENCOUNTER_SPAWNS[index]
			if not entry_layout.is_empty() and index < Fork.EDGE_ENEMY:
				position_at = EntryLayout.spawn(entry_layout, index)
		if campaign_route and index == Fork.EDGE_ENEMY:
			if not branch_layout.is_empty():
				position_at = BranchLayout.edge_enemy(branch_layout.edge)
			else:
				position_at = RouteLayout.edge_spawn(route_variants.y) if _has_procedural_layout() else EDGE_ENCOUNTER
				if not zone.is_empty():
					position_at += Zones.EDGE_OFFSET
		if campaign_route and index == BOSS_INDEX:
			spec = {
				"position": position_at, "hp": BOSS_HP, "damage": 18,
				"guard_cost": 64.0, "color": Color("aa7852"),
			}
			kind = KIND_GUARDIAN
		if index == Fork.EDGE_ENEMY and spitter_enabled and not _linde_is_narrow():
			kind = KIND_SPITTER
		enemies.append({
			"kind": kind, "position": position_at, "home": position_at, "hp": spec.hp, "spec": spec,
			"phase": "idle", "time": 0.0, "duration": 0.0, "from": position_at,
			"target": position_at, "alert": false, "hit_flash": 0.0,
			"detection": 0.0, "search": 0.0, "last_seen": position_at, "rest": 0.0, "healing": 0.0,
			"facing": Vector2.LEFT,
		})
	_place_second_spitter()
	guarding = false
	attack_heavy = false
	attack_time = 0.0
	attack_duration = 0.0
	attack_impact = 0.0
	attack_resolved = false
	light_combo_step = 0
	heavy_combo_step = 0
	heavy_queued = false
	combo_queued = false
	hitstop_remaining = 0.0
	impact_sparks.clear()
	projectiles.clear()
	pending_attack = ""
	pending_time = 0.0
	potion_buffer = 0.0
	run_upgrade = ""
	lookout_seen = false
	lookout_collected = false
	lookout_shortcut_open = false
	lookout_niche_open = false
	lookout_mined = false
	lookout_fall_phase = ""
	lookout_fall_time = 0.0
	upgrade_charged = false
	second_upgrade = ""
	second_upgrade_charged = false
	attack_has_echo = false
	branch = ""
	spring_choice = ""
	spring_open = false
	altar_open = false
	quiet_time = COMBAT_END_DELAY
	pulse_time = 0.0
	_clear_parry()
	floating_text.clear()
	idle_elapsed = 0.0
	idle_blend = 0.0
	run_distance = 0.0
	run_blend = 0.0
	motion_was_moving = false
	motion_last_direction = Vector2.ZERO
	motion_event = ""
	motion_event_elapsed = 0.0
	motion_from_direction = Vector2.ZERO
	motion_to_direction = Vector2.ZERO
	hurt_visual_time = 0.0
	hurt_visual_direction = Vector2.ZERO
	visual_movement = Vector2.ZERO
	visual_facing = aim
	guard_visual_time = 0.0
	guard_visual_distance = 0.0
	fall_visual_time = 0.0

func restart() -> void:
	_cancel_mace_charge()
	mace_stored_charge = 0.0
	tremor = {}
	whirl_trails.clear()
	if campaign_route:
		if route_outcome.is_empty():
			_finish_route("lost")
		else:
			_save()
		return
	combat = Combat.new()
	trunk_broken = false
	essences = {"fire": 0, "water": 0, "wind": 0}
	_reset_positions()
	paused = false
	hud.set_paused(false)
	_save()
	_sync()

func is_mace() -> bool:
	return weapon == "mace"

func snapshot_run() -> Dictionary:
	var enemy_health: Array[int] = []
	for index in enemies.size():
		enemy_health.append(0 if combat.defeated.has(index) else int(enemies[index].hp))
	var snapshot := {
		"combat": combat.snapshot(),
		"checkpoint": [checkpoint.x, checkpoint.y],
		"trunk_broken": trunk_broken,
		"enemy_health": enemy_health,
		"upgrade": run_upgrade,
		"upgrade_offer": upgrade_offer.duplicate(),
		"upgrade_charged": upgrade_charged,
		"branch": branch,
		"spring": spring_choice,
	}
	if essences.values().any(func(n: int) -> bool: return n > 0):
		snapshot["essences"] = essences.duplicate()
	if _has_procedural_layout():
		snapshot["layout_seed"] = layout_seed
	if not forest_room.is_empty():
		snapshot["forest_room"] = forest_room.duplicate(true)
	if not forest_crossing.is_empty():
		snapshot["forest_crossing"] = forest_crossing.duplicate(true)
	if not sendero_rooms.is_empty():
		snapshot["sendero_rooms"] = sendero_rooms.duplicate(true)
		if grove_trunk_broken:
			snapshot["grove_trunk_broken"] = true
		if grove_cache_found:
			snapshot["grove_cache_found"] = true
	if not branch_layout.is_empty():
		snapshot["branch_layout"] = branch_layout.duplicate(true)
	if not entry_layout.is_empty():
		snapshot["entry_layout"] = entry_layout.duplicate(true)
	if not sendero_events.is_empty():
		snapshot["sendero_events"] = sendero_events.duplicate(true)
	if not run_progress.is_empty():
		snapshot["run_progress"] = run_progress.duplicate(true)
		if counter_style:
			snapshot["counter_style"] = true
		if guardian_style:
			snapshot["guardian_style"] = true
	if is_mace():
		snapshot["weapon"] = "mace"
	if not weapon_addons.is_empty():  # la espada los lleva aunque la expedición no tenga mejoras de nivel
		snapshot["weapon_addons"] = weapon_addons.duplicate()
	if trial_enabled:
		snapshot["trial_enabled"] = true
		snapshot["second_upgrade"] = second_upgrade
		snapshot["second_upgrade_charged"] = second_upgrade_charged
	if ascent_enabled:
		snapshot["ascent_enabled"] = true
		if lookout_seen:
			snapshot["lookout_seen"] = true
		if lookout_collected:
			snapshot["lookout_collected"] = true
		if lookout_shortcut_open:
			snapshot["lookout_shortcut_open"] = true
		if lookout_niche_open:
			snapshot["lookout_niche_open"] = true
		if lookout_mined:
			snapshot["lookout_mined"] = true
		if lookout_watch:
			snapshot["lookout_watch"] = true
		if ridge_ram:
			snapshot["ridge_ram"] = true
	if not zone.is_empty():
		snapshot["zone"] = zone
		if spitter_enabled:
			snapshot["spitter_enabled"] = true
		if mixed_linde:
			snapshot["mixed_linde"] = true
	return snapshot

func restore_run(run: Dictionary) -> void:
	_cancel_mace_charge()
	mace_stored_charge = 0.0
	tremor = {}
	whirl_trails.clear()
	var mixed: bool = run.get("mixed_linde", false)
	var has_trial: bool = run.get("trial_enabled", false)
	var has_ascent: bool = run.get("ascent_enabled", false)
	var has_watch: bool = run.get("lookout_watch", false)
	var has_ram: bool = run.get("ridge_ram", false)
	var saved_forest: Dictionary = run.get("forest_room", {})
	var saved_crossing: Dictionary = run.get("forest_crossing", {})
	var saved_sendero: Dictionary = run.get("sendero_rooms", {})
	var enemy_count := ENCOUNTER_SPAWNS.size() + int(mixed) + (Zones.TRIAL_SPAWNS.size() if has_trial else 0)
	if has_ascent:
		enemy_count += Zones.SLOPE_SPAWNS.size()
	enemy_count += int(has_watch) + int(has_ram)
	if not saved_forest.is_empty():
		enemy_count += ForestRoom.HEALTH.size()
	if not saved_crossing.is_empty():
		enemy_count += ForestRoom.CROSSING_HEALTH.size()
	if not saved_sendero.is_empty():
		enemy_count += Zones.SENDERO_EXTRA_ZONES.size() + 2 * (ForestRoom.HEALTH.size() + 1)
	var saved_events: Dictionary = run.get("sendero_events", {})
	var saved_branch_layout: Dictionary = run.get("branch_layout", {})
	var open_edge: bool = run.get("spitter_enabled", false) and not saved_branch_layout.is_empty() and int(saved_branch_layout.edge[0]) != 1
	enemy_count += int(saved_events.get("enemy_prototypes", false))
	enemy_count += SenderoEvents.paired_spitter_rooms(saved_events, open_edge, has_trial, has_ascent).size()
	if not combat.restore(run.combat, enemy_count, campaign_route):
		return
	layout_seed = int(run.get("layout_seed", -1))
	zone = run.get("zone", "")
	spitter_enabled = run.get("spitter_enabled", false)
	mixed_linde = mixed
	trial_enabled = has_trial
	ascent_enabled = has_ascent
	lookout_watch = has_watch
	ridge_ram = has_ram
	forest_room = saved_forest
	forest_crossing = saved_crossing
	sendero_rooms = saved_sendero
	branch_layout = run.get("branch_layout", {})
	entry_layout = run.get("entry_layout", {})
	sendero_events = run.get("sendero_events", {}).duplicate(true)
	run_progress = run.get("run_progress", {}).duplicate(true)
	counter_style = run.get("counter_style", false)
	guardian_style = run.get("guardian_style", false)
	weapon = run.get("weapon", "sword")
	weapon_addons = Forge.run_addons(run).duplicate()
	var saved_essences: Dictionary = run.get("essences", {})
	for key in essences:
		essences[key] = int(saved_essences.get(key, 0))
	_reset_positions()
	trunk_broken = run.trunk_broken
	grove_trunk_broken = run.get("grove_trunk_broken", false)
	grove_cache_found = run.get("grove_cache_found", false)
	lookout_seen = run.get("lookout_seen", false)
	lookout_collected = run.get("lookout_collected", false)
	lookout_shortcut_open = run.get("lookout_shortcut_open", false)
	lookout_niche_open = run.get("lookout_niche_open", false)
	lookout_mined = run.get("lookout_mined", false)
	if zone == Zones.LOOKOUT:
		_configure_zone()
	checkpoint = _clear_terrain_position(Vector2(run.checkpoint[0], run.checkpoint[1]), PLAYER_RADIUS)
	player = checkpoint
	run_upgrade = run.get("upgrade", "")
	upgrade_offer = run.get("upgrade_offer", Upgrade.LEGACY_OFFER)
	upgrade_charged = run.get("upgrade_charged", false)
	second_upgrade = run.get("second_upgrade", "")
	second_upgrade_charged = run.get("second_upgrade_charged", false)
	branch = run.get("branch", "")
	spring_choice = run.get("spring", "")
	for index in enemies.size():
		enemies[index].hp = int(run.enemy_health[index])
	combat.message = "Expedición reanudada."
	_sync()

func cargo_count() -> int:
	var linde_wood := (2 if mixed_linde else 1) if _edge_reward() else 0
	return int(_first_group_defeated()) + linde_wood + int(_guardian_cleared()) + int(_slope_cleared()) + int(lookout_collected)

func ore_count() -> int:
	return int(lookout_mined) + int(ridge_ram and combat.defeated.has(_ram_index()))

func _has_procedural_layout() -> bool:
	return campaign_route and layout_seed >= 0

func spring_position() -> Vector2:
	if zone == Zones.RIVER and not branch_layout.is_empty():
		return BranchLayout.spring(branch_layout.river)
	var base := RouteLayout.spring(route_variants.x) if _has_procedural_layout() else SPRING_POINT
	return base + Zones.RIVER_OFFSET if zone == Zones.RIVER else base

# Depende solo del plano de la Linde: se consulta antes de crear a los enemigos.
func _edge_has_spitter() -> bool:
	return spitter_enabled and zone == Zones.EDGE and not _linde_is_narrow()

func _linde_is_narrow() -> bool:
	return route_variants.y == RouteLayout.NARROW_LINDE if branch_layout.is_empty() else int(branch_layout.edge[0]) == 1

func _edge_reward() -> bool:
	return branch == Fork.EDGE and combat.defeated.has(Fork.EDGE_ENEMY) and (not mixed_linde or combat.defeated.has(MIXED_JUMPER)) and _sendero_extra_defeated(Zones.EDGE) and _second_spitter_defeated(Zones.EDGE)

func _enemy_available(index: int) -> bool:
	return not combat.defeated.has(index) and _enemy_in_zone(index)

func _enemy_in_zone(index: int) -> bool:
	var added := index - _sendero_first_enemy()
	if added >= 0 and added < sendero_enemies.size():
		return sendero_enemies[added].zone == zone
	match zone:
		Zones.ENTRY: return index < Fork.EDGE_ENEMY
		Zones.FOREST: return not forest_room.is_empty() and index >= _forest_first_enemy() and index < _crossing_enemy()
		Zones.CROSSING: return not forest_crossing.is_empty() and index == _crossing_enemy()
		Zones.GROVE, Zones.STONES: return false
		Zones.EDGE: return index == Fork.EDGE_ENEMY or (mixed_linde and index == MIXED_JUMPER)
		Zones.RIVER: return false
		Zones.LOOKOUT: return enemies[index].kind == KIND_WATCH
		Zones.RIDGE: return ridge_ram and index == _ram_index()
		Zones.TRIAL: return trial_enabled and index >= _trial_first_enemy() and index < _slope_first_enemy()
		Zones.THRESHOLD: return index == BOSS_INDEX
		Zones.SLOPE: return ascent_enabled and index >= _slope_first_enemy() and index < _lookout_watch_index()
	return not campaign_route or index != Fork.EDGE_ENEMY or branch == Fork.EDGE

# Los añadidos del Sendero conservan su tipo fuera de su sala; el resto solo cuenta en la zona actual.
func _is_kind(index: int, kind: StringName) -> bool:
	return enemies[index].kind == kind and (index >= _sendero_first_enemy() or _enemy_in_zone(index))

func _is_spitter(index: int) -> bool:
	return _is_kind(index, KIND_SPITTER)

func _is_stone_sentinel(index: int) -> bool:
	return _is_kind(index, KIND_SENTINEL)

func _is_lookout_watch(index: int) -> bool:
	return _is_kind(index, KIND_WATCH)

func _lookout_watch_index() -> int:
	return _slope_first_enemy() + Zones.SLOPE_SPAWNS.size()

func _ram_index() -> int:
	return _lookout_watch_index() + int(lookout_watch)

func _forest_first_enemy() -> int:
	var first := _slope_first_enemy() + int(lookout_watch) + int(ridge_ram)
	if ascent_enabled:
		first += Zones.SLOPE_SPAWNS.size()
	return first

func _crossing_enemy() -> int:
	return _forest_first_enemy() + ForestRoom.HEALTH.size()

func _sendero_first_enemy() -> int:
	return _crossing_enemy() + ForestRoom.CROSSING_HEALTH.size()

func _enemy_roles(index: int) -> Array:
	return ENEMY_ROLES[enemies[index].kind]

func _can_add_weaver(room: String) -> bool:
	var attackers := 0
	for ally in sendero_enemies:
		if ally.zone != room:
			continue
		var kind := &"weaver" if ally.get("weaver", false) else (&"spitter" if ally.spitter else &"jumper")
		if &"damage" in ENEMY_ROLES[kind]:
			attackers += 1
	return attackers >= 2

func _setup_sendero_enemies() -> void:
	sendero_enemies.clear()
	paired_spitter_rooms.clear()
	if sendero_rooms.is_empty():
		return
	var prototypes: bool = sendero_events.get("enemy_prototypes", false)
	for index in Zones.SENDERO_EXTRA_ZONES.size():
		var room: String = Zones.SENDERO_EXTRA_ZONES[index]
		var position_at: Vector2 = Zones.STANDARD_EXTRA_SPAWNS.get(room, Vector2.ZERO)
		if room == Zones.FOREST:
			position_at = ForestRoom.extra_spawn(forest_room)
		elif room == Zones.CROSSING:
			position_at = ForestRoom.extra_spawn(forest_crossing)
		elif room == Zones.ENTRY and not entry_layout.is_empty():
			position_at = EntryLayout.spawn(entry_layout, 2)
		elif not branch_layout.is_empty():
			match room:
				Zones.RIVER:
					position_at = Vector2(float(branch_layout.river[1]) - 125.0, 347.0)
					if _spring_guarded():
						position_at = BranchLayout.spring(branch_layout.river) + Vector2(64, 52)
				Zones.EDGE: position_at = BranchLayout.edge_extra(branch_layout.edge)
		var encounter_enemy := {"zone": room, "position": position_at, "hp": Zones.SENDERO_EXTRA_HP[index], "spitter": false}
		if prototypes and room == Zones.CROSSING:
			encounter_enemy.prototype = &"beetle"
			encounter_enemy.hp = SenderoEvents.BEETLE_HP
			encounter_enemy.friendly_spit_stun_immune = true
		sendero_enemies.append(encounter_enemy)
	for room: String in [Zones.GROVE, Zones.STONES]:
		var plan: Dictionary = sendero_rooms[room]
		for index in ForestRoom.HEALTH.size():
			var spawn: Array = plan.spawns[index]
			sendero_enemies.append({"zone": room, "position": Vector2(spawn[0], spawn[1]), "hp": ForestRoom.HEALTH[index], "spitter": index == 1})
		var weaver: bool = room == Zones.GROVE and int(plan.v) == ForestRoom.GROVE_VERSION and _can_add_weaver(room) and (
			(layout_seed & 4) == 0 or sendero_events.get("weaver_trial", false)
		)
		sendero_enemies.append({"zone": room, "position": ForestRoom.extra_spawn(plan), "hp": ForestRoom.HEALTH[0], "spitter": false, "weaver": weaver})

	if prototypes:
		var river_jumper: Vector2 = sendero_enemies[Zones.SENDERO_EXTRA_ZONES.find(Zones.RIVER)].position
		sendero_enemies.append({"zone": Zones.RIVER, "position": _heron_spawn(river_jumper),
			"hp": SenderoEvents.HERON_HP, "spitter": false, "prototype": &"heron"})

	paired_spitter_rooms = SenderoEvents.paired_spitter_rooms(sendero_events, spitter_enabled and not _linde_is_narrow(), trial_enabled, ascent_enabled)
	for room in paired_spitter_rooms:
		sendero_enemies.append({"zone": room, "position": Vector2.ZERO, "hp": SenderoEvents.SECOND_SPITTER_HP, "spitter": true})

func _second_spitter_index(room: String) -> int:
	var offset := paired_spitter_rooms.find(room)
	return -1 if offset == -1 else enemies.size() - paired_spitter_rooms.size() + offset

func _second_spitter_defeated(room: String) -> bool:
	var index := _second_spitter_index(room)
	return index == -1 or combat.defeated.has(index)

func _place_second_spitter() -> void:
	var index := _second_spitter_index(zone)
	if index < 0 or enemies[index].home != Vector2.ZERO:
		return
	var origin := Vector2.ZERO
	for other in enemies.size():
		if other != index and _enemy_in_zone(other) and _is_spitter(other):
			origin = enemies[other].home
			break
	var spawn := _second_spitter_spawn(origin, index)
	for field in ["position", "home", "from", "target", "last_seen"]:
		enemies[index][field] = spawn

func _second_spitter_spawn(origin: Vector2, index: int) -> Vector2:
	if zone == Zones.CROSSING and int(forest_crossing.get("v", 0)) == ForestRoom.DUO_CROSSING_VERSION:
		var defender := ForestRoom.extra_spawn(forest_crossing)
		if not is_equal_approx(origin.y, defender.y):
			# El tronco separa a los dos tiradores. El segundo queda en el
			# mismo acceso que el escarabajo con espacio para que ambos se muevan.
			var opposite_lane := Vector2(origin.x + ForestRoom.CELL.x, defender.y)
			if FIELD.grow(-ENEMY_RADIUS).has_point(opposite_lane) and not _path_blocked(opposite_lane, opposite_lane, ENEMY_RADIUS):
				return opposite_lane
	var spawn := origin
	var best_score := -INF
	for distance in [84.0, 112.0, 148.0]:
		for angle in range(8):
			var candidate: Vector2 = origin + Vector2.UP.rotated(angle * TAU / 8.0) * distance
			if not FIELD.grow(-ENEMY_RADIUS).has_point(candidate) or _path_blocked(origin, candidate, ENEMY_RADIUS):
				continue
			var spacing := INF
			for other in enemies.size():
				if other != index and _enemy_in_zone(other):
					spacing = minf(spacing, candidate.distance_to(enemies[other].home))
			var score := minf(spacing, 90.0) - absf(distance - 96.0) * 0.25
			if score > best_score:
				spawn = candidate
				best_score = score
	return spawn

func _heron_spawn(jumper: Vector2) -> Vector2:
	var walls := BranchLayout.river_walls(branch_layout.river)
	walls.append_array(SenderoEvents.river_rocks(layout_seed))
	for offset: Vector2 in [Vector2(0, -92), Vector2(0, 92), Vector2(-100, 54), Vector2(100, -54)]:
		var candidate := jumper + offset
		if not FIELD.grow(-ENEMY_RADIUS).has_point(candidate):
			continue
		var clear := true
		for wall in walls:
			if _crosses_rect(jumper, candidate, wall.grow(ENEMY_RADIUS)):
				clear = false
				break
		if clear:
			return candidate
	return jumper + Vector2(-55, 0)

func _sendero_extra_defeated(room: String) -> bool:
	return sendero_rooms.is_empty() or combat.defeated.has(_sendero_first_enemy() + Zones.SENDERO_EXTRA_ZONES.find(room))

func _guardian_cleared() -> bool:
	return combat.defeated.has(BOSS_INDEX) and _sendero_extra_defeated(Zones.THRESHOLD)

func _forest_next_zone() -> String:
	if not sendero_rooms.is_empty():
		match zone:
			Zones.FOREST: return Zones.GROVE
			Zones.GROVE: return Zones.CROSSING
			Zones.CROSSING: return Zones.STONES
	if zone == Zones.FOREST and not forest_crossing.is_empty():
		return Zones.CROSSING
	return ""

func _forest_plan() -> Dictionary:
	if sendero_rooms.has(zone):
		return sendero_rooms[zone]
	return forest_crossing if zone == Zones.CROSSING else forest_room

func _forest_gate(route_name: String) -> Vector2:
	var point: Array = _forest_plan()[route_name]
	return Vector2(point[0], point[1])

func _trial_first_enemy() -> int:
	return ENCOUNTER_SPAWNS.size() + int(mixed_linde)

func _trial_cleared() -> bool:
	return trial_enabled and combat.defeated.has(_trial_first_enemy()) and combat.defeated.has(_trial_first_enemy() + 1) and _sendero_extra_defeated(Zones.TRIAL) and _second_spitter_defeated(Zones.TRIAL)

func _slope_first_enemy() -> int:
	return _trial_first_enemy() + (Zones.TRIAL_SPAWNS.size() if trial_enabled else 0)

func _slope_cleared() -> bool:
	return ascent_enabled and combat.defeated.has(_slope_first_enemy()) and combat.defeated.has(_slope_first_enemy() + 1) and _second_spitter_defeated(Zones.SLOPE)

func _configure_zone() -> void:
	last_player_velocity = Vector2.ZERO
	straight_heading = Vector2.ZERO
	straight_motion_time = 0.0
	formation_retreat_left = Vector2.ZERO
	formation_retreat_charge = 0.0
	formation_retreat_cooldown = 0.0
	weaver_threads.clear()
	web_trip_time = 0.0
	route_obstacles.clear()
	if _has_procedural_layout():
		match zone:
			"": route_obstacles = RouteLayout.obstacles(route_variants)
			Zones.ENTRY:
				if not entry_layout.is_empty():
					route_obstacles = EntryLayout.rocks(entry_layout)
			Zones.FOREST, Zones.CROSSING, Zones.GROVE, Zones.STONES:
				for wall: Array in _forest_plan().walls:
					route_obstacles.append(Rect2(wall[0], wall[1], wall[2], wall[3]))
			Zones.RIVER:
				if not branch_layout.is_empty():
					route_obstacles = BranchLayout.river_walls(branch_layout.river)
					if not sendero_events.is_empty():
						route_obstacles.append_array(SenderoEvents.river_rocks(layout_seed))
				else:
					var river: Array[Rect2] = RouteLayout.BRIDGE_WATER if route_variants.x == RouteLayout.BRIDGE else RouteLayout.BANK_ROCKS
					for obstacle in river:
						route_obstacles.append(Rect2(obstacle.position + Zones.RIVER_OFFSET, obstacle.size))
			Zones.EDGE:
				if not branch_layout.is_empty():
					route_obstacles = BranchLayout.edge_walls(branch_layout.edge)
				elif _linde_is_narrow():
					for obstacle in RouteLayout.LINDE_ROCKS:
						route_obstacles.append(Rect2(obstacle.position + Zones.EDGE_OFFSET, obstacle.size))
				elif _edge_has_spitter():
					route_obstacles.append(RouteLayout.SPITTER_COVER)
			Zones.TRIAL:
				route_obstacles.assign(Zones.TRIAL_COVER)
			Zones.SLOPE:
				route_obstacles.assign(Zones.SLOPE_COVER)
			Zones.LOOKOUT:
				route_obstacles.assign(Zones.LOOKOUT_WALLS)
				route_obstacles.append_array(Zones.LOOKOUT_NICHE_WALLS)
				if not lookout_niche_open:
					route_obstacles.append(Zones.LOOKOUT_SEAL)
			Zones.RIDGE:
				route_obstacles.assign(Zones.RIDGE_WALLS)
	paths_dirty = true
	_configure_fire_trial()

func _fork_available() -> bool:
	return campaign_route and combat.status == "active" and _first_group_defeated() and not run_upgrade.is_empty() and _exit_open()

func _interact_fork() -> bool:
	if zone == Zones.ENTRY and not forest_room.is_empty():
		if player.distance_to(_entry_gate()) <= SIGN_RADIUS:
			return _enter_zone(Zones.FOREST)
		return false
	if not sendero_events.is_empty() and _interact_sendero_event():
		return true
	if _has_grove_shortcut() and not grove_cache_found:
		var cache := ForestRoom.grove_cache(_forest_plan())
		if player.distance_to(cache) <= SIGN_RADIUS and not _path_blocked(player, cache):
			if not combat.defeated.has(_grove_guard_index()):
				combat.message = "Vence al escupidor que vigila el alijo."
			else:
				grove_cache_found = true
				_save()
				if not save_error.is_empty():
					grove_cache_found = false
				else:
					combat.message = "Filo de raíz · +3 de daño en ataques pesados durante esta expedición."
			_sync()
			return true
	var next_room := _forest_next_zone()
	if not next_room.is_empty():
		if player.distance_to(_forest_gate(Fork.RIVER)) <= SIGN_RADIUS:
			return _enter_zone(next_room)
		return false
	if zone in Zones.SENDERO_ROOMS:
		for way: String in [Fork.RIVER, Fork.EDGE]:
			if player.distance_to(_forest_gate(way)) <= SIGN_RADIUS:
				return _choose_branch(way)
		return false
	if zone == Zones.RIDGE and player.distance_to(Zones.RIDGE_BACK) <= SIGN_RADIUS:
		return _enter_zone(Zones.LOOKOUT, Zones.RIDGE_RETURN)
	if zone == Zones.SLOPE and player.distance_to(Zones.LOOKOUT_GATE) <= SIGN_RADIUS:
		return _enter_zone(Zones.LOOKOUT)
	if zone == Zones.LOOKOUT:
		return _interact_lookout()
	if zone == Zones.THRESHOLD and ascent_enabled and ascent_gate_open and player.distance_to(Zones.ASCENT_GATE) <= SIGN_RADIUS:
		if _guardian_cleared():
			return _enter_zone(Zones.SLOPE)
		combat.message = "Despeja el Umbral para abrir la subida."
		_sync()
		return true
	if zone == Zones.THRESHOLD and combat.pact.is_empty() and player.distance_to(ALTAR_POINT) <= SIGN_RADIUS and not combat.is_drinking():
		altar_open = true
		pending_attack = ""
		pending_time = 0.0
		potion_buffer = 0.0
		combo_queued = false
		_sync()
		return true
	if zone in [Zones.RIVER, Zones.EDGE]:
		if trial_enabled and player.distance_to(_ruins_gate()) <= SIGN_RADIUS:
			return _enter_zone(Zones.TRIAL)
		if player.distance_to(Zones.NEXT_GATE) <= SIGN_RADIUS:
			return _enter_zone(Zones.THRESHOLD)
	if zone == Zones.TRIAL:
		if player.distance_to(Zones.NEXT_GATE) <= SIGN_RADIUS and not second_upgrade.is_empty():
			return _enter_zone(Zones.THRESHOLD)
		return false
	if branch.is_empty():
		if player.distance_to(RIVER_SIGN) <= SIGN_RADIUS:
			return _choose_branch(Fork.RIVER)
		if player.distance_to(EDGE_SIGN) <= SIGN_RADIUS:
			return _choose_branch(Fork.EDGE)
	elif branch == Fork.RIVER and zone in ["", Zones.RIVER] and spring_choice.is_empty() and player.distance_to(spring_position()) <= SIGN_RADIUS:
		if _spring_guarded() and not _sendero_extra_defeated(Zones.RIVER):
			combat.message = "Derrota al slime que vigila la fuente."
			_sync()
			return true
		spring_open = true
		_sync()
		return true
	return false

func _spring_guarded() -> bool:
	return not sendero_events.is_empty() and SenderoEvents.guarded_spring(layout_seed)

func _ruins_gate() -> Vector2:
	return Zones.TRIAL_GATE if sendero_events.is_empty() else SenderoEvents.ruins_gate(layout_seed, zone == Zones.RIVER)

func _interact_sendero_event() -> bool:
	var at := SenderoEvents.CAMP if zone == Zones.FOREST else SenderoEvents.NICHE
	if player.distance_to(at) > SIGN_RADIUS or _path_blocked(player, at):
		return false
	var previous_hp := combat.hp
	var previous_mana := combat.mana
	var flag: String
	var message: String
	if zone == Zones.FOREST and not sendero_events.get("camp_used", false):
		flag = "camp_used"
		if SenderoEvents.camp_has_potion(layout_seed):
			if combat.hp == combat.max_hp():
				combat.message = "Hay una poción pequeña. Puedes usarla si pierdes vida en el claro."
				_sync()
				return true
			var healed := mini(roundi(combat.max_hp() * SenderoEvents.CAMP_HEAL), combat.max_hp() - combat.hp)
			combat.hp += healed
			message = "Poción pequeña del campamento · recuperaste %d PV." % healed
		else:
			message = "Nota del campamento · un slime vigila la fuente de Ribera." if _spring_guarded() else "Nota del campamento · la fuente de Ribera queda libre al cruzar."
	elif zone == Zones.STONES and sendero_events.get("mojon_open", false) and not sendero_events.get("niche_used", false):
		if combat.mana >= Combat.MANA_MAX:
			combat.message = "Tienes el maná al máximo. La savia sigue en el nicho."
			_sync()
			return true
		flag = "niche_used"
		combat.gain_mana(SenderoEvents.NICHE_MANA)
		message = "Savia del nicho · recuperaste %d de maná." % roundi(combat.mana - previous_mana)
	else:
		return false
	sendero_events[flag] = true
	_save()
	if not save_error.is_empty():
		sendero_events.erase(flag)
		combat.hp = previous_hp
		combat.mana = previous_mana
	else:
		combat.message = message
		if flag == "niche_used":
			Sonido.tocar(self, "mana", -16.0, 0.04)
	_sync()
	return true

func _choose_branch(choice: String) -> bool:
	branch = choice
	if zone == Zones.ENTRY or zone in Zones.SENDERO_ROOMS:
		if not _enter_zone(choice):
			branch = ""
			_sync()
			return false
		return true
	_save()
	if not save_error.is_empty():
		branch = ""
	else:
		match branch:
			Fork.RIVER: combat.message = "Ribera elegida. Busca la fuente al este."
			Fork.EDGE: combat.message = "Linde elegida. Vence al slime del sur."
	_sync()
	return not branch.is_empty()

func _enter_zone(destination: String, arrival: Vector2 = Zones.ARRIVAL) -> bool:
	if destination == Zones.FOREST and (zone != Zones.ENTRY or forest_room.is_empty()):
		return false
	if destination in [Zones.GROVE, Zones.CROSSING, Zones.STONES] and destination != _forest_next_zone():
		return false
	if destination == Zones.SLOPE and (not ascent_enabled or (zone != Zones.LOOKOUT and (zone != Zones.THRESHOLD or not _guardian_cleared()))):
		return false
	if destination == Zones.LOOKOUT and (not ascent_enabled or zone not in [Zones.SLOPE, Zones.RIDGE]):
		return false
	if destination == Zones.RIDGE and (not ridge_ram or zone != Zones.LOOKOUT):
		return false
	if combat.is_drinking():
		combat.message = "Termina de beber antes de avanzar."
		_sync()
		return false
	var previous_zone := zone
	var previous_player := player
	var previous_checkpoint := checkpoint
	zone = destination
	player = arrival
	checkpoint = player
	mace_stored_charge = 0.0
	tremor = {}
	whirl_trails.clear()
	_save()
	if not save_error.is_empty():
		zone = previous_zone
		player = previous_player
		checkpoint = previous_checkpoint
		_sync()
		return false
	_configure_zone()
	_place_second_spitter()
	attack_time = 0.0
	light_combo_step = 0
	heavy_combo_step = 0
	heavy_queued = false
	combo_queued = false
	pending_attack = ""
	pending_time = 0.0
	potion_buffer = 0.0
	pulse_time = 0.0
	_clear_parry()
	hitstop_remaining = 0.0
	lookout_fall_phase = ""
	lookout_fall_time = 0.0
	floating_text.clear()
	impact_sparks.clear()
	projectiles.clear()
	combat.message = Zones.NAMES[destination]
	_sync()
	return true

func _interact_lookout() -> bool:
	if ridge_ram and player.distance_to(Zones.RIDGE_GATE) <= SIGN_RADIUS:
		return _enter_zone(Zones.RIDGE)
	if lookout_niche_open and not lookout_mined and player.distance_to(Zones.LOOKOUT_VEIN) <= SIGN_RADIUS and not _path_blocked(player, Zones.LOOKOUT_VEIN):
		lookout_mined = true
		_save()
		if save_error.is_empty():
			combat.message = "+1 mineral en riesgo."
		else:
			lookout_mined = false
		_sync()
		return true
	if player.distance_to(Zones.LOOKOUT_BACK) <= SIGN_RADIUS:
		return _enter_zone(Zones.SLOPE, Zones.LOOKOUT_GATE + Vector2(-44, 0))
	if player.distance_to(Zones.LOOKOUT_SHORTCUT) <= SIGN_RADIUS:
		var was_open := lookout_shortcut_open
		lookout_shortcut_open = true
		if _enter_zone(Zones.SLOPE, Zones.LOOKOUT_VANTAGE_RETURN):
			combat.message = "Atajo abierto. La extracción está cerca."
			_sync()
			return true
		lookout_shortcut_open = was_open
		_sync()
		return false
	if not lookout_collected and player.distance_to(Zones.lookout_cache(layout_seed)) <= SIGN_RADIUS:
		lookout_collected = true
		_save()
		if not save_error.is_empty():
			lookout_collected = false
		else:
			combat.message = "+1 madera en riesgo."
		_sync()
		return true
	if player.distance_to(Zones.LOOKOUT_VIEW) <= SIGN_RADIUS and not lookout_collected:
		if not lookout_seen:
			lookout_seen = true
			_save()
			if not save_error.is_empty():
				lookout_seen = false
		if save_error.is_empty():
			combat.message = "Ves un alijo en el puesto." if Zones.lookout_cache(layout_seed) == Zones.LOOKOUT_CACHE_POSITIONS[0] else "Ves un alijo en la terraza inferior."
		_sync()
		return true
	return false

func choose_spring(choice: String) -> bool:
	if not spring_open or branch != Fork.RIVER or not spring_choice.is_empty() or choice not in Fork.SPRING_OPTIONS:
		return false
	var old_hp := combat.hp
	var old_mana := combat.mana
	spring_choice = choice
	if choice == Fork.HEALTH:
		combat.hp = mini(combat.max_hp(), combat.hp + Fork.SPRING_HEALTH)
	else:
		combat.gain_mana(Fork.SPRING_MANA)
	_save()
	if not save_error.is_empty():
		combat.hp = old_hp
		combat.mana = old_mana
		spring_choice = ""
		_sync()
		return false
	if choice != Fork.HEALTH:
		Sonido.tocar(self, "mana", -16.0, 0.04)
	spring_open = false
	combat.message = "La fuente se ha agotado."
	_sync()
	return true

func accept_altar_pact() -> bool:
	if not altar_open or zone != Zones.THRESHOLD or not combat.pact.is_empty():
		return false
	var previous_hp := combat.hp
	combat.accept_retaliation_pact()
	_save()
	if not save_error.is_empty():
		combat.pact = ""
		combat.hp = previous_hp
		_sync()
		return false
	combat.message = "Pacto aceptado. Bloquea para potenciar tu próximo pesado."
	_close_altar()
	return true

func _close_altar() -> void:
	altar_open = false
	_sync()

func _first_group_defeated() -> bool:
	return combat.defeated.has(0) and combat.defeated.has(1) and _sendero_extra_defeated(Zones.ENTRY)

func upgrade_pending() -> bool:
	if not campaign_route or combat.status != "active":
		return false
	return _story_upgrade_pending() or RunProgress.has_offer(run_progress)

func _story_upgrade_pending() -> bool:
	if zone == Zones.TRIAL:
		return _trial_cleared() and second_upgrade.is_empty()
	return _first_group_defeated() and run_upgrade.is_empty()

func _current_upgrade_offer() -> Array:
	if _level_offer_pending():
		return RunProgress.offer(layout_seed, run_progress.choices, counter_style, int(run_progress.v), run_progress.get("ice_trial", false), guardian_style, weapon_addons, is_mace())
	return Upgrade.offer_for_seed(layout_seed, run_upgrade) if zone == Zones.TRIAL else upgrade_offer

func _level_offer_pending() -> bool:
	return not _story_upgrade_pending() and RunProgress.has_offer(run_progress)

func choose_upgrade(choice: String) -> bool:
	if not upgrade_pending() or not _current_upgrade_offer().has(choice):
		return false
	if _level_offer_pending():
		run_progress.choices.append(choice)
		_save()
		if not save_error.is_empty():
			run_progress.choices.pop_back()
			_sync()
			return false
		combat.message = "Mejora obtenida · " + Upgrade.display_name(choice)
		var sinergia := Upgrade.synergy_completed(run_progress.choices, choice)
		if not sinergia.is_empty():
			combat.message += " · Sinergia: " + sinergia
		Sonido.tocar(self, "pagina-abrir", -16.0, 0.05)  # solo el menú que se va, sin fanfarria
		_sync()
		return true
	# La campaña confirma el guardado de la selección de forma síncrona.
	var trial_reward := zone == Zones.TRIAL
	if trial_reward:
		second_upgrade = choice
	else:
		run_upgrade = choice
	_save()
	if not save_error.is_empty():
		if trial_reward:
			second_upgrade = ""
		else:
			run_upgrade = ""
		_sync()
		return false
	combat.message = "Las dos mejoras están activas. Avanza al Umbral." if trial_reward else "Elige ribera o linde, o vuelve por la extracción."
	if not trial_reward and not forest_room.is_empty():
		combat.message = "Sigue por el sendero o vuelve por la extracción."
	Sonido.tocar(self, "pagina-abrir", -16.0, 0.05)  # solo el menú que se va, sin fanfarria
	_sync()
	return true

func _level_upgrade(id: String) -> bool:
	if id == Upgrade.GALE_CUT and weapon_addons.has("wind") and not is_mace():  # el Viento del mazo empuja
		return true
	return not run_progress.is_empty() and run_progress.choices.has(id)

func _collect_experience() -> void:
	if run_progress.is_empty() or run_progress.drops.is_empty() or upgrade_pending() or combat.status != "active":
		return
	var remaining: Array = []
	var collected := 0
	for drop: Array in run_progress.drops:
		var at := Vector2(float(drop[1]), float(drop[2]))
		if drop[3] == zone and player.distance_to(at) <= RunProgress.PICKUP_RADIUS and not _path_blocked(player, at):
			collected += RunProgress.grant(int(drop[0]), BOSS_INDEX)
		else:
			remaining.append(drop)
	if collected == 0:
		return
	var previous_drops: Array = run_progress.drops
	var previous_xp := int(run_progress.xp)
	run_progress.drops = remaining
	run_progress.xp = previous_xp + collected
	_save()
	if not save_error.is_empty():
		run_progress.drops = previous_drops
		run_progress.xp = previous_xp
	else:
		combat.message = "+%d EXP" % collected
		if _level_offer_pending():
			pending_attack = ""
			pending_time = 0.0
			potion_buffer = 0.0
			combo_queued = false
	_sync()

func _has_upgrade(id: String) -> bool:
	return run_upgrade == id or second_upgrade == id

func _upgrade_is_charged(id: String) -> bool:
	return (run_upgrade == id and upgrade_charged) or (second_upgrade == id and second_upgrade_charged)

func _set_upgrade_charge(id: String, charged: bool) -> void:
	if run_upgrade == id:
		upgrade_charged = charged
	elif second_upgrade == id:
		second_upgrade_charged = charged

func _register_inputs() -> void:
	_bind("move_left", [KEY_A, KEY_LEFT], [], [_axis(JOY_AXIS_LEFT_X, -1.0)])
	_bind("move_right", [KEY_D, KEY_RIGHT], [], [_axis(JOY_AXIS_LEFT_X, 1.0)])
	_bind("move_up", [KEY_W, KEY_UP], [], [_axis(JOY_AXIS_LEFT_Y, -1.0)])
	_bind("move_down", [KEY_S, KEY_DOWN], [], [_axis(JOY_AXIS_LEFT_Y, 1.0)])
	_bind("light", [], [MOUSE_BUTTON_LEFT], [], [JOY_BUTTON_X])
	_bind("heavy", [KEY_F], [MOUSE_BUTTON_RIGHT], [], [JOY_BUTTON_Y])
	_bind("guard", [KEY_SPACE], [], [], [JOY_BUTTON_LEFT_SHOULDER])
	_bind("potion", [KEY_Q], [], [], [JOY_BUTTON_B])
	_bind("pulse", [KEY_R], [], [], [JOY_BUTTON_RIGHT_SHOULDER])
	_bind("exit_route", [KEY_E], [], [], [JOY_BUTTON_A])
	_bind("pause_combat", [KEY_ESCAPE], [], [], [JOY_BUTTON_START])

func _axis(axis: JoyAxis, value: float) -> InputEventJoypadMotion:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	return event

func _bind(action: StringName, keys: Array, mouse: Array, axes: Array, pad: Array = []) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action, 0.25)
	for key in keys:
		var event := InputEventKey.new()
		event.physical_keycode = key
		InputMap.action_add_event(action, event)
	for button in mouse:
		var event := InputEventMouseButton.new()
		event.button_index = button
		InputMap.action_add_event(action, event)
	for event in axes:
		event.device = -1
		InputMap.action_add_event(action, event)
	for button in pad:
		var event := InputEventJoypadButton.new()
		event.device = -1
		event.button_index = button
		InputMap.action_add_event(action, event)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause_combat") and not event.is_echo() and combat.status == "active":
		_toggle_pause()
		get_viewport().set_input_as_handled()
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		pad_aim = false
	elif event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.25):
		pad_aim = true

func _toggle_pause() -> void:
	if altar_open:
		_close_altar()
		return
	if spring_open:
		spring_open = false
		_sync()
		return
	if combat.status != "active" or upgrade_pending():
		return
	paused = not paused
	pending_attack = ""
	pending_time = 0.0
	potion_buffer = 0.0
	combo_queued = false
	if paused: _save()
	hud.set_paused(paused)
	_sync()

## Solo en depuración (F9): lanza todos los efectos elementales alrededor de Caelan para verlos.
## No hace daño; los estados mojado y helado sí ralentizan de verdad unos segundos.
func _probar_efectos_elementales() -> void:
	var cerca: Array[int] = []
	for i in enemies.size():
		if _enemy_in_zone(i) and _enemy_available(i):
			cerca.append(i)
	cerca.sort_custom(func(a: int, b: int) -> bool: return enemies[a].position.distance_to(player) < enemies[b].position.distance_to(player))
	gale_flash = {"position": player, "angle": aim.angle(), "time": ELEMENT_FLASH_TIME}
	if fire_water != Vector2.INF:
		splash_time = 0.3
	if cerca.is_empty():
		return
	var a: int = cerca[0]
	fire_blasts.append({"position": enemies[a].position, "time": 0.28})
	wet_enemies[a] = 4.0
	lightning_arcs.append({"from": player, "to": enemies[a].position, "time": ELEMENT_FLASH_TIME})
	if cerca.size() > 1:
		var b: int = cerca[1]
		lightning_arcs.append({"from": enemies[a].position, "to": enemies[b].position, "time": ELEMENT_FLASH_TIME})
		chilled_enemies[b] = {"time": 1.0, "lock": 2.0, "rate": 0.0}


func _guard_pace() -> float:
	if not guardian_style:
		return 0.58
	return Upgrade.WALL_STEP_PACE if _level_upgrade(Upgrade.WALL_STEP) else GUARDIAN_PACE


## Al soltar el bloqueo: con Onda de guardia, si se paró algún golpe, empuja a los cercanos y corta sus ataques.
func _guard_released() -> void:
	var paradas := guard_parries
	guard_parries = 0
	if paradas > 0 and _level_upgrade(Upgrade.SHIELD_BASH):
		shield_bash_time = Upgrade.SHIELD_BASH_WINDOW
	if paradas <= 0 or guard_wave_cooldown > 0.0 or not _level_upgrade(Upgrade.GUARD_WAVE):
		return
	guard_wave_cooldown = Upgrade.GUARD_WAVE_COOLDOWN
	guard_wave = {"position": player}
	var empuje := Upgrade.GUARD_WAVE_PUSH * (Upgrade.GALE_WAVE_MULTIPLIER if _synergy("Onda de vendaval") else 1.0)
	for index in enemies.size():
		var enemy := enemies[index]
		if _enemy_available(index) and _enemy_in_zone(index) and player.distance_to(enemy.position) <= Upgrade.GUARD_WAVE_RADIUS:
			enemy.position = _slide(enemy.position, player.direction_to(enemy.position) * empuje, ENEMY_RADIUS)
			if _synergy("Onda de ascuas"):
				_apply_burn(index)
			if _synergy("Onda helada") and wet_enemies.has(index):
				_apply_ice(index)
			elif _synergy("Onda de marea"):
				wet_enemies[index] = WET_DURATION
			if _heavy_interrupts(enemy):  # corta el ataque que estaba preparando, como un pesado
				_stun_enemy(index, HEAVY_STUN)


func _synergy(nombre: String) -> bool:
	return Upgrade.SYNERGIES[nombre].all(func(id: String) -> bool: return _level_upgrade(id))


func _stun_enemy(index: int, time: float) -> void:
	enemies[index].phase = "stun"
	enemies[index].time = time
	enemies[index].duration = time


## Muro de viento: el proyectil parado sale hacia el enemigo más cercano a la vista.
func _deflect_shot(at: Vector2) -> void:
	var target := -1
	var best := Upgrade.WIND_WALL_REACH
	for index in enemies.size():
		var to: Vector2 = enemies[index].position
		if _enemy_available(index) and enemies[index].hp > 0 and at.distance_to(to) < best and not _path_blocked(at, to):
			best = at.distance_to(to)
			target = index
	if target >= 0:
		projectiles.append({"position": at, "direction": at.direction_to(enemies[target].position), "time": SPIT_LIFETIME, "deflected": true})


func _deflected_shot_hits(from: Vector2, to: Vector2, direction: Vector2) -> bool:
	var length := from.distance_to(to)
	var nearest := INF
	var victim := -1
	for index in enemies.size():
		if not _enemy_available(index) or enemies[index].hp <= 0:
			continue
		var distance := _spit_contact_distance(from, direction, length, enemies[index].position, ENEMY_RADIUS + SPIT_RADIUS)
		if distance < nearest:
			nearest = distance
			victim = index
	if victim == -1:
		return false
	var defeated_now: Array[int] = []
	_damage_enemy_with_element(victim, SPIT_DAMAGE, &"viento", defeated_now)
	if (_synergy("Viento de brasas") or _synergy("Devolución ardiente")) and enemies[victim].hp > 0:
		_apply_burn(victim)
	impact_sparks.append({"position": enemies[victim].position, "time": HIT_FLASH_DURATION})
	_finish_element_damage(defeated_now)
	return true


## Aguante de roca: bloqueando sin moverse se recupera estamina.
func _rock_stamina(delta: float, moved: float) -> void:
	if guardian_style and guarding and moved < 0.5 and _level_upgrade(Upgrade.ROCK_STAMINA):
		combat.stamina = minf(Combat.STAMINA_MAX, combat.stamina + Upgrade.ROCK_STAMINA_RATE * delta)


func _unhandled_input(event: InputEvent) -> void:
	if OS.is_debug_build() and event is InputEventKey and event.pressed and event.keycode == KEY_F9:
		_probar_efectos_elementales()
		return
	if paused or combat.status != "active" or upgrade_pending() or spring_open or altar_open or event.is_echo():
		return
	if counter_style and event.is_action_pressed("guard"):
		_update_aim()
		_start_parry()
	elif event.is_action_pressed("heavy"):
		_queue_attack("heavy")
	elif event.is_action_pressed("light"):
		_queue_attack("light")
	elif event.is_action_pressed("potion"):
		_queue_potion()
	elif event.is_action_pressed("pulse"):
		_queue_attack("pulse")
	elif exploration and event.is_action_pressed("exit_route"):
		var can_explore := _fork_available() or (ascent_practice and _exit_open())
		if not can_explore or not _interact_fork():
			_try_exit()

func _queue_attack(action: String) -> bool:
	# El último comando válido gana: los ataques sustituyen una poción pendiente.
	if paused or combat.status != "active" or action not in ["light", "heavy", "pulse"]:
		return false
	# Beber no se interrumpe. Solo se permite anticipar un ataque al final.
	if combat.is_drinking() and combat.drink_time > DRINK_INPUT_WINDOW:
		return false
	# No aceptar un tercer ligero ni borrar otra acción pendiente por esta pulsación inválida.
	if action == "light" and attack_time > 0.0 and (light_combo_step == 3 or (light_combo_step == 2 and not _finisher_ready())):
		return false
	potion_buffer = 0.0
	# El pesado posterior reemplaza incluso un segundo ligero ya preparado.
	if action != "light":
		combo_queued = false
	if action != "heavy":
		heavy_queued = false
	pending_attack = action
	pending_time = INPUT_BUFFER
	return true

func _queue_potion() -> bool:
	# Una poción imposible no debe cancelar un ataque que sí se podrá ejecutar.
	if paused or combat.status != "active" or combat.is_drinking():
		return false
	if combat.potions <= 0:
		combat.message = "Acierta golpes para recuperar la poción."
		return false
	if combat.hp >= combat.max_hp():
		combat.message = "Ya tienes toda la vida."
		return false
	# Una poción posterior sustituye ataques almacenados y el segundo ligero en cola.
	pending_attack = ""
	pending_time = 0.0
	combo_queued = false
	potion_buffer = INPUT_BUFFER
	return true

func _notification(what: int) -> void:
	if not is_instance_valid(hud):
		return
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if campaign_route:
			return # El controlador guarda también desde el pueblo.
		_save()
		get_tree().quit()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and combat.status == "active" and not paused:
		_toggle_pause()

func _physics_process(delta: float) -> void:
	if paused or upgrade_pending() or spring_open or altar_open:
		if mace_charging:  # al volver no debe salir un golpe que nadie soltó
			combat.stamina = minf(combat.STAMINA_MAX, combat.stamina + mace_charge_paid)
			_cancel_mace_charge()
		return
	# Hitstop real: la pausa de 45-60 ms no avanza ataques, IA ni movimiento.
	if hitstop_remaining > 0.0:
		hitstop_remaining = maxf(0.0, hitstop_remaining - delta)
		return
	if combat.status != "active":
		_cancel_mace_charge()
		var falling := is_falling()
		if falling:
			fall_visual_time = minf(FALL_VISUAL_DURATION, fall_visual_time + delta)
		_advance_hit_effects(delta)
		_update_floats(delta)
		_update_caelan_visual()
		if falling and not is_falling():
			_sync()
		return
	var movement := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	_update_aim()
	_advance_parry(delta)
	pulse_time = maxf(0.0, pulse_time - delta)
	if mace_charging:
		_mace_charge_step(delta)
	var was_guarding := guarding
	guarding = not mace_charging and not counter_style and Input.is_action_pressed("guard") and attack_time <= 0.0 and pulse_time <= 0.0 and combat.can_block()
	guard_wave_cooldown = maxf(0.0, guard_wave_cooldown - delta)
	shield_bash_time = maxf(0.0, shield_bash_time - delta)
	for marcado: int in duel_marks.keys():
		duel_marks[marcado] -= delta
		if duel_marks[marcado] <= 0.0:
			duel_marks.erase(marcado)
	if was_guarding and not guarding:
		_guard_released()
	var was_drinking := combat.is_drinking()
	var stamina_multiplier := Upgrade.SECOND_WIND_MULTIPLIER if _level_upgrade(Upgrade.SECOND_WIND) else 1.0
	combat.tick(delta, guarding, attack_time > 0.0 or pulse_time > 0.0 or mace_charging, exploration and _exit_open(), stamina_multiplier)
	if was_drinking and not combat.is_drinking():
		_save() # Guarda el gasto y la curación juntos tras terminar de beber.
	_potion_step(delta)
	_buffered_attack_step(delta)
	var pace := PLAYER_SPEED
	if _level_upgrade(Upgrade.QUICK_STEP):
		pace *= Upgrade.QUICK_STEP_MULTIPLIER
	if combat.is_drinking(): pace *= DRINK_MOVE_MULTIPLIER
	elif mace_charging: pace *= MACE_CHARGE_PACE
	elif guarding: pace *= _guard_pace()
	elif pulse_time > 0.0: pace *= 0.60
	elif attack_time > 0.0: pace *= 0.45 if attack_heavy else 0.76
	var before_movement: Vector2 = player
	var walking := movement * pace * delta if web_trip_time <= 0.0 else Vector2.ZERO
	web_trip_time = maxf(0.0, web_trip_time - delta)
	if attack_time > 0.0 and attack_riposte and not attack_resolved and riposte_target >= 0 and _enemy_available(riposte_target):
		# Conserva el control lateral mientras el paso de réplica acorta la distancia.
		var toward := player.direction_to(enemies[riposte_target].position)
		if not _path_blocked(player, enemies[riposte_target].position):
			walking -= toward * minf(0.0, walking.dot(toward))
	player = _slide(player, walking, PLAYER_RADIUS)
	# La cadencia de los pasos usa SOLO el movimiento real del jugador,
	# antes de separaciones o retrocesos causados por los enemigos.
	var moved_distance: float = player.distance_to(before_movement)
	_rock_stamina(delta, moved_distance)
	visual_movement = before_movement.direction_to(player)
	guard_visual_time = minf(GUARD_RAISE_TIME, guard_visual_time + delta) if guarding else 0.0
	guard_visual_distance = fposmod(guard_visual_distance + moved_distance, 56.0) if guarding else 0.0
	_separate_player()
	_advance_attack(delta)
	if combat.status == "active" and hitstop_remaining <= 0.0:
		_step_fire(delta)
	if combat.status == "active":
		_trip_weaver_threads(before_movement, player, -1)
	if combat.status == "active" and hitstop_remaining <= 0.0:
		_step_sap_bud(delta)
		_step_enemies(delta, visual_movement * moved_distance)
		if combat.status == "active":
			_step_projectiles(delta)
		if combat.status == "active" and zone == Zones.LOOKOUT:
			_step_lookout_fall(delta)
		if exploration:
			_step_exploration(delta)
			if attack_time <= 0.0 and pulse_time <= 0.0 and not combat.is_drinking():
				_collect_experience()
	_advance_hit_effects(delta)
	_advance_tremor(delta)
	_update_floats(delta)
	_advance_idle(delta, movement)
	_advance_run(delta, moved_distance)
	_advance_motion_transition(delta, player - before_movement)
	_update_caelan_visual()
	hud_timer += delta
	if hud_timer >= 0.035 or combat.status != "active":
		hud_timer = 0.0
		_sync()
	save_timer += delta
	if save_timer >= 2.0:
		save_timer = 0.0
		if campaign_route or save_pending or combat.stamina < Combat.STAMINA_MAX: _save()

# Reloj de reposo independiente de las animaciones y reglas del combate.
# No avanza durante pausa, hitstop, ataques, bloqueo o al beber.
func _advance_idle(delta: float, movement: Vector2) -> void:
	var can_idle: bool = (combat.status == "active" and movement.length_squared() < 0.001
		and attack_time <= 0.0 and not guarding and not combat.is_drinking())
	var step: float = maxf(0.0, delta) / IDLE_BLEND_TIME
	idle_blend = move_toward(idle_blend, 1.0 if can_idle else 0.0, step)
	if can_idle:
		idle_elapsed = fmod(idle_elapsed + maxf(0.0, delta), IDLE_WEIGHT_CYCLE)
	elif idle_blend <= 0.0:
		# Vuelve a arrancar desde postura neutral después de caminar/atacar.
		idle_elapsed = 0.0

# Pose calculable y comprobable sin alterar nunca la posición real del jugador.
func _idle_weight_pose(elapsed: float, blend: float) -> Dictionary:
	var phase: float = TAU * elapsed / IDLE_WEIGHT_CYCLE
	var strength: float = _light_ease(blend)
	var weight: float = sin(phase) * IDLE_WEIGHT_SHIFT * strength
	var inhale: float = 0.5 * (1.0 - cos(phase)) * strength
	# La ropa sigue el cuerpo con un retraso mínimo, sin cambiar el diseño.
	var fabric: float = (sin(phase - 0.55) - sin(-0.55)) * 0.75 * strength
	return {
		"head": Vector2(weight * 0.58, -inhale * 0.65),
		"torso": Vector2(weight, -inhale * 0.9),
		"hips": Vector2(weight * 0.20, 0.0),
		"feet": Vector2.ZERO,
		"shoulder_tilt": weight * 0.48,
		"fabric": Vector2(fabric, 0.0),
		"weapon": Vector2(weight * 0.88, -inhale * 0.85),
	}

# Separar cabeza, hombros, ropa y piernas permite mostrar el apoyo entre
# ambas piernas sin deslizar los pies, la sombra ni el origen de colisiones.
func _idle_sprite_offset(pose: Dictionary, row: int, column: int) -> Vector2:
	if row < 8:
		return (pose.head as Vector2).round()
	if row < 12:
		var shoulder: float = (float(column) - 5.5) / 5.5
		return ((pose.torso as Vector2) + Vector2(0.0, shoulder * float(pose.shoulder_tilt))).round()
	if row < 14:
		var edge: Vector2 = (pose.fabric as Vector2) if column <= 3 or column >= 8 else Vector2.ZERO
		return ((pose.torso as Vector2) + edge).round()
	if row < 16:
		return (pose.hips as Vector2).round()
	return Vector2.ZERO

# La carrera se sincroniza con el terreno recorrido, no con un reloj fijo.
# Si el jugador empuja contra un obstáculo, deja de mover las piernas.
# Ataques, bloqueo y bebida tienen prioridad visual sobre el ciclo.
func _advance_run(delta: float, moved_distance: float) -> void:
	var can_run: bool = (combat.status == "active" and moved_distance > 0.05
		and attack_time <= 0.0 and not guarding and not combat.is_drinking())
	var blend_step: float = maxf(0.0, delta) / RUN_BLEND_TIME
	run_blend = move_toward(run_blend, 1.0 if can_run else 0.0, blend_step)
	if can_run:
		run_distance = fposmod(run_distance + moved_distance, RUN_CYCLE_DISTANCE)
	elif run_blend <= 0.0:
		run_distance = 0.0

# Pose calculada de forma determinista: dos pasos alternados por ciclo,
# dos apoyos verticales suaves y brazos contrarios a la pierna que avanza.
func _run_cycle_pose(distance: float, blend: float) -> Dictionary:
	var phase: float = TAU * fposmod(distance, RUN_CYCLE_DISTANCE) / RUN_CYCLE_DISTANCE
	var strength: float = _light_ease(blend)
	var stride: float = sin(phase) * strength
	var bob: float = -RUN_BODY_BOB * pow(sin(phase), 2.0) * strength
	return {
		"head": Vector2(0.30 * stride, bob * 0.65),
		"torso": Vector2(0.55 * stride, bob),
		"left_arm": Vector2(0.0, RUN_ARM_SWING * stride),
		"right_arm": Vector2(0.0, -RUN_ARM_SWING * stride),
		"left_leg": Vector2(-0.60 * stride, -RUN_LEG_STRIDE * stride),
		"right_leg": Vector2(0.60 * stride, RUN_LEG_STRIDE * stride),
		"fabric": Vector2(0.95 * sin(phase - 0.50) * strength, bob * 0.60),
		"weapon": Vector2(0.50 * stride, bob * 0.70),
	}

# Las partes de la silueta original se desplazan por grupos, sin sustituir
# sprites ni mover el nodo. Las piernas se alternan y los brazos compensan.
func _run_sprite_offset(pose: Dictionary, row: int, column: int) -> Vector2:
	if row < 8:
		return (pose.head as Vector2).round()
	if row < 14:
		var body: Vector2 = pose.torso as Vector2
		if row <= 11 and column <= 2:
			return (body + (pose.left_arm as Vector2)).round()
		if row <= 11 and column >= 9:
			return (body + (pose.right_arm as Vector2)).round()
		if row >= 12 and (column <= 3 or column >= 8):
			return (body + (pose.fabric as Vector2)).round()
		return body.round()
	return (pose.left_leg as Vector2).round() if column <= 5 else (pose.right_leg as Vector2).round()

# Detecta arrancadas, frenadas y giros a partir del DESPLAZAMIENTO REAL.
# El input y _slide() ya ocurrieron: esta función nunca toca player ni pace.
# Si el jugador no avanza contra un obstáculo, se interpreta como detención.
func _advance_motion_transition(delta: float, displacement: Vector2) -> void:
	var available: bool = (combat.status == "active" and attack_time <= 0.0
		and not guarding and not combat.is_drinking())
	if not available:
		# No arrastrar una inclinación antigua a ataques, bloqueo ni pociones.
		motion_event = ""
		motion_event_elapsed = 0.0
		motion_was_moving = false
		motion_last_direction = Vector2.ZERO
		motion_from_direction = Vector2.ZERO
		motion_to_direction = Vector2.ZERO
		return
	var moving: bool = displacement.length() > 0.05
	var direction: Vector2 = displacement.normalized() if moving else Vector2.ZERO
	var next_event: String = ""
	if moving and not motion_was_moving:
		next_event = "start"
	elif not moving and motion_was_moving:
		next_event = "stop"
	elif moving and motion_was_moving and motion_last_direction.dot(direction) < MOTION_TURN_DOT:
		next_event = "turn"
	if not next_event.is_empty():
		motion_event = next_event
		motion_event_elapsed = 0.0
		motion_from_direction = motion_last_direction
		motion_to_direction = direction
	motion_was_moving = moving
	if moving:
		motion_last_direction = direction
	if not motion_event.is_empty():
		motion_event_elapsed = minf(MOTION_TRANSITION_TIME, motion_event_elapsed + maxf(0.0, delta))
		if motion_event_elapsed >= MOTION_TRANSITION_TIME:
			motion_event = ""

# Pulso que arranca y termina en postura neutra. Es lo bastante breve
# para sugerir aceleración visual sin simular una aceleración jugable.
func _motion_transition_pose(kind: String, elapsed: float, old_direction: Vector2, new_direction: Vector2) -> Dictionary:
	var progress: float = clampf(elapsed / MOTION_TRANSITION_TIME, 0.0, 1.0)
	var pulse: float = sin(PI * progress)
	var body: Vector2 = Vector2.ZERO
	var head: Vector2 = Vector2.ZERO
	var hips: Vector2 = Vector2.ZERO
	var fabric: Vector2 = Vector2.ZERO
	match kind:
		"start":
			body = new_direction * MOTION_LEAN_START * pulse
			head = new_direction * 1.5 * pulse
			hips = new_direction * 0.85 * pulse
			fabric = -new_direction * 1.7 * pulse
		"stop":
			body = old_direction * MOTION_LEAN_STOP * pulse
			head = old_direction * 1.35 * pulse
			hips = old_direction * 0.65 * pulse
			fabric = old_direction * 1.5 * pulse
		"turn":
			body = (new_direction - old_direction * 0.55) * MOTION_LEAN_TURN * pulse
			head = new_direction * 1.35 * pulse
			hips = -new_direction * 0.45 * pulse
			fabric = (old_direction - new_direction) * 1.25 * pulse
	return {
		"head": head, "torso": body, "hips": hips,
		"feet": Vector2.ZERO, "fabric": fabric,
		"weapon": body * 0.88,
	}

# El movimiento de torso, hombros y capa no altera las filas de los pies.
func _motion_transition_sprite_offset(pose: Dictionary, row: int, column: int) -> Vector2:
	if row < 8:
		return (pose.head as Vector2).round()
	if row < 12:
		return (pose.torso as Vector2).round()
	if row < 14:
		var cloth: Vector2 = (pose.fabric as Vector2) if column <= 3 or column >= 8 else Vector2.ZERO
		return ((pose.torso as Vector2) + cloth).round()
	if row < 16:
		return (pose.hips as Vector2).round()
	return Vector2.ZERO

func _hurt_visual_pose(time_left: float, direction: Vector2) -> Dictionary:
	if time_left <= 0.0 or direction.length_squared() < 0.0001:
		return {}
	var progress: float = 1.0 - clampf(time_left / HURT_VISUAL_DURATION, 0.0, 1.0)
	var pulse: float = sin(PI * progress)
	var torso: Vector2 = direction * (HURT_TORSO_SHIFT * pulse)
	return {
		"head": direction * (HURT_HEAD_SHIFT * pulse),
		"torso": torso,
		"fabric": direction * (0.7 * pulse),
		"weapon": torso,
		"feet": Vector2.ZERO,
	}

func _hurt_sprite_offset(pose: Dictionary, row: int, column: int) -> Vector2:
	if row < 8:
		return (pose.head as Vector2).round()
	if row < 12:
		return (pose.torso as Vector2).round()
	if row < 14:
		var cloth: Vector2 = (pose.fabric as Vector2) if column <= 3 or column >= 8 else Vector2.ZERO
		return ((pose.torso as Vector2) + cloth).round()
	return Vector2.ZERO # caderas, piernas y pies quedan apoyados

func _try_drink() -> bool:
	if guarding or attack_time > 0.0 or pulse_time > 0.0:
		combat.message = "No puedes beber mientras atacas o bloqueas."
		return false
	if not combat.drink():
		return false
	guarding = false
	pending_attack = ""
	pending_time = 0.0
	potion_buffer = 0.0
	combo_queued = false
	_save()
	return true

func _potion_step(delta: float) -> void:
	if potion_buffer <= 0.0:
		return
	if combat.is_drinking():
		potion_buffer = 0.0
		return
	if not (guarding or attack_time > 0.0 or pulse_time > 0.0 or parry_time > 0.0 or mace_charging):
		potion_buffer = 0.0
		_try_drink()
		return
	# Sigue ocupado: se espera hasta que expire el búfer y entonces se avisa.
	potion_buffer = maxf(0.0, potion_buffer - delta)
	if potion_buffer <= 0.0:
		combat.message = "No puedes beber mientras atacas o bloqueas."

func _buffered_attack_step(delta: float) -> void:
	pending_time = maxf(0.0, pending_time - delta)
	if pending_time <= 0.0:
		pending_attack = ""
	if combat.is_drinking():
		combo_queued = false
		if combat.drink_time > DRINK_INPUT_WINDOW:
			pending_attack = ""
			pending_time = 0.0
		return
	if pending_attack == "light" and (light_combo_step == 1 or _finisher_ready()) and attack_time > 0.0 and attack_time <= COMBO_WINDOW:
		# La segunda pulsación usa el búfer existente y no gasta estamina aún.
		combo_queued = true
		pending_attack = ""
		pending_time = 0.0
		return
	if pending_attack == "heavy" and heavy_combo_step == 1 and not is_mace() and attack_time > 0.0 and attack_time <= HEAVY_COMBO_WINDOW:
		heavy_queued = true
		pending_attack = ""
		pending_time = 0.0
		return
	if pending_attack == "light" and light_combo_step >= 2 and attack_time > 0.0:
		# Fuera del remate, ningún golpe extra se cuela por el búfer.
		pending_attack = ""
		pending_time = 0.0
		return
	if pending_attack.is_empty() or attack_time > 0.0 or pulse_time > 0.0 or guarding or mace_charging:
		return
	var started := false
	if pending_attack == "pulse":
		started = _start_pulse()
	elif pending_attack == "heavy" and is_mace():
		started = _begin_mace_charge()
	else:
		started = _start_attack(pending_attack == "heavy")
	if started:
		pending_attack = ""
		pending_time = 0.0

func _start_pulse() -> bool:
	if parry_time > 0.0:
		return false
	var cost := Fork.SAP_PULSE_COST if _edge_reward() else Combat.PULSE_COST
	if _level_upgrade(Upgrade.EFFICIENT_PULSE):
		cost = maxf(0.0, cost - Upgrade.EFFICIENT_PULSE_DISCOUNT)
	if not combat.spend_pulse(cost):
		if combat.mana < cost:
			combat.message = "Maná insuficiente para el pulso."
		return false
	pulse_time = PULSE_DURATION
	pulse_direction = aim
	remote_pulse_origin = Vector2.INF
	if parry_followup > 0.0 and _level_upgrade(Upgrade.REMOTE_PULSE) and not parry_target.is_empty() and int(parry_target.hp) > 0:
		remote_pulse_origin = parry_target.position
	parry_followup = 0.0
	combat.message = "Pulso"
	var origin := _pulse_origin()
	var water := _level_upgrade(Upgrade.WATER_PULSE)
	var embers := _level_upgrade(Upgrade.EMBER_PULSE)
	if water:
		for index: int in grass_fires.keys():
			if _pulse_reaches(origin, fire_grass[index]):
				grass_fires.erase(index)
	var opened_niche := false
	var opened_sendero_niche := false
	if zone == Zones.STONES and not sendero_events.is_empty() and not sendero_events.get("mojon_open", false):
		var to_mojon := SenderoEvents.MOJON - player
		if to_mojon.length() <= PULSE_REACH and aim.dot(to_mojon.normalized()) >= 0.5 and not _path_blocked(player, SenderoEvents.MOJON):
			sendero_events["mojon_open"] = true
			opened_sendero_niche = true
	if zone == Zones.LOOKOUT and not lookout_niche_open:
		var rune_direction := Zones.LOOKOUT_RUNE - player
		if rune_direction.length() <= PULSE_REACH and aim.dot(rune_direction.normalized()) >= 0.5 and not _path_blocked(player, Zones.LOOKOUT_RUNE):
			lookout_niche_open = true
			opened_niche = true
	for index in enemies.size():
		var enemy := enemies[index]
		if not _enemy_available(index) or not _pulse_reaches(origin, enemy.position):
			continue
		if not _beetle_guard_blocking(index, origin).is_empty():
			combat.message = "Las placas bloquean el pulso."
			continue
		if water:
			wet_enemies[index] = WET_DURATION
		if embers and burns.has(index):
			_apply_burn(index)
			if combat.status != "active":
				return true
		if enemy.hp <= 0:
			continue
		_set_upgrade_charge(Upgrade.SAP_ECHO, true)
		if enemy.phase == "stone_tell":
			_open_stone_flank(enemy)
			combat.message = "Golpe interrumpido. Flanco expuesto."
		elif enemy.phase in ["tell", "spit_tell"]:
			enemy.phase = "stun"
			enemy.time = HEAVY_STUN
			enemy.duration = HEAVY_STUN
			combat.message = "Salto interrumpido."
	if _upgrade_is_charged(Upgrade.SAP_ECHO):
		combat.message = "Eco listo: tu próximo ligero se potencia."
	_save()
	if opened_sendero_niche:
		if save_error.is_empty():
			combat.message = "El mojón resuena. El nicho de savia queda abierto."
		else:
			sendero_events.erase("mojon_open")
		_sync()
	if opened_niche:
		if save_error.is_empty():
			_configure_zone()
			combat.message = "El mojón resuena. El nicho se abre."
		else:
			lookout_niche_open = false
		_sync()
	return true

func _pulse_reaches(origin: Vector2, point: Vector2) -> bool:
	var offset := point - origin
	return offset.length() <= PULSE_REACH and aim.dot(offset.normalized()) >= 0.5 and not _path_blocked(origin, point)

func pulse_color() -> Color:
	return Color("91d8fa") if _level_upgrade(Upgrade.WATER_PULSE) else Color("ff9b58") if _level_upgrade(Upgrade.EMBER_PULSE) else Color(0.42, 0.94, 0.90)

func _pulse_origin() -> Vector2:
	return player if remote_pulse_origin == Vector2.INF else remote_pulse_origin

func _start_parry() -> bool:
	if not counter_style or parry_time > 0.0 or parry_recovery > 0.0 or pulse_time > 0.0 or mace_charging:
		return false
	var cancel := attack_time > 0.0 and attack_resolved and second_light_connected and _level_upgrade(Upgrade.CUT_AND_PARRY)
	if attack_time > 0.0 and not cancel:
		return false
	if not combat.spend_parry(PARRY_COST):
		return false
	attack_time = 0.0
	light_combo_step = 0
	heavy_combo_step = 0
	heavy_queued = false
	combo_queued = false
	pending_attack = ""
	pending_time = 0.0
	potion_buffer = 0.0
	parry_followup = 0.0
	parry_facing = aim
	parry_time = PARRY_WINDOW
	combat.message = "Parry"
	_sync()
	return true

func _advance_parry(delta: float) -> void:
	parry_recovery = maxf(0.0, parry_recovery - delta)
	if parry_time > 0.0:
		var elapsed_after_window := maxf(0.0, delta - parry_time)
		parry_time = maxf(0.0, parry_time - delta)
		if parry_time <= 0.0:
			parry_recovery = maxf(0.0, PARRY_RECOVERY - elapsed_after_window)
			combat.message = "Parry fallido."
	parry_followup = maxf(0.0, parry_followup - delta)
	parry_flash = maxf(0.0, parry_flash - delta)
	if parry_followup == 0.0:
		parry_target = {}

func _clear_parry() -> void:
	parry_time = 0.0
	parry_recovery = 0.0
	parry_followup = 0.0
	parry_target = {}
	parry_flash = 0.0
	second_light_connected = false
	remote_pulse_origin = Vector2.INF

func _parry_step(direction: Vector2) -> void:
	var side := attack_direction.orthogonal()
	var sideways := direction.dot(side)
	if absf(sideways) >= 0.25:
		player = _slide(player, side * signf(sideways) * PARRY_STEP_DISTANCE, PLAYER_RADIUS)

func _update_aim() -> void:
	if pad_aim:
		for device in Input.get_connected_joypads():
			var stick := Vector2(Input.get_joy_axis(device, JOY_AXIS_RIGHT_X), Input.get_joy_axis(device, JOY_AXIS_RIGHT_Y))
			if stick.length() > 0.25:
				aim = stick.normalized()
				break
	else:
		var on_screen := get_local_mouse_position()
		# En la vista 3D el ratón señala un punto del suelo en perspectiva: se convierte a la arena.
		var target: Vector2 = vista.ground_point(get_viewport().get_mouse_position()) if is_instance_valid(vista) else on_screen
		if target.distance_to(player) > 3:  # sin franja inferior: los botones de la HUD ya consumen sus clics
			aim = player.direction_to(target)

## follow_up: el remate (ligero) o el segundo pesado (pesado).
## Daño del mazazo a `distance` del centro: entero en el centro, la mitad en el borde.
func mace_slam_damage(base: int, distance: float, reach: float) -> int:
	return maxi(1, roundi(base * lerpf(1.0, MACE_SLAM_EDGE_RATIO, clampf(distance / reach, 0.0, 1.0))))

func mace_charge() -> float:
	return clampf(mace_charge_time / MACE_CHARGE_FULL, 0.0, 1.0)

func _heavy_held() -> bool:
	return Input.is_action_pressed("heavy")

func _begin_mace_charge() -> bool:
	if parry_time > 0.0:
		return false
	var cost := Combat.HEAVY_COST * MACE_STAMINA_RATIO * (Forge.STAMINA_RATIO if weapon_addons.has("stamina") else 1.0)
	if not combat.spend_attack(true, cost):
		return false
	if parry_followup > 0.0:  # Contraataque: tras el parry sale cargado al instante
		attack_charge = 1.0
		return _start_attack(true, false, false, true)
	mace_charging = true
	mace_charge_time = mace_stored_charge * MACE_CHARGE_FULL
	mace_stored_charge = 0.0
	mace_charge_paid = cost
	return true

func _mace_charge_step(delta: float) -> void:
	if not mace_charging:
		return
	if combat.guard_break > 0.0:
		_cancel_mace_charge()
		return
	if _heavy_held():
		mace_charge_time += delta
	if not _heavy_held() or mace_charge_time >= MACE_CHARGE_FULL + MACE_CHARGE_HOLD:
		_release_mace_charge()

func _release_mace_charge() -> void:
	var charge := mace_charge()
	_cancel_mace_charge()
	attack_charge = charge
	_start_attack(true, false, false, true)

func _cancel_mace_charge() -> void:
	mace_charging = false
	mace_charge_time = 0.0
	mace_charge_paid = 0.0

func _start_attack(heavy: bool, second_light: bool = false, follow_up: bool = false, prepaid: bool = false) -> bool:
	if parry_time > 0.0:
		return false
	var impulse := heavy and not follow_up and _upgrade_is_charged(Upgrade.IMPULSE)
	var heavy_cost := Upgrade.IMPULSE_HEAVY_COST if impulse else Combat.HEAVY_COST
	if heavy and follow_up:
		heavy_cost = Combat.HEAVY_COST * HEAVY_SECOND_COST_RATIO
	var endurance := Forge.STAMINA_RATIO if weapon_addons.has("stamina") else 1.0
	if is_mace():
		endurance *= MACE_STAMINA_RATIO
	if not prepaid and not combat.spend_attack(heavy, heavy_cost * endurance, Combat.LIGHT_COST * endurance):
		return false
	attack_has_echo = not heavy and _upgrade_is_charged(Upgrade.SAP_ECHO)
	var spent_upgrade := impulse or attack_has_echo
	if spent_upgrade:
		_set_upgrade_charge(Upgrade.IMPULSE if impulse else Upgrade.SAP_ECHO, false)
	attack_heavy = heavy
	attack_has_embers = heavy and not follow_up and parry_followup > 0.0 and _level_upgrade(Upgrade.EMBER_HEAVY)
	attack_direction = aim
	attack_riposte = not heavy and parry_followup > 0.0
	riposte_target = _find_riposte_target() if attack_riposte else -1
	if attack_riposte and _level_upgrade(Upgrade.SIDESTEP_PARRY):
		_advance_riposte(0.0)
		_parry_step(Input.get_vector("move_left", "move_right", "move_up", "move_down"))
	parry_followup = 0.0
	second_light_connected = false
	if heavy or not (second_light or follow_up):
		first_light_connected = false
	light_combo_step = 0 if heavy else (3 if follow_up else (2 if second_light else 1))
	heavy_combo_step = (2 if follow_up else 1) if heavy else 0
	combo_queued = false
	heavy_queued = false
	if heavy:
		attack_duration = HEAVY_SECOND_DURATION if follow_up else 0.69
		attack_impact = HEAVY_SECOND_IMPACT if follow_up else HEAVY_IMPACT_TIME
	else:
		attack_duration = FINISHER_DURATION if follow_up else (COMBO_SECOND_DURATION if second_light else 0.28)
		attack_impact = FINISHER_IMPACT if follow_up else (COMBO_SECOND_IMPACT if second_light else 0.095)
		if is_mace():
			attack_duration = MACE_LIGHT_SECOND_DURATION if second_light else MACE_LIGHT_FIRST_DURATION
			attack_impact = MACE_LIGHT_SECOND_IMPACT if second_light else MACE_LIGHT_FIRST_IMPACT
	attack_time = attack_duration
	attack_resolved = false
	save_pending = true
	if spent_upgrade:
		_save()
	return true

func _find_riposte_target() -> int:
	var best := -1
	var parried_index := -1
	var best_score := -INF
	var reach := LIGHT_FIRST_REACH + ENEMY_RADIUS + RIPOSTE_ADVANCE_DISTANCE
	for index in enemies.size():
		if not _enemy_available(index) or enemies[index].hp <= 0:
			continue
		var offset: Vector2 = enemies[index].position - player
		var distance := offset.length()
		if distance > reach or _path_blocked(player, enemies[index].position):
			continue
		if is_same(enemies[index], parry_target):
			parried_index = index
		var alignment := 1.0 if offset.is_zero_approx() else attack_direction.dot(offset.normalized())
		if alignment < RIPOSTE_AIM_THRESHOLD:
			continue
		var score := alignment - 0.12 * distance / reach
		if score > best_score:
			best = index
			best_score = score
	return best if best >= 0 else parried_index

func _advance_riposte(step_budget: float) -> void:
	if riposte_target < 0 or not _enemy_available(riposte_target):
		return
	var target: Vector2 = enemies[riposte_target].position
	if _path_blocked(player, target):
		return
	var direction := player.direction_to(target)
	var gap := player.distance_to(target) - RIPOSTE_STOP_DISTANCE
	if gap > 0.0 and step_budget > 0.0:
		player = _slide(player, direction * minf(gap, step_budget), PLAYER_RADIUS)
		_separate_player()
	if not player.is_equal_approx(target):
		attack_direction = player.direction_to(target)

func _advance_attack(delta: float) -> void:
	if attack_time <= 0.0:
		return
	var previous_elapsed := attack_duration - attack_time
	var elapsed := previous_elapsed + delta
	attack_time = maxf(0.0, attack_time - delta)
	if attack_riposte and not attack_resolved:
		var step_fraction := (minf(elapsed, attack_impact) - previous_elapsed) / attack_impact
		_advance_riposte(RIPOSTE_ADVANCE_DISTANCE * step_fraction)
	if not attack_resolved and elapsed >= attack_impact:
		attack_resolved = true
		_resolve_attack()
	if attack_time <= 0.0:
		# El golpe encadenado inicia al terminar el anterior y paga su coste aparte.
		if combo_queued and light_combo_step in [1, 2] and combat.status == "active":
			if _start_attack(false, light_combo_step == 1, light_combo_step == 2):
				return
		elif heavy_queued and heavy_combo_step == 1 and combat.status == "active":
			if _start_attack(true, false, true):
				return
		light_combo_step = 0
		heavy_combo_step = 0
		heavy_queued = false
		combo_queued = false

func _sweep_contacts(target: Vector2, reach: float, aim_threshold: float, radius: float) -> bool:
	var offset := target - player
	if offset.length_squared() > (reach + radius) * (reach + radius):
		return false
	if offset.length_squared() <= radius * radius:
		return true
	if attack_direction.dot(offset.normalized()) >= aim_threshold:
		return true
	# Un borde del barrido también corta si toca el cuerpo del enemigo.
	var angle := acos(aim_threshold) * signf(attack_direction.cross(offset))
	if is_zero_approx(angle):
		return false
	var edge := attack_direction.rotated(angle) * reach
	var contact := Geometry2D.get_closest_point_to_segment(offset, Vector2.ZERO, edge)
	return offset.distance_squared_to(contact) <= radius * radius

func _resolve_attack() -> void:
	var light_second := light_combo_step == 2
	var finisher := light_combo_step == 3
	var reach := 92.0 if attack_heavy else (FINISHER_REACH if finisher else (LIGHT_SECOND_REACH if light_second else LIGHT_FIRST_REACH))
	var mace_light := is_mace() and not attack_heavy
	var mace_slam := is_mace() and attack_heavy
	if mace_light:
		reach = MACE_LIGHT_REACH
	elif mace_slam:
		reach = lerpf(MACE_SLAM_RADIUS_MIN, MACE_SLAM_RADIUS_MAX, attack_charge)
	# Golpe de escudo: el ligero sigue siendo ligero (alcance, animación), pero pega y activa lo del pesado.
	var bash := not attack_heavy and shield_bash_time > 0.0
	if bash:
		shield_bash_time = 0.0
	var heavy_effects := attack_heavy or bash
	var heavy_damage := HEAVY_SECOND_DAMAGE if heavy_combo_step == 2 else HEAVY_DAMAGE
	if mace_slam:
		heavy_damage = roundi(lerpf(MACE_SLAM_DAMAGE_MIN, MACE_SLAM_DAMAGE_MAX, attack_charge))
	var damage := heavy_damage if heavy_effects else (FINISHER_DAMAGE if finisher else (COMBO_SECOND_DAMAGE if light_second else LIGHT_FIRST_DAMAGE))
	if mace_light and not heavy_effects:
		damage = MACE_LIGHT_SECOND_DAMAGE if light_second else MACE_LIGHT_FIRST_DAMAGE
	if heavy_effects and _level_upgrade(Upgrade.HEAVY_EDGE):
		damage += Upgrade.HEAVY_EDGE_DAMAGE
	elif not heavy_effects and _level_upgrade(Upgrade.LIGHT_EDGE):
		damage += Upgrade.LIGHT_EDGE_DAMAGE
	if heavy_effects and grove_cache_found:
		damage += Upgrade.ROOT_EDGE_DAMAGE
	if weapon_addons.has("edge"):  # Filo: lo mismo que Filo ligero o Peso contundente
		damage += Upgrade.HEAVY_EDGE_DAMAGE if heavy_effects else Upgrade.LIGHT_EDGE_DAMAGE
	var echo := not attack_heavy and attack_has_echo
	attack_has_echo = false
	if echo:
		damage = roundi(damage * Upgrade.ECHO_DAMAGE_MULTIPLIER)
	var retaliation := heavy_effects and combat.pact_charged
	if retaliation:
		damage = roundi(damage * Combat.PACT_DAMAGE_MULTIPLIER)
		combat.pact_charged = false
		combat.message = "Represalia consumida."
	var aim_threshold := 0.44 if attack_heavy else (FINISHER_AIM_THRESHOLD if finisher else (LIGHT_SECOND_AIM_THRESHOLD if light_second else LIGHT_FIRST_AIM_THRESHOLD))
	if mace_light:
		aim_threshold = MACE_LIGHT_AIM_THRESHOLD
	elif mace_slam:
		aim_threshold = -1.0 # la onda golpea alrededor
		mace_wave = {"position": player, "radius": reach}
	var mace_fire := mace_slam and weapon_addons.has("fire") and attack_charge >= 1.0  # Fuego en el mazo: solo la carga completa
	var whirl := mace_slam and attack_charge >= 1.0 and _level_upgrade(Upgrade.WHIRL)
	if mace_slam and attack_charge >= 1.0 and _level_upgrade(Upgrade.TREMOR):
		tremor = {"position": player, "radius": reach, "time": Upgrade.TREMOR_DURATION, "touched": []}
	var embers := attack_has_embers or mace_fire or (not is_mace() and weapon_addons.has("fire") and (finisher or (attack_heavy and heavy_combo_step == 2)))
	attack_has_embers = false
	if embers:
		for index in fire_grass.size():
			var patch := fire_grass[index]
			if player.distance_to(patch) <= reach + GRASS_RADIUS and attack_direction.dot(player.direction_to(patch)) >= aim_threshold and not _path_blocked(player, patch):
				_ignite_grass(index)
	# Only ice that was already present can break on this swing.
	var frozen_targets: Array[int] = []
	for index: int in chilled_enemies:
		if _enemy_ice_rate(index) == 0.0:
			frozen_targets.append(index)
	if light_second and not attack_heavy and _level_upgrade(Upgrade.GALE_CUT):
		_resolve_gale_cut(aim_threshold)
		if combat.status != "active":
			return
	var broke_bud := false
	if _sap_bud_active() and sap_bud_rest_time > 0.0:
		if _sweep_contacts(sap_bud, reach, aim_threshold, SAP_BUD_RADIUS) and not _path_blocked(player, sap_bud):
			sendero_events[_sap_bud_defeat_flag()] = true
			broke_bud = true
			combat.message = "Brote derrotado. Se acabaron los pulsos de savia."
	_cut_weaver_threads(reach, aim_threshold)
	var hits := 0
	var burned: Array[int] = []
	var defeated_now: Array[int] = []
	for index in enemies.size():
		var enemy := enemies[index]
		if not _enemy_available(index) or enemy.hp <= 0:
			continue
		if not _sweep_contacts(enemy.position, reach, aim_threshold, ENEMY_RADIUS):
			continue
		if _path_blocked(player, enemy.position):
			continue
		var guard := _beetle_guard_blocking(index, player)
		if not guard.is_empty():
			combat.message = "Las placas bloquean el golpe. Busca el flanco."
			impact_sparks.append({"position": Vector2(guard.position) + Vector2(guard.facing) * ENEMY_RADIUS, "time": HIT_FLASH_DURATION})
			continue
		hits += 1
		var stone := _is_stone_sentinel(index)
		var facing_player: bool = Vector2(enemy.facing).dot(Vector2(enemy.position).direction_to(player)) >= 0.5
		var planted: bool = enemy.phase == "beetle_guard"
		var armored: bool = facing_player and stone and enemy.phase != "stone_recover"
		var base := mace_slam_damage(damage, player.distance_to(enemy.position), reach) if mace_slam else damage
		var dealt := maxi(1, roundi(base * STONE_ARMOR_RATIO)) if armored else base
		if duel_marks.has(index):
			dealt = roundi(dealt * Upgrade.DUEL_MARK_MULTIPLIER)
		if bash and enemy.phase == "stun" and _synergy("Golpe tras la onda"):
			dealt = roundi(dealt * Upgrade.BASH_AFTER_WAVE_MULTIPLIER)
		var shatters_ice := frozen_targets.has(index)
		if shatters_ice:
			dealt = roundi(dealt * ICE_SHATTER_DAMAGE_MULTIPLIER)
			chilled_enemies[index].time = 0.0
		var applied := mini(enemy.hp, dealt)
		if armored:
			combat.message = "La coraza amortigua el golpe."
		enemy.hp -= applied
		if enemy.phase == "weave":
			enemy.phase = "stun"
			enemy.time = 0.48
		enemy.hit_flash = HIT_FLASH_DURATION
		# Retroceso lejos del jugador, sujeto a los bordes y al tronco.
		var push := KNOCKBACK_HEAVY if heavy_effects else KNOCKBACK_LIGHT
		if mace_light and not heavy_effects:
			push = MACE_PUSH_SECOND * (2.0 if weapon_addons.has("wind") else 1.0) if light_second else MACE_PUSH_FIRST
		var old_position: Vector2 = enemy.position
		if not stone and zone != Zones.RIDGE and enemy.phase not in ["dash_tell", "dash"]:
			if mace_light and not heavy_effects:
				_mace_push(index, player, push, defeated_now)
			else:
				enemy.position = _slide(old_position, player.direction_to(old_position) * push, ENEMY_RADIUS)
			if whirl and player.distance_to(old_position) >= reach * 0.5:
				var pulled := _slide(enemy.position, enemy.position.direction_to(player) * enemy.position.distance_to(player) * Upgrade.WHIRL_PULL, ENEMY_RADIUS)
				whirl_trails.append({"from": enemy.position, "to": pulled, "time": WHIRL_TRAIL_TIME})
				enemy.position = pulled
		if enemy.phase == "air":
			# Evita que la interpolación del salto borre el retroceso al cuadro siguiente.
			enemy.from += enemy.position - old_position
		var interrupted := attack_heavy and _shows_heavy_interrupt(index)
		impact_sparks.append({
			"position": enemy.position,
			"time": INTERRUPT_FLASH_DURATION if interrupted else HIT_FLASH_DURATION,
			"heavy_interrupt": interrupted,
		})
		hitstop_remaining = maxf(hitstop_remaining, HITSTOP_HEAVY if heavy_effects else HITSTOP_LIGHT)
		_alert_enemy(index, exploration)
		if exploration:
			quiet_time = 0.0
		var cut_interrupts: bool = _has_upgrade(Upgrade.BREAKING_CUT) and light_second and not attack_heavy and enemy.phase == "tell"
		if (attack_heavy and (enemy.phase == "chase" or planted or _heavy_interrupts(enemy))) or cut_interrupts:
			enemy.phase = "stun"
			enemy.time = Upgrade.CUT_STUN if cut_interrupts else (lerpf(MACE_SLAM_STUN_MIN, MACE_SLAM_STUN_MAX, attack_charge) if mace_slam else HEAVY_STUN)
			enemy.duration = enemy.time
		var damage_color := Color("efb4ec") if retaliation else (Color("9ce3d2") if echo else Color("f7da9a"))
		_float_damage(enemy.position, applied, Color("c8f0ff") if shatters_ice else damage_color)
		if enemy.hp == 0:
			if not defeated_now.has(index):  # Choque puede haberlo derrotado ya
				defeated_now.append(index)
		else:
			if embers:
				burned.append(index)
			if weapon_addons.has("water"):
				wet_enemies[index] = WET_DURATION
			if not tremor.is_empty() and mace_slam:
				tremor.touched.append(index)
	var was_broken := trunk_broken
	var grove_was_broken := grove_trunk_broken
	var trunk := _trunk_bounds()
	var trunk_point := player.clamp(trunk.position, trunk.end)
	if attack_heavy and _trunk_present() and player.distance_to(trunk_point) <= reach and attack_direction.dot(player.direction_to(trunk_point)) > aim_threshold:
		if _has_grove_shortcut():
			grove_trunk_broken = true
			paths_dirty = true
			combat.message = "Tronco roto. El atajo entre los claros está abierto."
		else:
			trunk_broken = true
			combat.message = "Tronco roto. El centro queda abierto."
	if hits > 0:
		second_light_connected = light_second and not attack_heavy
		if second_light_connected and is_mace() and _level_upgrade(Upgrade.INERTIA):
			mace_stored_charge = maxf(mace_stored_charge, Upgrade.INERTIA_CHARGE)
		first_light_connected = first_light_connected or (light_combo_step == 1 and not attack_heavy)
		if not attack_heavy and light_second and _has_upgrade(Upgrade.IMPULSE):
			_set_upgrade_charge(Upgrade.IMPULSE, true)
			combat.message = "Impulso listo: tu próximo pesado cuesta 35 de estamina."
		combat.register_effective_attack()
		combat.gain_mana((10.0 if attack_heavy else 5.0) + minf(hits - 1, 2.0) * 2.0 + (Forge.SAP_MANA if weapon_addons.has("sap") else 0.0))
		if _register_defeats(defeated_now):
			return
		for index in burned:
			_apply_burn(index)
			if mace_fire:  # el mazazo cargado deja dos cargas de golpe
				_apply_burn(index)
		_save()
		if upgrade_pending():
			_sync()
	elif broke_bud or retaliation or (trunk_broken and not was_broken) or (grove_trunk_broken and not grove_was_broken):
		_save()
	if broke_bud and not save_error.is_empty():
		sendero_events.erase(_sap_bud_defeat_flag())
	if grove_trunk_broken != grove_was_broken and not save_error.is_empty():
		grove_trunk_broken = grove_was_broken
		paths_dirty = true

func essence_counts() -> Dictionary:
	return essences.duplicate()

func _drop_essences(index: int) -> void:
	var dropped: Array[String] = []
	if burns.has(index):
		dropped.append("fire")
	if wet_enemies.has(index):
		dropped.append("water")
	if gale_marks.has(index):
		dropped.append("wind")
	gale_marks.erase(index)
	for i in dropped.size():
		var key := dropped[i]
		essences[key] += 1
		floating_text.append({"position": enemies[index].position + Vector2(-14, -54 - 16 * i), "amount": "+1 " + ESSENCE_NAMES[key], "color": ESSENCE_COLORS[key], "time": 0.9})

func _register_defeats(defeated_now: Array[int]) -> bool:
	if defeated_now.is_empty():
		return false
	var first_group_was_defeated := _first_group_defeated()
	var linde_was_cleared := _edge_reward()
	var slope_was_cleared := _slope_cleared()
	var guardian_was_cleared := _guardian_cleared()
	for index in defeated_now:
		_drop_essences(index)
		burns.erase(index)
		burn_blast_cooldowns.erase(index)
		wet_enemies.erase(index)
		chilled_enemies.erase(index)
		combat.mark_defeated(index, enemies.size(), not exploration)
		if not run_progress.is_empty():
			var at: Vector2 = enemies[index].position
			run_progress.drops.append([index, at.x, at.y, zone])
	if _level_upgrade(Upgrade.SAVIA_HUNTER):
		combat.gain_mana(defeated_now.size() * Upgrade.SAVIA_HUNTER_MANA)
	if zone == Zones.RIDGE and _ram_index() in defeated_now:
		_finish_route("won")
		return true
	if campaign_route and not guardian_was_cleared and _guardian_cleared():
		if not ascent_enabled:
			_finish_route("won")
			return true
		combat.message = "Guardián vencido. Extrae o asciende con el botín en riesgo."
	if campaign_route and not first_group_was_defeated and _first_group_defeated():
		combat.message = "Recogiste 1 madera. Elige una mejora para esta expedición."
		pending_attack = ""
		pending_time = 0.0
		potion_buffer = 0.0
		combo_queued = false
	elif not linde_was_cleared and _edge_reward():
		combat.message = "+%d madera · Pulso de savia" % (2 if mixed_linde else 1)
	elif not slope_was_cleared and _slope_cleared():
		combat.message = "+1 madera · Extrae al final del sendero."
	if zone == Zones.TRIAL and upgrade_pending():
		combat.message = "Ruinas despejadas. Elige tu segunda mejora."
		pending_attack = ""
		pending_time = 0.0
		potion_buffer = 0.0
		combo_queued = false
	return false


func _configure_fire_trial() -> void:
	attack_has_embers = false
	fire_grass.clear()
	fire_water = Vector2.INF
	splash_time = 0.0
	player_wet_time = 0.0
	sap_bud = Vector2.INF
	sap_bud_flee_time = 0.0
	sap_bud_rest_time = 0.0
	sap_escape_path.clear()
	sap_pulse_time = SAP_PULSE_FIRST_DELAY
	sap_pulse_flash = 0.0
	sap_haste.clear()
	if _has_grove_shortcut() and not sendero_events.is_empty() and (layout_seed & 2) == 0:
		var spawn: Array = _forest_plan().spawns[0]
		sap_bud = _clear_terrain_position(Vector2(spawn[0] + 38, spawn[1]), SAP_BUD_RADIUS)
	elif zone == Zones.CROSSING and sendero_events.get("enemy_prototypes", false) and int(forest_crossing.get("v", 0)) == ForestRoom.DUO_CROSSING_VERSION:
		var spawn: Array = forest_crossing.spawns[0]
		if spawn[1] != forest_crossing.defender[1]:
			sap_bud = _clear_terrain_position(Vector2(spawn[0] + 38, spawn[1]), SAP_BUD_RADIUS)
	grass_fires.clear()
	burns.clear()
	burn_blast_cooldowns.clear()
	wet_enemies.clear()
	gale_marks.clear()
	chilled_enemies.clear()
	duel_marks.clear()
	fire_blasts.clear()
	lightning_arcs.clear()
	gale_flash.clear()
	fire_pulse = 0.0
	if zone != Zones.FOREST or int(run_progress.get("v", 0)) < RunProgress.EMBER_VERSION:
		return
	# A deterministic pocket of walkable ground in the generated clear.
	for y in [365, 420, 310, 475, 255, 200, 530, 145]:
		for x in range(285, 870, 35):
			var center := Vector2(x, y)
			if _path_blocked(center + Vector2(-45, 0), center + Vector2(86, 0), WATER_RADIUS):
				continue
			fire_grass.assign([center + Vector2(-45, 0), center, center + Vector2(45, 0)])
			fire_water = center + Vector2(86, 0)
			return

func _ignite_grass(index: int) -> void:
	if grass_fires.has(index):
		return
	if fire_grass[index].distance_to(fire_water) <= GRASS_RADIUS + WATER_RADIUS:
		return
	grass_fires[index] = FIRE_DURATION

## Empuje del mazo: aleja al enemigo de `from`. Con Choque, estrellarlo contra una roca u otro enemigo duele.
## Quien lo llame corrige `from` si el enemigo va en el aire (el bucle del ataque ya lo hace).
func _mace_push(index: int, from: Vector2, distance: float, defeated_now: Array[int]) -> void:
	var enemy := enemies[index]
	var start: Vector2 = enemy.position
	var direction := from.direction_to(start)
	if not _level_upgrade(Upgrade.CRASH):
		enemy.position = _slide(start, direction * distance, ENEMY_RADIUS)
		return
	# Choque: cualquier enemigo en el camino del empujón (un poco más allá) lo frena al tocarlo.
	var length := distance + CRASH_MARGIN
	var travel := distance
	var struck: Array[int] = []
	var touch := ENEMY_RADIUS * 2.0
	for other in enemies.size():
		if other == index or not _enemy_available(other) or enemies[other].hp <= 0:
			continue
		var to_other: Vector2 = Vector2(enemies[other].position) - start
		var along := to_other.dot(direction)
		var side := absf(to_other.cross(direction))
		if along <= 0.0 or side >= touch:
			continue
		var contact := along - sqrt(touch * touch - side * side)  # donde se tocan los dos círculos
		if contact <= length:
			struck.append(other)
			travel = minf(travel, maxf(0.0, contact))
	var crashed := not struck.is_empty() or _path_blocked(start, start + direction * length, ENEMY_RADIUS)  # el borde del campo no cuenta
	enemy.position = _slide(start, direction * travel, ENEMY_RADIUS)
	if crashed:
		enemy.position = _slide(enemy.position, -direction * CRASH_BOUNCE, ENEMY_RADIUS)
		hitstop_remaining = maxf(hitstop_remaining, HITSTOP_CRASH)
		for other in struck:
			_crash_hit(other, defeated_now)
		_crash_hit(index, defeated_now)

func _crash_hit(index: int, defeated_now: Array[int]) -> void:
	var enemy := enemies[index]
	var applied := mini(enemy.hp, Upgrade.CRASH_DAMAGE)
	enemy.hp -= applied
	enemy.hit_flash = HIT_FLASH_DURATION
	_float_damage(enemy.position, applied, Color("f7da9a"))
	impact_sparks.append({"position": enemy.position, "time": INTERRUPT_FLASH_DURATION, "heavy_interrupt": true, "crash": true})
	if enemy.hp == 0:
		if not defeated_now.has(index):
			defeated_now.append(index)
	elif enemy.phase != "stun" or float(enemy.time) < Upgrade.CRASH_STUN:  # nunca acorta un aturdimiento más largo
		_stun_enemy(index, Upgrade.CRASH_STUN)

func _apply_burn(index: int) -> void:
	if not _enemy_available(index) or enemies[index].hp <= 0:
		return
	var effect: Dictionary = burns.get(index, {"stacks": 0, "tick": BURN_TICK})
	effect.stacks = mini(int(effect.stacks) + 1, FIRE_STACK_LIMIT)
	effect.time = BURN_DURATION
	burns[index] = effect
	_try_burn_blast(index)

func _try_burn_blast(index: int) -> void:
	if combat.status != "active" or not burns.has(index) or burn_blast_cooldowns.has(index):
		return
	if int(burns[index].stacks) < FIRE_STACK_LIMIT:
		return
	burn_blast_cooldowns[index] = BURN_BLAST_COOLDOWN
	var at: Vector2 = enemies[index].position
	fire_blasts.append({"position": at, "time": 0.28})
	var defeated_now: Array[int] = []
	var spread := _level_upgrade(Upgrade.EMBER_SPREAD)
	for nearby in enemies.size():
		if not _enemy_available(nearby):
			continue
		var target: Vector2 = enemies[nearby].position
		if at.distance_to(target) <= FIRE_BLAST_RADIUS and not _path_blocked(at, target):
			_damage_enemy_with_element(nearby, 10, ELEMENT_FIRE, defeated_now)
			if spread and nearby != index and enemies[nearby].hp > 0 and not burns.has(nearby):
				burns[nearby] = {"stacks": 1, "tick": BURN_TICK, "time": BURN_DURATION}
	_finish_element_damage(defeated_now)

func _elemental_resistance(index: int, element: StringName) -> int:
	var resistances: Dictionary = enemies[index].spec.get("elemental_resistances", {})
	var base := int(resistances.get(element, 0))
	return maxi(0, base - (WET_RESISTANCE_REDUCTION if wet_enemies.has(index) else 0))

func _damage_enemy_with_element(index: int, damage: int, element: StringName, defeated_now: Array[int]) -> void:
	var enemy := enemies[index]
	if enemy.hp <= 0:
		return
	var multiplier := 1.0 - _elemental_resistance(index, element) / 100.0
	var applied := mini(enemy.hp, roundi(damage * multiplier))
	if applied <= 0:
		return
	enemy.hp -= applied
	enemy.hit_flash = HIT_FLASH_DURATION
	_alert_enemy(index, exploration)
	quiet_time = 0.0
	_float_damage(enemy.position, applied, Color("ff9b58") if element == ELEMENT_FIRE else Color("a5deff"))
	if enemy.hp == 0:
		defeated_now.append(index)  # su quemadura se borra al registrar la muerte, después de soltar la esencia

func _finish_element_damage(defeated_now: Array[int]) -> void:
	if _register_defeats(defeated_now):
		return
	save_pending = true
	if not defeated_now.is_empty():
		_save()
		_sync()

func _resolve_gale_cut(aim_threshold: float) -> void:
	gale_flash = {"position": player, "angle": attack_direction.angle(), "time": ELEMENT_FLASH_TIME}
	for index in enemies.size():
		if _enemy_available(index) and _gale_reaches(index, aim_threshold):
			gale_marks[index] = GALE_ESSENCE_WINDOW
	var struck: Array[int] = []
	var defeated_now: Array[int] = []
	for index in enemies.size():
		if struck.size() >= LIGHTNING_TARGET_LIMIT:
			break
		if struck.has(index) or not burns.has(index) or not _enemy_available(index):
			continue
		if not _gale_reaches(index, aim_threshold):
			continue
		_strike_with_lightning(index, player, 8, struck, defeated_now)
		if not _conducts_lightning(index):
			continue
		var chain: Array[int] = [index]
		while not chain.is_empty() and struck.size() < LIGHTNING_TARGET_LIMIT:
			var source := int(chain.pop_front())
			var from: Vector2 = enemies[source].position
			for target in enemies.size():
				if struck.size() >= LIGHTNING_TARGET_LIMIT:
					break
				if struck.has(target) or not _enemy_available(target) or not _conducts_lightning(target):
					continue
				var to: Vector2 = enemies[target].position
				var shared_water := _in_fire_trial_water(from) and _in_fire_trial_water(to)
				if (not shared_water and from.distance_to(to) > LIGHTNING_JUMP_REACH) or _path_blocked(from, to):
					continue
				_strike_with_lightning(target, from, 6, struck, defeated_now)
				chain.append(target)
	if not struck.is_empty():
		_finish_element_damage(defeated_now)
	if combat.status != "active":
		return
	for index in enemies.size():
		if struck.has(index) or burns.has(index) or not _enemy_available(index) or not wet_enemies.has(index):
			continue
		if not chilled_enemies.has(index) and _gale_reaches(index, aim_threshold):
			_apply_ice(index)

func _gale_reaches(index: int, aim_threshold: float) -> bool:
	var at: Vector2 = enemies[index].position
	return player.distance_to(at) <= GALE_REACH and attack_direction.dot(player.direction_to(at)) >= aim_threshold and not _path_blocked(player, at) and _beetle_guard_blocking(index, player).is_empty()

func _elite_or_boss(index: int) -> bool:
	return _is_stone_sentinel(index) or _is_lookout_watch(index) or (campaign_route and (index == BOSS_INDEX or zone == Zones.RIDGE))

func _apply_ice(index: int, slow_only := false) -> void:
	var freezes := not slow_only and not _elite_or_boss(index)
	wet_enemies.erase(index)
	chilled_enemies[index] = {
		"time": ICE_FREEZE_DURATION if freezes else ICE_SLOW_DURATION,
		"lock": ICE_REAPPLY_DELAY,
		"rate": 0.0 if freezes else ICE_SLOW_MULTIPLIER,
	}
	_alert_enemy(index, exploration)
	quiet_time = 0.0

## Ritmo del enemigo: el hielo y las grietas del Temblor lo frenan.
func _enemy_time_rate(index: int) -> float:
	return _enemy_ice_rate(index) * (Upgrade.TREMOR_SLOW if _in_tremor(index) else 1.0)

func _in_tremor(index: int) -> bool:
	return not tremor.is_empty() and Vector2(enemies[index].position).distance_to(tremor.position) <= float(tremor.radius)

## Temblor: dentro de las grietas, los avisos se cortan y la runa del mazo pasa una vez por enemigo.
func _advance_tremor(delta: float) -> void:
	for trail in whirl_trails:
		trail.time -= delta
	whirl_trails = whirl_trails.filter(func(trail: Dictionary) -> bool: return trail.time > 0.0)
	if tremor.is_empty():
		return
	tremor.time -= delta
	if tremor.time <= 0.0:
		tremor = {}
		return
	for index in enemies.size():
		if not _enemy_available(index) or enemies[index].hp <= 0 or not _in_tremor(index):
			continue
		if _heavy_interrupts(enemies[index]):
			_stun_enemy(index, MACE_SLAM_STUN_MAX)
			impact_sparks.append({"position": enemies[index].position, "time": INTERRUPT_FLASH_DURATION, "heavy_interrupt": true})
		if not tremor.touched.has(index):
			tremor.touched.append(index)
			if weapon_addons.has("fire"):
				_apply_burn(index)
			if weapon_addons.has("water"):
				wet_enemies[index] = WET_DURATION

func _enemy_ice_rate(index: int) -> float:
	var effect: Dictionary = chilled_enemies.get(index, {})
	return float(effect.rate) if float(effect.get("time", 0.0)) > 0.0 else 1.0

func _strike_with_lightning(index: int, from: Vector2, damage: int, struck: Array[int], defeated_now: Array[int]) -> void:
	struck.append(index)
	lightning_arcs.append({"from": from, "to": enemies[index].position, "time": ELEMENT_FLASH_TIME})
	_damage_enemy_with_element(index, damage, ELEMENT_LIGHTNING, defeated_now)

func _in_fire_trial_water(point: Vector2) -> bool:
	return fire_water != Vector2.INF and point.distance_to(fire_water) <= WATER_RADIUS

func _conducts_lightning(index: int) -> bool:
	return wet_enemies.has(index) or _in_fire_trial_water(enemies[index].position)

func _step_fire(delta: float) -> void:
	splash_time = maxf(0.0, splash_time - delta)
	player_wet_time = maxf(0.0, player_wet_time - delta)
	if not gale_flash.is_empty():
		gale_flash.time -= delta
		if gale_flash.time <= 0.0:
			gale_flash.clear()
	for index in range(lightning_arcs.size() - 1, -1, -1):
		lightning_arcs[index].time -= delta
		if lightning_arcs[index].time <= 0.0:
			lightning_arcs.remove_at(index)
	for index: int in chilled_enemies.keys():
		var effect: Dictionary = chilled_enemies[index]
		effect.time -= delta
		effect.lock -= delta
		if effect.lock <= 0.0:
			chilled_enemies.erase(index)
	for index: int in wet_enemies.keys():
		wet_enemies[index] -= delta
		if wet_enemies[index] <= 0.0:
			wet_enemies.erase(index)
	for index: int in gale_marks.keys():
		gale_marks[index] -= delta
		if gale_marks[index] <= 0.0:
			gale_marks.erase(index)
	if fire_water != Vector2.INF:
		for index in enemies.size():
			if _enemy_available(index) and _enemy_ice_rate(index) == 1.0 and _in_fire_trial_water(enemies[index].position):
				wet_enemies[index] = WET_DURATION
	for index in range(fire_blasts.size() - 1, -1, -1):
		fire_blasts[index].time -= delta
		if fire_blasts[index].time <= 0.0:
			fire_blasts.remove_at(index)
	for index: int in burn_blast_cooldowns.keys():
		burn_blast_cooldowns[index] -= delta
		if burn_blast_cooldowns[index] <= 0.0:
			burn_blast_cooldowns.erase(index)
	var defeated_now: Array[int] = []
	var active_burns := burns.keys()
	for index: int in active_burns:
		var effect: Dictionary = burns[index]
		effect.time -= delta
		effect.tick -= delta * (2.0 if duel_marks.has(index) and _synergy("Brasas del duelo") else 1.0)
		if effect.tick <= 0.0:
			effect.tick += BURN_TICK
			_damage_enemy_with_element(index, int(effect.stacks), ELEMENT_FIRE, defeated_now)
		if effect.time <= 0.0:
			burns.erase(index)
	if not defeated_now.is_empty():
		_finish_element_damage(defeated_now)
	elif not burns.is_empty():
		save_pending = true
	for index: int in active_burns:
		_try_burn_blast(index)
	if combat.status != "active" or grass_fires.is_empty():
		return
	for index: int in grass_fires.keys():
		grass_fires[index] -= delta
		if grass_fires[index] <= 0.0:
			grass_fires.erase(index)
			continue
		if grass_fires[index] <= FIRE_DURATION - FIRE_SPREAD_DELAY:
			for neighbor in fire_grass.size():
				if abs(neighbor - index) == 1 and not _path_blocked(fire_grass[index], fire_grass[neighbor]):
					# Only spread on crossing the delay, so a patch cannot reignite its neighbor in a loop.
					if grass_fires[index] + delta > FIRE_DURATION - FIRE_SPREAD_DELAY:
						_ignite_grass(neighbor)
	fire_pulse -= delta
	if fire_pulse > 0.0:
		return
	fire_pulse = BURN_TICK
	for index in enemies.size():
		if _enemy_available(index) and _touches_grass_fire(enemies[index].position):
			_apply_burn(index)
			if combat.status != "active":
				return
	if not _touches_grass_fire(player):
		return
	var result := combat.receive_hit(2, GUARDIAN_FIRE_COST, guarding and guardian_style, true)
	if result.ignored:
		return
	_float_damage(player, result.damage, Color("ff9b58"))
	if combat.status == "lost":
		_finish_route("lost")
	else:
		if not result.blocked:
			combat.message = "La hierba en llamas te quema."
		_save()
		_sync()

func _touches_grass_fire(point: Vector2) -> bool:
	if point.distance_to(fire_water) <= WATER_RADIUS:
		return false
	for index: int in grass_fires:
		if point.distance_to(fire_grass[index]) <= GRASS_RADIUS:
			return true
	return false

func _sap_bud_defeat_flag() -> String:
	return "crossing_bud_broken" if zone == Zones.CROSSING else "sap_bud_broken"

func _sap_bud_active() -> bool:
	return sap_bud != Vector2.INF and not sendero_events.get(_sap_bud_defeat_flag(), false)

func _step_sap_bud(delta: float) -> void:
	sap_pulse_flash = maxf(0.0, sap_pulse_flash - delta)
	for index: int in sap_haste.keys():
		sap_haste[index] -= delta
		if sap_haste[index] <= 0.0:
			sap_haste.erase(index)
	if not _sap_bud_active():
		return
	if not _exit_open():
		sap_pulse_time -= delta
		if sap_pulse_time <= 0.0:
			sap_pulse_time += SAP_PULSE_INTERVAL
			_emit_sap_pulse()
	if sap_bud_rest_time > 0.0:
		sap_bud_rest_time = maxf(0.0, sap_bud_rest_time - delta)
		return
	if sap_bud_flee_time <= 0.0:
		if player.distance_to(sap_bud) > SAP_BUD_ALERT_RANGE or _path_blocked(player, sap_bud):
			return
		sap_bud_flee_time = SAP_BUD_FLEE_DURATION
		sap_escape_path = _sap_refuge_path()
	var distance := SAP_BUD_SPEED * minf(delta, sap_bud_flee_time)
	if sap_escape_path.is_empty():
		_flee_sap_bud(distance)
	else:
		while distance > 0.0 and not sap_escape_path.is_empty():
			var waypoint := sap_escape_path[0]
			var travel := sap_bud.distance_to(waypoint)
			sap_bud = sap_bud.move_toward(waypoint, distance)
			distance -= travel
			if sap_bud.is_equal_approx(waypoint):
				sap_escape_path.remove_at(0)
		if sap_escape_path.is_empty():
			sap_bud_flee_time = 0.0
	sap_bud_flee_time = maxf(0.0, sap_bud_flee_time - delta)
	if sap_bud_flee_time == 0.0:
		sap_bud_rest_time = SAP_BUD_REST_DURATION

func _sap_refuge_path() -> PackedVector2Array:
	if zone != Zones.CROSSING:
		return []
	var index := _sendero_first_enemy() + Zones.SENDERO_EXTRA_ZONES.find(Zones.CROSSING)
	if index >= enemies.size() or not _enemy_available(index):
		return []
	var beetle := enemies[index]
	if beetle.spec.get("prototype") != &"beetle" or beetle.hp <= 0 or beetle.phase == "stun" or _enemy_ice_rate(index) == 0.0:
		return []
	var at: Vector2 = beetle.position
	var toward := player.direction_to(at)
	if toward.is_zero_approx() or player.distance_to(at) > SAP_BUD_ALERT_RANGE + SAP_BUD_SPEED * SAP_BUD_FLEE_DURATION:
		return []
	var best := PackedVector2Array()
	var shortest := SAP_BUD_SPEED * SAP_BUD_FLEE_DURATION
	for angle in [0.0, -0.45, 0.45]:
		var refuge := at + toward.rotated(angle) * (ENEMY_RADIUS + SAP_BUD_RADIUS + 10.0)
		if not FIELD.grow(-SAP_BUD_RADIUS).has_point(refuge) or _path_blocked(refuge, refuge, SAP_BUD_RADIUS) or _path_blocked(at, refuge):
			continue
		var path := PackedVector2Array([sap_bud, refuge])
		if _path_blocked(sap_bud, refuge, SAP_BUD_RADIUS):
			path = _enemy_waypoint_path(sap_bud, refuge)
		if path.size() < 2:
			continue
		var length := 0.0
		for step in range(1, path.size()):
			length += path[step - 1].distance_to(path[step])
		if length <= shortest:
			shortest = length
			best = path.slice(1)
	return best

func _flee_sap_bud(distance: float) -> void:
	var away := player.direction_to(sap_bud)
	if away.is_zero_approx():
		away = Vector2.RIGHT
	var destination := sap_bud
	for angle in [0.0, PI / 4.0, -PI / 4.0, PI / 2.0, -PI / 2.0]:
		var candidate := _slide(sap_bud, away.rotated(angle) * distance, SAP_BUD_RADIUS)
		if candidate.distance_squared_to(player) > destination.distance_squared_to(player):
			destination = candidate
	sap_bud = destination

func _emit_sap_pulse() -> void:
	sap_pulse_origin = sap_bud
	sap_pulse_flash = SAP_PULSE_FLASH
	for index in enemies.size():
		var enemy := enemies[index]
		if not _enemy_available(index) or enemy.hp <= 0 or sap_bud.distance_squared_to(enemy.position) > SAP_PULSE_RADIUS * SAP_PULSE_RADIUS:
			continue
		sap_haste[index] = SAP_HASTE_DURATION
		var restored := mini(int(enemy.spec.hp) - int(enemy.hp), roundi(float(enemy.spec.hp) * SAP_PULSE_HEAL))
		enemy.hp += restored
		if restored > 0 and damage_numbers:
			floating_text.append({"position": enemy.position + Vector2(-8, -36), "amount": "+%d" % restored, "color": Color("#a0df8e"), "time": 0.75})

func _sap_speed(index: int) -> float:
	return SAP_HASTE_SPEED if sap_haste.has(index) else 1.0

func _draw_fire_trial() -> void:
	if sap_pulse_flash > 0.0:
		var remaining := sap_pulse_flash / SAP_PULSE_FLASH
		lienzo.draw_arc(sap_pulse_origin, lerpf(18.0, SAP_PULSE_RADIUS, 1.0 - remaining), 0.0, TAU, 48, Color(0.63, 0.87, 0.56, remaining), 3.0, true)
	if _sap_bud_active():
		var tired := sap_bud_rest_time > 0.0
		var bounce := absf(sin(sap_bud_flee_time * 22.0)) * 5.0 if sap_bud_flee_time > 0.0 else 0.0
		var body := sap_bud - Vector2(0, bounce)
		lienzo.draw_circle(sap_bud, 9.0, Color("#292d20"))
		if tired:
			lienzo.draw_arc(sap_bud, 15.0, 0.0, TAU * sap_bud_rest_time / SAP_BUD_REST_DURATION, 20, Color("#f8d38b"), 2.0)
		var stem_height := 10.0 if tired else 17.0
		var crown := body - Vector2(0, stem_height)
		lienzo.draw_circle(body - Vector2(0, 3), 8.0, Color("#72523a"))
		lienzo.draw_line(body, crown, Color("#82af68"), 4.0)
		lienzo.draw_colored_polygon(PackedVector2Array([crown + Vector2(0, 7), crown + Vector2(-12, -4), crown + Vector2(-3, -3)]), Color("#86cf88"))
		lienzo.draw_colored_polygon(PackedVector2Array([crown + Vector2(0, 6), crown + Vector2(12, -8), crown + Vector2(3, -7)]), Color("#b8e692"))
	for index in fire_grass.size():
		var at := fire_grass[index]
		var lit := grass_fires.has(index)
		lienzo.draw_circle(at, GRASS_RADIUS, Color("#a34b28aa") if lit else Color("#597543aa"))
		for offset in [Vector2(-11, 5), Vector2(-2, -6), Vector2(9, 6)]:
			var tip: Vector2 = at + offset + Vector2(0, -11 if lit else -7)
			lienzo.draw_line(at + offset, tip, Color("#ffd17a") if lit else Color("#9cac62"), 3.0, false)


func _solid_terrain() -> Array[Rect2]:
	var solids := route_obstacles.duplicate()
	if _trunk_present():
		solids.append(_trunk_bounds())
	return solids

func _trunk_present() -> bool:
	if _has_grove_shortcut():
		return not grove_trunk_broken
	return not trunk_broken and zone in ["", Zones.ENTRY]

func _trunk_bounds() -> Rect2:
	if _has_grove_shortcut():
		return ForestRoom.grove_shortcut(_forest_plan())
	return TRUNK if entry_layout.is_empty() or zone != Zones.ENTRY else EntryLayout.trunk(entry_layout)

func _has_grove_shortcut() -> bool:
	return zone == Zones.GROVE and sendero_rooms.get(Zones.GROVE, {}).get("v") == ForestRoom.GROVE_VERSION

func _grove_guard_index() -> int:
	return _sendero_first_enemy() + Zones.SENDERO_EXTRA_ZONES.size() + 1

func _entry_gate() -> Vector2:
	return Zones.FOREST_GATE if entry_layout.is_empty() else EntryLayout.gate(entry_layout)

func _path_blocked(from: Vector2, to: Vector2, radius: float = 0.0) -> bool:
	for obstacle in route_obstacles:
		if _crosses_rect(from, to, obstacle.grow(radius)):
			return true
	return _trunk_present() and _crosses_rect(from, to, _trunk_bounds().grow(radius))

func _crosses_rect(from: Vector2, to: Vector2, area: Rect2) -> bool:
	var start := 0.0
	var end := 1.0
	var direction := to - from
	for axis in 2:
		if is_zero_approx(direction[axis]):
			if from[axis] <= area.position[axis] or from[axis] >= area.end[axis]:
				return false
		else:
			var near := (area.position[axis] - from[axis]) / direction[axis]
			var far := (area.end[axis] - from[axis]) / direction[axis]
			start = maxf(start, minf(near, far))
			end = minf(end, maxf(near, far))
			if start >= end:
				return false
	return true

func _slide(from: Vector2, motion: Vector2, radius: float) -> Vector2:
	var bounds := FIELD.grow(-radius)
	var result := from
	for offset: Vector2 in [Vector2(motion.x, 0), Vector2(0, motion.y)]:
		var next := (result + offset).clamp(bounds.position, bounds.end)
		if not _path_blocked(result, next, radius):
			result = next
	return result

func _separate_player() -> void:
	for index in enemies.size():
		if not _enemy_available(index) or enemies[index].phase in ["air", "dash", "ram_charge"]:
			continue
		var enemy_point: Vector2 = enemies[index].position
		var distance := player.distance_to(enemy_point)
		var minimum := PLAYER_RADIUS + ENEMY_RADIUS - 3.0
		if distance > 0.001 and distance < minimum:
			player = _slide(player, enemy_point.direction_to(player) * (minimum - distance), PLAYER_RADIUS)

func _step_enemies(frame_delta: float, player_step: Vector2 = Vector2.ZERO) -> void:
	if frame_delta > 0.0:
		var measured := (player_step / frame_delta).limit_length(PLAYER_SPEED * Upgrade.QUICK_STEP_MULTIPLIER)
		# Se compara con la velocidad del inicio del tramo, no con la del cuadro anterior:
		# así se absorbe el temblor del stick sin tomar una curva lenta por una recta.
		if measured.distance_to(straight_heading) <= SPIT_STRAIGHT_TOLERANCE:
			straight_motion_time = minf(SPIT_STRAIGHT_CONFIRM, straight_motion_time + frame_delta)
		else:
			straight_motion_time = 0.0
			straight_heading = measured
		last_player_velocity = measured
	var retreating := _step_crossing_retreat(frame_delta, player_step)
	var attack_busy := _attack_slot_taken()
	var first := next_attacker
	for turn in enemies.size():
		var index := (first + turn) % enemies.size()
		if retreating and index in [_crossing_enemy(), _sendero_first_enemy() + Zones.SENDERO_EXTRA_ZONES.find(Zones.CROSSING)]:
			continue
		if not _enemy_available(index) or combat.status != "active":
			continue
		var delta := frame_delta * _enemy_time_rate(index)
		if delta <= 0.0:
			continue
		var enemy := enemies[index]
		var boss := campaign_route and index == BOSS_INDEX
		var stone := _is_stone_sentinel(index)
		var spit := _is_spitter(index)
		var short_leap: bool = enemy.get("short_leap", false)
		var distance := player.distance_to(enemy.position)
		if exploration and _step_detection(index, delta):
			continue
		if zone == Zones.RIDGE:
			_step_ram(enemy, delta)
			continue
		var previous_position: Vector2 = enemy.position
		var prototype: StringName = enemy.spec.get("prototype", &"")
		if prototype != &"":
			if prototype == &"beetle":
				_step_beetle(index, delta, attack_busy)
			else:
				_step_heron(index, delta, attack_busy)
			if enemy.phase in ["beetle_tell", "heron_tell", "heron_strike"]:
				attack_busy = true
			continue
		if enemy.spec.get("weaver", false):
			_step_weaver(index, delta, attack_busy)
			if enemy.phase == "weaver_tug":
				attack_busy = true
			continue
		match enemy.phase:
			"idle":
				if distance < 440.0 * DETECTION_RANGE_MULTIPLIER:
					enemy.phase = "chase"
					enemy.alert = true
			"chase":
				if zone == Zones.CROSSING and index == _crossing_enemy() and formation_retreat_charge > 0.0:
					continue
				if _is_lookout_watch(index):
					_step_watch_cycle(enemy, delta)
					continue
				var attack_range := SPIT_RANGE if spit else (88.0 if stone else 146.0)
				if stone:
					var facing := Vector2(enemy.position).direction_to(player)
					if facing != Vector2.ZERO:
						enemy.facing = facing
				var can_attack := not attack_busy or (spit and not _attack_slot_taken(true))
				if distance < attack_range and can_attack:
					if spit:
						if _path_blocked(enemy.position, player, SPIT_RADIUS):
							_chase(index, delta)
							continue
						_start_ranged_warning(enemy, SPIT_TELL)
					else:
						_start_enemy_attack(enemy, index, boss)
					next_attacker = (index + 1) % enemies.size()
					attack_busy = true
				elif distance > (SPIT_RANGE if spit else ((88.0 if stone else 104.0) if attack_busy else 54.0)):
					_chase(index, delta)
			"spit_tell":
				if spit and enemy.time > SPIT_AIM_LOCK:
					_update_spit_aim(enemy)
				enemy.time -= delta
				if enemy.time <= 0.0:
					projectiles.append({"position": enemy.position, "direction": enemy.shot_direction, "time": SPIT_LIFETIME, "slime_spit": spit})
					enemy.phase = "recover"
					enemy.time = WATCH_SHOT_RECOVER if _is_lookout_watch(index) else SPIT_RECOVERY
					enemy.duration = enemy.time
					if spit:
						_plan_slime_strafe(enemy)
			"tell":
				if not short_leap and enemy.time > (BOSS_LEAP_LOCK if boss else TELL_LOCK):
					var current: Vector2 = enemy.target
					var max_step := TELL_TRACK_SPEED * delta
					var tracked := current.move_toward(_landing_for_player(), max_step)
					var origin: Vector2 = enemy.position
					if origin.distance_to(tracked) > LEAP_RANGE:
						tracked = origin + origin.direction_to(tracked) * LEAP_RANGE
					var landing := _landing_position(tracked)
					if current.distance_to(landing) <= max_step + 0.001 and origin.distance_to(landing) <= LEAP_RANGE + 0.001:
						enemy.target = landing
				enemy.time -= delta
				if enemy.time <= 0.0:
					enemy.phase = "air"
					enemy.duration = BOSS_LEAP_TIME if boss else SLIME_JUMP_DURATION
					if short_leap:
						enemy.duration = SLIME_SHORT_LEAP_FLIGHT
					enemy.time = enemy.duration
					enemy.from = enemy.position
			"air":
				enemy.time = maxf(0.0, enemy.time - delta * _sap_speed(index))
				enemy.position = enemy.from.lerp(enemy.target, 1.0 - enemy.time / enemy.duration)
				if enemy.time <= 0.0:
					enemy.phase = "recover"
					enemy.time = RECOVER_TIME
					if _is_slime_jumper(index):
						enemy.time = SLIME_SHORT_LEAP_RECOVERY if short_leap else SLIME_LONG_LEAP_RECOVERY
						enemy.leap_recovery = enemy.time
					_enemy_impact(index)
			"dash_tell", "dash":
				_step_boss_dash(enemy, delta)
			"stone_tell", "stone_hit", "stone_recover":
				_step_stone_strike(enemy, delta)
			"recover":
				if spit and enemy.has("strafe_target"):
					var at: Vector2 = enemy.position
					var toward: Vector2 = enemy.strafe_target - at
					enemy.position = _slide(at, toward.limit_length(SLIME_SPIT_STRAFE_SPEED * delta * _sap_speed(index)), ENEMY_RADIUS)
				enemy.time -= delta
				if enemy.time <= 0.0:
					enemy.erase("strafe_target")
					enemy.phase = "chase"
			"stun":
				enemy.time -= delta
				if enemy.time <= 0.0:
					enemy.phase = "chase"

		if enemy.phase != "air":
			_trip_weaver_threads(previous_position, enemy.position, index)

func _is_slime_jumper(index: int) -> bool:
	return enemies[index].kind == KIND_JUMPER

func _beetle_guard_blocking(index: int, origin: Vector2) -> Dictionary:
	var target: Vector2 = enemies[index].position
	for guard_index in enemies.size():
		if not _enemy_available(guard_index):
			continue
		var beetle := enemies[guard_index]
		if beetle.spec.get("prototype", &"") != &"beetle" or beetle.hp <= 0:
			continue
		var at: Vector2 = beetle.position
		var toward_origin := at.direction_to(origin)
		if Vector2(beetle.facing).dot(toward_origin) < 0.5:
			continue
		if guard_index == index:
			return beetle
		if at.distance_squared_to(origin) >= target.distance_squared_to(origin) or _path_blocked(origin, at):
			continue
		if Geometry2D.get_closest_point_to_segment(at, origin, target).distance_squared_to(at) <= BEETLE_PLATE_RADIUS * BEETLE_PLATE_RADIUS:
			return beetle
	return {}

func _step_crossing_retreat(delta: float, player_step: Vector2) -> bool:
	if zone != Zones.CROSSING or not sendero_events.get("enemy_prototypes", false):
		return false
	var shooter_index := _crossing_enemy()
	var beetle_index := _sendero_first_enemy() + Zones.SENDERO_EXTRA_ZONES.find(Zones.CROSSING)
	formation_retreat_cooldown = maxf(0.0, formation_retreat_cooldown - delta)
	var shooter := enemies[shooter_index]
	var beetle := enemies[beetle_index]
	var ready: bool = _enemy_available(shooter_index) and _enemy_available(beetle_index) and shooter.phase in ["chase", "spit_tell", "recover"] and beetle.phase in ["chase", "beetle_guard"] and _enemy_ice_rate(shooter_index) > 0.0 and _enemy_ice_rate(beetle_index) > 0.0
	if not ready:
		formation_retreat_left = Vector2.ZERO
		formation_retreat_charge = 0.0
		return false
	var rear: Vector2 = shooter.position
	var front: Vector2 = beetle.position
	if formation_retreat_left.is_zero_approx():
		var from_player := player.direction_to(rear)
		var spacing := rear.distance_to(front)
		var withdrawing := from_player.dot(player_step) < -30.0 * delta
		var in_formation := spacing >= 38.0 and spacing <= 125.0 and from_player.dot(front.direction_to(rear)) > 0.45
		var can_start := formation_retreat_cooldown == 0.0 and withdrawing and in_formation and not _path_blocked(rear, player, SPIT_RADIUS)
		formation_retreat_charge = minf(FORMATION_RETREAT_TRIGGER, formation_retreat_charge + delta) if can_start else maxf(0.0, formation_retreat_charge - delta * 0.5)
		if shooter.phase != "chase" or formation_retreat_charge < FORMATION_RETREAT_TRIGGER:
			return false
		formation_retreat_charge = 0.0
		var retreat_distance := minf(FORMATION_RETREAT_DISTANCE, SPIT_RANGE - rear.distance_to(player) - 5.0)
		if retreat_distance < 18.0:
			return false
		for angle in [0.0, -0.6, 0.6]:
			var offset := from_player.rotated(angle) * retreat_distance
			var firing_post := rear + offset
			if firing_post.distance_to(player) > SPIT_RANGE or _path_blocked(firing_post, player, SPIT_RADIUS):
				continue
			if _formation_can_step(front, offset) and _formation_can_step(rear, offset):
				formation_retreat_left = offset
				beetle.facing = front.direction_to(player)
				beetle.phase = "chase"
				formation_retreat_cooldown = FORMATION_RETREAT_COOLDOWN
				break
		if formation_retreat_left.is_zero_approx():
			return false
	var pace := FORMATION_RETREAT_SPEED * minf(_enemy_ice_rate(shooter_index) * _sap_speed(shooter_index), _enemy_ice_rate(beetle_index) * _sap_speed(beetle_index))
	var step := formation_retreat_left.limit_length(pace * delta)
	if not _formation_can_step(front, step) or not _formation_can_step(rear, step):
		formation_retreat_left = Vector2.ZERO
		return false
	beetle.position = front + step
	shooter.position = rear + step
	formation_retreat_left -= step
	if formation_retreat_left.is_zero_approx() and Vector2(beetle.facing).dot(Vector2(beetle.position).direction_to(player)) >= 0.5:
		beetle.phase = "beetle_guard"
		beetle.time = 1.1
	return true

func _formation_can_step(from: Vector2, step: Vector2) -> bool:
	return FIELD.grow(-ENEMY_RADIUS).has_point(from + step) and not _path_blocked(from, from + step, ENEMY_RADIUS)

func _step_beetle(index: int, delta: float, attack_busy: bool) -> void:
	var enemy := enemies[index]
	var at: Vector2 = enemy.position
	match enemy.phase:
		"idle":
			if at.distance_to(player) < 340.0 * DETECTION_RANGE_MULTIPLIER:
				_alert_enemy(index, true)
		"chase":
			enemy.time = maxf(0.0, enemy.time - delta)
			var guard_index := _crossing_enemy()
			if enemy.time <= 0.0 and _enemy_available(guard_index) and enemies[guard_index].hp > 0:
				var ally: Vector2 = enemies[guard_index].position
				var guard_at := _clear_terrain_position(ally.move_toward(player, 64.0), ENEMY_RADIUS)
				if at.distance_to(guard_at) <= 10.0:
					enemy.facing = at.direction_to(player)
					enemy.phase = "beetle_guard"
					enemy.time = 1.1
				else:
					_move_enemy(index, guard_at, delta, false)
			elif at.distance_to(player) <= BEETLE_HEADBUTT_RANGE and not attack_busy and not _path_blocked(at, player):
				_begin_beetle_headbutt(enemy)
			else:
				_chase(index, delta)
		"beetle_guard":
			enemy.time -= delta
			var toward := at.direction_to(player)
			if at.distance_to(player) <= BEETLE_HEADBUTT_RANGE and not attack_busy and Vector2(enemy.facing).dot(toward) >= 0.5 and not _path_blocked(at, player):
				_begin_beetle_headbutt(enemy)
			elif enemy.time <= 0.0:
				enemy.phase = "chase"
		"beetle_tell":
			enemy.time -= delta
			if enemy.time <= 0.0:
				enemy.phase = "recover"
				enemy.time = 0.60
				if at.distance_to(player) <= BEETLE_HEADBUTT_RANGE and Vector2(enemy.facing).dot(at.direction_to(player)) >= 0.55 and not _path_blocked(at, player):
					_apply_enemy_hit(at, player.direction_to(at), 10, 35.0, false, enemy)
		"recover", "stun":
			enemy.time -= delta
			if enemy.time <= 0.0:
				enemy.phase = "chase"
				enemy.time = 0.3

func _begin_beetle_headbutt(enemy: Dictionary) -> void:
	var at: Vector2 = enemy.position
	enemy.facing = at.direction_to(player)
	enemy.phase = "beetle_tell"
	enemy.time = 0.56

func _step_heron(index: int, delta: float, attack_busy: bool) -> void:
	var enemy := enemies[index]
	var at: Vector2 = enemy.position
	match enemy.phase:
		"idle":
			if at.distance_to(player) < 340.0 * DETECTION_RANGE_MULTIPLIER:
				_alert_enemy(index, true)
		"chase":
			enemy.splash_time = maxf(0.0, float(enemy.get("splash_time", 0.0)) - delta)
			var target: Vector2 = enemy.get("splash_target", player) if enemy.splash_time > 0.0 else player
			if not attack_busy and at.distance_to(target) <= HERON_POKE_RANGE + 18.0 and not _path_blocked(at, target):
				enemy.erase("splash_target")
				enemy.facing = at.direction_to(target)
				if Vector2(enemy.facing).is_zero_approx():
					enemy.facing = Vector2.LEFT
				enemy.phase = "heron_tell"
				enemy.time = 0.70
			else:
				if enemy.splash_time <= 0.0 and at.distance_to(player) > 85.0:
					_chase(index, delta)
		"heron_tell":
			enemy.time -= delta
			if enemy.time <= 0.0:
				enemy.phase = "heron_strike"
				enemy.time = HERON_STRIKE_TIME
				enemy.poke_hit = false
		"heron_strike":
			var stride := 76.0 * minf(delta, enemy.time) / HERON_STRIKE_TIME
			var ahead := at + Vector2(enemy.facing) * stride
			if FIELD.grow(-ENEMY_RADIUS).has_point(ahead) and not _path_blocked(at, ahead, ENEMY_RADIUS):
				enemy.position = ahead
			var tip := Vector2(enemy.position) + Vector2(enemy.facing) * (HERON_POKE_RANGE - 76.0)
			var contact := Geometry2D.get_closest_point_to_segment(player, at, tip)
			if not enemy.poke_hit and player.distance_to(contact) <= PLAYER_RADIUS + HERON_POKE_RADIUS and not _path_blocked(at, player):
				enemy.poke_hit = true
				_apply_enemy_hit(enemy.position, player.direction_to(at), 11, 36.0, false, enemy)
				if enemy.phase != "heron_strike":
					return
			enemy.time -= delta
			if enemy.time <= 0.0:
				enemy.phase = "recover"
				enemy.time = 0.78
		"recover", "stun":
			enemy.time -= delta
			if enemy.time <= 0.0:
				enemy.phase = "chase"

func _draw_prototype_warning(enemy: Dictionary) -> void:
	if enemy.phase in ["beetle_tell", "heron_tell", "heron_strike"]:
		var at: Vector2 = Vector2(enemy.position).round()
		var facing: Vector2 = enemy.facing
		var length := BEETLE_HEADBUTT_RANGE if enemy.spec.prototype == &"beetle" else HERON_POKE_RANGE
		if enemy.phase == "heron_strike":
			length = HERON_POKE_RANGE - 76.0
		lienzo.draw_line(at, at + facing * length, Color(0.96, 0.42, 0.24, 0.50), 7.0)
		lienzo.draw_line(at, at + facing * length, Color("#ffc68a"), 2.0)

func _draw_weaver_warning(enemy: Dictionary) -> void:
	var at: Vector2 = Vector2(enemy.position).round()
	if enemy.phase == "weave":
		lienzo.draw_dashed_line(enemy.web_from, enemy.web_to, Color("9dbd83"), 2.0, 8.0)
	elif enemy.phase == "weaver_tug":
		lienzo.draw_line(at, at + Vector2(enemy.shot_direction) * WEAVER_TUG_RANGE, Color(1.0, 0.55, 0.28, 0.7), 3.0)

func _draw_enemy_prototype(enemy: Dictionary) -> void:
	var at: Vector2 = Vector2(enemy.position).round()
	var facing: Vector2 = enemy.facing
	var is_beetle: bool = enemy.spec.prototype == &"beetle"
	lienzo.draw_circle(at, 14.0, Color("#292820"))
	if is_beetle:
		var plate_width := 15.0 if enemy.phase == "beetle_guard" else 9.0
		var shoulder := facing.orthogonal() * plate_width
		lienzo.draw_circle(at - facing * 5.0, 16.0, Color("#553d2b"))
		for side in [-1, 1]:
			var plate: Vector2 = at + shoulder * side
			lienzo.draw_line(plate - facing * 14.0, plate + facing * 10.0, Color("#9b7045"), 9.0)
			lienzo.draw_line(plate - facing * 12.0, plate + facing * 8.0, Color("#c18d55"), 3.0)
		lienzo.draw_circle(at + facing * 13.0, 6.0, Color("#4f9a78"))
	else:
		var tucked: bool = enemy.phase in ["heron_tell", "recover"]
		var neck := at + Vector2(0, -31 if tucked else -48) + facing * 9.0
		lienzo.draw_line(at + Vector2(-5, -17), at + Vector2(-7, 0), Color("#665249"), 3.0)
		lienzo.draw_line(at + Vector2(5, -17), at + Vector2(7, 0), Color("#665249"), 3.0)
		lienzo.draw_circle(at + Vector2(0, -21), 13.0, Color("#829994"))
		lienzo.draw_line(at + Vector2(0, -21), neck, Color("#c5d0bb"), 7.0)
		lienzo.draw_circle(neck, 6.0, Color("#b8cbbb"))
		lienzo.draw_line(neck + facing * 3.0, neck + facing * 19.0, Color("#d4a65f"), 3.0)

func _step_weaver(index: int, delta: float, attack_busy: bool) -> void:
	var enemy := enemies[index]
	var at: Vector2 = enemy.position
	match enemy.phase:
		"idle":
			if at.distance_to(player) < 360.0:
				_alert_enemy(index, true)
		"chase":
			enemy.time = maxf(0.0, enemy.time - delta)
			var distance := at.distance_to(player)
			var toward := at.direction_to(player)
			if enemy.get("tug_ready", false) and not attack_busy and distance <= WEAVER_TUG_RANGE and not _path_blocked(at, player):
				enemy.phase = "weaver_tug"
				enemy.time = 0.48
				enemy.shot_direction = toward if not toward.is_zero_approx() else Vector2.LEFT
			else:
				_step_weaver_position(index, delta)
		"weave":
			enemy.time -= delta
			if enemy.time <= 0.0:
				if not _path_blocked(enemy.position, (enemy.web_from + enemy.web_to) * 0.5, 5.0) and not _path_blocked(enemy.web_from, enemy.web_to, 5.0):
					if weaver_threads.size() == MAX_WEAVER_THREADS:
						weaver_threads.pop_front()
					weaver_threads.append({"from": enemy.web_from, "to": enemy.web_to})
					enemy.tug_ready = true
				enemy.phase = "chase"
				enemy.time = 1.5
		"weaver_tug":
			enemy.time -= delta
			if enemy.time <= 0.0:
				var target := at + Vector2(enemy.shot_direction) * WEAVER_TUG_RANGE
				enemy.phase = "recover"
				enemy.time = 0.50
				enemy.tug_ready = false
				var contact := Geometry2D.get_closest_point_to_segment(player, at, target)
				if player.distance_to(contact) <= PLAYER_RADIUS + 6.0 and not _path_blocked(at, player):
					if _try_parry(enemy, false):
						enemy.position = _slide(at, at.direction_to(player) * clampf(at.distance_to(player) - 42.0, 0.0, 45.0), ENEMY_RADIUS)
					else:
						_apply_enemy_hit(at, player.direction_to(at), 7, 28.0, false, enemy)
		"recover", "stun":
			enemy.time -= delta
			if enemy.time <= 0.0:
				enemy.phase = "chase"
				enemy.time = 0.8

func _step_weaver_position(index: int, delta: float) -> void:
	var enemy := enemies[index]
	var at: Vector2 = enemy.position
	var away := player.direction_to(at)
	if away.is_zero_approx():
		away = Vector2.RIGHT
	var distance := at.distance_to(player)
	enemy.web_plan_delay = maxf(0.0, float(enemy.get("web_plan_delay", 0.0)) - delta)
	if enemy.time == 0.0 and enemy.get("web_post", at).distance_to(at) < 18.0 and distance >= WEAVER_MIN_DISTANCE and distance <= WEAVER_MAX_DISTANCE:
		var lane := _best_weaver_thread(at)
		if not lane.is_empty():
			_begin_weaver_thread(enemy, lane)
			return
	if distance < WEAVER_MIN_DISTANCE:
		enemy.erase("web_post")
		_move_enemy(index, player + away * WEAVER_PREFERRED_DISTANCE, delta)
		return
	if enemy.web_plan_delay <= 0.0:
		enemy.web_plan_delay = 0.36
		var best_score := -INF
		for angle in [0.0, -0.35, 0.35, -0.72, 0.72, -1.15, 1.15, -1.6, 1.6]:
			var post := player + away.rotated(angle) * WEAVER_PREFERRED_DISTANCE
			if not FIELD.grow(-ENEMY_RADIUS).has_point(post) or _path_blocked(post, post, ENEMY_RADIUS):
				continue
			if _detour_for_enemy(at, post).is_equal_approx(at):
				continue
			var lane := _best_weaver_thread(post)
			if lane.is_empty():
				continue
			var score: float = float(lane.score) - at.distance_to(post) * 0.42
			if score > best_score:
				best_score = score
				enemy.web_post = post
		if best_score == -INF:
			enemy.erase("web_post")
	var destination: Vector2 = enemy.get("web_post", player + away * WEAVER_PREFERRED_DISTANCE)
	_move_enemy(index, destination, delta)

func _best_weaver_thread(post: Vector2) -> Dictionary:
	var approach := player.direction_to(post)
	if approach.is_zero_approx():
		return {}
	var guarded_routes: Array[Vector2] = []
	for index in enemies.size():
		if not _enemy_available(index) or not _is_spitter(index):
			continue
		var at: Vector2 = enemies[index].position
		if at.distance_to(player) <= SPIT_RANGE and not _path_blocked(player, at, PLAYER_RADIUS):
			guarded_routes.append(at)
	var best := {}
	var best_score := -INF
	for depth in [66.0, 96.0, 126.0]:
		var middle: Vector2 = player + approach * depth
		if _path_blocked(player, middle, PLAYER_RADIUS) or _path_blocked(post, middle, 5.0):
			continue
		for angle in [0.0, -0.32, 0.32]:
			var across := approach.rotated(angle).orthogonal()
			var start := _weaver_anchor(middle, across)
			var end := _weaver_anchor(middle, -across)
			var width := start.distance_to(end)
			if width < 64.0 or minf(middle.distance_to(start), middle.distance_to(end)) < 16.0:
				continue
			var overlaps := false
			for thread in weaver_threads:
				if middle.distance_to((thread.from + thread.to) * 0.5) < 54.0:
					overlaps = true
					break
			if overlaps:
				continue
			# Cruza la aproximación de Caelan y prefiere una hebra útil cerca de la pelea.
			var score := width - absf(depth - 86.0) * 0.55 - absf(angle) * 12.0
			for guard in guarded_routes:
				if Geometry2D.segment_intersects_segment(player, guard, start, end) != null:
					score += 34.0
					break
			if score > best_score:
				best_score = score
				best = {"from": start, "to": end, "score": score}
	return best

func _weaver_anchor(middle: Vector2, direction: Vector2) -> Vector2:
	for distance in [68.0, 52.0, 36.0, 20.0]:
		var anchor: Vector2 = middle + direction * distance
		if FIELD.grow(-8.0).has_point(anchor) and not _path_blocked(middle, anchor, 5.0):
			return anchor
	return middle

func _begin_weaver_thread(enemy: Dictionary, lane: Dictionary) -> void:
	enemy.web_from = lane.from
	enemy.web_to = lane.to
	enemy.phase = "weave"
	enemy.time = 0.72

func _trip_weaver_threads(from: Vector2, to: Vector2, index: int) -> void:
	if weaver_threads.is_empty() or (index >= 0 and not _is_slime_jumper(index) and not _is_spitter(index)):
		return
	for thread_index in weaver_threads.size():
		var thread := weaver_threads[thread_index]
		var crosses: bool = Geometry2D.segment_intersects_segment(from, to, thread.from, thread.to) != null
		var landing: bool = index >= 0 and enemies[index].phase == "recover" and _is_slime_jumper(index)
		if not crosses and not (landing and to.distance_to(Geometry2D.get_closest_point_to_segment(to, thread.from, thread.to)) <= 8.0):
			continue
		weaver_threads.remove_at(thread_index)
		if index < 0:
			web_trip_time = WEAVER_THREAD_TRIP
			combat.message = "Caelan tropieza con una hebra."
		else:
			enemies[index].phase = "stun"
			enemies[index].time = WEAVER_THREAD_TRIP
		return

func _cut_weaver_threads(reach: float, aim_threshold: float) -> void:
	for index in range(weaver_threads.size() - 1, -1, -1):
		var thread := weaver_threads[index]
		var contact := Geometry2D.get_closest_point_to_segment(player, thread.from, thread.to)
		if _sweep_contacts(contact, reach, aim_threshold, 6.0) and not _path_blocked(player, contact):
			weaver_threads.remove_at(index)

func _draw_weaver_threads() -> void:
	for thread in weaver_threads:
		lienzo.draw_line(thread.from, thread.to, Color("18352d"), 5.0)
		lienzo.draw_line(thread.from, thread.to, Color("79e2bc"), 2.0)
		lienzo.draw_circle(thread.from, 4.0, Color("bdffe5"))
		lienzo.draw_circle(thread.to, 4.0, Color("bdffe5"))

func _draw_weaver(enemy: Dictionary) -> void:
	var at: Vector2 = Vector2(enemy.position).round()
	lienzo.draw_circle(at, 13.0, Color("27271c"))
	for side in [-1, 1]:
		for row in [-8, 0, 8]:
			var knee := at + Vector2(side * 17, row - 6)
			lienzo.draw_line(at + Vector2(side * 6, row), knee, Color("6f5137"), 4.0)
			lienzo.draw_line(knee, knee + Vector2(side * 6, 8), Color("9a7450"), 3.0)
	lienzo.draw_rect(Rect2(at + Vector2(-10, -21), Vector2(20, 26)), Color("694831"))
	lienzo.draw_rect(Rect2(at + Vector2(-5, -17), Vector2(10, 16)), Color("4ba58a"))

func _plan_slime_strafe(enemy: Dictionary) -> void:
	var at: Vector2 = enemy.position
	var side := Vector2(enemy.shot_direction).orthogonal()
	var sign_hint := float(enemy.get("strafe_sign", 1.0))
	enemy.strafe_sign = -sign_hint
	var first := _slide(at, side * sign_hint * SLIME_SPIT_STRAFE_DISTANCE, ENEMY_RADIUS)
	var second := _slide(at, -side * sign_hint * SLIME_SPIT_STRAFE_DISTANCE, ENEMY_RADIUS)
	var first_clear := not _path_blocked(first, player, SPIT_RADIUS)
	if first_clear != (not _path_blocked(second, player, SPIT_RADIUS)):
		enemy.strafe_target = first if first_clear else second # no se esconde de su propio blanco
	else:
		enemy.strafe_target = first if at.distance_to(first) >= at.distance_to(second) - 1.0 else second

func _update_spit_aim(enemy: Dictionary) -> void:
	var origin: Vector2 = enemy.position
	# Solo el rumbo sostenido justifica proyectar hasta el impacto.
	var advance := Vector2.ZERO
	if straight_motion_time >= SPIT_STRAIGHT_CONFIRM:
		var velocity := last_player_velocity
		var offset := player - origin + velocity * SPIT_AIM_LOCK
		var speed_difference := SPIT_SPEED * SPIT_SPEED - velocity.length_squared()
		var along := offset.dot(velocity)
		var flight_time := (along + sqrt(along * along + speed_difference * offset.length_squared())) / speed_difference
		advance = (velocity * (SPIT_AIM_LOCK + minf(flight_time, SPIT_LIFETIME))).limit_length(SPIT_MAX_STRAIGHT_LEAD)
	var target := _slide(player, advance, PLAYER_RADIUS)
	if _path_blocked(origin, target, SPIT_RADIUS):
		target = player
	var direction := origin.direction_to(target)
	if not direction.is_zero_approx():
		enemy.shot_direction = direction

func _start_ranged_warning(enemy: Dictionary, duration: float) -> void:
	enemy.phase = "spit_tell"
	enemy.time = duration
	enemy.duration = duration
	enemy.shot_direction = Vector2(enemy.position).direction_to(player)
	if enemy.shot_direction == Vector2.ZERO:
		enemy.shot_direction = Vector2.LEFT

func _step_watch_cycle(enemy: Dictionary, delta: float) -> void:
	var origin: Vector2 = enemy.position
	var distance := origin.distance_to(player)
	var has_shot := distance <= WATCH_SHOT_RANGE and not _path_blocked(origin, player, SPIT_RADIUS)
	enemy.watch_run_left = maxf(0.0, float(enemy.get("watch_run_left", WATCH_ESCAPE_TIME)) - delta)
	if enemy.watch_run_left > 0.0 and (distance < WATCH_SHOT_RANGE - 30.0 or not has_shot):
		_step_watch_escape(enemy, delta)
	elif has_shot:
		enemy.watch_run_left = WATCH_ESCAPE_TIME
		_start_ranged_warning(enemy, WATCH_SHOT_TELL)

func _step_watch_escape(enemy: Dictionary, delta: float) -> void:
	var point: Vector2 = enemy.position
	var away := player.direction_to(point)
	if away == Vector2.ZERO:
		away = Vector2.RIGHT
	var direction := away
	var toward_terrace := point.direction_to(Zones.LOOKOUT_WATCH_RETREAT)
	if point.distance_to(Zones.LOOKOUT_WATCH_RETREAT) > 32.0 and away.dot(toward_terrace) > 0.25:
		direction = toward_terrace
	var best := point
	var best_score := -INF
	for angle: float in [0.0, 0.85, -0.85, 1.55, -1.55, 2.25, -2.25]:
		var motion := direction.rotated(angle)
		var candidate := _slide(point, motion * WATCH_ESCAPE_SPEED * delta, ENEMY_RADIUS)
		if point.is_equal_approx(candidate):
			continue
		var probe := _slide(candidate, motion * 48.0, ENEMY_RADIUS)
		var score := player.distance_to(probe) + point.distance_to(probe) * 0.25
		if score > best_score:
			best_score = score
			best = candidate
	enemy.position = best

func _step_ram(enemy: Dictionary, delta: float) -> void:
	var origin: Vector2 = enemy.position
	match enemy.phase:
		"chase":
			if origin.distance_to(player) > 265.0:
				_move_enemy(_ram_index(), player, delta)
				return
			if enemy.get("ram_charge_next", true):
				enemy.facing = origin.direction_to(player)
				if Vector2(enemy.facing) == Vector2.ZERO:
					enemy.facing = Vector2.LEFT
				enemy.target = _ram_lane_end(origin, enemy.facing)
				enemy.ram_hits_wall = origin.distance_to(enemy.target) < RAM_RANGE - 0.1
				enemy.ram_hit = false
				enemy.phase = "ram_tell"
				enemy.time = RAM_TELL
			else:
				var lateral := origin.direction_to(player).orthogonal()
				if lateral == Vector2.ZERO:
					lateral = Vector2.DOWN
				var fall_centers: Array[Vector2] = []
				for offset: float in [0.0, -101.0, 101.0]:
					fall_centers.append(_clear_terrain_position(player + lateral * offset, RAM_FALL_RADIUS))
				enemy.ram_fall_centers = fall_centers
				enemy.phase = "ram_dust"
				enemy.time = RAM_DUST_TIME
			enemy.ram_charge_next = not enemy.get("ram_charge_next", true)
		"ram_tell":
			enemy.time -= delta
			if enemy.time <= 0.0:
				enemy.phase = "ram_charge"
		"ram_charge":
			var target: Vector2 = enemy.target
			var next := origin.move_toward(target, RAM_SPEED * delta)
			enemy.position = next
			var touch := Geometry2D.get_closest_point_to_segment(player, origin, next)
			if not enemy.ram_hit and player.distance_to(touch) <= RAM_RADIUS + PLAYER_RADIUS and not _path_blocked(touch, player):
				enemy.ram_hit = true
				_apply_enemy_hit(touch, -Vector2(enemy.facing), 16, 48.0, true, enemy)
				if enemy.phase != "ram_charge":
					return
			if next.is_equal_approx(target):
				enemy.phase = "ram_stagger" if enemy.ram_hits_wall else "ram_recover"
				enemy.time = RAM_STAGGER if enemy.ram_hits_wall else 0.52
		"ram_dust":
			enemy.time -= delta
			if enemy.time <= 0.0:
				for center: Vector2 in enemy.ram_fall_centers:
					if player.distance_to(center) <= RAM_FALL_RADIUS + PLAYER_RADIUS:
						_apply_enemy_hit(center, Vector2.ZERO, 11, 0.0)
						break
				enemy.phase = "ram_rocks"
				enemy.time = 0.19
		"ram_rocks", "ram_stagger", "ram_recover", "stun":
			enemy.time -= delta
			if enemy.time <= 0.0:
				enemy.phase = "chase"

func _ram_lane_end(origin: Vector2, direction: Vector2) -> Vector2:
	var last := origin
	var bounds := FIELD.grow(-ENEMY_RADIUS)
	var distance := 4.0
	while distance <= RAM_RANGE:
		var next := origin + direction * distance
		if not bounds.has_point(next) or _path_blocked(last, next, ENEMY_RADIUS):
			return last
		last = next
		distance += 4.0
	var end := origin + direction * RAM_RANGE
	return end if bounds.has_point(end) and not _path_blocked(last, end, ENEMY_RADIUS) else last

func _heavy_interrupts(enemy: Dictionary) -> bool:
	return enemy.phase in ["tell", "spit_tell", "beetle_tell", "heron_tell"]

func _shows_heavy_interrupt(index: int) -> bool:
	return _heavy_interrupts(enemies[index]) and (_is_slime_jumper(index) or _is_spitter(index) or enemies[index].spec.has("prototype"))

func _heavy_interrupt_strength(index: int) -> float:
	var available_time := float(enemies[index].time) - HEAVY_IMPACT_TIME * _enemy_ice_rate(index)
	return lerpf(0.35, 1.0, clampf(available_time / 0.18, 0.0, 1.0))

func _start_enemy_attack(enemy: Dictionary, index: int, boss: bool) -> void:
	if _is_stone_sentinel(index):
		enemy.phase = "stone_tell"
		enemy.time = STONE_TELL
		enemy.duration = STONE_TELL
		return
	if boss and boss_dash_next:
		var origin: Vector2 = enemy.position
		var target := _boss_dash_target(origin)
		if origin.distance_to(target) >= BOSS_DASH_RADIUS:
			enemy.phase = "dash_tell"
			enemy.time = BOSS_DASH_TELL
			enemy.duration = BOSS_DASH_TELL
			enemy.from = origin
			enemy.target = target
			enemy.dash_hit = false
			boss_dash_next = false
			return
	enemy.phase = "tell"
	enemy.time = BOSS_LEAP_TELL if boss else (0.82 if index % 2 == 0 else 1.04)
	enemy.target = _landing_for_player()
	var origin: Vector2 = enemy.position
	enemy.short_leap = _is_slime_jumper(index) and origin.distance_to(player) <= SLIME_SHORT_LEAP_RANGE
	if enemy.short_leap:
		enemy.time = SLIME_SHORT_LEAP_TELL
		var landing := _landing_position(origin + (player - origin).limit_length(SLIME_SHORT_LEAP_RANGE))
		enemy.target = landing if origin.distance_to(landing) <= SLIME_SHORT_LEAP_RANGE else origin
	enemy.duration = enemy.time
	if boss:
		boss_dash_next = true
	elif campaign_route and zone in [Zones.ENTRY, Zones.FOREST] and not heavy_hint_seen and not enemy.short_leap and _is_slime_jumper(index):
		heavy_hint_requested.emit()

func _step_stone_strike(enemy: Dictionary, delta: float) -> void:
	enemy.time -= delta
	if enemy.time > 0.0:
		return
	match enemy.phase:
		"stone_tell":
			enemy.phase = "stone_hit"
			enemy.time = STONE_IMPACT_TIME
			var origin: Vector2 = enemy.position
			var toward_player := origin.direction_to(player)
			if origin.distance_to(player) <= STONE_STRIKE_RANGE and Vector2(enemy.facing).dot(toward_player) >= cos(STONE_STRIKE_HALF_ANGLE) and not _path_blocked(origin, player):
				_apply_enemy_hit(origin, -toward_player, STONE_STRIKE_DAMAGE, STONE_GUARD_COST, false, enemy)
		"stone_hit":
			_open_stone_flank(enemy)
		"stone_recover":
			enemy.phase = "chase"

func _open_stone_flank(enemy: Dictionary) -> void:
	enemy.phase = "stone_recover"
	enemy.time = STONE_RECOVERY

func _boss_dash_target(origin: Vector2) -> Vector2:
	var direction := origin.direction_to(player)
	var last := origin
	var bounds := FIELD.grow(-ENEMY_RADIUS)
	var clearance := maxf(ENEMY_RADIUS, BOSS_DASH_RADIUS) + 1.0
	for distance_step in range(2, int(BOSS_DASH_RANGE) + 1, 2):
		var point := origin + direction * distance_step
		if not bounds.has_point(point) or _path_blocked(last, point, clearance):
			break
		last = point
	return last

func _step_boss_dash(enemy: Dictionary, delta: float) -> void:
	enemy.time = maxf(0.0, enemy.time - delta)
	if enemy.phase == "dash_tell":
		if enemy.time <= 0.0:
			enemy.phase = "dash"
			enemy.duration = BOSS_DASH_TIME
			enemy.time = enemy.duration
		return
	var previous: Vector2 = enemy.position
	var origin: Vector2 = enemy.from
	var target: Vector2 = enemy.target
	var next := origin.lerp(target, 1.0 - enemy.time / enemy.duration)
	enemy.position = next
	if not enemy.dash_hit and previous != next:
		var contact := Geometry2D.get_closest_point_to_segment(player, previous, next)
		if player.distance_to(contact) <= BOSS_DASH_RADIUS + PLAYER_RADIUS and not _path_blocked(contact, player):
			enemy.dash_hit = true
			# La guardia se orienta hacia el lado desde el que llega el embate.
			_apply_enemy_hit(contact, -origin.direction_to(target), BOSS_DASH_DAMAGE, BOSS_DASH_GUARD_COST, true, enemy)
			if enemy.phase != "dash":
				return
	if enemy.time <= 0.0:
		enemy.phase = "recover"
		enemy.time = RECOVER_TIME

func _alert_enemy(index: int, alert_allies: bool) -> void:
	var enemy := enemies[index]
	enemy.alert = true
	enemy.search = 0.0
	enemy.last_seen = player
	enemy.rest = 0.0
	enemy.healing = 0.0
	if enemy.phase in ["idle", "alert", "return"]:
		enemy.phase = "chase"
		if _is_lookout_watch(index):
			enemy.watch_run_left = WATCH_ESCAPE_TIME
	if not alert_allies:
		return
	for other_index in enemies.size():
		var other := enemies[other_index]
		if other_index != index and _enemy_available(other_index) and not other.alert and enemy.position.distance_to(other.position) <= ALERT_RADIUS:
			_alert_enemy(other_index, false)

func _step_detection(index: int, delta: float) -> bool:
	var enemy := enemies[index]
	var point: Vector2 = enemy.position
	var home: Vector2 = enemy.home
	var sight_range := SIGHT_RANGE if not enemy.alert else PURSUIT_SIGHT_RANGE
	if enemy.spec.get("weaver", false):
		sight_range = maxf(sight_range, WEAVER_MAX_DISTANCE)
	var visible_player := point.distance_to(player) <= sight_range * DETECTION_RANGE_MULTIPLIER and not _path_blocked(point, player)
	if enemy.phase in ["idle", "alert"]:
		var in_cone := visible_player and Vector2.LEFT.dot(point.direction_to(player)) >= SIGHT_THRESHOLD
		enemy.detection = minf(DETECTION_TIME, enemy.detection + delta) if in_cone else 0.0
		enemy.phase = "alert" if in_cone else "idle"
		if enemy.detection >= DETECTION_TIME:
			_alert_enemy(index, true)
		elif not in_cone:
			enemy.rest += delta
			if enemy.rest >= ENEMY_HEAL_DELAY and enemy.hp < enemy.spec.hp:
				enemy.healing += ENEMY_HEAL_RATE * delta
				var restored := floori(enemy.healing)
				enemy.hp = mini(enemy.spec.hp, enemy.hp + restored)
				enemy.healing -= restored
		return true
	if enemy.phase == "return":
		if point.distance_to(home) <= 5.0:
			enemy.position = home
			enemy.phase = "idle"
		else:
			_move_enemy(index, home, delta, false)
		return true
	var inside_leash := home.distance_to(player) <= LEASH_RANGE
	enemy.search = 0.0 if inside_leash and visible_player else enemy.search + delta
	if inside_leash and visible_player:
		enemy.last_seen = player
	# Un salto en curso se resuelve antes de que el enemigo vuelva a su zona.
	var watch_committed: bool = _is_lookout_watch(index) and enemy.phase in ["spit_tell", "recover"]
	if not watch_committed and enemy.phase not in ["air", "dash", "stone_tell", "stone_hit", "stone_recover", "ram_tell", "ram_charge", "ram_dust", "ram_rocks", "ram_stagger", "beetle_tell", "heron_tell", "heron_strike"] and (not inside_leash or enemy.search >= SEARCH_TIME):
		enemy.phase = "return"
		enemy.alert = false
		enemy.detection = 0.0
		return true
	if enemy.phase == "chase" and not visible_player:
		if _is_lookout_watch(index):
			return false
		_move_enemy(index, enemy.last_seen, delta)
		return true
	return false

func _step_exploration(delta: float) -> void:
	for index in enemies.size():
		if _enemy_available(index) and (enemies[index].alert or enemies[index].phase == "alert"):
			quiet_time = 0.0
			return
	var recovery_delta := clampf(quiet_time + delta - COMBAT_END_DELAY - MANA_REST_DELAY, 0.0, delta)
	quiet_time = minf(quiet_time + delta, COMBAT_END_DELAY + MANA_REST_DELAY)
	combat.recover_mana(recovery_delta)
	if campaign_route and _exit_open():
		checkpoint = player

func _exit_open() -> bool:
	return quiet_time >= COMBAT_END_DELAY

func _try_exit() -> bool:
	if zone in Zones.SENDERO_ROOMS or zone in [Zones.RIVER, Zones.EDGE, Zones.TRIAL, Zones.LOOKOUT, Zones.RIDGE]:
		return false
	var exit_position := _exit_position()
	if combat.status != "active" or paused or upgrade_pending() or spring_open or altar_open or player.distance_to(exit_position) > EXIT_RADIUS:
		return false
	if not _exit_open():
		combat.message = "Pierde a los enemigos para salir."
		_sync()
		return false
	if campaign_route:
		if cargo_count() == 0 and not ascent_practice:
			combat.message = "Vence al primer grupo para recoger madera."
			_sync()
			return false
		_finish_route("won" if _guardian_cleared() else "retired")
		return true
	combat.status = "won"
	combat.message = "Has salido del sendero."
	_sync()
	return true

func _exit_position() -> Vector2:
	if zone == Zones.SLOPE:
		return Zones.SLOPE_EXTRACTION
	if zone == Zones.ENTRY and not entry_layout.is_empty():
		return EntryLayout.extraction(entry_layout)
	return EXTRACTION_POINT if campaign_route else EXIT_POINT

func _finish_route(outcome: String) -> void:
	route_outcome = outcome
	combat.status = "lost" if outcome == "lost" else "won"
	paused = false
	_save()
	_sync()

func _attack_slot_taken(allow_slime_overlap: bool = false) -> bool:
	if zone == Zones.SLOPE and not projectiles.is_empty():
		return true
	var coordinated := zone in Zones.SENDERO_ROOMS or zone in [Zones.TRIAL, Zones.SLOPE] or (mixed_linde and zone == Zones.EDGE)
	for index in enemies.size():
		if not _enemy_available(index):
			continue
		var enemy := enemies[index]
		if allow_slime_overlap and enemy.phase in ["tell", "air"] and _is_slime_jumper(index):
			continue
		if enemy.phase in ["air", "dash", "dash_tell", "stone_tell", "stone_hit", "weaver_tug", "beetle_tell", "heron_tell", "heron_strike"]:
			return true
		if zone == Zones.SLOPE and enemy.phase == "spit_tell":
			return true
		if enemy.phase == "spit_tell" and (not coordinated or enemy.time > MIXED_OVERLAP):
			return true
		if enemy.phase == "tell" and enemy.time > (MIXED_OVERLAP if coordinated else OVERLAP_WINDOW):
			return true
	return false

func _step_lookout_fall(delta: float) -> void:
	if lookout_fall_phase.is_empty():
		if Zones.LOOKOUT_FALL.grow(64.0).has_point(player):
			lookout_fall_phase = "dust"
			lookout_fall_time = LOOKOUT_DUST_TIME
		return
	lookout_fall_time -= delta
	if lookout_fall_time > 0.0:
		return
	match lookout_fall_phase:
		"dust":
			lookout_fall_phase = "rocks"
			lookout_fall_time = LOOKOUT_ROCK_TIME
			if Zones.LOOKOUT_FALL.grow(PLAYER_RADIUS).has_point(player):
				_apply_enemy_hit(Zones.LOOKOUT_FALL.get_center(), Vector2.ZERO, LOOKOUT_FALL_DAMAGE, 0.0)
		"rocks":
			lookout_fall_phase = "cooldown"
			lookout_fall_time = LOOKOUT_FALL_COOLDOWN
		"cooldown":
			lookout_fall_phase = ""

func _spit_contact_distance(from: Vector2, direction: Vector2, length: float, center: Vector2, radius: float) -> float:
	var offset := center - from
	var along := offset.dot(direction)
	var lateral_sq := maxf(0.0, offset.length_squared() - along * along)
	if lateral_sq > radius * radius:
		return INF
	var half_chord := sqrt(radius * radius - lateral_sq)
	var distance := maxf(0.0, along - half_chord)
	if along + half_chord < 0.0 or distance > length:
		return INF
	var contact := from + direction * distance
	return INF if _path_blocked(from, contact, SPIT_RADIUS) or _path_blocked(contact, center) else distance

func _slime_spit_hits_jumper(from: Vector2, to: Vector2, direction: Vector2) -> bool:
	var length := from.distance_to(to)
	var nearest := _spit_contact_distance(from, direction, length, player, PLAYER_RADIUS + SPIT_RADIUS)
	var victim := -1
	for index in enemies.size():
		if not _enemy_available(index) or enemies[index].phase == "air":
			continue
		if not _is_slime_jumper(index) and enemies[index].spec.get("prototype", &"") != &"beetle":
			continue
		var distance := _spit_contact_distance(from, direction, length, enemies[index].position, ENEMY_RADIUS + SPIT_RADIUS)
		if distance < nearest:
			nearest = distance
			victim = index
	if victim == -1:
		return false
	var enemy := enemies[victim]
	if not enemy.spec.get("friendly_spit_stun_immune", false):
		enemy.phase = "stun"
		enemy.time = FRIENDLY_SPIT_STUN
		enemy.duration = FRIENDLY_SPIT_STUN
	if enemy.phase != "beetle_guard":
		enemy.position = _slide(enemy.position, direction * 16.0, ENEMY_RADIUS)
	impact_sparks.append({"position": enemy.position, "time": HIT_FLASH_DURATION})
	return true

func _step_projectiles(delta: float) -> void:
	for index in range(projectiles.size() - 1, -1, -1):
		var shot := projectiles[index]
		var from: Vector2 = shot.position
		var direction: Vector2 = shot.direction
		var speed := SPIT_SPEED if shot.get("slime_spit", false) else WATCH_PROJECTILE_SPEED
		var to := from + direction * speed * minf(delta, shot.time)
		shot.time -= delta
		if shot.get("deflected", false):
			if _deflected_shot_hits(from, to, direction) or shot.time <= 0.0 or not FIELD.has_point(to) or _path_blocked(from, to, SPIT_RADIUS):
				projectiles.remove_at(index)
				if combat.status != "active":
					return
			else:
				shot.position = to
			continue
		if shot.get("slime_spit", false) and _slime_spit_hits_jumper(from, to, direction):
			projectiles.remove_at(index)
			continue
		var contact := Geometry2D.get_closest_point_to_segment(player, from, to)
		if player.distance_to(contact) <= PLAYER_RADIUS + SPIT_RADIUS and not _path_blocked(from, contact, SPIT_RADIUS) and not _path_blocked(contact, player):
			projectiles.remove_at(index)
			_apply_enemy_hit(contact, -direction, SPIT_DAMAGE, SPIT_GUARD_COST, true, {}, true)
			if combat.status != "active":
				return
		elif shot.time <= 0.0 or not FIELD.has_point(to) or _path_blocked(from, to, SPIT_RADIUS):
			projectiles.remove_at(index)
		else:
			shot.position = to

func _landing_for_player() -> Vector2:
	var inner := FIELD.grow(-ENEMY_RADIUS)
	return _landing_position(player.clamp(inner.position, inner.end))

func _landing_position(point: Vector2) -> Vector2:
	return _clear_terrain_position(point, ENEMY_RADIUS)

func _clear_terrain_position(point: Vector2, radius: float) -> Vector2:
	var bounds := FIELD.grow(-radius)
	var desired := point.clamp(bounds.position, bounds.end)
	if not _path_blocked(desired, desired, radius):
		return desired
	var closest := ENTRANCE
	var best := INF
	for obstacle in _solid_terrain():
		var edge := obstacle.grow(radius + 1.0)
		var points: Array[Vector2] = _rect_corners(edge)
		points.append(Vector2(edge.position.x, clampf(desired.y, edge.position.y, edge.end.y)))
		points.append(Vector2(edge.end.x, clampf(desired.y, edge.position.y, edge.end.y)))
		points.append(Vector2(clampf(desired.x, edge.position.x, edge.end.x), edge.position.y))
		points.append(Vector2(clampf(desired.x, edge.position.x, edge.end.x), edge.end.y))
		for sample in points:
			var candidate := sample.clamp(bounds.position, bounds.end)
			var distance := desired.distance_squared_to(candidate)
			if distance < best and not _path_blocked(candidate, candidate, radius):
				closest = candidate
				best = distance
	return closest

func _rect_corners(area: Rect2) -> Array[Vector2]:
	return [area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)]

func _connect_waypoints(ids: PackedInt64Array, point_id: int) -> void:
	var position_at := enemy_paths.get_point_position(point_id)
	for other in ids:
		if not _path_blocked(position_at, enemy_paths.get_point_position(other), ENEMY_RADIUS):
			enemy_paths.connect_points(point_id, other)

func _refresh_enemy_paths() -> void:
	enemy_paths.clear()
	var safe_field := FIELD.grow(-ENEMY_RADIUS - 1.0)
	for obstacle in _solid_terrain():
		for waypoint in _rect_corners(obstacle.grow(ENEMY_RADIUS + 5.0)):
			if not safe_field.has_point(waypoint) or _path_blocked(waypoint, waypoint, ENEMY_RADIUS):
				continue
			var existing := enemy_paths.get_point_ids()
			var id := existing.size() + 2
			enemy_paths.add_point(id, waypoint)
			_connect_waypoints(existing, id)
	paths_dirty = false
	paths_trunk_broken = trunk_broken

func _detour_for_enemy(from: Vector2, to: Vector2) -> Vector2:
	if not _path_blocked(from, to, ENEMY_RADIUS):
		return to
	for waypoint in _enemy_waypoint_path(from, to):
		if waypoint.distance_squared_to(from) > 0.25:
			return waypoint
	return from

func _enemy_waypoint_path(from: Vector2, to: Vector2) -> PackedVector2Array:
	if paths_dirty or paths_trunk_broken != trunk_broken:
		_refresh_enemy_paths()
	var ids := enemy_paths.get_point_ids()
	enemy_paths.add_point(0, from)
	_connect_waypoints(ids, 0)
	enemy_paths.add_point(1, to)
	_connect_waypoints(ids, 1)
	var path := enemy_paths.get_point_path(0, 1)
	enemy_paths.remove_point(0)
	enemy_paths.remove_point(1)
	return path

func _chase(index: int, delta: float) -> void:
	_move_enemy(index, player, delta)

func _move_enemy(index: int, destination: Vector2, delta: float, separate: bool = true) -> void:
	var enemy := enemies[index]
	var point: Vector2 = enemy.position
	var target := _detour_for_enemy(point, _clear_terrain_position(destination, ENEMY_RADIUS))
	var pace := (101.0 if index % 2 == 0 else 86.0) * _sap_speed(index)
	var motion := point.direction_to(target) * minf(pace, point.distance_to(target) / maxf(delta, 0.001))
	for other_index in enemies.size():
		if not separate or index == other_index or not _enemy_available(other_index):
			continue
		var other: Vector2 = enemies[other_index].position
		if point.distance_to(other) < 47:
			motion += other.direction_to(point) * 76
	enemy.position = _slide(point, motion * delta, ENEMY_RADIUS)

## Cuánto ha avanzado el aviso de un salto y si ya no se puede esquivar (lo leen el 2D y el 3D).
func landing_warning(index: int) -> Dictionary:
	var enemy := enemies[index]
	var boss := campaign_route and index == BOSS_INDEX
	return {
		"progress": 1.0 - enemy.time / enemy.duration if enemy.phase == "tell" else 1.0,
		"locked": enemy.phase == "air" or enemy.get("short_leap", false) or enemy.time <= (BOSS_LEAP_LOCK if boss else TELL_LOCK),
	}

func _landing_radius(index: int) -> float:
	if _is_slime_jumper(index) and enemies[index].get("short_leap", false):
		return SLIME_SHORT_LEAP_RADIUS
	if campaign_route and index == BOSS_INDEX:
		return 68.0
	return 40.0 if index % 2 == 0 else 49.0

func _enemy_impact(index: int) -> void:
	var enemy := enemies[index]
	var radius := _landing_radius(index)
	if zone == Zones.RIVER and sendero_events.get("enemy_prototypes", false) and BranchLayout.river_gap(branch_layout.river).grow(20.0).has_point(enemy.position):
		var heron_index := enemies.find_custom(func(other: Dictionary) -> bool: return other.kind == &"heron")
		var heron: Dictionary = enemies[heron_index] if heron_index >= 0 else {}
		if heron_index >= 0 and _enemy_available(heron_index) and Vector2(heron.position).distance_to(enemy.position) <= HERON_POKE_RANGE + 18.0 and not _path_blocked(heron.position, enemy.position):
			heron.splash_target = enemy.position
			heron.splash_time = 0.90
			_alert_enemy(heron_index, false)
	if _is_slime_jumper(index) and _in_fire_trial_water(enemy.position):
		splash_time = SPLASH_DURATION
		for other in enemies.size():
			var at: Vector2 = enemies[other].position
			if _enemy_available(other) and fire_water.distance_to(at) <= SPLASH_RADIUS and not _path_blocked(fire_water, at):
				wet_enemies[other] = WET_DURATION
		if player.distance_to(fire_water) <= SPLASH_RADIUS and not _path_blocked(fire_water, player):
			player_wet_time = WET_DURATION
	if player.distance_to(enemy.position) > radius + PLAYER_RADIUS:
		return
	if _has_procedural_layout() and _path_blocked(enemy.position, player):
		return
	var source: Vector2 = enemy.from
	var parry_attacker: Dictionary = {} if campaign_route and index == BOSS_INDEX else enemy
	_apply_enemy_hit(enemy.position, player.direction_to(source), enemy.spec.damage, enemy.spec.guard_cost, false, parry_attacker)

func _apply_enemy_hit(center: Vector2, to_source: Vector2, damage: int, guard_cost: float,
		along_charge: bool = false, attacker: Dictionary = {}, projectile: bool = false) -> void:
	if _try_parry(attacker, projectile):
		if projectile and _level_upgrade(Upgrade.RETURN_SHOT):  # vuelve por donde vino, hacia quien la lanzó
			projectiles.append({"position": center, "direction": to_source, "time": SPIT_LIFETIME, "deflected": true})
		return
	var facing := aim.dot(to_source) >= 0.5
	if _level_upgrade(Upgrade.STEADY_GUARD):
		guard_cost *= Upgrade.STEADY_GUARD_MULTIPLIER
	if projectile and guardian_style:
		guard_cost *= GUARDIAN_PROJECTILE_COST_RATIO
	if guardian_style and is_mace():
		guard_cost *= MACE_GUARD_COST_RATIO
	var result: Dictionary = combat.receive_hit(damage, guard_cost, guarding and (facing or guardian_style), guardian_style)
	if result.ignored:
		return
	if parry_time > 0.0 and int(result.damage) > 0:
		parry_time = 0.0
		parry_recovery = PARRY_RECOVERY
	if guardian_style and result.blocked:
		guard_parries += 1
		if is_mace():
			mace_stored_charge = minf(1.0, mace_stored_charge + MACE_STORED_PER_BLOCK)
		var atacante := enemies.find(attacker) if not attacker.is_empty() and not projectile else -1
		if atacante >= 0:
			var mojado := wet_enemies.has(atacante)
			if _level_upgrade(Upgrade.GUARD_EMBERS):
				_apply_burn(atacante)
			if mojado and _synergy("Escudo de vapor") and not _elite_or_boss(atacante):
				_stun_enemy(atacante, Upgrade.STEAM_STUN)
			if mojado and _level_upgrade(Upgrade.FROST_SHIELD) and not chilled_enemies.has(atacante):
				_apply_ice(atacante, true)
			if _level_upgrade(Upgrade.TIDE_WALL) and not chilled_enemies.has(atacante):
				wet_enemies[atacante] = WET_DURATION
		elif projectile and _level_upgrade(Upgrade.WIND_WALL):
			_deflect_shot(center)
	if _has_upgrade(Upgrade.RESONANT_GUARD) and result.blocked and not result.broken and combat.status == "active":
		combat.gain_mana(Upgrade.GUARD_MANA)
	# El tambaleo es independiente del retroceso físico existente.
	# Los golpes bloqueados que causan daño generan una reacción más tenue.
	if int(result.damage) > 0:
		var away := center.direction_to(player) if not along_charge else -to_source
		if away.length_squared() < 0.0001:
			away = -to_source
		if away.length_squared() < 0.0001:
			away = -aim.normalized() if aim.length_squared() > 0.0001 else Vector2.LEFT
		hurt_visual_direction = away * (0.55 if bool(result.blocked) else 1.0)
		hurt_visual_time = HURT_VISUAL_DURATION
	_float_damage(player, result.damage, Color("ff9c83"))
	var knockback := 12.0 if result.blocked else 24.0
	player = _slide(player, -to_source * knockback, PLAYER_RADIUS)
	if result.broken:
		guarding = false
		attack_time = 0.0
		light_combo_step = 0
		heavy_combo_step = 0
		heavy_queued = false
		combo_queued = false
	if campaign_route and combat.status == "lost":
		_finish_route("lost")
		return
	_save()
	_sync()

func _try_parry(attacker: Dictionary, projectile: bool) -> bool:
	if not counter_style or parry_time <= 0.0 or combat.status != "active" or combat.invulnerable > 0.0:
		return false
	if attacker.is_empty() and not projectile:
		return false
	parry_time = 0.0
	parry_recovery = 0.0
	parry_followup = PARRY_FOLLOWUP
	parry_flash = PARRY_FEEDBACK_DURATION
	parry_target = attacker
	combat.stamina = minf(Combat.STAMINA_MAX, combat.stamina + Combat.LIGHT_COST)
	quiet_time = 0.0
	var marcado := enemies.find(attacker) if not attacker.is_empty() else -1
	if marcado >= 0:
		if wet_enemies.has(marcado) and _level_upgrade(Upgrade.FROST_PARRY) and not chilled_enemies.has(marcado):
			_apply_ice(marcado)
		elif _level_upgrade(Upgrade.TIDE_PARRY) and not chilled_enemies.has(marcado):
			wet_enemies[marcado] = WET_DURATION
		if _level_upgrade(Upgrade.DUEL_MARK):
			duel_marks[marcado] = Upgrade.DUEL_MARK_TIME
	if not attacker.is_empty():
		if attacker.phase == "stone_hit":
			_open_stone_flank(attacker)
			attacker.time *= PARRY_STUN_MULTIPLIER
		else:
			var boss_charge: bool = attacker.phase in ["dash", "ram_charge"]
			attacker.phase = "stun"
			attacker.time = PARRY_BOSS_STUN if boss_charge else PARRY_STUN
			attacker.duration = attacker.time
			if marcado >= 0 and not projectile and is_mace() and _level_upgrade(Upgrade.MACE_PARRY):
				var derrotados: Array[int] = []
				_mace_push(marcado, player, MACE_PUSH_SECOND, derrotados)  # con Choque: Parada contra el muro
				if _register_defeats(derrotados):
					return true
	if _has_upgrade(Upgrade.RESONANT_GUARD):
		combat.gain_mana(Upgrade.GUARD_MANA)
	if combat.pact == Combat.RETALIATION_PACT:
		combat.pact_charged = true
	combat.message = "Proyectil desviado." if projectile else "Parry · el atacante queda expuesto."
	_save()
	_sync()
	return true

func _float_damage(position_at: Vector2, amount: int, color: Color) -> void:
	if damage_numbers and amount > 0:  # un golpe parado del todo no deja un «0» flotando
		floating_text.append({"position": position_at + Vector2(-8,-36), "amount": amount, "color": color, "time": 0.75})

func _advance_hit_effects(delta: float) -> void:
	heavy_hint_time = maxf(0.0, heavy_hint_time - delta)
	hurt_visual_time = maxf(0.0, hurt_visual_time - delta)
	for enemy in enemies:
		enemy.hit_flash = maxf(0.0, float(enemy.hit_flash) - delta)
	for index in range(impact_sparks.size() - 1, -1, -1):
		impact_sparks[index].time -= delta
		if impact_sparks[index].time <= 0.0:
			impact_sparks.remove_at(index)

func _update_floats(delta: float) -> void:
	for index in range(floating_text.size() - 1, -1, -1):
		var item := floating_text[index]
		item.position.y -= 34.0 * delta
		item.time -= delta
		if item.time <= 0.0: floating_text.remove_at(index)

func _sync() -> void:
	var mode := "Listo"
	if combat.is_drinking(): mode = "Bebiendo poción"
	elif combat.guard_break > 0.0: mode = "Guardia rota"
	elif pulse_time > 0.0: mode = "Pulso"
	elif parry_time > 0.0: mode = "Parry"
	elif parry_recovery > 0.0: mode = "Recuperación"
	elif parry_followup > 0.0 and _level_upgrade(Upgrade.EMBER_HEAVY): mode = "Brasas listas"
	elif parry_followup > 0.0: mode = "Réplica lista"
	elif guarding: mode = "Bloqueando"
	elif attack_time > 0.0:
		if attack_heavy: mode = "Pesado 2/2" if heavy_combo_step == 2 else "Ataque pesado"
		elif attack_riposte: mode = "Réplica"
		elif light_combo_step == 3: mode = "Ligero 3/3 · remate"
		elif light_combo_step == 2: mode = "Ligero 2/2"
		elif combo_queued: mode = "Ligero 1/2 (encadenado)"
		else: mode = "Ligero 1/2"
	var hud_state := combat.hud_data(enemies.size(), mode)
	hud_state["counter_style"] = counter_style
	if is_falling():
		hud_state["status"] = "active"
	if exploration:
		hud_state["exploration"] = true
		hud_state["exit_open"] = _exit_open()
	if campaign_route:
		hud_state["campaign_route"] = true
		hud_state["cargo"] = cargo_count()
		hud_state["ore"] = ore_count()
		hud_state["route_outcome"] = route_outcome
		hud_state["save_error"] = save_error
		hud_state["upgrade_pending"] = upgrade_pending()
		hud_state["upgrade"] = run_upgrade
		hud_state["upgrade_offer"] = _current_upgrade_offer() if hud_state.upgrade_pending else upgrade_offer
		hud_state["upgrade_charged"] = upgrade_charged
		hud_state["second_upgrade"] = second_upgrade
		hud_state["second_upgrade_charged"] = second_upgrade_charged
		if not run_progress.is_empty():
			hud_state["run_progress"] = {
				"xp": int(run_progress.xp),
				"next": RunProgress.next_threshold(run_progress.choices),
				"choices": run_progress.choices.duplicate(),
				"level_pending": _level_offer_pending(),
			}
		hud_state["grove_cache_found"] = grove_cache_found
		hud_state["spring_open"] = spring_open
		hud_state["altar_open"] = altar_open
		hud_state["pact"] = combat.pact
		hud_state["pact_charged"] = combat.pact_charged
		hud_state["sap_pulse"] = _edge_reward()
		hud_state["zone"] = zone
		hud_state["ascent_practice"] = ascent_practice
		hud_state["enemy_total"] = 0
		hud_state["enemies_alive"] = 0
		for index in enemies.size():
			hud_state["enemy_total"] += int(_enemy_in_zone(index))
			hud_state["enemies_alive"] += int(_enemy_available(index))
	hud.sync(hud_state)
	compact_hud.set_state(_compact_hud_state(hud_state))
	_update_caelan_visual()

## Solo lo necesario para jugar: vida, estamina, maná y pociones; dónde estás y si quedan
## enemigos; si puedes retirarte; y qué llevas en riesgo. El resto se quitó de la pantalla.
func _compact_hud_state(s: Dictionary) -> Dictionary:
	var place: String = Zones.NAMES.get(zone, "Sendero")
	var total := int(s.get("enemy_total", 0))
	var alive := int(s.get("enemies_alive", 0))
	var save_problem := str(s.get("save_error", ""))
	var materials := []
	if cargo_count() > 0: materials.append({"name": "Madera", "amount": cargo_count()})
	if ore_count() > 0: materials.append({"name": "Mineral", "amount": ore_count()})
	for key in essences:
		if essences[key] > 0: materials.append({"name": "Esencia de " + ESSENCE_NAMES[key], "amount": essences[key]})
	return {
		"hp": s.hp, "max_hp": s.max_hp, "sp": s.stamina, "max_sp": s.max_stamina,
		"mp": s.mana, "max_mp": s.max_mana, "potions": s.potions,
		"potion_enabled": combat.status == "active",
		"level_text": "" if run_progress.is_empty() else "Nv. %d" % (run_progress.choices.size() + 1),
		"objective": save_problem if not save_problem.is_empty() else place,
		"progress": "%d/%d" % [total - alive, total] if total > 0 else "",
		"hostile": total > 0 and not bool(s.get("exit_open", true)),
		"retreat_available": _exit_open(),
		"bag_used": cargo_count() + ore_count(), "bag_capacity": 0, "bag_risk": true,
		"materials": materials, "map_enabled": false,
	}

func _save() -> void:
	if campaign_route:
		route_changed.emit()
		return
	if not save_enabled:
		return
	save_pending = not store.write(combat.snapshot(), trunk_broken, damage_numbers, charge_numbers)
	if save_pending: combat.message = "No se pudo guardar la prueba."

func _draw_route_ground_on(canvas: CanvasItem) -> void:
	if _has_procedural_layout():
		match zone:
			"": RouteLayout.draw_ground(canvas, route_variants)
			Zones.ENTRY:
				if not entry_layout.is_empty():
					EntryLayout.draw_ground(canvas, entry_layout)
			Zones.FOREST, Zones.CROSSING, Zones.GROVE, Zones.STONES:
				ForestArt.draw_room(canvas, _forest_plan(), _forest_next_zone().is_empty(), zone)
			Zones.RIVER:
				if not branch_layout.is_empty():
					BranchLayout.draw_river(canvas, branch_layout.river)
					if not sendero_events.is_empty():
						for rock in SenderoEvents.river_rocks(layout_seed):
							RouteLayout._draw_rock_bank(canvas, rock)
				else:
					canvas.draw_set_transform(Zones.RIVER_OFFSET)
					RouteLayout.draw_river(canvas, route_variants.x)
			Zones.EDGE:
				if not branch_layout.is_empty():
					BranchLayout.draw_edge(canvas, branch_layout.edge)
				else:
					canvas.draw_set_transform(Zones.EDGE_OFFSET)
					RouteLayout.draw_edge(canvas, route_variants.y)
			Zones.TRIAL:
				RouteLayout.draw_trial_cover(canvas)
			Zones.SLOPE:
				RouteLayout.draw_slope(canvas)
			Zones.LOOKOUT:
				RouteLayout.draw_lookout_walls(canvas, lookout_niche_open)
			Zones.RIDGE:
				RouteLayout.draw_ridge_walls(canvas)
		canvas.draw_set_transform(Vector2.ZERO)
		if branch_layout.is_empty() and _edge_has_spitter():
			RouteLayout.draw_spitter_cover(canvas)

## Marcas planas sobre el suelo, antes de los cuerpos: avisos, salidas, fuego, hilos.
## Se dibujan sobre «lienzo», la textura del suelo de la vista 3D (vista_3d.gd).
func _draw_ground_marks_back() -> void:
	_draw_fire_trial()
	_draw_mace_reach()
	for trail in whirl_trails:  # Remolino: el arrastre se seca como tinta
		var fade := float(trail.time) / WHIRL_TRAIL_TIME
		lienzo.draw_line(trail.from, trail.to, Color("281820", 0.65 * fade), 1.0 + 7.0 * fade, true)
	_draw_weaver_threads()
	if campaign_route and (not run_upgrade.is_empty() or ascent_practice):
		_draw_fork()
	if zone == Zones.LOOKOUT:
		_draw_lookout_fall()
	if exploration and zone not in Zones.SENDERO_ROOMS and zone not in [Zones.RIVER, Zones.EDGE, Zones.TRIAL, Zones.LOOKOUT, Zones.RIDGE]:
		var exit_position := _exit_position()
		var can_leave := _exit_open() and (not campaign_route or cargo_count() > 0 or ascent_practice)
		var exit_color := Color("83d8b0") if can_leave else Color("ffa994")
		lienzo.draw_circle(exit_position, 22, Color(0.08, 0.15, 0.16, 0.90))
		lienzo.draw_arc(exit_position, 22, 0, TAU, 28, exit_color, 2.0, true)
		var exit_text := "Salida en combate"
		if campaign_route and _exit_open():
			exit_text = "E / A · Extraer" if can_leave else "Extracción · sin botín"
		elif can_leave:
			exit_text = "E / A · Salir"
		_ground_text(exit_position + Vector2(-134, -30), exit_text, HORIZONTAL_ALIGNMENT_RIGHT, 152, 15, exit_color)
	for index in enemies.size():
		if not _enemy_available(index): continue
		var enemy := enemies[index]
		var boss := campaign_route and index == BOSS_INDEX
		if enemy.phase in ["dash_tell", "dash"]:
			_draw_dash_warning(enemy)
		if enemy.phase == "spit_tell" and _is_lookout_watch(index):
			_draw_spit_warning(enemy)
		if enemy.spec.has("prototype"):
			_draw_prototype_warning(enemy)
		elif enemy.spec.get("weaver", false):
			_draw_weaver_warning(enemy)
		# saltos, embates, carriles y conos son avisos a tinta (vista_3d.gd, _avisos); aquí solo sus rótulos
		if boss and enemy.phase in ["tell", "air"]:
			var label_position: Vector2 = enemy.target + Vector2(-54.0, -_landing_radius(index) - 12.0)
			_ground_text(label_position, "Salto fuerte", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("ffe3d0"))

## Marcas planas después de los cuerpos: destellos, anillos de Caelan y el pulso.
func _draw_ground_marks_front() -> void:
	# El destello también aparece en golpes letales, cuando el slime ya se oculta.
	for spark in impact_sparks:
		if spark.get("heavy_interrupt", false):
			var remaining := clampf(float(spark.time) / INTERRUPT_FLASH_DURATION, 0.0, 1.0)
			_draw_interrupt_crack(spark.position, remaining, 10.0 * (1.0 - remaining) + 2.0)
	_draw_player()


## Mientras carga el mazo: el área que cubrirá el golpe, en tinta. Crece con la carga, con el borde
## a trazos que giran; llena, el borde se cierra y late hasta que suelta o sale solo.
func _draw_mace_reach() -> void:
	if not mace_charging:
		return
	var charge := mace_charge()
	var radius := lerpf(MACE_SLAM_RADIUS_MIN, MACE_SLAM_RADIUS_MAX, charge)
	var ink := Color("281820")
	var clock := Time.get_ticks_msec() / 1000.0
	lienzo.draw_circle(player, radius, Color(ink, 0.10 + 0.08 * charge))
	for k in range(1, 4):  # más oscuro hacia el centro, donde pega más
		lienzo.draw_circle(player, radius * (1.0 - 0.25 * k), Color(ink, 0.06))
	if charge >= 1.0:
		var beat := 0.5 + 0.5 * sin(clock * 14.0)
		lienzo.draw_arc(player, radius, 0.0, TAU, 64, Color(ink, 0.75 + 0.25 * beat), 4.0 + 2.0 * beat, true)
		lienzo.draw_arc(player, radius - 7.0, 0.0, TAU, 64, Color("d9cbb0", 0.35 * beat), 2.0, true)
		return
	var dashes := 20
	var spin := clock * 1.6
	for k in dashes:
		var a := spin + TAU * k / dashes
		lienzo.draw_arc(player, radius, a, a + TAU / dashes * 0.55, 6, Color(ink, 0.55 + 0.3 * charge), 3.0, true)
	lienzo.draw_arc(player, MACE_SLAM_RADIUS_MAX, 0.0, TAU, 64, Color(ink, 0.12), 1.5, true)  # hasta dónde puede llegar

## El consejo del golpe pesado mientras deba verse; vacío si no. La vista 3D lo pone en un cartel.
func heavy_hint_text() -> String:
	if heavy_hint_time > 0.0 and not paused and not upgrade_pending() and not spring_open and not altar_open and combat.status == "active":
		return "Interrumpe el salto con un ataque pesado\n" + ("Y" if pad_aim else "F / clic derecho")
	return ""

func _draw_interrupt_crack(position_at: Vector2, opacity: float, split: float = 0.0) -> void:
	var at := Vector2(position_at.x, maxf(100.0, position_at.y - 71.0)).round()
	var left := PackedVector2Array([Vector2(-10, 0), Vector2(-5, -7), Vector2(2, -7), Vector2(-2, -1), Vector2(1, 1), Vector2(-3, 7)])
	var right := PackedVector2Array([Vector2(4, -6), Vector2(10, 0), Vector2(5, 7), Vector2(0, 7), Vector2(4, 0), Vector2(1, -2)])
	for side in [-1, 1]:
		var plate := left if side < 0 else right
		var center := at + Vector2(side * split, 0)
		for index in plate.size():
			plate[index] += center
		lienzo.draw_colored_polygon(plate, Color(1.0, 0.85, 0.55, opacity))
		plate.append(plate[0])
		lienzo.draw_polyline(plate, Color(0.15, 0.10, 0.08, opacity), 1.5)

func _draw_fork() -> void:
	if zone == Zones.ENTRY and not forest_room.is_empty():
		_draw_route_marker(_entry_gate(), "Seguir por el Sendero", Color("edbe78"))
		return
	var next_room := _forest_next_zone()
	if not next_room.is_empty():
		if zone == Zones.FOREST and not sendero_events.is_empty() and not sendero_events.get("camp_used", false):
			_draw_route_marker(SenderoEvents.CAMP, "Campamento abandonado", Color("eacfa1"), true, false)
		if _has_grove_shortcut() and not grove_cache_found:
			_draw_route_marker(ForestRoom.grove_cache(_forest_plan()), "Alijo entre raíces", Color("c7aefa"), combat.defeated.has(_grove_guard_index()), false)
		_draw_route_marker(_forest_gate(Fork.RIVER), Zones.NAMES[next_room], Color("edbe78"))
		return
	if zone == Zones.THRESHOLD:
		_draw_altar()
		if ascent_enabled and ascent_gate_open:
			var open := _guardian_cleared()
			var caption := "Subir a las Laderas" if open else "Subida · despeja el Umbral"
			_draw_route_marker(Zones.ASCENT_GATE, caption, Color("edbe78") if open else Color("b0a397"), open)
		return
	if zone == Zones.SLOPE:
		_draw_route_marker(Zones.LOOKOUT_GATE, "Subir al mirador", Color("d6c7a4"))
		return
	if zone == Zones.LOOKOUT:
		_draw_route_marker(Zones.LOOKOUT_BACK, "Volver a las Laderas", Color("d6c7a4"))
		_draw_route_marker(Zones.LOOKOUT_SHORTCUT, "Atajo a la extracción" if lookout_shortcut_open else "Abrir atajo a la extracción", Color("83d8b0"))
		if ridge_ram:
			_draw_route_marker(Zones.RIDGE_GATE, "Arena del Carnero", Color("edbe78"))
		if not lookout_collected:
			_draw_route_marker(Zones.LOOKOUT_VIEW, "Mirador · buscar alijo", Color("d6c7a4"))
			_draw_lookout_cache()
		if not lookout_niche_open:
			var clue_at := Zones.LOOKOUT_RUNE + Vector2(-112, -45)
			_ground_text(clue_at, "La piedra escucha el pulso", HORIZONTAL_ALIGNMENT_CENTER, 224, 15, Color("8ebdaf"))
		elif not lookout_mined:
			_draw_lookout_vein()
		return
	if zone == Zones.RIDGE:
		_draw_route_marker(Zones.RIDGE_BACK, "Volver al mirador", Color("d6c7a4"))
		return
	if zone == Zones.TRIAL:
		var can_advance := not second_upgrade.is_empty()
		var exit_caption := "Umbral · vence a los slimes"
		if _trial_cleared():
			exit_caption = "Umbral del guardián" if can_advance else "Umbral · elige tu mejora"
		_draw_route_marker(Zones.NEXT_GATE, exit_caption, Color("edbe78") if can_advance else Color("b0a397"), can_advance)
		return
	if zone in [Zones.RIVER, Zones.EDGE]:
		_draw_route_marker(Zones.NEXT_GATE, "Umbral del guardián", Color("edbe78"))
		if trial_enabled:
			_draw_route_marker(_ruins_gate(), "Ruinas · segunda mejora", Color("d6aeec"))
	if zone == Zones.STONES and not sendero_events.is_empty():
		if not sendero_events.get("mojon_open", false):
			_draw_route_marker(SenderoEvents.MOJON, "Mojón · responde al pulso", Color("8edbcb"), false, false)
		elif not sendero_events.get("niche_used", false):
			_draw_route_marker(SenderoEvents.NICHE, "Nicho de savia", Color("8edbcb"), true, false)
	if branch.is_empty():
		var river_title := "Ribera · fuente de vida o maná"
		var edge_title := "Linde · combate por madera y mejora"
		if not branch_layout.is_empty():
			river_title = "Ribera · " + BranchLayout.RIVER_NAMES[int(branch_layout.river[0])]
			if _spring_guarded():
				river_title = "Ribera · fuente vigilada"
			edge_title = "Linde · " + BranchLayout.EDGE_NAMES[int(branch_layout.edge[0])]
		elif _has_procedural_layout():
			river_title = "Ribera · puente y fuente" if route_variants.x == RouteLayout.BRIDGE else "Ribera · rodeo y fuente"
			match route_variants.y:
				RouteLayout.MIXED_LINDE: edge_title = "Linde · claro disputado · %d slimes" % (2 if sendero_rooms.is_empty() else 3)
				RouteLayout.NARROW_LINDE: edge_title = "Linde · combate en paso estrecho"
				_: edge_title = "Linde · combate en claro abierto"
		var river_gate := _forest_gate(Fork.RIVER) if zone in Zones.SENDERO_ROOMS else RIVER_SIGN
		var edge_gate := _forest_gate(Fork.EDGE) if zone in Zones.SENDERO_ROOMS else EDGE_SIGN
		_draw_route_marker(river_gate, river_title, Color("8edbcb"))
		_draw_route_marker(edge_gate, edge_title, Color("edbe78"))
	elif branch == Fork.RIVER:
		var text := "Fuente de savia" if spring_choice.is_empty() else "Fuente agotada"
		var guarded := _spring_guarded() and not _sendero_extra_defeated(Zones.RIVER)
		_draw_route_marker(spring_position(), "Fuente vigilada" if guarded else text, Color("8edbcb"), spring_choice.is_empty() and not guarded)

func _draw_lookout_vein() -> void:
	var at := Zones.LOOKOUT_VEIN
	lienzo.draw_rect(Rect2(at + Vector2(-20, -3), Vector2(40, 12)), Color("303943"))
	lienzo.draw_colored_polygon(PackedVector2Array([at + Vector2(-15, 6), at + Vector2(-10, -6), at + Vector2(-5, -2), at + Vector2(2, -10), at + Vector2(8, -6), at + Vector2(14, -7), at + Vector2(18, 7)]), Color("698592"))
	lienzo.draw_rect(Rect2(at + Vector2(1, -8), Vector2(5, 4)), Color("b5d1d8"))
	lienzo.draw_rect(Rect2(at + Vector2(-10, -4), Vector2(5, 4)), Color("91b2bb"))
	var caption := "Veta de mineral"
	if player.distance_to(at) <= SIGN_RADIUS and _exit_open() and not _path_blocked(player, at):
		caption = "E / A · Recoger mineral"
	var label_at := at + Vector2(-90, -19)
	_ground_text(label_at, caption, HORIZONTAL_ALIGNMENT_CENTER, 180, 15, Color("a4c4d0"))

func _draw_lookout_fall() -> void:
	var area := Zones.LOOKOUT_FALL
	if lookout_fall_phase == "dust":
		lienzo.draw_rect(area, Color(0.85, 0.67, 0.42, 0.22))
		lienzo.draw_rect(area, Color("d7b482"), false, 2.0)
		for i in range(10):
			var drift := fposmod(lookout_fall_time * 70.0 + i * 11.0, area.size.y)
			lienzo.draw_rect(Rect2(area.position + Vector2(6 + i * 8, drift), Vector2(4, 3)), Color("dbc3a0"))
	elif lookout_fall_phase == "rocks":
		lienzo.draw_rect(area, Color(0.79, 0.49, 0.33, 0.32))
		for i in range(7):
			var p := area.position + Vector2(7 + i * 11, 8 + (i * 17) % 44)
			lienzo.draw_rect(Rect2(p, Vector2(10, 10)), Color("555d64"))
			lienzo.draw_rect(Rect2(p, Vector2(8, 3)), Color("879093"))

func _draw_lookout_cache() -> void:
	var at := Zones.lookout_cache(layout_seed)
	lienzo.draw_rect(Rect2(at + Vector2(-13, -10), Vector2(26, 15)), Color("282820"))
	lienzo.draw_rect(Rect2(at + Vector2(-11, -9), Vector2(22, 12)), Color("80664c"))
	lienzo.draw_rect(Rect2(at + Vector2(-11, -9), Vector2(22, 4)), Color("b79a6e"))
	lienzo.draw_rect(Rect2(at + Vector2(-2, -7), Vector2(4, 9)), Color("d4bd82"))
	if lookout_seen or player.distance_to(at) <= SIGN_RADIUS:
		var hint := "Alijo de madera"
		if player.distance_to(at) <= SIGN_RADIUS:
			hint = "E / A · Recoger madera"
		var label_at := at + Vector2(-90, -20)
		_ground_text(label_at, hint, HORIZONTAL_ALIGNMENT_CENTER, 180, 15, Color("efd28b"))

func _draw_altar() -> void:
	var available := combat.pact.is_empty()
	var glow := Color("dfa1d6") if available else Color("938498")
	var at := ALTAR_POINT
	lienzo.draw_rect(Rect2(at + Vector2(-24, 7), Vector2(48, 12)), Color("22252b"))
	lienzo.draw_rect(Rect2(at + Vector2(-18, -10), Vector2(36, 19)), Color("41404a"))
	lienzo.draw_rect(Rect2(at + Vector2(-21, -15), Vector2(42, 7)), Color("63606b"))
	lienzo.draw_rect(Rect2(at + Vector2(-5, -7), Vector2(10, 9)), Color("272934"))
	lienzo.draw_rect(Rect2(at + Vector2(-2, -6), Vector2(4, 7)), glow)
	var caption := "E / A · Altar de sacrificio" if available else "Altar · Pacto sellado"
	var label_at := at + Vector2(-110, -42)
	_ground_text(label_at, caption, HORIZONTAL_ALIGNMENT_CENTER, 220, 15, glow)

## Rótulos de las marcas de suelo: se dejan en ground_labels para que vista_3d.gd los
## escriba en pantalla, legibles y sin acuarela.
func _ground_text(at: Vector2, text: String, align: HorizontalAlignment, width: float, size: int, color: Color) -> void:
	var text_width := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var center := at.x + text_width / 2.0
	if align == HORIZONTAL_ALIGNMENT_CENTER:
		center = at.x + width / 2.0
	elif align == HORIZONTAL_ALIGNMENT_RIGHT:
		center = at.x + width - text_width / 2.0
	ground_labels.append({"at": Vector2(center, at.y), "text": text, "size": size, "color": color})

func _draw_route_marker(point: Vector2, text: String, ink: Color, usable: bool = true, signpost: bool = true) -> void:
	if signpost:
		var foot := point + Vector2(0, 8)
		lienzo.draw_rect(Rect2(foot - Vector2(2, 10), Vector2(4, 12)), Color("5f4e3c"))
		lienzo.draw_rect(Rect2(point - Vector2(10, 11), Vector2(20, 15)), Color("1c3029"))
		lienzo.draw_rect(Rect2(point - Vector2(10, 11), Vector2(20, 15)), ink, false, 2.0)
	if usable and player.distance_to(point) <= SIGN_RADIUS and (_fork_available() or (ascent_practice and _exit_open())):
		text = "E / A · " + text
	var width := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	var label_position := Vector2(clampf(point.x - width / 2.0, 8.0, 1144.0 - width), point.y - 18.0)
	_ground_text(label_position, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, ink)

func _draw_spit_warning(enemy: Dictionary) -> void:
	var origin: Vector2 = enemy.position
	var direction: Vector2 = enemy.shot_direction
	for n in range(26, int(WATCH_SHOT_RANGE), 12):
		var dash_start := origin + direction * n
		var dash_end := dash_start + direction * 7.0
		if _path_blocked(origin, dash_end, SPIT_RADIUS):
			break
		lienzo.draw_line(dash_start, dash_end, Color("b8e08b"), 2.0)

func _draw_dash_warning(enemy: Dictionary) -> void:
	var origin: Vector2 = enemy.from
	var target: Vector2 = enemy.target
	if enemy.phase == "dash_tell" and not origin.is_equal_approx(target):
		var label_position := origin.lerp(target, 0.5) + Vector2(-28.0, -34.0)
		_ground_text(label_position, "Embate", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("ffe5b7"))

# Interpolación suave sin sobrepasar la postura objetivo. Evita sacudidas
# en los límites de cada fase de la animación.
func _light_ease(t: float) -> float:
	var x: float = clampf(t, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)

# Opción 4: control y elegancia sobre los dos cortes de la opción 3.
# Cada arco usa el cono de impacto de su golpe (acos del umbral de apuntado).
# El golpe 1 tiene menos alcance y ángulo; el golpe 2 abre el barrido en sentido
# contrario. El contacto sigue resolviéndose una vez por ataque, sin cambiar tiempos.
# Una fase de anticipación breve coloca la espada, la fase activa la mueve
# con aceleración continua y la recuperación asienta espada y cuerpo en neutral.
# La punta parte y termina en la postura de reposo (extension=0), por lo que
# tampoco salta al iniciar el segundo golpe ni al volver a caminar.
func _light_swing_pose(elapsed: float, step: int) -> Dictionary:
	var second: bool = step == 2
	var finisher: bool = step == 3
	var windup: float = LIGHT_SECOND_PREPARATION if second else LIGHT_FIRST_PREPARATION
	var swing_time: float = LIGHT_SECOND_SWEEP_TIME if second else LIGHT_FIRST_SWEEP_TIME
	var total: float = COMBO_SECOND_DURATION if second else 0.28
	var half_angle: float = acos(LIGHT_SECOND_AIM_THRESHOLD if second else LIGHT_FIRST_AIM_THRESHOLD)
	var start_angle: float = half_angle if second else -half_angle
	var end_angle: float = -half_angle if second else half_angle
	var neutral_angle: float = 0.0
	var forward_lean: float = LIGHT_SECOND_BODY_PUSH if second else LIGHT_FIRST_BODY_PUSH
	var twist_sign: float = -1.0 if second else 1.0
	var twist_amount: float = 2.4 if second else 1.7
	if finisher:  # estocada: la hoja apenas gira y el cuerpo se lanza hacia delante
		windup = FINISHER_PREPARATION
		swing_time = FINISHER_SWEEP_TIME
		total = FINISHER_DURATION
		start_angle = 0.28
		end_angle = 0.0
		forward_lean = 9.0
		twist_amount = 1.0
	var time: float = clampf(elapsed, 0.0, total)
	var blade_angle: float = neutral_angle
	var progress: float = 0.0
	var extension: float = 0.0
	var lean: float = 0.0
	var torso_twist: float = 0.0
	var body_dip: float = 0.0
	var phase: String = "preparation"
	var t: float = 0.0
	if time < windup:
		t = _light_ease(time / windup)
		blade_angle = lerpf(neutral_angle, start_angle, t)
		extension = t
		lean = lerpf(0.0, -LIGHT_BODY_BACKSWING, t)
		torso_twist = lerpf(0.0, -twist_sign * twist_amount * 0.75, t)
		body_dip = lerpf(0.0, 1.2, t)
	elif time < windup + swing_time:
		phase = "swing"
		t = _light_ease((time - windup) / swing_time)
		progress = t
		blade_angle = lerpf(start_angle, end_angle, t)
		extension = 1.0
		lean = lerpf(-LIGHT_BODY_BACKSWING, forward_lean, t)
		torso_twist = lerpf(-twist_sign * twist_amount * 0.75, twist_sign * twist_amount, t)
		body_dip = lerpf(1.2, -0.8, t)
	else:
		phase = "recovery"
		progress = 1.0
		var recover_time: float = total - windup - swing_time
		t = _light_ease((time - windup - swing_time) / recover_time)
		blade_angle = lerpf(end_angle, neutral_angle, t)
		lean = lerpf(forward_lean, 0.0, t)
		torso_twist = lerpf(twist_sign * twist_amount, 0.0, t)
		body_dip = lerpf(-0.8, 0.0, t)
		# La espada acorta su extensión únicamente en la segunda mitad
		# de la recuperación, coincidiendo con el arma del reposo.
		extension = 1.0 - _light_ease((t - 0.50) / 0.50)

	# Estela sincronizada con el filo: no aparece en la preparación,
	# sigue una porción reciente del arco y se desvanece al recuperar.
	var trail: Dictionary = _trail_window(time, windup, swing_time,
		TRAIL_SECOND_HISTORY if second or finisher else TRAIL_FIRST_HISTORY,
		TRAIL_SECOND_FADE if second or finisher else TRAIL_FIRST_FADE)
	var alpha: float = float(trail.alpha)
	var tail_length: float = 0.39 if second else 0.45
	var tail: float = maxf(0.0, progress - tail_length)
	return {
		"phase": phase,
		"blade_offset": blade_angle,
		"arc_from": lerpf(start_angle, end_angle, tail),
		"arc_to": lerpf(start_angle, end_angle, progress),
		"alpha": alpha,
		"radius": FINISHER_REACH - 2.0 if finisher else (LIGHT_SECOND_SWEEP_RADIUS if second else LIGHT_FIRST_SWEEP_RADIUS),
		"width": 6.0 if second or finisher else 3.5,
		"extension": extension,
		"body_lean": lean,
		"torso_twist": torso_twist,
		"body_dip": body_dip,
		"foot_lag": maxf(0.0, lean) * LIGHT_FOOT_LAG_FACTOR,
	}

# La cola de la estela recorre SOLO posiciones del barrido activo.
# Al entrar en recuperación se congela en la trayectoria final y se desvanece;
# no dibuja un arco adelantado al arma ni vuelve a aparecer al guardar la espada.
func _trail_window(elapsed: float, preparation: float, swing_time: float, history: float, fade_time: float) -> Dictionary:
	var end_swing: float = preparation + swing_time
	if elapsed <= preparation:
		return {"start": preparation, "end": preparation, "alpha": 0.0}
	var head: float = minf(elapsed, end_swing)
	var tail: float = maxf(preparation, head - history)
	var appearing: float = _light_ease((head - preparation) / 0.018)
	var fading: float = 1.0 - _light_ease(maxf(0.0, elapsed - end_swing) / fade_time)
	return {"start": tail, "end": head, "alpha": appearing * fading}

# Preparación / barrido / recuperación del arma pesada. El impacto sigue
# resolviéndose por _advance_attack() a los 0,32 segundos, como antes.
func _heavy_swing_pose(elapsed: float, back: bool = false) -> Dictionary:
	var total: float = HEAVY_SECOND_DURATION if back else 0.69
	var time: float = clampf(elapsed, 0.0, total)
	var windup: float = HEAVY_SECOND_PREPARATION if back else HEAVY_PREPARATION
	var sweep_time: float = HEAVY_SECOND_SWEEP_TIME if back else HEAVY_SWEEP_TIME
	# Opción 5 · corte en arco amplio: la espada describe un barrido grande,
	# casi horizontal, con bastante presencia visual sin cambiar hitbox ni daño.
	var start_angle: float = 1.12 if back else -1.18
	var end_angle: float = -1.18 if back else 1.12
	var neutral_angle: float = 0.0
	var offset: float = neutral_angle
	var extension: float = 0.0
	var lean: float = 0.0
	var torso_twist: float = 0.0
	var body_dip: float = 0.0
	var phase: String = "preparation"
	var t: float = 0.0
	if time < windup:
		t = _light_ease(time / windup)
		offset = lerpf(neutral_angle, start_angle, t)
		extension = t
		lean = lerpf(0.0, -4.2, t)
		torso_twist = lerpf(0.0, -3.6, t)
		body_dip = lerpf(0.0, 2.2, t)
	elif time < windup + sweep_time:
		phase = "swing"
		t = _light_ease((time - windup) / sweep_time)
		offset = lerpf(start_angle, end_angle, t)
		extension = 1.0
		lean = lerpf(-4.2, 6.6, t)
		torso_twist = lerpf(-3.6, 3.8, t)
		body_dip = lerpf(2.2, -1.4, t)
	else:
		phase = "recovery"
		var recover_time: float = total - windup - sweep_time
		t = _light_ease((time - windup - sweep_time) / recover_time)
		offset = lerpf(end_angle, neutral_angle, t)
		lean = lerpf(6.6, 0.0, t)
		torso_twist = lerpf(3.8, 0.0, t)
		body_dip = lerpf(-1.4, 0.0, t)
		extension = 1.0 - _light_ease((t - 0.46) / 0.54)
	var trail: Dictionary = _trail_window(time, windup, sweep_time, TRAIL_HEAVY_HISTORY, TRAIL_HEAVY_FADE)
	return {
		"phase": phase,
		"blade_offset": offset,
		"extension": extension,
		"body_lean": lean,
		"torso_twist": torso_twist,
		"body_dip": body_dip,
		"foot_lag": maxf(0.0, lean) * 0.42,
		"radius": HEAVY_VISUAL_RADIUS + 8.0,
		"alpha": float(trail.alpha),
	}

# Desplazamiento lateral mínimo del hombro; la espada sale del mismo brazo
# que acompaña el corte. También se usa al calcular las estelas históricas.
func _light_weapon_offset(pose: Dictionary, facing: Vector2) -> Vector2:
	return Vector2(-facing.y, facing.x) * float(pose.torso_twist) * 0.42 + Vector2(0.0, float(pose.body_dip) * 0.28)

func _light_sprite_row_offset(pose: Dictionary, facing: Vector2, row: int) -> Vector2:
	var sideways: Vector2 = Vector2(-facing.y, facing.x)
	if row < 8: # cabeza, acompaña con una fracción del giro
		return (sideways * float(pose.torso_twist) * 0.58 + Vector2(0.0, float(pose.body_dip) * 0.45)).round()
	if row < 14: # hombros y torso, transmiten el impulso principal
		return (sideways * float(pose.torso_twist) + Vector2(0.0, float(pose.body_dip))).round()
	return (-facing * float(pose.foot_lag)).round() # apoyo de los pies

## Número de golpe para poses, estela y vista: 1, 2, 3 ligeros; 0 primer pesado; 4 segundo pesado.
func swing_step() -> int:
	if attack_heavy:
		return 4 if heavy_combo_step == 2 else 0
	return maxi(1, light_combo_step)

func _finisher_ready() -> bool:
	return not is_mace() and light_combo_step == 2 and first_light_connected and second_light_connected

func _swing_action(step: int) -> String:
	if step == 0 or step == 4:
		return "heavy"
	return "light_second" if step == 2 else "light_first"

func _swing_duration(step: int) -> float:
	match step:
		0: return 0.69
		2: return COMBO_SECOND_DURATION
		3: return FINISHER_DURATION
		4: return HEAVY_SECOND_DURATION
	return 0.28

func _swing_pose(step: int, elapsed: float) -> Dictionary:
	if step == 0 or step == 4:
		return _heavy_swing_pose(elapsed, step == 4)
	return _light_swing_pose(elapsed, step)

func _blade_length(step: int, extension: float) -> float:
	var full_length := 41.0 if step == 0 or step == 4 else (40.0 if step == 3 else (34.0 if step == 2 else 30.0))
	return lerpf(19.0, full_length, extension)

## El arma en un instante del golpe: mano (desplazamiento sobre el sprite), dirección del filo
## en el plano del suelo y largo. La usan la estela 2D y la vista 3D.
func sword_sample(step: int, facing: float, sample_time: float) -> Dictionary:
	var pose: Dictionary = _swing_pose(step, sample_time)
	return {
		"grip": CaelanVisual.grip_offset(_swing_action(step), Vector2.from_angle(facing), sample_time / _swing_duration(step)),
		"direction": Vector2.from_angle(facing + float(pose.blade_offset)),
		"length": _blade_length(step, float(pose.extension)),
	}

func _trail_point(origin: Vector2, facing: float, sample_time: float, step: int, inset: float = 0.0) -> Vector2:
	var sample := sword_sample(step, facing, sample_time)
	return origin + sample.grip + sample.direction * (float(sample.length) - inset)

## Tramo visible de la estela (inicio, cabeza, opacidad) y su grosor.
func sword_trail_window(step: int, elapsed: float) -> Dictionary:
	var heavy: bool = step == 0 or step == 4
	var second: bool = step == 2 or step == 3
	var preparation: float = HEAVY_PREPARATION if heavy else (LIGHT_SECOND_PREPARATION if second else LIGHT_FIRST_PREPARATION)
	var swing_time: float = HEAVY_SWEEP_TIME if heavy else (LIGHT_SECOND_SWEEP_TIME if second else LIGHT_FIRST_SWEEP_TIME)
	match step:
		3:
			preparation = FINISHER_PREPARATION
			swing_time = FINISHER_SWEEP_TIME
		4:
			preparation = HEAVY_SECOND_PREPARATION
			swing_time = HEAVY_SECOND_SWEEP_TIME
	var history: float = TRAIL_HEAVY_HISTORY if heavy else (TRAIL_SECOND_HISTORY if second else TRAIL_FIRST_HISTORY)
	var fade: float = TRAIL_HEAVY_FADE if heavy else (TRAIL_SECOND_FADE if second else TRAIL_FIRST_FADE)
	var state: Dictionary = _trail_window(elapsed, preparation, swing_time, history, fade)
	# Más anchura y duración en el pesado; el primer ligero conserva un trazo fino.
	state["thick"] = 11.0 if heavy else (7.0 if second else 4.0)
	return state

func _pose_sword() -> void:
	var step := swing_step()
	var elapsed := clampf(attack_duration - attack_time, 0.0, attack_duration)
	var facing := attack_direction.angle()
	var pose: Dictionary = _swing_pose(step, elapsed)
	var extension := float(pose.extension)
	var grip := CaelanVisual.grip_offset(_swing_action(step), attack_direction, elapsed / _swing_duration(step))
	var blade := Vector2.from_angle(facing + float(pose.blade_offset))
	caelan_view.call("display_sword", grip, blade, _blade_length(step, extension), attack_heavy)

# Selección de cuatro vistas redibujadas en resolución de juego y paleta
# compartida. Las dos laterales parten del concepto A aprobado.
func _caelan_texture(facing: Vector2) -> Texture2D:
	if facing.y < -0.45 and -facing.y >= absf(facing.x) * 0.78:
		return CAELAN_BACK
	if facing.y > 0.45 and facing.y >= absf(facing.x) * 0.78:
		return CAELAN_FRONT
	return CAELAN_SIDE_RIGHT if facing.x >= 0.0 else CAELAN_SIDE_LEFT

# Hoja de animación nativa del reposo/carrera según la orientación
# que ya utiliza Caelan. Las poses de combate continúan siendo provisionales.
func _caelan_animation_sheet(facing: Vector2, running: bool) -> Texture2D:
	if facing.y < -0.45 and -facing.y >= absf(facing.x) * 0.78:
		return CAELAN_RUN_BACK if running else CAELAN_IDLE_BACK
	if facing.y > 0.45 and facing.y >= absf(facing.x) * 0.78:
		return CAELAN_RUN_FRONT if running else CAELAN_IDLE_FRONT
	if facing.x >= 0.0:
		return CAELAN_RUN_RIGHT if running else CAELAN_IDLE_RIGHT
	return CAELAN_RUN_LEFT if running else CAELAN_IDLE_LEFT

# Índice basado en distancia real al correr, y tiempo de reposo al estar quieto.
# Los hitstop y las pausas no alteran ninguno de esos contadores.
func _caelan_animation_frame(position: float, cycle: float, frames: int) -> int:
	if cycle <= 0.0 or frames <= 0:
		return 0
	return clampi(int(floorf(fposmod(position, cycle) / cycle * float(frames))), 0, frames - 1)

func is_falling() -> bool:
	return combat.status == "lost" and combat.hp <= 0 and fall_visual_time < FALL_VISUAL_DURATION

func _update_caelan_visual() -> void:
	caelan_scene_active = is_instance_valid(caelan_view)
	if not caelan_scene_active:
		return
	if combat.status == "active" and attack_time > 0.0 and combat.guard_break <= 0.0:
		_pose_sword()
	elif mace_charging:  # el mazo en alto: la pose de preparación del pesado
		var alto := sword_sample(0, aim.angle(), HEAVY_PREPARATION)
		caelan_view.call("display_sword", alto.grip, alto.direction, alto.length, true)
	else:
		caelan_view.call("hide_sword")
	var facing := _stable_visual_facing()
	var action := ""
	var progress := 0.0
	if combat.status == "lost" and combat.hp <= 0:
		action = "fall"
		facing = -hurt_visual_direction if hurt_visual_direction != Vector2.ZERO else facing
		progress = fall_visual_time / FALL_VISUAL_DURATION
	elif combat.guard_break > 0.0:
		action = "guard_break"
		progress = 1.0 - combat.guard_break / Combat.GUARD_BREAK_TIME
	elif combat.is_drinking():
		action = "drink"
		progress = 1.0 - combat.drink_time / Combat.POTION_DRINK_TIME
	elif attack_time > 0.0:
		action = _swing_action(swing_step())
		facing = attack_direction
		progress = (attack_duration - attack_time) / maxf(attack_duration, 0.001)
	elif pulse_time > 0.0:
		action = "pulse"
		facing = pulse_direction
		progress = 1.0 - pulse_time / PULSE_DURATION
	elif hurt_visual_time > 0.0:
		action = "hurt"
		facing = -hurt_visual_direction if hurt_visual_direction != Vector2.ZERO else facing
		progress = 1.0 - hurt_visual_time / HURT_VISUAL_DURATION
	elif parry_time > 0.0:
		action = "guard"
		facing = parry_facing
		progress = 1.0
	elif guarding:
		var stepping := guard_visual_time >= GUARD_RAISE_TIME and visual_movement != Vector2.ZERO
		action = "guard_step" if stepping else "guard"
		progress = guard_visual_distance / 56.0 if stepping else guard_visual_time / GUARD_RAISE_TIME
	elif not motion_event.is_empty():
		action = motion_event
		progress = motion_event_elapsed / MOTION_TRANSITION_TIME
	elif visual_movement != Vector2.ZERO:
		var alignment := visual_movement.dot(aim)
		if alignment < -0.5:
			action = "backstep"
		elif absf(alignment) < 0.5:
			action = "sidestep"
		progress = fposmod(run_distance, 75.0) / 75.0
		if action == "sidestep":
			# Mantiene el lado del apuntado y alterna el paso según el desplazamiento.
			if visual_movement.dot(aim.orthogonal()) < 0.0:
				progress = fposmod(progress + 0.5, 1.0)
	var running := run_blend >= 0.32 and run_blend >= idle_blend
	var flash := combat.invulnerable > 0.0 and fmod(combat.invulnerable, 0.14) > 0.07 and action != "fall"
	if not action.is_empty():
		caelan_view.call("display_action", action, facing, progress, player.round(), flash)
		return
	var frame := _caelan_animation_frame(run_distance, RUN_CYCLE_DISTANCE, CAELAN_RUN_FRAMES) if running else _caelan_animation_frame(idle_elapsed, IDLE_WEIGHT_CYCLE, CAELAN_IDLE_FRAMES)
	caelan_view.call("display_pose", player.round(), facing, running, frame, flash)

func _stable_visual_facing() -> Vector2:
	var choice := Vector2(signf(aim.x), 0.0) if absf(aim.x) >= absf(aim.y) else Vector2(0.0, signf(aim.y))
	if aim.dot(choice) - aim.dot(visual_facing) > 0.14:
		visual_facing = choice
	return visual_facing

func _draw_player() -> void:
	var p := player.round()
	if combat.status == "active":
		if parry_flash > 0.0:
			var alpha := clampf(parry_flash / 0.20, 0.0, 1.0)
			lienzo.draw_arc(p, 30.0, 0.0, TAU, 48,
				Color(1.0, 0.86, 0.55, alpha), 4.0, true)
		if combat.is_drinking():
			var progress := 1.0 - combat.drink_time / Combat.POTION_DRINK_TIME
			lienzo.draw_arc(p, 32.0, -PI / 2.0, -PI / 2.0 + TAU * progress, 30, Color("c1e9d0"), 3.0, true)
		elif guarding:
			var angle := aim.angle()
			lienzo.draw_arc(p, 24, angle - PI / 3.0, angle + PI / 3.0, 28, Color("9cdec5"), 3.0, true)
		elif parry_time > 0.0:
			lienzo.draw_arc(p, 26, 0.0, TAU, 48, Color("f5d18c"), 4.0, true)
		if not paused:
			lienzo.draw_circle(p + aim * 30.0, 2.5, Color("e1d8ae"))

# Opción 4 · «Con peso»: solo cambia la silueta que se dibuja.
# El aviso comprime el cuerpo, el vuelo lo estira y, al aterrizar, queda
# aplastado unos fotogramas antes de rebotar y volver a su tamaño normal.
# Se utiliza el reloj de cada fase para que el efecto se congele con hitstop
# y pausa sin modificar movimiento, daño, colisiones ni la IA enemiga.
func _slime_visual_pose(enemy: Dictionary) -> Dictionary:
	var width: float = 41.0
	var height: float = 26.0
	var elevation: float = 0.0
	var dust: float = 0.0
	match String(enemy.phase):
		"spit_tell":
			var inflate := 1.0 - float(enemy.time) / SPIT_TELL
			width = lerpf(41.0, 55.0, inflate)
			height = lerpf(26.0, 35.0, inflate)
		"dash_tell":
			width = 48.0
			height = 18.0
		"dash":
			width = 55.0
			height = 19.0
		"tell":
			# Se comprime más durante los últimos 0,30 s del aviso.
			var tension: float = 0.25 + 0.75 * _light_ease((0.30 - float(enemy.time)) / 0.30)
			width = lerpf(41.0, 51.0, tension)
			height = lerpf(26.0, 15.0, tension)
		"air":
			var flight: float = clampf(1.0 - float(enemy.time) / maxf(float(enemy.duration), 0.001), 0.0, 1.0)
			var apex: float = sin(PI * flight)
			elevation = apex * 43.0
			# Más estirado al despegar y caer; algo más redondo en lo alto.
			width = lerpf(36.0, 39.0, apex)
			height = lerpf(38.0, 33.0, apex)
		"recover":
			var elapsed: float = maxf(0.0, float(enemy.get("leap_recovery", RECOVER_TIME)) - float(enemy.time))
			if elapsed < 0.075:
				var settle: float = _light_ease(elapsed / 0.075)
				width = lerpf(55.0, 53.0, settle)
				height = lerpf(14.0, 17.0, settle)
			elif elapsed < 0.145:
				var rebound: float = _light_ease((elapsed - 0.075) / 0.070)
				width = lerpf(53.0, 39.0, rebound)
				height = lerpf(17.0, 30.0, rebound)
			elif elapsed < 0.240:
				var relax: float = _light_ease((elapsed - 0.145) / 0.095)
				width = lerpf(39.0, 41.0, relax)
				height = lerpf(30.0, 26.0, relax)
			# Pequeñas motas de polvo solo al tocar suelo.
			dust = 1.0 - _light_ease(elapsed / 0.17)
		"stun":
			width = 43.0
			height = 22.0
	# El impacto conserva su destello blanco y añade un pequeño aplastamiento.
	# En el aire no se altera el vuelo ni la elevación del sprite.
	if String(enemy.phase) != "air":
		var hit: float = clampf(float(enemy.hit_flash) / HIT_FLASH_DURATION, 0.0, 1.0)
		width += hit * 4.0
		height -= hit * 3.0
	return {"width": roundf(width), "height": roundf(maxf(12.0, height)),
		"elevation": roundf(elevation), "dust": dust}

func _draw_ram(enemy: Dictionary) -> void:
	var base: Vector2 = enemy.position.round()
	var hurt: bool = enemy.phase == "ram_stagger"
	var charging: bool = enemy.phase in ["ram_tell", "ram_charge"]
	var head_drop := 3 if hurt or charging else 0
	lienzo.draw_set_transform(base, 0, Vector2(-4 if Vector2(enemy.facing).x > 0 else 4, 4))
	var ink := Color("212931")
	var fur := Color("97a19d") if enemy.hit_flash > 0.0 else Color("65747d")
	var light := Color("889791")
	lienzo.draw_rect(Rect2(-5, -6, 4, 6), ink)
	lienzo.draw_rect(Rect2(6, -7, 5, 7), ink)
	lienzo.draw_rect(Rect2(-4, -5, 2, 4), light)
	lienzo.draw_rect(Rect2(7, -5, 3, 4), Color("57666d"))
	lienzo.draw_colored_polygon(PackedVector2Array([Vector2(-8,-14), Vector2(-1,-17), Vector2(8,-16), Vector2(12,-12), Vector2(11,-5), Vector2(5,-4), Vector2(-7,-6)]), ink)
	lienzo.draw_colored_polygon(PackedVector2Array([Vector2(-7,-13), Vector2(-1,-16), Vector2(7,-15), Vector2(10,-12), Vector2(9,-7), Vector2(4,-6), Vector2(-6,-8)]), fur)
	lienzo.draw_rect(Rect2(-2, -15, 9, 2), light)
	lienzo.draw_rect(Rect2(5, -12, 2, 2), Color("a0a577"))
	var head := Vector2(-8, -11 + head_drop)
	lienzo.draw_rect(Rect2(head + Vector2(-5,-2), Vector2(8,7)), Color("353f48"))
	lienzo.draw_rect(Rect2(head + Vector2(-5,1), Vector2(4,3)), Color("606872"))
	lienzo.draw_rect(Rect2(head + Vector2(-4,0), Vector2(2,1)), Color("95d9c4"))
	var horn := head + Vector2(0,-4)
	lienzo.draw_colored_polygon(PackedVector2Array([horn + Vector2(-5,-4), horn + Vector2(0,-7), horn + Vector2(5,-5), horn + Vector2(6,0), horn + Vector2(2,3), horn + Vector2(-2,2), horn + Vector2(-3,-1), horn + Vector2(0,-2), horn + Vector2(1,0), horn + Vector2(3,-1), horn + Vector2(2,-4), horn + Vector2(-3,-3)]), Color("aa9c7c"))
	lienzo.draw_rect(Rect2(horn + Vector2(3,-4), Vector2(1,3)), Color("62d5ba") if hurt else Color("619180"))
	if hurt:
		lienzo.draw_rect(Rect2(horn + Vector2(5,-3), Vector2(1,3)), Color("aeefda"))
	lienzo.draw_set_transform(Vector2.ZERO)

func _draw_lookout_watch(enemy: Dictionary) -> void:
	var at: Vector2 = enemy.position.round()
	lienzo.draw_set_transform(at)
	var cloak := Color("89919c") if enemy.hit_flash > 0.0 else Color("4d5768")
	lienzo.draw_colored_polygon(PackedVector2Array([Vector2(-8,-35), Vector2(5,-36), Vector2(14,-20), Vector2(18,-5), Vector2(7,0), Vector2(-15,-4), Vector2(-15,-15)]), Color("232b39"))
	lienzo.draw_colored_polygon(PackedVector2Array([Vector2(-7,-28), Vector2(7,-28), Vector2(14,-9), Vector2(6,-3), Vector2(-12,-7), Vector2(-11,-15)]), cloak)
	lienzo.draw_rect(Rect2(-6, -30, 12, 8), Color("819397"))
	lienzo.draw_rect(Rect2(-4, -27, 7, 2), Color("9bdfc3"))
	lienzo.draw_rect(Rect2(-14, -18, 8, 6), Color("aa956f"))
	var preparing: bool = enemy.phase == "spit_tell"
	lienzo.draw_rect(Rect2(7, -53 if preparing else -49, 3, 39 if preparing else 35), Color("766955"))
	lienzo.draw_rect(Rect2(5, -55 if preparing else -51, 7, 8), Color("d4f4b1") if preparing else Color("94c6b2"))
	lienzo.draw_set_transform(Vector2.ZERO)
