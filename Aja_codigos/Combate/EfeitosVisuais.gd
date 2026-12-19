extends RefCounted
class_name EfeitosVisuais

static var _hitstop_ativo: bool = false

static func hitstop(tree: SceneTree, duracao: float = 0.03) -> void:
	if tree == null or _hitstop_ativo or duracao <= 0.0:
		return
	_hitstop_ativo = true
	var escala_antiga := Engine.time_scale
	Engine.time_scale = 0.15
	tree.create_timer(duracao, true, false, true).timeout.connect(func():
		Engine.time_scale = escala_antiga
		_hitstop_ativo = false
	)

static func shake_camera(tree: SceneTree, intensidade: float = 6.0, duracao: float = 0.16) -> void:
	if tree == null or tree.current_scene == null:
		return
	var player = tree.current_scene.find_child("Aja", true, false)
	if player and player.has_method("aplicar_shake"):
		player.aplicar_shake(intensidade, duracao)

static func criar_numero_dano(tree: SceneTree, pos: Vector2, valor: int, cor: Color = Color.WHITE) -> void:
	if tree == null or tree.current_scene == null:
		return
	var lbl := Label.new()
	lbl.text = str(valor)
	lbl.z_index = 120
	lbl.global_position = pos + Vector2(randf_range(-10.0, 10.0), -6.0)
	lbl.add_theme_font_size_override("font_size", 14 if valor < 5 else 18)
	lbl.add_theme_color_override("font_color", cor)
	lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.08, 0.95))
	lbl.add_theme_constant_override("outline_size", 3)
	lbl.scale = Vector2(1.3, 1.3)
	tree.current_scene.add_child(lbl)

	var tw := lbl.create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "global_position:y", lbl.global_position.y - 28.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.55).set_delay(0.18)
	tw.chain().tween_callback(lbl.queue_free)

static func criar_texto_flutuante(tree: SceneTree, pos: Vector2, texto: String, cor: Color = Color(1.0, 0.95, 0.6)) -> void:
	if tree == null or tree.current_scene == null:
		return
	var lbl := Label.new()
	lbl.text = texto
	lbl.z_index = 125
	lbl.global_position = pos + Vector2(-36.0, -24.0)
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", cor)
	lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.08, 0.95))
	lbl.add_theme_constant_override("outline_size", 3)
	tree.current_scene.add_child(lbl)

	var tw := lbl.create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "global_position:y", lbl.global_position.y - 34.0, 0.95).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.95).set_delay(0.35)
	tw.chain().tween_callback(lbl.queue_free)

static func criar_faiscas(tree: SceneTree, pos: Vector2, cor: Color, quantidade: int = 8) -> void:
	if tree == null or tree.current_scene == null:
		return
	for i in range(quantidade):
		var p := ColorRect.new()
		var tam := randf_range(3.0, 6.0)
		p.size = Vector2(tam, tam)
		p.position = pos - p.size * 0.5
		p.color = cor
		p.z_index = 110
		tree.current_scene.add_child(p)

		var ang := randf_range(0.0, TAU)
		var dist := randf_range(16.0, 48.0)
		var destino := p.position + Vector2(cos(ang), sin(ang)) * dist
		var tw := p.create_tween()
		tw.set_parallel(true)
		tw.tween_property(p, "position", destino, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(p, "modulate:a", 0.0, 0.28)
		tw.tween_property(p, "scale", Vector2(0.2, 0.2), 0.28)
		tw.chain().tween_callback(p.queue_free)

static func criar_particula_rastro(tree: SceneTree, pos: Vector2, cor: Color, tamanho: float = 6.0) -> void:
	if tree == null or tree.current_scene == null:
		return
	var p := ColorRect.new()
	p.size = Vector2(tamanho, tamanho)
	p.position = pos - p.size * 0.5 + Vector2(randf_range(-3, 3), randf_range(-3, 3))
	p.color = Color(cor.r, cor.g, cor.b, 0.78)
	p.z_index = 95
	tree.current_scene.add_child(p)

	var tw := p.create_tween()
	tw.set_parallel(true)
	tw.tween_property(p, "modulate:a", 0.0, 0.25)
	tw.tween_property(p, "scale", Vector2(0.15, 0.15), 0.25)
	tw.chain().tween_callback(p.queue_free)

static func criar_anel_expansao(tree: SceneTree, pos: Vector2, cor: Color, raio_final: float = 40.0) -> void:
	if tree == null or tree.current_scene == null:
		return
	var anel := Node2D.new()
	anel.global_position = pos
	anel.z_index = 100
	var script_anel := GDScript.new()
	script_anel.source_code = """extends Node2D
var raio: float = 6.0
var cor: Color = Color.WHITE
var espessura: float = 3.5
func _draw() -> void:
	draw_arc(Vector2.ZERO, raio, 0.0, TAU, 28, cor, espessura)
func _process(_d: float) -> void:
	queue_redraw()
"""
	script_anel.reload()
	anel.set_script(script_anel)
	anel.set("cor", cor)
	tree.current_scene.add_child(anel)

	var tw := anel.create_tween()
	tw.set_parallel(true)
	tw.tween_property(anel, "raio", raio_final, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(anel, "espessura", 0.5, 0.28)
	tw.tween_property(anel, "modulate:a", 0.0, 0.28)
	tw.chain().tween_callback(anel.queue_free)

static func flash_branco(sprite: CanvasItem, duracao: float = 0.12) -> void:
	if sprite == null or not is_instance_valid(sprite):
		return
	var orig := sprite.modulate
	sprite.modulate = Color(3.0, 3.0, 3.0, 1.0)
	var tw := sprite.create_tween()
	tw.tween_property(sprite, "modulate", orig, duracao)
