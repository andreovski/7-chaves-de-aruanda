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
		"size": Vector2(96, 60),
		"offset": Vector2(48, -44),
		"knockback": 220.0,
		"hitstop": 0.05,
		"shake": 0.15,
		"lunge": 100.0,
		"statuses": CONTAMINA,
	},
	{
		"damage": 9,
		"startup": 0.09,
		"active": 0.1,
		"recovery": 0.18,
		"size": Vector2(96, 60),
		"offset": Vector2(48, -36),
		"knockback": 220.0,
		"hitstop": 0.05,
		"shake": 0.15,
		"lunge": 100.0,
		"statuses": CONTAMINA,
	},
	{
		"damage": 16,
		"startup": 0.14,
		"active": 0.12,
		"recovery": 0.32,
		"size": Vector2(120, 76),
		"offset": Vector2(56, -40),
		"knockback": 500.0,
		"hitstop": 0.09,
		"shake": 0.35,
		"lunge": 220.0,
		"statuses": CONTAMINA,
	},
]

const ULTIMATE_NAME := "Levantar a Palha"
const ULTIMATE_COST := 100.0
const ULTIMATE_DAMAGE := 30
const ULTIMATE_RADIUS := 720.0
