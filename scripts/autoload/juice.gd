extends Node
## Efeitos de impacto: hit stop (congelar o tempo) e tremida de câmera.
##
## O hit stop é encerrado no _process, comparando com o relógio real.
## Antes usava um timer, que às vezes disparava 1 ms antes do previsto:
## a checagem falhava e o jogo ficava em câmera lenta para sempre.

var _hitstop_until_msec := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(_delta: float) -> void:
	if _hitstop_until_msec > 0 and Time.get_ticks_msec() >= _hitstop_until_msec:
		_hitstop_until_msec = 0
		Engine.time_scale = 1.0


func hit_stop(duration: float, time_scale: float = 0.05) -> void:
	if duration <= 0.0:
		return
	var until := Time.get_ticks_msec() + int(duration * 1000.0)
	if until > _hitstop_until_msec:
		_hitstop_until_msec = until
	Engine.time_scale = time_scale


func shake(amount: float) -> void:
	var cam := get_tree().get_first_node_in_group("camera")
	if cam != null and cam.has_method("add_trauma"):
		cam.add_trauma(amount)


## Pisca a tela inteira com uma cor (usado na suprema).
func flash(color: Color, duration: float = 0.35) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	var rect := ColorRect.new()
	rect.color = color
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(rect)
	get_tree().current_scene.add_child(layer)
	var tw := rect.create_tween()
	tw.tween_property(rect, "modulate:a", 0.0, duration)
	tw.tween_callback(layer.queue_free)


func reset() -> void:
	_hitstop_until_msec = 0
	Engine.time_scale = 1.0
