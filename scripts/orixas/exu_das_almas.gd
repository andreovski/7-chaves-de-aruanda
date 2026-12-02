class_name ExuDasAlmas
extends SecondaryOrixa
## Ocupa o slot secundário até o 2º Orixá ser liberado (GDD seção 4).
## Uma skill básica: Estalo das Almas, um empurrão em volta de Benedito.


func _init() -> void:
	display_name = "Exu das Almas"
	skill_names = ["Estalo das Almas"]
	cooldowns = [4.0]
	setup()


func _use(_i: int, player: Player) -> void:
	player.skill_burst(112.0, 8, 440.0, Color("c46bff"))
