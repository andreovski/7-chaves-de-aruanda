extends Node2D
## Sala do vertical slice (graybox), da esquerda para a direita:
## 1. Início com espinhos (teste do dash).  2. Bonecos de treino.
## 3. Zona de combate com os 3 inimigos.     4. Arena do chefe, que tranca ao entrar.

const SKY := preload("res://assets/backgrounds/poente_rubro_ceu.png")
const ROOM_SIZE := Vector2(5120, 1080)
const ARENA_GATE_X := 3840.0
const ARENA_TRIGGER_X := 3960.0

## Blocos sólidos.
const SOLIDS := [
	Rect2(0, 1000, 5120, 80),  # chão
	Rect2(0, 0, 32, 1080),  # parede esquerda
	Rect2(5088, 0, 32, 1080),  # parede direita
	Rect2(0, 0, 5120, 32),  # teto
	Rect2(640, 904, 192, 96),  # degrau
	Rect2(2000, 900, 96, 100),  # pilar
]

## Plataformas que dá para atravessar por baixo.
## Cada degrau sobe no máximo 100 px (o pulo alcança 128 px).
const PLATFORMS := [
	Rect2(900, 900, 240, 16),
	Rect2(1220, 800, 240, 16),
	Rect2(900, 700, 200, 16),
	Rect2(2160, 820, 280, 16),
	Rect2(3000, 900, 280, 16),
	Rect2(3420, 800, 240, 16),
	# A arena do chefe fica sem plataformas: o chefe tem 160 px e atravessaria
	# qualquer plataforma ao alcance do pulo. A onda de choque se pula do chão.
]

var _world: StaticBody2D
var _hud: Hud
var _boss: BossObsessorCalunga
var _gate: CollisionShape2D
var _gate_closed := false

@onready var player: Player = $Player


func _ready() -> void:
	Juice.reset()
	RenderingServer.set_default_clear_color(Color("140a16"))

	var sky := ParallaxBand.new()
	sky.texture = SKY
	sky.layer = -10
	sky.factor = 0.05
	sky.drift = 4.0
	add_child(sky)

	_world = StaticBody2D.new()
	_world.collision_layer = 0
	_world.collision_mask = 0
	_world.set_collision_layer_value(1, true)
	add_child(_world)
	for r: Rect2 in SOLIDS:
		_add_rect(_world, r, false)
	for r: Rect2 in PLATFORMS:
		_add_rect(_world, r, true)

	var spikes := Spikes.new()
	spikes.position = Vector2(400, 1000)
	add_child(spikes)

	for x in [1520.0, 1760.0]:
		var dummy := TrainingDummy.new()
		dummy.position = Vector2(x, 1000)
		add_child(dummy)

	_spawn(AlmaSofredora.new(), Vector2(2700, 1000))
	_spawn(AlmaSofredora.new(), Vector2(3560, 1000))
	_spawn(Obsessor.new(), Vector2(3140, 900))
	_spawn(Voador.new(), Vector2(3300, 520))

	_boss = BossObsessorCalunga.new()
	_boss.position = Vector2(4700, 1000)
	add_child(_boss)
	_boss.died.connect(_on_boss_died)
	_boss.phase_changed.connect(_on_boss_phase)

	var cam := ShakeCamera.new()
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = int(ROOM_SIZE.x)
	cam.limit_bottom = int(ROOM_SIZE.y)
	cam.position = Vector2(0, -80)
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 10.0
	player.add_child(cam)

	var layer := CanvasLayer.new()
	add_child(layer)
	_hud = Hud.new()
	_hud.player = player
	layer.add_child(_hud)

	player.died.connect(_on_player_died)


func _physics_process(_delta: float) -> void:
	if not _gate_closed and is_instance_valid(_boss) and player.global_position.x > ARENA_TRIGGER_X:
		_close_gate()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart"):
		get_tree().reload_current_scene()
	elif event.is_action_pressed("debug_unlock"):
		player.unlock_oxossi()
		_hud.show_banner("Debug: Oxóssi liberado")
	elif event.is_action_pressed("debug_reset_save"):
		SaveData.reset()
		_hud.show_banner("Debug: progresso apagado")


func _spawn(enemy: Enemy, pos: Vector2) -> void:
	enemy.position = pos
	add_child(enemy)


func _close_gate() -> void:
	_gate_closed = true
	_gate = _add_rect(_world, Rect2(ARENA_GATE_X, 32, 32, 968), false)
	_boss.activate()
	_hud.boss = _boss
	_hud.show_banner(_boss.display_name)
	Juice.shake(0.4)
	queue_redraw()


func _on_boss_phase(_phase: int) -> void:
	_hud.show_banner("O obsessor se enfurece")


func _on_boss_died(_enemy: Enemy) -> void:
	_hud.boss = null
	if is_instance_valid(_gate):
		_gate.queue_free()
	_gate_closed = true
	if SaveData.has_key(BossObsessorCalunga.KEY_ID):
		# Chave já conquistada antes: o chefe dá Axé extra (GDD seção 3).
		AxeOrb.spawn_many(self, _boss.center(), 20)
		_hud.show_banner("Vitória! A chave já era sua: Axé extra")
	else:
		SaveData.add_key(BossObsessorCalunga.KEY_ID)
		player.unlock_oxossi()
		_hud.show_banner("Primeira chave conquistada! Oxóssi liberado")
	queue_redraw()


func _on_player_died() -> void:
	await get_tree().create_timer(1.2).timeout
	get_tree().reload_current_scene()


func _add_rect(body: StaticBody2D, rect: Rect2, one_way: bool) -> CollisionShape2D:
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	shape.position = rect.get_center()
	shape.one_way_collision = one_way
	body.add_child(shape)
	return shape


func _draw() -> void:
	# Arena do chefe um pouco mais escura (o céu fica atrás, numa camada própria).
	draw_rect(
		Rect2(ARENA_GATE_X, 0, ROOM_SIZE.x - ARENA_GATE_X, ROOM_SIZE.y),
		Color(0.05, 0.0, 0.06, 0.35)
	)
	var floor_rect: Rect2 = SOLIDS[0]
	RoomArt.draw_props(
		self,
		floor_rect.position.y,
		40.0,
		ROOM_SIZE.x - 40.0,
		[SOLIDS[4], SOLIDS[5], Rect2(ARENA_GATE_X - 64, 0, 160, 0), Rect2(360, 0, 200, 0)],
		7
	)
	RoomArt.draw_solid(self, floor_rect, RoomArt.Style.GROUND)
	RoomArt.draw_solid(self, SOLIDS[1], RoomArt.Style.BRICK)
	RoomArt.draw_solid(self, SOLIDS[2], RoomArt.Style.BRICK)
	RoomArt.draw_solid(self, SOLIDS[3], RoomArt.Style.BRICK)
	RoomArt.draw_solid(self, SOLIDS[4], RoomArt.Style.GROUND, true, true)
	RoomArt.draw_solid(self, SOLIDS[5], RoomArt.Style.GROUND, true, true)
	for r: Rect2 in PLATFORMS:
		RoomArt.draw_platform(self, r)
	if is_instance_valid(_gate) and not _gate.is_queued_for_deletion():
		for i in 12:
			draw_rect(Rect2(ARENA_GATE_X + 4, 32 + i * 80, 24, 64), Color("6b3fa0"))
