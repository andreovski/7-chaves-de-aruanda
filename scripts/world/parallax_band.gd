class_name ParallaxBand
extends CanvasLayer
## Uma camada de fundo que se repete na horizontal e anda mais devagar que a câmera.
## factor 0 = parada na tela (céu distante), 1 = acompanha o mundo.
## drift faz a camada andar sozinha (nuvens), em px por segundo.

var texture: Texture2D
var factor := 0.1
var drift := 0.0
## Deslocamento vertical da camada na tela, em px.
var screen_y := 0.0

var _sprites: Array[Sprite2D] = []
var _drift_offset := 0.0


func _ready() -> void:
	follow_viewport_enabled = false
	for i in 3:
		var s := Sprite2D.new()
		s.texture = texture
		s.centered = false
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(s)
		_sprites.append(s)


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	var cam_x := 0.0
	if cam != null:
		cam_x = cam.get_screen_center_position().x
	_drift_offset += drift * delta
	var w := float(texture.get_width())
	var start := -fposmod(cam_x * factor + _drift_offset, w)
	for i in _sprites.size():
		_sprites[i].position = Vector2(round(start + i * w), screen_y)
