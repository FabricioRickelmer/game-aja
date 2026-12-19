extends CharacterBody2D

@export var velocidade: float = 92.0
@export var velocidade_salto: float = 215.0
@export var range_agressividade: float = 340.0
@export var range_salto: float = 160.0
@export var dano_contato: int = 1

@onready var sprite: AnimatedSprite2D = get_node_or_null("AnimatedSprite2D")
@onready var health_comp: HealthComponent = get_node_or_null("Componente_Vida")
@onready var timer: Timer = get_node_or_null("Timer")
@onready var hitbox: HitboxComponent = get_node_or_null("Hitbox")

var player: Node2D = null
var _knockback_vel: Vector2 = Vector2.ZERO
var _dir_patrulha: Vector2 = Vector2.ZERO
var _tempo_patrulha: float = 0.0
var _em_salto: bool = false
var _dir_salto: Vector2 = Vector2.ZERO
var _tempo_salto: float = 0.0
var _escala_base: Vector2 = Vector2(0.5, 0.5)
var _tempo_bounce: float = 0.0
var _morto: bool = false

var _tempo_gelo: float = 0.0
var _tempo_fogo: float = 0.0
var _tick_fogo: float = 0.0
var _cor_variante: Color = Color.WHITE

var _cena_moeda: PackedScene = preload("res://moeda.tscn")
var _cena_pocao: PackedScene = preload("res://objeto_pocao.tscn")
var _cena_flecha: PackedScene = preload("res://flechas.tscn")

func _ready() -> void:
	add_to_group("inimigos")
	z_index = 1

	# Corrige hierarquia aninhada de Mundo.tscn mantendo a posição global!
	if get_parent() is CharacterBody2D and get_tree().current_scene:
		call_deferred("reparent", get_tree().current_scene, true)

	if sprite:
		_escala_base = sprite.scale
	_tempo_bounce = randf_range(0.0, TAU)
	call_deferred("_configurar_referencias")

func _configurar_referencias() -> void:
	if not is_inside_tree():
		return
	if get_tree().current_scene:
		player = get_tree().current_scene.find_child("Aja", true, false)

	if global_position.x >= 9200.0 and global_position.y <= -600.0:
		_cor_variante = Color(1.0, 0.50, 0.34, 1.0) # Slime de Fogo
	elif global_position.x >= 4600.0:
		_cor_variante = Color(0.58, 0.92, 1.0, 1.0) # Slime de Gelo
	if sprite:
		sprite.modulate = _cor_variante

	if health_comp:
		health_comp.e_player = false
		health_comp.vida_maxima = 8
		health_comp.vida_atual = health_comp.vida_maxima
		health_comp._atualizar_barra_se_range()
		if not health_comp.morreu.is_connected(_on_morreu):
			health_comp.morreu.connect(_on_morreu)
		if not health_comp.sofreu_dano.is_connected(_on_sofreu_dano):
			health_comp.sofreu_dano.connect(_on_sofreu_dano)

	if hitbox:
		hitbox.damage = dano_contato
		hitbox.e_do_inimigo = true
		hitbox.knockback = 240.0

	if timer:
		timer.wait_time = randf_range(1.6, 2.4)
		if not timer.timeout.is_connected(_on_timer_timeout):
			timer.timeout.connect(_on_timer_timeout)
		if timer.is_stopped():
			timer.start()

	_escolher_patrulha()

func _physics_process(delta: float) -> void:
	if _morto or not Global.jogo_iniciado or Global.em_dialogo:
		return

	_processar_status_elementais(delta)
	_tempo_bounce += delta * (10.0 if _em_salto else 4.8)

	var mult_vel := 0.4 if _tempo_gelo > 0.0 else 1.0
	var vel_desejada := Vector2.ZERO

	if _em_salto:
		_tempo_salto -= delta
		vel_desejada = _dir_salto * velocidade_salto * mult_vel
		if _tempo_salto <= 0.0:
			_em_salto = false
	else:
		if player == null and get_tree().current_scene:
			player = get_tree().current_scene.find_child("Aja", true, false)
		if player:
			var dist := global_position.distance_to(player.global_position)
			if dist < range_agressividade:
				var dir := global_position.direction_to(player.global_position)
				vel_desejada = dir * velocidade * mult_vel
				atualizar_animacao_direcional(dir)
			else:
				_tempo_patrulha -= delta
				if _tempo_patrulha <= 0.0:
					_escolher_patrulha()
				vel_desejada = _dir_patrulha * velocidade * 0.45 * mult_vel
				if _dir_patrulha != Vector2.ZERO:
					atualizar_animacao_direcional(_dir_patrulha)

	# Efeito elástico fofo estilo Zelda
	if sprite:
		var sx := 1.0 + sin(_tempo_bounce) * (0.16 if _em_salto else 0.08)
		var sy := 1.0 - sin(_tempo_bounce) * (0.16 if _em_salto else 0.08)
		sprite.scale = Vector2(_escala_base.x * sx, _escala_base.y * sy)

	velocity = vel_desejada + _knockback_vel
	_knockback_vel = _knockback_vel.move_toward(Vector2.ZERO, 760.0 * delta)
	move_and_slide()

