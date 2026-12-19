extends Node2D

@export var tipos_de_npcs: Array[PackedScene]
@export var quantidade_total: int = 12

@onready var pontos_seguros: Node2D = $PontosSeguros

func _ready() -> void:
	gerar_npcs()

func gerar_npcs() -> void:
	if tipos_de_npcs.is_empty() or pontos_seguros == null:
		return
	var lista_de_pontos := pontos_seguros.get_children()
	if lista_de_pontos.is_empty():
		return

	# Limita para manter a vila viva e fluida sem superlotação
	var total := mini(quantidade_total, 12)
	for i in range(total):
		var cena_escolhida: PackedScene = tipos_de_npcs.pick_random()
		if cena_escolhida == null:
			continue
		var npc = cena_escolhida.instantiate()
		var ponto: Node2D = lista_de_pontos[i % lista_de_pontos.size()] as Node2D
		if ponto:
			npc.global_position = ponto.global_position + Vector2(randf_range(-28.0, 28.0), randf_range(-28.0, 28.0))
		add_child(npc)
