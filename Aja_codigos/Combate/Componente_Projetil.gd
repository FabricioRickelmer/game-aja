extends Area2D

@export var velocidade: float = 420.0
@export var dano: int = 2
@export var knockback: float = 180.0
@export var tempo_vida: float = 2.6
@export var perfurante: bool = false

var direcao: Vector2 = Vector2.RIGHT
var e_do_inimigo: bool = true
var elemento: int = -1
var cor_efeito: Color = Color.WHITE
var _destruido: bool = false
var _tempo_rastro: float = 0.0

@onready var hitbox: HitboxComponent = get_node_or_null("Hitbox")
@onready var sprite: Sprite2D = get_node_or_null("Hitbox/Sprite")
@onready var som_arremesso: AudioStreamPlayer2D = get_node_or_null("SomArremesso")

func _ready() -> void:
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)

	# Configura camadas de colisão do corpo do projétil (cenário)
	collision_layer = 0
	collision_mask = 0
	set_collision_mask_value(1, true)

	# Sincroniza Hitbox interna (é ela quem aplica dano na Hurtbox — sem dano duplo!)
	if hitbox:
		hitbox.damage = dano
		hitbox.knockback = knockback
		hitbox.e_do_inimigo = e_do_inimigo
		hitbox.elemento = elemento
		hitbox.e_projetil = not perfurante
		hitbox.collision_layer = 0
		hitbox.collision_mask = 0
		if e_do_inimigo:
			hitbox.set_collision_layer_value(2, true)
		else:
			hitbox.set_collision_layer_value(3, true)

	if direcao != Vector2.ZERO:
		rotation = direcao.angle()

	if sprite and cor_efeito != Color.WHITE:
		sprite.modulate = cor_efeito

	if som_arremesso:
		som_arremesso.stop() # AudioFX toca sons procedurais nítidos

	# Timer de vida para nunca vazar memória
	var t := get_tree().create_timer(tempo_vida)
	t.timeout.connect(func():
		if is_instance_valid(self):
			queue_free()
	)

func configurar_visual(nova_texture: Texture2D, escala: Vector2 = Vector2.ONE, cor: Color = Color.WHITE) -> void:
	if sprite == null:
		sprite = get_node_or_null("Hitbox/Sprite")
	if sprite and nova_texture:
		sprite.texture = nova_texture
		sprite.scale = escala
		sprite.modulate = cor
	cor_efeito = cor

func _physics_process(delta: float) -> void:
	if _destruido:
		return
	if direcao != Vector2.ZERO:
		global_position += direcao.normalized() * velocidade * delta
	# Rastro sutil para projéteis elementais
	if elemento >= 0:
		_tempo_rastro -= delta
		if _tempo_rastro <= 0.0:
			_tempo_rastro = 0.045
			EfeitosVisuais.criar_particula_rastro(get_tree(), global_position, cor_efeito, 5.0)

func _on_body_entered(body: Node2D) -> void:
	if _destruido:
		return
	if body is StaticBody2D or body is TileMapLayer:
		EfeitosVisuais.criar_faiscas(get_tree(), global_position, cor_efeito, 5)
		destruir()

func destruir() -> void:
	if _destruido:
		return
	_destruido = true
	if elemento == Global.Elemento.FOGO and not e_do_inimigo:
		# Explosão de fogo em área!
		EfeitosVisuais.criar_anel_expansao(get_tree(), global_position, Color(1.0, 0.45, 0.15, 0.9), 46.0)
		EfeitosVisuais.criar_faiscas(get_tree(), global_position, Color(1.0, 0.72, 0.2), 14)
	queue_free()
