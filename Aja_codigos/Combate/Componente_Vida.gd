extends Control
class_name HealthComponent

signal vida_mudou(vida_atual)
signal sofreu_dano(quantidade, origem_pos)
signal curado(quantidade)
signal morreu

@export var vida_maxima: int = 20
@export var tempo_invencibilidade: float = 0.0
@export var e_player: bool = false

@onready var vida_atual: int = vida_maxima
@onready var som_dano = get_node_or_null("SomDano")

var invencivel: bool = false
var _morto: bool = false
var _tempo_barra_visivel: float = 0.0

func _ready() -> void:
	vida_atual = vida_maxima
	_atualizar_barra_se_range()
	if not e_player and self is ProgressBar:
		# Estilo minimalista e nítido para barras de vida dos inimigos
		_estilizar_barra_inimigo()
		visible = false

func _process(delta: float) -> void:
	if not e_player and self is ProgressBar and visible:
		_tempo_barra_visivel -= delta
		if _tempo_barra_visivel <= 0.0 and vida_atual < vida_maxima:
			visible = false

func _estilizar_barra_inimigo() -> void:
	var bar := self as ProgressBar
	if bar == null:
		return
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(40, 6)
	bar.size = Vector2(44, 7)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.08, 0.06, 0.1, 0.85)
	bg.border_color = Color(0.0, 0.0, 0.0, 0.9)
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(2)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.92, 0.22, 0.24, 1.0)
	fill.set_corner_radius_all(1)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)

func _atualizar_barra_se_range() -> void:
	if self is Range:
		var r := self as Range
		r.max_value = vida_maxima
		r.value = vida_atual

func receber_dano(quantidade: int, origem_pos: Vector2 = Vector2.INF) -> bool:
	if _morto or invencivel or quantidade <= 0:
		return false

	# Escudo de Nix reduz dano em 1 (mínimo 1)
	var dano_final := quantidade
	if e_player and Global.tem_escudo and dano_final > 1:
		dano_final -= 1

	vida_atual = clampi(vida_atual - dano_final, 0, vida_maxima)
	_atualizar_barra_se_range()

	if not e_player and self is ProgressBar and vida_atual > 0:
		visible = true
		_tempo_barra_visivel = 4.0

	vida_mudou.emit(vida_atual)
	sofreu_dano.emit(dano_final, origem_pos)

	if som_dano != null and som_dano is AudioStreamPlayer2D:
		som_dano.play()

	if tempo_invencibilidade > 0.0 and vida_atual > 0:
		ativar_invencibilidade(tempo_invencibilidade)

	if vida_atual <= 0:
		_morto = true
		morreu.emit()
	return true

func ativar_invencibilidade(duracao: float) -> void:
	invencivel = true
	var t := get_tree().create_timer(duracao)
	t.timeout.connect(func(): invencivel = false)

func curar(quantidade: int) -> bool:
	if _morto or quantidade <= 0 or vida_atual >= vida_maxima:
		return false
	var antes := vida_atual
	vida_atual = clampi(vida_atual + quantidade, 0, vida_maxima)
	_atualizar_barra_se_range()
	vida_mudou.emit(vida_atual)
	curado.emit(vida_atual - antes)
	return true

func restaurar_completo() -> void:
	_morto = false
	invencivel = false
	vida_atual = vida_maxima
	_atualizar_barra_se_range()
	vida_mudou.emit(vida_atual)
