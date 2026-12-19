extends "res://Personagens/NPCs/npc_base.gd"

func _ready() -> void:
	nome_npc = "Aldeã de Nix"
	falas = [
		"Aja! Que alívio ver você de pé após o ataque na coroação do príncipe August.",
		"Os quatro Fragmentos de Skar estão espalhados pelos arredores de Nix. Abra o minimapa com [M] para localizá-los!",
		"Use [1], [2], [3] e [4] para alternar entre Fogo, Gelo, Raio e Água."
	]
	super._ready()
