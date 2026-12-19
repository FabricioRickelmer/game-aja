extends Node2D

var mobs_vivos: int = 0
var cena_espada_item: PackedScene = preload("res://item_espada.tscn")

func _ready() -> void:
	var mobs := get_children()
	mobs_vivos = 0
	for mob in mobs:
		if mob.has_node("Componente_Vida"):
			mobs_vivos += 1
			var vida = mob.get_node("Componente_Vida")
			if vida.has_signal("morreu"):
				vida.morreu.connect(_on_mob_morreu.bind(mob))

func _on_mob_morreu(mob_morto: Node2D) -> void:
	mobs_vivos -= 1
	if mobs_vivos <= 0 and cena_espada_item:
		dropar_espada(mob_morto.global_position)

func dropar_espada(posicao_final: Vector2) -> void:
	var espada = cena_espada_item.instantiate()
	espada.global_position = posicao_final
	get_parent().call_deferred("add_child", espada)
