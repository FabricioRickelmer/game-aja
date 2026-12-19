extends "res://Personagens/NPCs/npc_base.gd"

func _ready() -> void:
	nome_npc = "Guarda Real"
	falas = [
		"Mantenha-se alerta! Esqueletos e Slimes cercam as estradas de Nix.",
		"Dica de combate: derrote 10 inimigos para desbloquear o Escudo de Nix!"
	]
	super._ready()

func _preparar_falas() -> Array:
	if not Global.soldado_deu_flechas:
		Global.soldado_deu_flechas = true
		Global.adicionar_flecha(10)
		AudioFX.tocar("item", 0.05, 0.0)
		if _player:
			EfeitosVisuais.criar_texto_flutuante(get_tree(), _player.global_position, "+10 Flechas!", Color(1.0, 0.92, 0.45))
		return [
			"Aja! Pegue estas 10 flechas extras da reserva da guarda real.",
			"Use [K] ou o botão direito do mouse para disparar. Boa caça!"
		]
	return [
		"Inimigos derrotados até agora: %d." % Global.inimigos_derrotados,
		"Lembre-se: [Espaço] executa uma esquiva rápida com invencibilidade!"
	]
