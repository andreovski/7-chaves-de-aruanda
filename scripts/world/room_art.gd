class_name RoomArt
extends RefCounted
## Pinta as salas com o tileset da região (grade 8x8 de blocos de 32 px).
## Linhas do tileset: 0 topo com grama (0 e 7 = cantos), 1 terra (0 e 7 = laterais),
## 2 cantos e degraus, 3 base com raízes, 4 plataformas finas, 5 pedra lavrada,
## 6 props (toco, tronco, pedras, arbustos, árvores), 7 raízes e galhos pendurados.

enum Style { GROUND, BRICK }

const TILES := preload("res://assets/tilesets/poente_rubro.png")
const T := 32.0
## Nas plataformas finas, a parte de cima do desenho fica 13 px abaixo do topo do bloco.
const PLATFORM_TOP := 13.0
## No bloco de topo, as pontas da grama ocupam os primeiros ~8 px e a faixa firme
## vem logo abaixo. O chão é desenhado essa altura acima da colisão, para os pés
## pisarem na grama e não nas pontas dela.
const GRASS_LIFT := 9.0
const PROP_SCALE := 3.0
## Plataformas e raízes são desenhadas em dobro: em 32 px ficavam finas demais.
const PLATFORM_SCALE := 2.0


static func _region(col: int, row: int) -> Rect2:
	return Rect2(col * T, row * T, T, T)


## Escolha estável de variação: a mesma célula sempre usa o mesmo bloco.
static func _pick(x: float, y: float, n: int) -> int:
	return absi(hash(Vector2i(int(x), int(y)))) % n


## Desenha um bloco do tileset cortado para não passar do retângulo.
static func _tile(ci: CanvasItem, pos: Vector2, src: Rect2, limit: Rect2) -> void:
	var size := Vector2(minf(T, limit.end.x - pos.x), minf(T, limit.end.y - pos.y))
	if size.x <= 0.0 or size.y <= 0.0:
		return
	ci.draw_texture_rect_region(TILES, Rect2(pos, size), Rect2(src.position, size))


static func draw_solid(
	ci: CanvasItem, rect: Rect2, style: Style, left_open := false, right_open := false
) -> void:
	if style == Style.GROUND:
		rect = Rect2(rect.position - Vector2(0, GRASS_LIFT), rect.size + Vector2(0, GRASS_LIFT))
	var cols := ceili(rect.size.x / T)
	var rows := ceili(rect.size.y / T)
	for j in rows:
		for i in cols:
			var pos := rect.position + Vector2(i * T, j * T)
			var src: Rect2
			if style == Style.BRICK:
				src = _region(_pick(pos.x, pos.y, 8), 5)
			else:
				var row := 0 if j == 0 else 1
				if i == 0 and left_open:
					src = _region(0, row)
				elif i == cols - 1 and right_open:
					src = _region(7, row)
				else:
					src = _region(1 + _pick(pos.x, pos.y, 6), row)
			_tile(ci, pos, src, rect)


static func draw_platform(ci: CanvasItem, rect: Rect2) -> void:
	var seg := T * PLATFORM_SCALE
	var top := rect.position.y - PLATFORM_TOP * PLATFORM_SCALE
	var cols := ceili(rect.size.x / seg)
	for i in cols:
		var x := rect.position.x + i * seg
		var w := minf(seg, rect.end.x - x)
		var src := _region(_pick(x, 4.0, 8), 4)
		src.size.x = w / PLATFORM_SCALE
		ci.draw_texture_rect_region(TILES, Rect2(x, top, w, seg), src)
	# Raízes penduradas embaixo de algumas plataformas.
	if _pick(rect.position.x, rect.position.y, 3) == 0 and rect.size.x > seg * 2.0:
		var x := (
			rect.position.x + seg * 0.5 + _pick(rect.position.y, 7.0, int(rect.size.x - seg * 2.0))
		)
		ci.draw_texture_rect_region(
			TILES, Rect2(x, rect.position.y + 4.0, seg, seg), _region(_pick(x, 7.0, 8), 7)
		)


## Espalha props sobre um chão. `blocked` são trechos onde não pode ter nada.
static func draw_props(
	ci: CanvasItem, floor_y: float, from_x: float, to_x: float, blocked: Array, rng_seed: int
) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var x := from_x + rng.randf_range(60.0, 200.0)
	var size := Vector2(T, T) * PROP_SCALE
	while x < to_x - size.x:
		var is_free := true
		for b: Rect2 in blocked:
			if x + size.x > b.position.x and x < b.end.x:
				is_free = false
		if is_free:
			var col := rng.randi_range(0, 7)
			# A arte do prop encosta na base do bloco (linha 28 de 32).
			var y := floor_y - size.y + 4.0 * PROP_SCALE - GRASS_LIFT * 0.5
			ci.draw_texture_rect_region(TILES, Rect2(Vector2(x, y), size), _region(col, 6))
		x += rng.randf_range(140.0, 420.0)
