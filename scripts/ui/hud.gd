class_name Hud
extends Control
## HUD provisório (GDD seção 8).
## Superior esquerdo: guia de vida (contas), búzios de dash e cargas de cura.
## Inferior direito: círculo do Orixá primário com a suprema e círculos das skills do secundário.

const FONT_SIZE := 8

var player: Player

var _controls: Label
var _state_label: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_controls = Label.new()
	_controls.text = (
		"A/D mover · Espaço pular · J atacar · Shift dash · U/O skills · H curar"
		+ " · I suprema · Tab troca secundário · R reiniciar"
	)
	_controls.position = Vector2(8, 346)
	_controls.add_theme_font_size_override("font_size", 7)
	_controls.add_theme_color_override("font_color", Color(1, 1, 1, 0.55))
	add_child(_controls)

	_state_label = Label.new()
	_state_label.position = Vector2(520, 6)
	_state_label.add_theme_font_size_override("font_size", FONT_SIZE)
	_state_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	add_child(_state_label)


func _process(_delta: float) -> void:
	if player != null:
		_state_label.text = "Estado: %s" % Player.State.keys()[player.state]
	queue_redraw()


func _draw() -> void:
	if player == null:
		return
	_draw_health()
	_draw_dashes()
	_draw_heals()
	_draw_orixas()


func _draw_health() -> void:
	# Guia: 10 contas, cada uma vale 10% da vida.
	var beads := 10
	var filled := ceili(float(player.health) / float(player.max_health) * beads)
	draw_line(Vector2(10, 16), Vector2(18 + beads * 10, 16), Color(0.6, 0.5, 0.3), 1.0)
	for i in beads:
		var lit := i < filled
		draw_circle(
			Vector2(16 + i * 10, 16), 4.0, Color("41e0d0") if lit else Color(0.15, 0.2, 0.22)
		)


func _draw_dashes() -> void:
	for i in player.max_dash_charges:
		var lit := i < player.dash_charges
		draw_circle(Vector2(18 + i * 14, 32), 4.0, Color("f2ead3") if lit else Color(0.3, 0.3, 0.3))


func _draw_heals() -> void:
	for i in player.max_heal_charges:
		var lit := i < player.heal_charges
		var r := Rect2(14 + i * 12, 42, 7, 10)
		draw_rect(r, Color("7bf0a0") if lit else Color(0.25, 0.3, 0.27))


func _draw_orixas() -> void:
	var font := ThemeDB.fallback_font
	# Primário: Omolu e a suprema.
	var c := Vector2(604, 318)
	var ratio := player.ultimate_charge / Omolu.ULTIMATE_COST
	var ult_ready := ratio >= 1.0
	draw_circle(c, 22.0, Color(0.1, 0.12, 0.13))
	draw_arc(c, 22.0, 0.0, TAU, 48, Color(0.3, 0.3, 0.3), 2.0)
	if ratio > 0.0:
		draw_arc(c, 22.0, -PI / 2.0, -PI / 2.0 + TAU * ratio, 48, Color("e0b84a"), 3.0)
	if ult_ready:
		draw_circle(c, 18.0, Color(1.0, 0.85, 0.4, 0.35))
	draw_string(
		font,
		c + Vector2(-22, 4),
		Omolu.DISPLAY_NAME,
		HORIZONTAL_ALIGNMENT_CENTER,
		44,
		FONT_SIZE,
		Color.WHITE
	)

	# Secundário: um círculo por skill.
	var sec := player.secondary
	for i in sec.skill_count():
		var sc := Vector2(560 - i * 30, 330)
		var r := sec.ready_ratio(i)
		draw_circle(sc, 11.0, Color(0.1, 0.12, 0.13))
		draw_arc(
			sc,
			11.0,
			-PI / 2.0,
			-PI / 2.0 + TAU * r,
			32,
			Color("c9b6ff") if r >= 1.0 else Color(0.5, 0.5, 0.6),
			2.0
		)
		draw_string(
			font,
			sc + Vector2(-11, 3),
			"U" if i == 0 else "O",
			HORIZONTAL_ALIGNMENT_CENTER,
			22,
			FONT_SIZE,
			Color.WHITE
		)
	draw_string(
		font,
		Vector2(470, 312),
		sec.display_name,
		HORIZONTAL_ALIGNMENT_RIGHT,
		108,
		FONT_SIZE,
		Color(1, 1, 1, 0.8)
	)
