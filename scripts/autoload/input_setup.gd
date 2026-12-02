extends Node
## Registra as ações de input em código, para o project.godot ficar simples.
## Teclado usa a posição física das teclas (funciona em ABNT2 e US).

const KEYS := {
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"move_up": [KEY_W, KEY_UP],
	"move_down": [KEY_S, KEY_DOWN],
	"jump": [KEY_SPACE, KEY_K],
	"attack": [KEY_J],
	"dash": [KEY_SHIFT, KEY_L],
	"skill_1": [KEY_U],
	"skill_2": [KEY_O],
	"ultimate": [KEY_I],
	"heal": [KEY_H],
	"swap_secondary": [KEY_TAB],
	"restart": [KEY_R],
	"debug_unlock": [KEY_F9],
	"debug_reset_save": [KEY_F10],
}

const PAD_BUTTONS := {
	"move_left": [JOY_BUTTON_DPAD_LEFT],
	"move_right": [JOY_BUTTON_DPAD_RIGHT],
	"move_up": [JOY_BUTTON_DPAD_UP],
	"move_down": [JOY_BUTTON_DPAD_DOWN],
	"jump": [JOY_BUTTON_A],
	"attack": [JOY_BUTTON_X],
	"dash": [JOY_BUTTON_B],
	"skill_1": [JOY_BUTTON_Y],
	"skill_2": [JOY_BUTTON_RIGHT_SHOULDER],
	"heal": [JOY_BUTTON_LEFT_SHOULDER],
	"restart": [JOY_BUTTON_BACK],
}

## ação -> [eixo, sentido]
const PAD_AXES := {
	"move_left": [JOY_AXIS_LEFT_X, -1.0],
	"move_right": [JOY_AXIS_LEFT_X, 1.0],
	"move_up": [JOY_AXIS_LEFT_Y, -1.0],
	"move_down": [JOY_AXIS_LEFT_Y, 1.0],
	"ultimate": [JOY_AXIS_TRIGGER_RIGHT, 1.0],
}


func _ready() -> void:
	for action: String in KEYS:
		_ensure_action(action)
		for keycode: int in KEYS[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = keycode
			InputMap.action_add_event(action, ev)
	for action: String in PAD_BUTTONS:
		_ensure_action(action)
		for button: int in PAD_BUTTONS[action]:
			var ev := InputEventJoypadButton.new()
			ev.button_index = button
			InputMap.action_add_event(action, ev)
	for action: String in PAD_AXES:
		_ensure_action(action)
		var ev := InputEventJoypadMotion.new()
		ev.axis = PAD_AXES[action][0]
		ev.axis_value = PAD_AXES[action][1]
		InputMap.action_add_event(action, ev)


func _ensure_action(action: String) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.3)
