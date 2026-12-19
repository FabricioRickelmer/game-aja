extends "res://Personagens/NPCs/npc_base.gd"

func _ready() -> void:
	nome_npc = "Bobo da Corte"
	falas = [
		"Hehe! Um ataque de espada três vezes seguidas libera um golpe giratório dourado!",
		"Se ficar sem poções, colete as moedas e procure os Esqueletos — eles adoram deixar surpresas."
	]
	super._ready()
