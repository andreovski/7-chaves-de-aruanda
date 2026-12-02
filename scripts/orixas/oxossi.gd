class_name Oxossi
extends SecondaryOrixa
## Oxóssi como secundário. Na versão final só libera depois do primeiro chefe;
## por enquanto dá para trocar com Tab para testar.


func _init() -> void:
	display_name = "Oxóssi"
	skill_names = ["Flecha do Caçador", "Salto do Mato"]
	cooldowns = [2.5, 3.0]
	setup()


func _use(i: int, player: Player) -> void:
	match i:
		0:
			player.skill_arrow(420.0, 6, StatusEffects.MARCADO, 5.0)
		1:
			player.skill_leap(Vector2(-220.0, -260.0), 0.25)
