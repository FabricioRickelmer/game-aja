extends Area2D

@export var id_fragmento: int = 0 # 0=Fogo, 1=Gelo, 2=Raio, 3=Água

var _tempo: float = 0.0
var _cor: Color = Color(1.0, 0.5, 0.2)
var _cor_clara: Color = Color(1.0, 0.85, 0.5)
var _nome_elem: String = "Fogo"
var _tempo_brilho: float = 0.0

@onready var lbl_nome: Label = get_node_or_null("LabelNome")

func _ready() -> void:
	add_to_group("fragmentos")
	z_index = 4
	if id_fragmento in Global.fragmentos_coletados:
		queue_free()
		return
	var info: Dictionary = Global.ELEMENTOS_INFO.get(id_fragmento, Global.ELEMENTOS_INFO[0])
	_cor = info["cor"]
	_cor_clara = info["cor_clara"]
	_nome_elem = str(info["nome"])
	if lbl_nome:
		lbl_nome.text = "Fragmento de %s" % _nome_elem
		lbl_nome.add_theme_color_override("font_color", _cor_clara)
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
	_tempo += delta
	_tempo_brilho -= delta
	if _tempo_brilho <= 0.0:
		_tempo_brilho = 0.22
		EfeitosVisuais.criar_particula_rastro(get_tree(), global_position + Vector2(randf_range(-14, 14), randf_range(-14, 14)), _cor_clara, 4.5)
	queue_redraw()

func _draw() -> void:
	var flutuar := sin(_tempo * 3.0) * 5.0
	var centro := Vector2(0, flutuar)
	# Halo mágico
	var raio_halo := 22.0 + sin(_tempo * 4.0) * 4.0
	draw_circle(centro, raio_halo, Color(_cor.r, _cor.g, _cor.b, 0.22))
	draw_arc(centro, raio_halo + 4.0, _tempo * 1.5, _tempo * 1.5 + PI * 1.3, 20, Color(_cor_clara.r, _cor_clara.g, _cor_clara.b, 0.8), 2.5)
	# Cristal losango de Skar
	var pts := PackedVector2Array([
		centro + Vector2(0, -16),
		centro + Vector2(11, 0),
		centro + Vector2(0, 16),
		centro + Vector2(-11, 0)
	])
	draw_colored_polygon(pts, _cor)
	var inner := PackedVector2Array([
		centro + Vector2(0, -9),
		centro + Vector2(5.5, 0),
		centro + Vector2(0, 9),
		centro + Vector2(-5.5, 0)
	])
	draw_colored_polygon(inner, _cor_clara)

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("Aja"):
		EfeitosVisuais.criar_anel_expansao(get_tree(), global_position, _cor_clara, 72.0)
		EfeitosVisuais.criar_faiscas(get_tree(), global_position, _cor_clara, 22)
		Global.coletar_fragmento(id_fragmento)
		queue_free()
