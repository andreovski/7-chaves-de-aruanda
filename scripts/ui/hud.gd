class_name Hud
extends Control
## HUD provisório (GDD seção 8).
## Superior esquerdo: guia de vida (contas), búzios de dash e cargas de cura.
## Inferior direito: círculo do Orixá primário com a suprema e círculos das skills do secundário.

const FONT_SIZE := 10
const OUTLINE := 4
const TEXT_COLOR := Color(1, 1, 1, 0.95)

var player: Player
var boss: BossObsessorCalunga

var _controls: Label
var _state_label: Label
var _banner: Label
var _banner_tween: Tween


func _ready() -> void:
	# O layout do HUD é pensado em 640x360 e desenhado em escala 2x (tela de 1280x720).
	position = Vector2.ZERO
	size = Vector2(640, 360)
	scale = Vector2(2, 2)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_controls = Label.new()
	_controls.text = (
		"A/D mover  Espaço pular  J atacar  Shift dash  U/O skills\n"
		+ "H curar  I suprema  Tab troca secundário  R reiniciar"
	)
	_controls.position = Vector2(8, 326)
	_style_label(_controls, 9, Color(1, 1, 1, 0.7))
	add_child(_controls)

	_state_label = Label.new()
	_state_label.position = Vector2(540, 40)
	_style_label(_state_label, FONT_SIZE, Color(1, 1, 1, 0.75))
	add_child(_state_label)

	_banner = Label.new()
	_banner.position = Vector2(0, 90)
	_banner.size = Vector2(640, 20)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(_banner, 16, Color("f2e6c2"))
	_banner.modulate.a = 0.0
	add_child(_banner)


## Mostra um aviso grande no meio da tela por alguns segundos.
func show_banner(text: String) -> void:
	_banner.text = text
	if _banner_tween != null:
		_banner_tween.kill()
	_banner.modulate.a = 1.0
	_banner_tween = create_tween()
	_banner_tween.tween_interval(2.2)
	_banner_tween.tween_property(_banner, "modulate:a", 0.0, 0.6)


func _style_label(label: Label, font_size: int, color: Color) -> void:
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", OUTLINE)


## Texto com contorno preto, para ler em cima de qualquer fundo.
func _text(
	pos: Vector2, text: String, align: HorizontalAlignment, width: float, color: Color
) -> void:
	var font := ThemeDB.fallback_font
	draw_string_outline(font, pos, text, align, width, FONT_SIZE, OUTLINE, Color.BLACK)
	draw_string(font, pos, text, align, width, FONT_SIZE, color)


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
	_draw_loot()
	_draw_boss()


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
	# Primário: Omolu e a suprema.
	var c := Vector2(604, 316)
	var ratio := player.ultimate_charge / Omolu.ULTIMATE_COST
	var ult_ready := ratio >= 1.0
	draw_circle(c, 22.0, Color(0.1, 0.12, 0.13))
	draw_arc(c, 22.0, 0.0, TAU, 48, Color(0.3, 0.3, 0.3), 2.0)
	if ratio > 0.0:
		draw_arc(c, 22.0, -PI / 2.0, -PI / 2.0 + TAU * ratio, 48, Color("e0b84a"), 3.0)
	if ult_ready:
		draw_circle(c, 18.0, Color(1.0, 0.85, 0.4, 0.35))
	_text(c + Vector2(-20, 4), "I", HORIZONTAL_ALIGNMENT_CENTER, 40, TEXT_COLOR)
	_text(c + Vector2(-40, -28), Omolu.DISPLAY_NAME, HORIZONTAL_ALIGNMENT_CENTER, 80, TEXT_COLOR)

	# Secundário: um círculo por skill, com a tecla no meio.
	var sec := player.secondary
	for i in sec.skill_count():
		var sc := Vector2(556 - i * 30, 330)
		var r := sec.ready_ratio(i)
		var ring_color := Color("c9b6ff") if r >= 1.0 else Color(0.5, 0.5, 0.6)
		draw_circle(sc, 11.0, Color(0.1, 0.12, 0.13))
		draw_arc(sc, 11.0, -PI / 2.0, -PI / 2.0 + TAU * r, 32, ring_color, 2.0)
		var key := "U" if i == 0 else "O"
		_text(sc + Vector2(-11, 4), key, HORIZONTAL_ALIGNMENT_CENTER, 22, TEXT_COLOR)
	_text(Vector2(420, 308), sec.display_name, HORIZONTAL_ALIGNMENT_RIGHT, 150, TEXT_COLOR)


## Superior direito: Axé da run e chaves conquistadas.
func _draw_loot() -> void:
	var gem := Vector2(566, 14)
	draw_colored_polygon(
		PackedVector2Array(
			[gem + Vector2(0, -6), gem + Vector2(5, 0), gem + Vector2(0, 6), gem + Vector2(-5, 0)]
		),
		Color("f2c94c")
	)
	_text(Vector2(576, 18), "Axé %d" % player.axe, HORIZONTAL_ALIGNMENT_LEFT, 60, TEXT_COLOR)
	_text(
		Vector2(560, 34),
		"Chaves %d/7" % SaveData.key_count(),
		HORIZONTAL_ALIGNMENT_LEFT,
		80,
		TEXT_COLOR
	)


## Topo central: vida do chefe.
func _draw_boss() -> void:
	if boss == null or not is_instance_valid(boss) or boss.dead:
		return
	var r := Rect2(170, 22, 300, 8)
	var ratio := clampf(float(boss.health) / float(boss.max_health), 0.0, 1.0)
	draw_rect(r.grow(1), Color.BLACK)
	draw_rect(r, Color(0.15, 0.1, 0.12))
	draw_rect(Rect2(r.position, Vector2(r.size.x * ratio, r.size.y)), Color("b03a48"))
	draw_line(Vector2(320, 22), Vector2(320, 30), Color(1, 1, 1, 0.5), 1.0)
	_text(Vector2(170, 18), boss.display_name, HORIZONTAL_ALIGNMENT_CENTER, 300, TEXT_COLOR)
