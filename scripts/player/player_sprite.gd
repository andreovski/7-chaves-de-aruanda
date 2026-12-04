class_name PlayerSprite
extends Sprite2D
## Desenha Benedito a partir da folha de sprites (8 quadros de 128x128, pés em y = 124).
## Quadros: 0 parado, 1-2 corrida, 3 agachado, 4 subindo, 5 topo do pulo, 6 caindo, 7 dash.
## Ataque, dano e morte ainda não têm arte: usam quadros parecidos com uma cor por cima.

const SHEET := preload("res://assets/sprites/benedito.png")
const CELL := 128
const FEET_Y := 124
const RUN_FPS := 10.0
## Ciclo provisório: os quadros 1 e 2 da arte são quase iguais, então o quadro
## parado entra como passada e o corpo sobe e desce. Trocar quando vier a corrida completa.
const RUN_CYCLE := [1, 0, 2, 0]
const RUN_BOB := [0.0, -4.0, 0.0, -4.0]
const LAND_TIME := 0.08

var player: Player

var _run_t := 0.0
var _was_on_floor := true
var _land := 0.0


func _ready() -> void:
	texture = SHEET
	hframes = 8
	centered = false
	offset = Vector2(-CELL / 2.0, -FEET_Y)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(delta: float) -> void:
	if player == null:
		return
	flip_h = player.facing < 0.0
	var on_floor := player.is_on_floor()
	if on_floor and not _was_on_floor:
		_land = LAND_TIME
	_was_on_floor = on_floor
	_land = maxf(_land - delta, 0.0)

	var tint := Color.WHITE
	position.y = 0.0
	match player.state:
		Player.State.DASH:
			frame = 7
		Player.State.ATTACK:
			frame = 2
			tint = Color(1.15, 1.05, 0.9)
		Player.State.HURT:
			frame = 3
			tint = Color(1.0, 0.45, 0.45)
		Player.State.DEAD:
			frame = 3
			tint = Color(0.45, 0.45, 0.5)
		Player.State.SKILL:
			frame = 4 if not on_floor else 0
			tint = Color(0.85, 0.75, 1.0)
		_:
			frame = _movement_frame(delta, on_floor)
	modulate = tint


func _movement_frame(delta: float, on_floor: bool) -> int:
	if not on_floor:
		var vy := player.velocity.y
		if vy < -150.0:
			return 4
		if vy > 150.0:
			return 6
		return 5
	if _land > 0.0:
		return 3
	if absf(player.velocity.x) > 20.0:
		_run_t += delta * RUN_FPS
		var step := int(_run_t) % RUN_CYCLE.size()
		position.y = RUN_BOB[step]
		return RUN_CYCLE[step]
	_run_t = 0.0
	return 0


## Cópia do quadro atual, usada pelo rastro do dash.
func make_ghost() -> Sprite2D:
	var g := Sprite2D.new()
	g.texture = texture
	g.hframes = hframes
	g.frame = frame
	g.centered = false
	g.offset = offset
	g.flip_h = flip_h
	g.texture_filter = texture_filter
	g.modulate = Color(0.37, 0.9, 0.88, 0.55)
	return g
