class_name SaveData
extends RefCounted
## Progresso permanente entre runs: chaves conquistadas e Orixás liberados.
## Fica em user://save.cfg (no Mac: ~/Library/Application Support/Godot/app_userdata/).

const PATH := "user://save.cfg"


static func _load() -> ConfigFile:
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	return cfg


static func key_count() -> int:
	var cfg := _load()
	if not cfg.has_section("chaves"):
		return 0
	return cfg.get_section_keys("chaves").size()


static func has_key(id: String) -> bool:
	return bool(_load().get_value("chaves", id, false))


static func add_key(id: String) -> void:
	var cfg := _load()
	cfg.set_value("chaves", id, true)
	cfg.save(PATH)


static func is_unlocked(id: String) -> bool:
	return bool(_load().get_value("liberados", id, false))


static func unlock(id: String) -> void:
	var cfg := _load()
	cfg.set_value("liberados", id, true)
	cfg.save(PATH)


static func reset() -> void:
	var cfg := ConfigFile.new()
	cfg.save(PATH)
