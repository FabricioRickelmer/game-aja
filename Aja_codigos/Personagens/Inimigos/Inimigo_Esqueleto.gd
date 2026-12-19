extends CharacterBody2D

@export var cena_projetil: PackedScene = preload("res://Testes/Projetil.tscn")
@export var textura_projetil: Texture2D = preload("res://Combate/Projetil.png")
@export var velocidade: float = 82.0
@export var range_agressividade: float = 420.0
@export var range_ataque: float = 240.0
@export var range_recuo: float = 115.0
@export var dano_projetil: int = 2
@export var dano_contato: int = 1

@onready var sprite: AnimatedSprite2D = get_node_or_null("AnimatedSprite2D")
@onready var health_comp: HealthComponent = get_node_or_null("Componente_Vida")
@onready var timer: Timer = get_node_or_null("Timer")
@onready var hitbox: HitboxComponent = get_node_or_null("Hitbox")

var player: Node2D = null
var _knockback_vel: Vector2 = Vector2.ZERO
var _dir_patrulha: Vector2 = Vector2.ZERO
var _tempo_patrulha: float = 0.0
var _preparando_tiro: bool = false
var _morto: bool = false

# Efeitos elementais
var _tempo_gelo: float = 0.0
var _tempo_fogo: float = 0.0
var _tick_fogo: float = 0.0
var _cor_variante: Color = Color.WHITE
var _elemento_variante: int = -1
var _nome_variante: String = "Floresta"

var _cena_moeda: PackedScene = preload("res://moeda.tscn")
var _cena_flecha: PackedScene = preload("res://flechas.tscn")
var _cena_pocao: PackedScene = preload("res://objeto_pocao.tscn")

func _ready() -> void:
	add_to_group("inimigos")
	z_index = 1

	# Corrige hierarquia aninhada de Mundo.tscn sem perder posição no mapa!
	if get_parent() is CharacterBody2D and get_tree().current_scene:
		call_deferred("reparent", get_tree().current_scene, true)

	call_deferred("_configurar_referencias")

func _configurar_referencias() -> void:
	if not is_inside_tree():
		return
	if get_tree().current_scene:
		player = get_tree().current_scene.find_child("Aja", true, false)

	_definir_variante_por_regiao()

	if health_comp:
		health_comp.e_player = false
		health_comp.vida_maxima = 12 if _elemento_variante == -1 else 16
		health_comp.vida_atual = health_comp.vida_maxima
		health_comp._atualizar_barra_se_range()
		if not health_comp.morreu.is_connected(_on_morreu):
			health_comp.morreu.connect(_on_morreu)
		if not health_comp.sofreu_dano.is_connected(_on_sofreu_dano):
			health_comp.sofreu_dano.connect(_on_sofreu_dano)

	if hitbox:
		hitbox.damage = dano_contato
		hitbox.e_do_inimigo = true
		hitbox.knockback = 210.0

	if timer:
		timer.wait_time = randf_range(1.75, 2.35)
		if not timer.timeout.is_connected(_on_timer_timeout):
			timer.timeout.connect(_on_timer_timeout)
		if timer.is_stopped():
			timer.start()

	_escolher_patrulha()

func _definir_variante_por_regiao() -> void:
	if global_position.x >= 9200.0 and global_position.y <= -600.0:
		_nome_variante = "Fogo"
		_elemento_variante = Global.Elemento.FOGO
		_cor_variante = Color(1.0, 0.62, 0.44, 1.0)
	elif global_position.x >= 4600.0:
		_nome_variante = "Gelo"
		_elemento_variante = Global.Elemento.GELO
		_cor_variante = Color(0.66, 0.90, 1.0, 1.0)
	elif global_position.y >= 1350.0:
		_nome_variante = "Água"
		_elemento_variante = Global.Elemento.AGUA
		_cor_variante = Color(0.62, 0.78, 1.0, 1.0)
	else:
		_nome_variante = "Floresta"
		_elemento_variante = -1
		_cor_variante = Color.WHITE
	if sprite:
		sprite.modulate = _cor_variante

