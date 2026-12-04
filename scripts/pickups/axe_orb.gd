class_name AxeOrb
extends Node2D
## Axé que cai dos inimigos. Pula para fora, depois voa até Benedito.

var vel := Vector2.ZERO
var _t := 0.0


static func spawn_many(parent: Node, pos: Vector2, count: int) -> void:
	for i in count:
		var orb := AxeOrb.new()
		orb.position = pos
		orb.vel = Vector2(randf_range(-260.0, 260.0), randf_range(-520.0, -260.0))
		parent.add_child(orb)


func _physics_process(delta: float) -> void:
	_t += delta
	var p := get_tree().get_first_node_in_group("player") as Player
	if _t < 0.35 or p == null or p.state == Player.State.DEAD:
		vel.y += 1600.0 * delta
		position += vel * delta
		if position.y > 990.0:
			position.y = 990.0
			vel.y = -vel.y * 0.3
			vel.x *= 0.6
	else:
		var to := p.global_position + Vector2(0, -40) - global_position
		if to.length() < 28.0:
			p.add_axe(1)
			queue_free()
			return
		vel = vel.lerp(to.normalized() * 900.0, 0.15)
		position += vel * delta
	queue_redraw()


func _draw() -> void:
	var pts := PackedVector2Array([Vector2(0, -8), Vector2(6, 0), Vector2(0, 8), Vector2(-6, 0)])
	draw_colored_polygon(pts, Color("f2c94c"))
