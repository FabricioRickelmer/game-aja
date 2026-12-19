extends Node2D

var pocao_cena: PackedScene = preload("res://objeto_pocao.tscn")
var flecha_cena: PackedScene = preload("res://flechas.tscn")
var moeda_cena: PackedScene = preload("res://moeda.tscn")
var fragmento_cena: PackedScene = preload("res://fragmento_skar.tscn")
var decorador_script: GDScript = preload("res://Mapa/DecoradorMundo.gd")

@onready var lista_de_pontos: Array[Node] = $LocaisSeguros.get_children()

func _ready() -> void:
	randomize()
	_iniciar_decorador_mundo()
	if lista_de_pontos.is_empty():
		return

	var embaralhados := lista_de_pontos.duplicate()
	embaralhados.shuffle()

	gerar_itens(pocao_cena, 8, embaralhados)
	gerar_itens(flecha_cena, 10, embaralhados)
	gerar_itens(moeda_cena, 12, embaralhados)
	_gerar_fragmentos_skar(embaralhados)

func _iniciar_decorador_mundo() -> void:
	var cena_atual = get_tree().current_scene
	if cena_atual == null or cena_atual.has_node("DecoradorMundo"):
		return
	var dec := Node2D.new()
	dec.name = "DecoradorMundo"
	dec.set_script(decorador_script)
	cena_atual.call_deferred("add_child", dec)

func gerar_itens(cena_do_item: PackedScene, quantidade: int, pontos: Array) -> void:
	if cena_do_item == null or pontos.is_empty():
		return
	for i in range(quantidade):
		var novo_item = cena_do_item.instantiate()
		var ponto: Node2D = pontos[i % pontos.size()] as Node2D
		if ponto:
			novo_item.global_position = ponto.global_position + Vector2(randf_range(-42.0, 42.0), randf_range(-42.0, 42.0))
		add_child(novo_item)

func _gerar_fragmentos_skar(_pontos: Array) -> void:
	# Posiciona os 4 Fragmentos de Skar em regiões estratégicas e exploráveis
	var posicoes_fragmentos := {
		Global.Elemento.RAIO: Vector2(931, -421),      # Norte da Vila
		Global.Elemento.GELO: Vector2(2334, 673),      # Leste / Estrada
		Global.Elemento.AGUA: Vector2(633, 1701),      # Sul / Floresta
		Global.Elemento.FOGO: Vector2(4008, 1442),     # Extremo Leste / Fogo
	}
	for id_elem in posicoes_fragmentos.keys():
		if id_elem in Global.fragmentos_coletados:
			continue
		var frag = fragmento_cena.instantiate()
		frag.id_fragmento = int(id_elem)
		frag.global_position = posicoes_fragmentos[id_elem]
		add_child(frag)
