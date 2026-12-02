class_name Hud
extends Control
## HUD provisório: guia de vida (contas), búzios de dash e estado do jogador.

var player: Player

var _controls: Label
var _state_label: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_controls = Label.new()
	_controls.text = "A/D mover · Espaço pular · J atacar · Shift dash · R reiniciar"
	_controls.position = Vector2(8, 344)
	_controls.add_theme_font_size_override("font_size", 8)
	_controls.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	add_child(_controls)

	_state_label = Label.new()
	_state_label.position = Vector2(520, 6)
	_state_label.add_theme_font_size_override("font_size", 8)
	_state_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	add_child(_state_label)


func _process(_delta: float) -> void:
	if player != null:
		_state_label.text = "Estado: %s" % Player.State.keys()[player.state]
	queue_redraw()


func _draw() -> void:
	if player == null:
		return
	# Guia: 10 contas, cada uma vale 10% da vida.
	var beads := 10
	var filled := ceili(float(player.health) / float(player.max_health) * beads)
	draw_line(Vector2(10, 16), Vector2(18 + beads * 10, 16), Color(0.6, 0.5, 0.3), 1.0)
	for i in beads:
		var lit := i < filled
		draw_circle(
			Vector2(16 + i * 10, 16), 4.0, Color("41e0d0") if lit else Color(0.15, 0.2, 0.22)
		)
	# Búzios: cargas de dash.
	for i in player.max_dash_charges:
		var lit := i < player.dash_charges
		draw_circle(Vector2(18 + i * 14, 32), 4.0, Color("f2ead3") if lit else Color(0.3, 0.3, 0.3))
