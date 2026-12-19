extends Area2D

@export var quantidade: int = 5
var _tempo_bob: float = 0.0
var _y_base: float = 0.0
@onready var sprite: Sprite2D = get_node_or_null("Sprite2D")

func _ready() -> void:
	add_to_group("itens")
	_tempo_bob = randf_range(0.0, TAU)
	if sprite:
		_y_base = sprite.position.y
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
	_tempo_bob += delta * 3.8
	if sprite:
		sprite.position.y = _y_base + sin(_tempo_bob) * 3.5

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("Aja"):
		Global.adicionar_flecha(quantidade)
		AudioFX.tocar("item", 0.08, -2.0)
		EfeitosVisuais.criar_faiscas(get_tree(), global_position, Color(0.95, 0.85, 0.45), 7)
		EfeitosVisuais.criar_texto_flutuante(get_tree(), global_position, "+%d Flechas" % quantidade, Color(1.0, 0.92, 0.52))
		queue_free()
