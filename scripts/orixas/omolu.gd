class_name Omolu
extends RefCounted
## Omolu como Orixá primário (proposta do GDD seção 4).
## Arma: Xaxará, varreduras largas e mais lentas que aplicam Contaminado.
## Suprema: Levantar a Palha, dano em toda a tela, dobrado em quem está contaminado.

const DISPLAY_NAME := "Omolu"
const WEAPON_NAME := "Xaxará"

const CONTAMINA := [{"tag": "contaminado", "duration": 4.0}]

## Tempos em segundos: startup (preparo), active (hitbox ligada), recovery (fim do golpe).
const XAXARA := [
	{
		"damage": 9,
		"startup": 0.09,
		"active": 0.1,
		"recovery": 0.18,
		"size": Vector2(48, 30),
		"offset": Vector2(24, -22),
		"knockback": 110.0,
		"hitstop": 0.05,
		"shake": 0.15,
		"lunge": 50.0,
		"statuses": CONTAMINA,
	},
	{
		"damage": 9,
		"startup": 0.09,
		"active": 0.1,
		"recovery": 0.18,
		"size": Vector2(48, 30),
		"offset": Vector2(24, -18),
		"knockback": 110.0,
		"hitstop": 0.05,
		"shake": 0.15,
		"lunge": 50.0,
		"statuses": CONTAMINA,
	},
	{
		"damage": 16,
		"startup": 0.14,
		"active": 0.12,
		"recovery": 0.32,
		"size": Vector2(60, 38),
		"offset": Vector2(28, -20),
		"knockback": 250.0,
		"hitstop": 0.09,
		"shake": 0.35,
		"lunge": 110.0,
		"statuses": CONTAMINA,
	},
]

const ULTIMATE_NAME := "Levantar a Palha"
const ULTIMATE_COST := 100.0
const ULTIMATE_DAMAGE := 30
const ULTIMATE_RADIUS := 360.0
