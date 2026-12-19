extends Node2D

enum Estilo { FOGUEIRA, POSTE_LUZ, FONTE, ALTAR_RUNICO, LAGO }
@export var estilo: Estilo = Estilo.FOGUEIRA
@export var cor_principal: Color = Color(1.0, 0.55, 0.18)
@export var escala_extra: float = 1.0

var _tempo: float = 0.0
var _tempo_faisca: float = 0.0

func _ready() -> void:
	_tempo = randf_range(0.0, TAU)
	z_index = -1 if estilo == Estilo.LAGO or estilo == Estilo.ALTAR_RUNICO else 1

func _process(delta: float) -> void:
	_tempo += delta
	if estilo == Estilo.FOGUEIRA:
		_tempo_faisca -= delta
		if _tempo_faisca <= 0.0:
			_tempo_faisca = randf_range(0.25, 0.5)
			EfeitosVisuais.criar_particula_rastro(
				get_tree(),
				global_position + Vector2(randf_range(-6, 6), -8 * escala_extra),
				Color(1.0, randf_range(0.55, 0.88), 0.2),
				3.5
			)
	queue_redraw()

func _draw() -> void:
	match estilo:
		Estilo.FOGUEIRA:
			var r_luz := (58.0 + sin(_tempo * 6.5) * 6.0) * escala_extra
			draw_circle(Vector2(0, -4), r_luz, Color(1.0, 0.56, 0.16, 0.14))
			draw_circle(Vector2(0, -4), r_luz * 0.55, Color(1.0, 0.72, 0.22, 0.18))
			# Pedras em volta
			for i in range(6):
				var ang := float(i) * TAU / 6.0
				draw_circle(Vector2(cos(ang) * 14, sin(ang) * 9 + 4) * escala_extra, 4.8 * escala_extra, Color(0.36, 0.34, 0.38))
			# Lenha
			draw_line(Vector2(-10, 4) * escala_extra, Vector2(10, -2) * escala_extra, Color(0.38, 0.22, 0.1), 4.5 * escala_extra)
			draw_line(Vector2(10, 4) * escala_extra, Vector2(-10, -2) * escala_extra, Color(0.32, 0.18, 0.08), 4.5 * escala_extra)
			# Chama animada
			var h := (16.0 + sin(_tempo * 12.0) * 3.5) * escala_extra
			var pts_ext := PackedVector2Array([
				Vector2(-9 * escala_extra, 2),
				Vector2(0, -h),
				Vector2(9 * escala_extra, 2)
			])
			draw_colored_polygon(pts_ext, cor_principal)
			var pts_int := PackedVector2Array([
				Vector2(-5 * escala_extra, 2),
				Vector2(0, -h * 0.65),
				Vector2(5 * escala_extra, 2)
			])
			draw_colored_polygon(pts_int, Color(1.0, 0.92, 0.42))

		Estilo.POSTE_LUZ:
			var pulso := 48.0 + sin(_tempo * 3.0) * 4.0
			draw_circle(Vector2(0, -26), pulso, Color(1.0, 0.85, 0.42, 0.12))
			draw_circle(Vector2(0, 6), 8.0, Color(0, 0, 0, 0.24))
			# Poste de ferro e madeira
			draw_rect(Rect2(-2.5, -28, 5, 34), Color(0.24, 0.22, 0.28))
			draw_rect(Rect2(-6, -32, 12, 5), Color(0.2, 0.18, 0.24))
			# Lanterna brilhante
			draw_rect(Rect2(-5, -27, 10, 10), Color(1.0, 0.86, 0.38))
			draw_rect(Rect2(-3, -25, 6, 6), Color(1.0, 0.98, 0.78))

		Estilo.FONTE:
			draw_circle(Vector2(0, 4), 46.0, Color(0, 0, 0, 0.22))
			# Borda de pedra
			draw_circle(Vector2(0, 0), 42.0, Color(0.56, 0.56, 0.60))
			draw_circle(Vector2(0, 0), 35.0, Color(0.18, 0.56, 0.86))
			# Ondas animadas
			var onda1 := 14.0 + fmod(_tempo * 14.0, 20.0)
			var alpha1 := 1.0 - (onda1 - 14.0) / 20.0
			draw_arc(Vector2(0, 0), onda1, 0.0, TAU, 24, Color(0.75, 0.94, 1.0, alpha1 * 0.7), 2.0)
			# Pedestal central
			draw_circle(Vector2(0, -2), 11.0, Color(0.68, 0.68, 0.74))
			draw_circle(Vector2(0, -6), 6.0, Color(0.45, 0.84, 1.0))
			draw_circle(Vector2(0, -9 + sin(_tempo * 8.0) * 2.0), 3.0, Color(0.92, 0.98, 1.0))

		Estilo.ALTAR_RUNICO:
			var r := 52.0 * escala_extra
			draw_circle(Vector2.ZERO, r, Color(cor_principal.r, cor_principal.g, cor_principal.b, 0.14))
			draw_arc(Vector2.ZERO, r, _tempo * 0.6, _tempo * 0.6 + TAU, 32, Color(cor_principal.r, cor_principal.g, cor_principal.b, 0.6), 2.5)
			draw_arc(Vector2.ZERO, r * 0.68, -_tempo * 0.8, -_tempo * 0.8 + TAU, 24, Color(cor_principal.r, cor_principal.g, cor_principal.b, 0.4), 1.5)
			# 4 pedras rúnicas cardeais
			for i in range(4):
				var ang := float(i) * PI * 0.5 + PI * 0.25
				var p := Vector2(cos(ang), sin(ang)) * r * 0.92
				draw_circle(p, 7.5, Color(0.32, 0.30, 0.36))
				draw_circle(p, 3.5, Color(cor_principal.r, cor_principal.g, cor_principal.b, 0.85))

		Estilo.LAGO:
			var rx := 68.0 * escala_extra
			var ry := 40.0 * escala_extra
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, ry / rx))
			draw_circle(Vector2.ZERO, rx + 5.0, Color(0.56, 0.50, 0.34, 0.65))
			draw_circle(Vector2.ZERO, rx, Color(0.14, 0.48, 0.78, 0.9))
			draw_circle(Vector2(-8, -4), rx * 0.78, Color(0.24, 0.66, 0.92, 0.85))
			var br := sin(_tempo * 2.4) * 3.0
			draw_arc(Vector2(14 + br, 6), 14.0, 0.2, 2.2, 12, Color(0.85, 0.96, 1.0, 0.6), 2.0)
			draw_arc(Vector2(-22 - br, -8), 10.0, 3.4, 5.2, 12, Color(0.85, 0.96, 1.0, 0.55), 2.0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
