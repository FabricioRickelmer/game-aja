extends "res://Personagens/NPCs/npc_base.gd"

func _ready() -> void:
	nome_npc = "Pequena Lira"
	falas = [
		"Eu vi um cristal brilhando lá perto das árvores do Sul!",
		"Cuidado com os Slimes verdes, eles pulam bem rápido quando você chega perto!"
	]
	super._ready()
