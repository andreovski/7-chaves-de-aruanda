class_name StatusEffects
extends Node
## Tags de status num alvo. As sinergias são regras entre tags, não entre Orixás
## (GDD seção 4), então cada Orixá novo combina com os anteriores sem código extra.

signal status_damage(amount: int, tag: String)
signal changed

const CONTAMINADO := "contaminado"
const MARCADO := "marcado"

## tick: intervalo do dano contínuo (0 = sem dano contínuo).
const DEFS := {
	CONTAMINADO: {"tick": 0.5, "damage": 2, "color": Color("7bd36a")},
	MARCADO: {"tick": 0.0, "damage": 0, "color": Color("f2d04b")},
}

## tag -> {"time_left": float, "tick_timer": float}
var active: Dictionary = {}


static func color_of(tag: String) -> Color:
	var def: Dictionary = DEFS.get(tag, {})
	return def.get("color", Color.WHITE)


## Aplica uma tag em todos os inimigos dentro do raio (usado por explosões e contágio).
static func affect_area(
	tree: SceneTree,
	center: Vector2,
	radius: float,
	exclude: Node,
	damage: int,
	tag: String,
	duration: float
) -> void:
	for e in tree.get_nodes_in_group("enemies"):
		if e == exclude or not e is Node2D:
			continue
		if (e as Node2D).global_position.distance_to(center) > radius:
			continue
		if e.has_method("receive_area_effect"):
			e.receive_area_effect(damage, tag, duration)


func has(tag: String) -> bool:
	return active.has(tag)


func apply(tag: String, duration: float) -> void:
	if tag == "" or duration <= 0.0:
		return
	if active.has(tag):
		var st: Dictionary = active[tag]
		st["time_left"] = maxf(st["time_left"], duration)
	else:
		active[tag] = {"time_left": duration, "tick_timer": 0.0}
	changed.emit()


func remove(tag: String) -> void:
	if active.erase(tag):
		changed.emit()


func clear() -> void:
	active.clear()
	changed.emit()


## Aplica as regras de status a um golpe recebido e devolve o golpe ajustado.
## Marcado: o golpe é crítico (dano x2) e consome a marca.
## Sinergia Marcado + Contaminado: o crítico também solta uma explosão de peste ("burst").
func process_hit(hit: Dictionary) -> Dictionary:
	var result := hit.duplicate()
	result["crit"] = false
	result["burst"] = false
	var damage: int = hit.get("damage", 0)
	if has(MARCADO) and damage > 0:
		result["damage"] = damage * 2
		result["crit"] = true
		result["burst"] = has(CONTAMINADO)
		remove(MARCADO)
	for s in hit.get("statuses", []):
		apply(s["tag"], s["duration"])
	return result


func _physics_process(delta: float) -> void:
	for tag in active.keys():
		var st: Dictionary = active[tag]
		st["time_left"] -= delta
		var def: Dictionary = DEFS.get(tag, {})
		var tick: float = def.get("tick", 0.0)
		if tick > 0.0:
			st["tick_timer"] += delta
			if st["tick_timer"] >= tick:
				st["tick_timer"] -= tick
				status_damage.emit(int(def["damage"]), tag)
		if st["time_left"] <= 0.0 and active.has(tag):
			active.erase(tag)
			changed.emit()
