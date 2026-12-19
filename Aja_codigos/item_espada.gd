extends Area2D

var _tempo_bob: float = 0.0
var _y_base: float = 0.0
@onready var sprite: Sprite2D = get_node_or_null("Sprite2D")

func _ready() -> void:
	add_to_group("itens")
	if sprite:
		_y_base = sprite.position.y
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
	_tempo_bob += delta * 3.2
	if sprite:
		sprite.position.y = _y_base + sin(_tempo_bob) * 4.5

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("Aja"):
		if not Global.tem_espada:
			Global.tem_espada = true
			Global.notificar("Você obteve a Espada de Nix!", Color(0.55, 0.92, 1.0))
			EfeitosVisuais.criar_texto_flutuante(get_tree(), global_position, "Espada Obtida!", Color(0.65, 0.95, 1.0))
		else:
			Global.dano_espada_base += 3
			Global.notificar("Lâmina aprimorada! +3 Dano de Espada", Color(0.65, 0.95, 1.0))
			EfeitosVisuais.criar_texto_flutuante(get_tree(), global_position, "+3 Dano!", Color(0.65, 0.95, 1.0))
		Global.inventario_mudou.emit()
		AudioFX.tocar("fragmento", 0.04, 0.0)
		EfeitosVisuais.criar_faiscas(get_tree(), global_position, Color(0.55, 0.92, 1.0), 14)
		EfeitosVisuais.criar_anel_expansao(get_tree(), global_position, Color(0.55, 0.92, 1.0), 38.0)
		queue_free()