func _physics_process(delta: float) -> void:
	if _morto or not Global.jogo_iniciado or Global.em_dialogo:
		return

	_processar_status_elementais(delta)

	var mult_vel := 0.42 if _tempo_gelo > 0.0 else 1.0
	var vel_desejada := Vector2.ZERO

	if player == null and get_tree().current_scene:
		player = get_tree().current_scene.find_child("Aja", true, false)

	if player and not _preparando_tiro:
		var dist := global_position.distance_to(player.global_position)
		if dist < range_agressividade:
			var dir := global_position.direction_to(player.global_position)
			if dist > range_ataque:
				vel_desejada = dir * velocidade * mult_vel
			elif dist < range_recuo:
				vel_desejada = -dir * velocidade * 0.75 * mult_vel
			if sprite:
				atualizar_animacao_direcional(dir)
		else:
			_tempo_patrulha -= delta
			if _tempo_patrulha <= 0.0:
				_escolher_patrulha()
			vel_desejada = _dir_patrulha * velocidade * 0.45 * mult_vel
			if sprite and _dir_patrulha != Vector2.ZERO:
				atualizar_animacao_direcional(_dir_patrulha)

	velocity = vel_desejada + _knockback_vel
	_knockback_vel = _knockback_vel.move_toward(Vector2.ZERO, 820.0 * delta)
	move_and_slide()

func _escolher_patrulha() -> void:
	if randf() < 0.45:
		_dir_patrulha = Vector2.ZERO
	else:
		_dir_patrulha = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).normalized()
	_tempo_patrulha = randf_range(1.4, 3.0)

func _processar_status_elementais(delta: float) -> void:
	if _tempo_gelo > 0.0:
		_tempo_gelo -= delta
		if sprite:
			sprite.modulate = Color(0.45, 0.85, 1.25, 1.0)
	elif _tempo_fogo > 0.0:
		_tempo_fogo -= delta
		_tick_fogo -= delta
		if sprite:
			sprite.modulate = Color(1.3, 0.55, 0.25, 1.0)
		if _tick_fogo <= 0.0:
			_tick_fogo = 0.6
			if health_comp:
				health_comp.receber_dano(1)
			EfeitosVisuais.criar_numero_dano(get_tree(), global_position + Vector2(0, -14), 1, Color(1.0, 0.5, 0.15))
			EfeitosVisuais.criar_faiscas(get_tree(), global_position + Vector2(0, 16), Color(1.0, 0.5, 0.15), 4)
	elif sprite and not _preparando_tiro:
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
	if _morto or not Global.jogo_iniciado or Global.em_dialogo or player == null or _preparando_tiro:
		return
	var dist := global_position.distance_to(player.global_position)
	if dist <= range_ataque + 35.0:
		_telegraph_e_atirar()

func _telegraph_e_atirar() -> void:
	_preparando_tiro = true
	if sprite:
		var cor_brilho := Color(1.8, 0.9, 0.9)
		if _elemento_variante >= 0:
			cor_brilho = Global.ELEMENTOS_INFO[_elemento_variante]["cor_clara"] * 1.4
		sprite.modulate = cor_brilho
	await get_tree().create_timer(0.32).timeout
	if _morto or not is_instance_valid(self):
		return
	if sprite:
		sprite.modulate = _cor_variante
	_preparando_tiro = false
	if player and not Global.em_dialogo:
		atirar()

func atirar() -> void:
	if cena_projetil == null or player == null:
		return
	var origem := global_position + Vector2(28, 28)
	var alvo := player.global_position + Vector2(0, 24)
	var proj = cena_projetil.instantiate()
	proj.e_do_inimigo = true
	proj.global_position = origem
	proj.direcao = (alvo - origem).normalized()
	proj.velocidade = 260.0 if _elemento_variante == -1 else 300.0
	proj.dano = dano_projetil
	proj.knockback = 180.0
	proj.elemento = _elemento_variante
	var cor_p := Color(1.0, 0.45, 0.45)
	if _elemento_variante >= 0:
		cor_p = Global.ELEMENTOS_INFO[_elemento_variante]["cor_clara"]
	proj.cor_efeito = cor_p
	get_tree().current_scene.add_child(proj)
	if proj.has_method("configurar_visual"):
		proj.configurar_visual(textura_projetil, Vector2(1.15, 1.15), cor_p)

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
	AudioFX.tocar("inimigo_morreu", 0.1, -2.0)
	var pos_morte := global_position + Vector2(28, 28)
	EfeitosVisuais.criar_faiscas(get_tree(), pos_morte, _cor_variante.lightened(0.2), 14)
	EfeitosVisuais.criar_anel_expansao(get_tree(), pos_morte, Color(1.0, 0.92, 0.72, 0.75), 34.0)
	_dropar_loot(pos_morte)
	queue_free()

func _dropar_loot(pos: Vector2) -> void:
	var cena_atual := get_tree().current_scene
	if cena_atual == null:
		return
	var rolagem := randf()
	var item: Node2D = null
	if rolagem < 0.45 and _cena_moeda:
		item = _cena_moeda.instantiate()
	elif rolagem < 0.75 and _cena_flecha:
		item = _cena_flecha.instantiate()
	elif rolagem < 0.92 and _cena_pocao:
		item = _cena_pocao.instantiate()
	if item:
		item.global_position = pos
		cena_atual.call_deferred("add_child", item)
