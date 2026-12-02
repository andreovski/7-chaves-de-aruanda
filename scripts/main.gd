extends Node2D
## Sala de teste da etapa 1 (graybox). Monta paredes, plataformas, espinhos,
## bonecos de treino, câmera e HUD em código.

const ROOM_SIZE := Vector2(2560, 1080)

## Blocos sólidos.
const SOLIDS := [
	Rect2(0, 1000, 2560, 80),  # chão
	Rect2(0, 0, 32, 1080),  # parede esquerda
	Rect2(2528, 0, 32, 1080),  # parede direita
	Rect2(0, 0, 2560, 32),  # teto
	Rect2(640, 904, 192, 96),  # degrau
	Rect2(2000, 760, 96, 240),  # pilar
]

## Plataformas que dá para atravessar por baixo.
const PLATFORMS := [
	Rect2(920, 800, 240, 16),
	Rect2(1240, 660, 240, 16),
	Rect2(840, 520, 200, 16),
	Rect2(2120, 600, 280, 16),
]

@onready var player: Player = $Player


func _ready() -> void:
	Juice.reset()
	RenderingServer.set_default_clear_color(Color("0e1a1f"))

	var world := StaticBody2D.new()
	world.collision_layer = 0
	world.collision_mask = 0
	world.set_collision_layer_value(1, true)
	add_child(world)
	for r: Rect2 in SOLIDS:
		_add_rect(world, r, false)
	for r: Rect2 in PLATFORMS:
		_add_rect(world, r, true)

	var spikes := Spikes.new()
	spikes.position = Vector2(400, 1000)
	add_child(spikes)

	for x in [1520.0, 1760.0]:
		var dummy := TrainingDummy.new()
		dummy.position = Vector2(x, 1000)
		add_child(dummy)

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
	var hud := Hud.new()
	hud.player = player
	layer.add_child(hud)

	player.died.connect(_on_player_died)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart"):
		get_tree().reload_current_scene()


func _on_player_died() -> void:
	await get_tree().create_timer(1.2).timeout
	get_tree().reload_current_scene()


func _add_rect(body: StaticBody2D, rect: Rect2, one_way: bool) -> void:
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	shape.position = rect.get_center()
	shape.one_way_collision = one_way
	body.add_child(shape)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, ROOM_SIZE), Color("13232a"))
	for r: Rect2 in SOLIDS:
		draw_rect(r, Color("3a4a4f"))
	for r: Rect2 in PLATFORMS:
		draw_rect(r, Color("5b6e73"))
