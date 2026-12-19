extends Area2D

@export var valor: int = 1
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
	# Animação de "pulo" ao aparecer
	scale = Vector2(0.2, 0.2)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _process(delta: float) -> void:
	_tempo_bob += delta * 4.6
	if sprite:
		sprite.position.y = _y_base + sin(_tempo_bob) * 3.0

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("Aja"):
		Global.adicionar_moedas(valor)
		AudioFX.tocar("moeda", 0.08, -2.0)
		EfeitosVisuais.criar_faiscas(get_tree(), global_position, Color(1.0, 0.88, 0.25), 7)
		EfeitosVisuais.criar_texto_flutuante(get_tree(), global_position, "+%d Moeda" % valor if valor == 1 else "+%d Moedas" % valor, Color(1.0, 0.9, 0.3))
		queue_free()
