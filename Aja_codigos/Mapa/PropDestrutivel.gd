extends StaticBody2D

# Objeto destrutível estilo Zelda (arbusto, caixote ou vaso)
enum Tipo { ARBUSTO, CAIXOTE, VASO }
@export var tipo: Tipo = Tipo.ARBUSTO

var _destruido: bool = false
var _tempo_sway: float = 0.0
var _cor_particula: Color = Color(0.28, 0.72, 0.25)

var _cena_moeda: PackedScene = preload("res://moeda.tscn")
var _cena_flecha: PackedScene = preload("res://flechas.tscn")
var _cena_pocao: PackedScene = preload("res://objeto_pocao.tscn")

func _ready() -> void:
	z_index = 1
	collision_layer = 1
	collision_mask = 0
	_tempo_sway = randf_range(0.0, TAU)

	match tipo:
		Tipo.ARBUSTO:
			_cor_particula = Color(0.28, 0.78, 0.30)
		Tipo.CAIXOTE:
			_cor_particula = Color(0.72, 0.48, 0.24)
		Tipo.VASO:
			_cor_particula = Color(0.76, 0.56, 0.38)

	# Colisão física pequena na base
	var col := CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = 10.0 if tipo != Tipo.CAIXOTE else 12.0
	col.shape = sh
	col.position = Vector2(0, 4)
	add_child(col)

	# Hurtbox para espada/flecha/magia de Aja (Layer 16, Mask 4)
	var area := Area2D.new()
	area.collision_layer = 16
	area.collision_mask = 4
	area.area_entered.connect(_on_area_entered)
	var acol := CollisionShape2D.new()
	var ash := CircleShape2D.new()
	ash.radius = 16.0
	acol.shape = ash
	area.add_child(acol)
	add_child(area)

func _process(delta: float) -> void:
	if tipo == Tipo.ARBUSTO:
		_tempo_sway += delta * 2.2
		queue_redraw()

func _draw() -> void:
	# Sombra no chão
	draw_circle(Vector2(0, 9), 13.0, Color(0, 0, 0, 0.22))
	match tipo:
		Tipo.ARBUSTO:
			var sway := sin(_tempo_sway) * 1.1
			draw_circle(Vector2(-7 + sway, 1), 9.0, Color(0.14, 0.42, 0.16))
			draw_circle(Vector2(7 + sway, 1), 9.0, Color(0.16, 0.48, 0.18))
			draw_circle(Vector2(sway, -4), 10.5, Color(0.22, 0.62, 0.22))
			draw_circle(Vector2(-3 + sway, -6), 4.5, Color(0.38, 0.80, 0.32))
			# Pequenas frutinhas vermelhas
			draw_circle(Vector2(5 + sway, -3), 1.8, Color(0.95, 0.28, 0.28))
			draw_circle(Vector2(-5 + sway, -1), 1.6, Color(0.95, 0.78, 0.25))
		Tipo.CAIXOTE:
			var r := Rect2(-12, -11, 24, 22)
			draw_rect(r, Color(0.56, 0.35, 0.16))
			draw_rect(r.grow(-2), Color(0.72, 0.48, 0.24))
			draw_line(Vector2(-10, -9), Vector2(10, 9), Color(0.42, 0.25, 0.11), 2.5)
			draw_line(Vector2(10, -9), Vector2(-10, 9), Color(0.42, 0.25, 0.11), 2.5)
			draw_rect(r, Color(0.22, 0.12, 0.05), false, 2.0)
		Tipo.VASO:
			draw_circle(Vector2(0, 1), 10.0, Color(0.58, 0.34, 0.20))
			draw_circle(Vector2(0, 0), 8.2, Color(0.76, 0.46, 0.28))
			draw_rect(Rect2(-6, -11, 12, 5), Color(0.62, 0.36, 0.22))
			draw_rect(Rect2(-7, -13, 14, 3), Color(0.82, 0.54, 0.32))
			draw_circle(Vector2(-3, -2), 2.5, Color(0.92, 0.68, 0.46))

func _on_area_entered(area: Area2D) -> void:
	if _destruido:
		return
	if area is HitboxComponent and not (area as HitboxComponent).e_do_inimigo:
		_quebrar()

func _quebrar() -> void:
	_destruido = true
	AudioFX.tocar("acerto", 0.18, -5.0)
	EfeitosVisuais.criar_faiscas(get_tree(), global_position, _cor_particula, 10)
	_dropar_surpresa()
	queue_free()

func _dropar_surpresa() -> void:
	var cena := get_tree().current_scene
	if cena == null:
		return
	var r := randf()
	var item = null
	if r < 0.28 and _cena_moeda:
		item = _cena_moeda.instantiate()
	elif r < 0.42 and _cena_flecha:
		item = _cena_flecha.instantiate()
	elif r < 0.50 and _cena_pocao:
		item = _cena_pocao.instantiate()
	if item:
		item.global_position = global_position
		cena.call_deferred("add_child", item)