func _escolher_patrulha() -> void:
	if randf() < 0.4:
		_dir_patrulha = Vector2.ZERO
	else:
		_dir_patrulha = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).normalized()
	_tempo_patrulha = randf_range(1.2, 2.8)

func _processar_status_elementais(delta: float) -> void:
	if _tempo_gelo > 0.0:
		_tempo_gelo -= delta
		if sprite:
			sprite.modulate = Color(0.45, 0.9, 1.3, 1.0)
	elif _tempo_fogo > 0.0:
		_tempo_fogo -= delta
		_tick_fogo -= delta
		if sprite:
			sprite.modulate = Color(1.3, 0.55, 0.25, 1.0)
		if _tick_fogo <= 0.0:
			_tick_fogo = 0.6
			if health_comp:
				health_comp.receber_dano(1)
			EfeitosVisuais.criar_numero_dano(get_tree(), global_position + Vector2(0, -10), 1, Color(1.0, 0.5, 0.15))
	elif sprite:
		sprite.modulate = _cor_variante

func atualizar_animacao_direcional(dir: Vector2) -> void:
	if sprite == null:
		return
	if sprite.sprite_frames and sprite.sprite_frames.has_animation("movimentacao"):
		sprite.animation = "movimentacao"
		sprite.stop()
		if absf(dir.x) > absf(dir.y):
			sprite.frame = 3 if dir.x > 0.0 else 1
		else:
			sprite.frame = 0 if dir.y > 0.0 else 2

func _on_timer_timeout() -> void:
	if _morto or not Global.jogo_iniciado or Global.em_dialogo or player == null or _em_salto:
		return
	var dist := global_position.distance_to(player.global_position)
	if dist <= range_salto:
		# Investida (pulo do Slime!)
		_dir_salto = global_position.direction_to(player.global_position)
		_em_salto = true
		_tempo_salto = 0.34
		EfeitosVisuais.criar_faiscas(get_tree(), global_position + Vector2(40, 48), Color(0.45, 0.95, 0.45, 0.8), 5)

func receber_knockback(impulso: Vector2) -> void:
	_knockback_vel = impulso

func aplicar_efeito_elemental(elem: int) -> void:
	match elem:
		Global.Elemento.GELO:
			_tempo_gelo = 2.6
			EfeitosVisuais.criar_texto_flutuante(get_tree(), global_position, "Lento!", Color(0.55, 0.92, 1.0))
		Global.Elemento.FOGO:
			_tempo_fogo = 2.8
			_tick_fogo = 0.55
			EfeitosVisuais.criar_texto_flutuante(get_tree(), global_position, "Queimando!", Color(1.0, 0.58, 0.2))

func _on_sofreu_dano(_qtd: int, _origem: Vector2) -> void:
	if sprite:
		EfeitosVisuais.flash_branco(sprite, 0.11)

func _on_morreu() -> void:
	if _morto:
		return
	_morto = true
	Global.registrar_inimigo_derrotado()
	AudioFX.tocar("inimigo_morreu", 0.14, -3.0)
	var pos_morte := global_position + Vector2(40, 40)
	EfeitosVisuais.criar_faiscas(get_tree(), pos_morte, Color(0.35, 0.95, 0.42), 12)
	EfeitosVisuais.criar_anel_expansao(get_tree(), pos_morte, Color(0.45, 1.0, 0.5, 0.75), 28.0)
	_dropar_loot(pos_morte)
	queue_free()

func _dropar_loot(pos: Vector2) -> void:
	var cena_atual := get_tree().current_scene
	if cena_atual == null:
		return
	var rolagem := randf()
	var item: Node2D = null
	if rolagem < 0.52 and _cena_moeda:
		item = _cena_moeda.instantiate()
	elif rolagem < 0.76 and _cena_flecha:
		item = _cena_flecha.instantiate()
	elif rolagem < 0.90 and _cena_pocao:
		item = _cena_pocao.instantiate()
	if item:
		item.global_position = pos
		cena_atual.call_deferred("add_child", item)
