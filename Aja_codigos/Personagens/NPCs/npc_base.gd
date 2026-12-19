extends CharacterBody2D

@export var velocidade: float = 36.0
@export var nome_npc: String = "Aldeão"
@export var falas: Array[String] = [
	"O reino de Nix precisa de você, Aja!"
]

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
@onready var timer: Timer = $TimerAcao

var direcao_atual: Vector2 = Vector2.ZERO
var em_movimento: bool = false
var _player: Node2D = null
var _indicador: Label = null
var _conversando: bool = false

func _ready() -> void:
	add_to_group("npcs")
	z_index = 1
	_criar_indicador_fala()
	escolher_nova_acao()
	Global.dialogo_finalizado.connect(_on_dialogo_finalizado)

func _criar_indicador_fala() -> void:
	_indicador = Label.new()
	_indicador.text = "[F] Falar"
	_indicador.position = Vector2(-28, -32)
	_indicador.z_index = 80
	_indicador.visible = false
	_indicador.add_theme_font_size_override("font_size", 10)
	_indicador.add_theme_color_override("font_color", Color(1.0, 0.95, 0.65))
	_indicador.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.08))
	_indicador.add_theme_constant_override("outline_size", 3)
	add_child(_indicador)

func _physics_process(_delta: float) -> void:
	if _player == null and get_tree().current_scene:
		_player = get_tree().current_scene.find_child("Aja", true, false)

	var perto := false
	if _player and Global.jogo_iniciado:
		var dist := global_position.distance_to(_player.global_position)
		perto = dist < 88.0 and not Global.em_dialogo
		if _indicador:
			_indicador.visible = perto
		if dist < 88.0:
			olhar_para(_player.global_position)

	if perto or _conversando or Global.em_dialogo:
		velocity = Vector2.ZERO
		if anim:
			anim.stop()
			anim.frame = 0
		return

	if em_movimento:
		velocity = direcao_atual * velocidade
		move_and_slide()
		atualizar_animacao()
	else:
		velocity = Vector2.ZERO
		if anim:
			anim.stop()
			anim.frame = 0

func olhar_para(alvo_pos: Vector2) -> void:
	var dir := global_position.direction_to(alvo_pos)
	if anim == null:
		return
	if absf(dir.x) > absf(dir.y):
		anim.animation = "andar_direita" if dir.x > 0.0 else "andar_esquerda"
	else:
		anim.animation = "andar_baixo" if dir.y > 0.0 else "andar_cima"
	anim.frame = 0

func interagir(_player_node: Node2D) -> void:
	_conversando = true
	if _indicador:
		_indicador.visible = false
	var falas_finais: Array = _preparar_falas()
	Global.em_dialogo = true
	AudioFX.tocar("dialogo_blip", 0.06, -4.0)
	Global.dialogo_iniciado.emit(nome_npc, falas_finais)

func _preparar_falas() -> Array:
	return falas.duplicate()

func _on_dialogo_finalizado() -> void:
	_conversando = false

func escolher_nova_acao() -> void:
	em_movimento = randi() % 2 == 0
	if em_movimento:
		direcao_atual = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).normalized()
	if timer:
		timer.start(randf_range(1.4, 3.4))

func atualizar_animacao() -> void:
	if anim == null:
		return
	if absf(direcao_atual.x) > absf(direcao_atual.y):
		anim.play("andar_direita" if direcao_atual.x > 0.0 else "andar_esquerda")
	else:
		anim.play("andar_baixo" if direcao_atual.y > 0.0 else "andar_cima")

func _on_timer_acao_timeout() -> void:
	escolher_nova_acao()
