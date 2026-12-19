extends StaticBody2D

@export var titulo: String = "Placa"
@export var mensagens: Array[String] = ["Bem-vindo ao Reino de Nix!"]
@export var com_neve: bool = false

var _indicador: Label
var _player: Node2D = null

func _ready() -> void:
	add_to_group("npcs")
	z_index = 1
	collision_layer = 1
	collision_mask = 0

	var col := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(18, 12)
	col.shape = sh
	col.position = Vector2(0, 6)
	add_child(col)

	_indicador = Label.new()
	_indicador.text = "[F] Ler"
	_indicador.position = Vector2(-22, -40)
	_indicador.z_index = 85
	_indicador.visible = false
	_indicador.add_theme_font_size_override("font_size", 10)
	_indicador.add_theme_color_override("font_color", Color(1.0, 0.95, 0.65))
	_indicador.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.08))
	_indicador.add_theme_constant_override("outline_size", 3)
	add_child(_indicador)

func _process(_delta: float) -> void:
	if _player == null and get_tree().current_scene:
		_player = get_tree().current_scene.find_child("Aja", true, false)
	if _player and Global.jogo_iniciado and not Global.em_dialogo:
		_indicador.visible = global_position.distance_to(_player.global_position) < 82.0
	else:
		_indicador.visible = false

func _draw() -> void:
	draw_circle(Vector2(0, 10), 10.0, Color(0, 0, 0, 0.24))
	# Poste
	draw_rect(Rect2(-3, -6, 6, 18), Color(0.36, 0.22, 0.10))
	# Tabuleta
	draw_rect(Rect2(-15, -20, 30, 16), Color(0.24, 0.14, 0.06))
	draw_rect(Rect2(-13, -18, 26, 12), Color(0.62, 0.42, 0.22))
	draw_line(Vector2(-9, -14), Vector2(8, -14), Color(0.32, 0.20, 0.09), 1.5)
	draw_line(Vector2(-9, -10), Vector2(5, -10), Color(0.32, 0.20, 0.09), 1.5)
	if com_neve:
		draw_rect(Rect2(-14, -21, 28, 4), Color(0.92, 0.96, 1.0))

func interagir(_p: Node2D) -> void:
	_indicador.visible = false
	Global.em_dialogo = true
	AudioFX.tocar("dialogo_blip", 0.06, -4.0)
	Global.dialogo_iniciado.emit(titulo, mensagens.duplicate())
