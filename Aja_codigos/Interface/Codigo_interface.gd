extends Control

@onready var barra_vida: HBoxContainer = get_node_or_null("Barra_vida")
@onready var atalho_menu: HBoxContainer = get_node_or_null("Atalho_menu")
@onready var atalhos_item: HBoxContainer = get_node_or_null("Atalhos_item")

var tex_cheio: Texture2D = preload("res://Interface/Coracao_cheio.png")
var tex_metade: Texture2D = preload("res://Interface/Coracao_metade.png")
var tex_vazio: Texture2D = preload("res://Interface/Coracao_vazio.png")
var tex_espada: Texture2D = preload("res://Itens/32x32/Arma.png")
var tex_arma_final: Texture2D = preload("res://Itens/32x32/ArmaFinal.png")
var tex_arco: Texture2D = preload("res://Itens/32x32/Arco.png")
var tex_flecha: Texture2D = preload("res://Itens/32x32/Flecha.png")
var tex_pocao: Texture2D = preload("res://Itens/32x32/Pocao.png")
var tex_moeda: Texture2D = preload("res://Interface/Icone_moeda.png")
var tex_orbe: Texture2D = preload("res://Combate/Projetil.png")

var _player: Node2D = null
var _health_comp: HealthComponent = null
var _pulso_vida_baixa: float = 0.0
var _vida_atual_cache: int = 20

# HUD dinâmico
var _barra_mana: ProgressBar
var _barra_estamina: ProgressBar
var _lbl_elemento: Label
var _painel_elemento: PanelContainer
var _lbl_moedas: Label
var _lbl_flechas_hud: Label
var _lbl_pocoes_hud: Label
var _lbl_abates: Label
var _lbl_bioma: Label
var _cristais_skar: Array[ColorRect] = []
var _lbl_skar: Label

# Hotbar inferior
var _hotbar_espada_icon: TextureRect
var _hotbar_flecha_lbl: Label
var _hotbar_magia_panel: PanelContainer
var _hotbar_magia_icon: TextureRect
var _hotbar_pocao_lbl: Label

# Toast / Notificações
var _lbl_toast: Label
var _painel_toast: PanelContainer
var _toast_tween: Tween

# Diálogo
var _painel_dialogo: PanelContainer
var _lbl_npc_nome: Label
var _lbl_dialogo_texto: Label
var _falas_fila: Array = []
var _fala_indice: int = 0
var _texto_alvo: String = ""
var _caracteres_visiveis: float = 0.0
var _digitando: bool = false

# Minimapa
var _painel_minimapa: PanelContainer
var _canvas_minimapa: Control
var _minimapa_expandido: bool = false

# Overlays
var _tela_titulo: Control
var _painel_controles: PanelContainer
var _tela_gameover: Control
var _lbl_gameover_stats: Label
var _tela_vitoria: Control
var _lbl_vitoria_stats: Label

# Ambiente (vagalumes)
var _vagalumes: Array[Dictionary] = []
var _camada_vagalumes: Control

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Esconde botões antigos sem função para usar nossa interface RPG polida
	if atalho_menu:
		atalho_menu.visible = false
	if atalhos_item:
		atalhos_item.visible = false

	_construir_hud_completo()
	_construir_dialogo()
	_construir_minimapa()
	_construir_tela_titulo()
	_construir_painel_controles()
	_construir_tela_gameover()
	_construir_tela_vitoria()
	_construir_vagalumes()

	_conectar_sinais_globais()
	call_deferred("conectar_ao_player")
	_atualizar_todos_contadores()

	# Mantém a simulação parada enquanto estiver na tela de título
	Global.jogo_iniciado = false
	_set_hud_visivel(false)

func _conectar_sinais_globais() -> void:
	Global.inventario_mudou.connect(_atualizar_todos_contadores)
	Global.moedas_mudaram.connect(func(_m): _atualizar_todos_contadores())
	Global.elemento_mudou.connect(func(_e): _atualizar_todos_contadores())
	Global.fragmentos_mudaram.connect(func(_f): _atualizar_todos_contadores())
	Global.estatisticas_mudaram.connect(_atualizar_todos_contadores)
	Global.energia_mudou.connect(_on_energia_mudou)
	Global.mensagem_sistema.connect(_mostrar_toast)
	Global.dialogo_iniciado.connect(_iniciar_dialogo)
	Global.game_over_acionado.connect(_mostrar_gameover)
	Global.vitoria_acionada.connect(_mostrar_vitoria)
	Global.alternar_minimapa.connect(_alternar_tamanho_minimapa)

func conectar_ao_player() -> void:
	if get_tree().current_scene == null:
		return
	_player = get_tree().current_scene.find_child("Aja", true, false)
	if _player:
		_health_comp = _player.get_node_or_null("Componente_Vida")
		if _health_comp:
			if not _health_comp.vida_mudou.is_connected(atualizar_vida):
				_health_comp.vida_mudou.connect(atualizar_vida)
			atualizar_vida(_health_comp.vida_atual)
	else:
		await get_tree().create_timer(0.5).timeout
		conectar_ao_player()

func _estilo_painel(cor_fundo: Color, cor_borda: Color, raio: int = 8, borda: int = 2) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = cor_fundo
	st.border_color = cor_borda
	st.set_border_width_all(borda)
	st.set_corner_radius_all(raio)
	st.content_margin_left = 10
	st.content_margin_right = 10
	st.content_margin_top = 8
	st.content_margin_bottom = 8
	return st

func _estilo_botao(cor_fundo: Color, cor_borda: Color) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = cor_fundo
	st.border_color = cor_borda
	st.set_border_width_all(2)
	st.set_corner_radius_all(8)
	st.content_margin_left = 20
	st.content_margin_right = 20
	st.content_margin_top = 10
	st.content_margin_bottom = 10
	return st

func _estilizar_botao(btn: Button, destaque: bool = false) -> void:
	var base := Color(0.72, 0.44, 0.12, 0.96) if destaque else Color(0.14, 0.12, 0.22, 0.92)
	var borda := Color(1.0, 0.85, 0.42) if destaque else Color(0.65, 0.56, 0.36)
	btn.add_theme_stylebox_override("normal", _estilo_botao(base, borda))
	btn.add_theme_stylebox_override("hover", _estilo_botao(base.lightened(0.18), Color(1.0, 0.94, 0.68)))
	btn.add_theme_stylebox_override("pressed", _estilo_botao(base.darkened(0.18), borda))
	btn.add_theme_color_override("font_color", Color(1.0, 0.97, 0.88))
	btn.add_theme_font_size_override("font_size", 18)

func _construir_hud_completo() -> void:
	# Reposiciona Barra_vida existente no canto superior esquerdo
	if barra_vida:
		barra_vida.anchor_left = 0.0
		barra_vida.anchor_top = 0.0
		barra_vida.anchor_right = 0.0
		barra_vida.anchor_bottom = 0.0
		barra_vida.position = Vector2(22, 18)
		barra_vida.scale = Vector2(1.4, 1.4)
		barra_vida.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Barras de Mana e Estamina + Badge de Elemento abaixo dos corações
	var vbox_sup_esq := VBoxContainer.new()
	vbox_sup_esq.name = "StatusContainer"
	vbox_sup_esq.position = Vector2(22, 68)
	vbox_sup_esq.add_theme_constant_override("separation", 6)
	vbox_sup_esq.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vbox_sup_esq)

	_barra_mana = _criar_barra_status(Color(0.22, 0.62, 1.0), Color(0.08, 0.11, 0.2, 0.88))
	_barra_mana.max_value = Global.mana_maxima
	_barra_mana.value = Global.mana_atual
	vbox_sup_esq.add_child(_barra_mana)

	_barra_estamina = _criar_barra_status(Color(0.32, 0.88, 0.48), Color(0.08, 0.14, 0.1, 0.88))
	_barra_estamina.max_value = Global.estamina_maxima
	_barra_estamina.value = Global.estamina_atual
	_barra_estamina.custom_minimum_size = Vector2(180, 10)
	vbox_sup_esq.add_child(_barra_estamina)

	_painel_elemento = PanelContainer.new()
	_painel_elemento.add_theme_stylebox_override("panel", _estilo_painel(Color(0.1, 0.09, 0.15, 0.86), Color(1.0, 0.45, 0.2), 6, 2))
	vbox_sup_esq.add_child(_painel_elemento)
	_lbl_elemento = Label.new()
	_lbl_elemento.add_theme_font_size_override("font_size", 14)
	_lbl_elemento.text = "Elemento: Fogo [1-4]"
	_painel_elemento.add_child(_lbl_elemento)

	# Painel superior direito: Bioma, Moedas, Fragmentos de Skar e Abates
	var painel_info := PanelContainer.new()
	painel_info.name = "PainelInfo"
	painel_info.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	painel_info.offset_left = -280
	painel_info.offset_top = 18
	painel_info.offset_right = -20
	painel_info.offset_bottom = 128
	painel_info.add_theme_stylebox_override("panel", _estilo_painel(Color(0.08, 0.07, 0.14, 0.82), Color(0.82, 0.68, 0.36, 0.9), 8, 2))
	add_child(painel_info)

	var vbox_info := VBoxContainer.new()
	vbox_info.add_theme_constant_override("separation", 5)
	painel_info.add_child(vbox_info)

	_lbl_bioma = Label.new()
	_lbl_bioma.text = "Vila de Nix"
	_lbl_bioma.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_bioma.add_theme_color_override("font_color", Color(1.0, 0.9, 0.6))
	_lbl_bioma.add_theme_font_size_override("font_size", 15)
	vbox_info.add_child(_lbl_bioma)

	var hbox_recursos := HBoxContainer.new()
	hbox_recursos.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox_recursos.add_theme_constant_override("separation", 14)
	vbox_info.add_child(hbox_recursos)

	_lbl_moedas = _criar_chip_recurso(hbox_recursos, tex_moeda, "0")
	_lbl_flechas_hud = _criar_chip_recurso(hbox_recursos, tex_flecha, "20")
	_lbl_pocoes_hud = _criar_chip_recurso(hbox_recursos, tex_pocao, "3")

	var hbox_skar := HBoxContainer.new()
	hbox_skar.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox_skar.add_theme_constant_override("separation", 8)
	vbox_info.add_child(hbox_skar)

	_lbl_skar = Label.new()
	_lbl_skar.text = "Skar 0/4"
	_lbl_skar.add_theme_font_size_override("font_size", 13)
	_lbl_skar.add_theme_color_override("font_color", Color(0.95, 0.92, 0.85))
	hbox_skar.add_child(_lbl_skar)

	for i in range(4):
		var c := ColorRect.new()
		c.custom_minimum_size = Vector2(14, 14)
		c.color = Color(0.25, 0.25, 0.3, 0.7)
		hbox_skar.add_child(c)
		_cristais_skar.append(c)

	_lbl_abates = Label.new()
	_lbl_abates.text = "Derrotados: 0"
	_lbl_abates.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_abates.add_theme_font_size_override("font_size", 12)
	_lbl_abates.add_theme_color_override("font_color", Color(0.82, 0.82, 0.9))
	vbox_info.add_child(_lbl_abates)

	# Hotbar inferior direita
	var hotbar := HBoxContainer.new()
	hotbar.name = "HotbarAcoes"
	hotbar.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	hotbar.offset_left = -430
	hotbar.offset_top = -98
	hotbar.offset_right = -20
	hotbar.offset_bottom = -18
	hotbar.alignment = BoxContainer.ALIGNMENT_END
	hotbar.add_theme_constant_override("separation", 10)
	add_child(hotbar)

	var slot_espada := _criar_slot_hotbar(hotbar, tex_espada, "J", "")
	_hotbar_espada_icon = slot_espada["icon"]

	var slot_arco := _criar_slot_hotbar(hotbar, tex_arco, "K", "20")
	_hotbar_flecha_lbl = slot_arco["badge"]

	var slot_magia := _criar_slot_hotbar(hotbar, tex_orbe, "L", "")
	_hotbar_magia_panel = slot_magia["panel"]
	_hotbar_magia_icon = slot_magia["icon"]

	var slot_pocao := _criar_slot_hotbar(hotbar, tex_pocao, "C", "3")
	_hotbar_pocao_lbl = slot_pocao["badge"]

	# Hint compacto de controles inferior esquerdo
	var hint := PanelContainer.new()
	hint.name = "HintControles"
	hint.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	hint.offset_left = 20
	hint.offset_top = -52
	hint.offset_right = 560
	hint.offset_bottom = -16
	hint.add_theme_stylebox_override("panel", _estilo_painel(Color(0.06, 0.05, 0.1, 0.65), Color(0.65, 0.55, 0.35, 0.5), 6, 1))
	add_child(hint)
	var lbl_hint := Label.new()
	lbl_hint.text = "WASD: Mover  |  Espaço: Esquiva  |  F: Falar  |  I: Inventário  |  M: Mapa  |  Esc: Pausa"
	lbl_hint.add_theme_font_size_override("font_size", 12)
	lbl_hint.add_theme_color_override("font_color", Color(0.95, 0.92, 0.82))
	hint.add_child(lbl_hint)

	# Toast central superior
	_painel_toast = PanelContainer.new()
	_painel_toast.name = "PainelToast"
	_painel_toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_painel_toast.offset_left = -220
	_painel_toast.offset_top = 24
	_painel_toast.offset_right = 220
	_painel_toast.offset_bottom = 68
	_painel_toast.visible = false
	_painel_toast.add_theme_stylebox_override("panel", _estilo_painel(Color(0.08, 0.06, 0.14, 0.9), Color(0.95, 0.78, 0.36), 8, 2))
	add_child(_painel_toast)
	_lbl_toast = Label.new()
	_lbl_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_toast.add_theme_font_size_override("font_size", 16)
	_painel_toast.add_child(_lbl_toast)

func _criar_barra_status(cor_fill: Color, cor_bg: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(210, 14)
	bar.max_value = 100.0
	bar.value = 100.0
	bar.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = cor_bg
	bg.border_color = Color(0.75, 0.65, 0.42, 0.75)
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(4)
	var fill := StyleBoxFlat.new()
	fill.bg_color = cor_fill
	fill.set_corner_radius_all(3)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	return bar

func _criar_chip_recurso(pai: Control, tex: Texture2D, texto_ini: String) -> Label:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 4)
	var ic := TextureRect.new()
	ic.texture = tex
	ic.custom_minimum_size = Vector2(22, 22)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hb.add_child(ic)
	var lbl := Label.new()
	lbl.text = texto_ini
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.96, 0.88))
	hb.add_child(lbl)
	pai.add_child(hb)
	return lbl

func _criar_slot_hotbar(pai: Control, tex: Texture2D, tecla: String, badge_txt: String) -> Dictionary:
	var painel := PanelContainer.new()
	painel.custom_minimum_size = Vector2(68, 68)
	painel.add_theme_stylebox_override("panel", _estilo_painel(Color(0.08, 0.07, 0.14, 0.86), Color(0.82, 0.68, 0.36), 8, 2))
	pai.add_child(painel)

	var overlay := Control.new()
	overlay.custom_minimum_size = Vector2(48, 48)
	painel.add_child(overlay)

	var ic := TextureRect.new()
	ic.texture = tex
	ic.set_anchors_preset(Control.PRESET_FULL_RECT)
	ic.offset_left = 4
	ic.offset_top = 4
	ic.offset_right = -4
	ic.offset_bottom = -8
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	overlay.add_child(ic)

	var lbl_tecla := Label.new()
	lbl_tecla.text = tecla
	lbl_tecla.position = Vector2(0, -4)
	lbl_tecla.add_theme_font_size_override("font_size", 11)
	lbl_tecla.add_theme_color_override("font_color", Color(1.0, 0.88, 0.5))
	lbl_tecla.add_theme_color_override("font_outline_color", Color.BLACK)
	lbl_tecla.add_theme_constant_override("outline_size", 2)
	overlay.add_child(lbl_tecla)

	var lbl_badge := Label.new()
	lbl_badge.text = badge_txt
	lbl_badge.position = Vector2(26, 32)
	lbl_badge.add_theme_font_size_override("font_size", 12)
	lbl_badge.add_theme_color_override("font_color", Color.WHITE)
	lbl_badge.add_theme_color_override("font_outline_color", Color.BLACK)
	lbl_badge.add_theme_constant_override("outline_size", 3)
	overlay.add_child(lbl_badge)

	return {"panel": painel, "icon": ic, "badge": lbl_badge}

func _construir_dialogo() -> void:
	_painel_dialogo = PanelContainer.new()
	_painel_dialogo.name = "PainelDialogo"
	_painel_dialogo.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_painel_dialogo.offset_left = -360
	_painel_dialogo.offset_top = -188
	_painel_dialogo.offset_right = 360
	_painel_dialogo.offset_bottom = -34
	_painel_dialogo.visible = false
	_painel_dialogo.add_theme_stylebox_override("panel", _estilo_painel(Color(0.06, 0.05, 0.12, 0.94), Color(0.95, 0.78, 0.36), 10, 3))
	add_child(_painel_dialogo)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	_painel_dialogo.add_child(vb)

	_lbl_npc_nome = Label.new()
	_lbl_npc_nome.add_theme_font_size_override("font_size", 18)
	_lbl_npc_nome.add_theme_color_override("font_color", Color(1.0, 0.86, 0.42))
	vb.add_child(_lbl_npc_nome)

	_lbl_dialogo_texto = Label.new()
	_lbl_dialogo_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_dialogo_texto.custom_minimum_size = Vector2(680, 68)
	_lbl_dialogo_texto.add_theme_font_size_override("font_size", 17)
	_lbl_dialogo_texto.add_theme_color_override("font_color", Color(0.98, 0.96, 0.9))
	vb.add_child(_lbl_dialogo_texto)

	var lbl_cont := Label.new()
	lbl_cont.text = "[F] / Clique para continuar"
	lbl_cont.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_cont.add_theme_font_size_override("font_size", 13)
	lbl_cont.add_theme_color_override("font_color", Color(0.75, 0.82, 0.95))
	vb.add_child(lbl_cont)

func _construir_minimapa() -> void:
	_painel_minimapa = PanelContainer.new()
	_painel_minimapa.name = "Minimapa"
	_painel_minimapa.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_painel_minimapa.offset_left = -200
	_painel_minimapa.offset_top = 152
	_painel_minimapa.offset_right = -20
	_painel_minimapa.offset_bottom = 332
	_painel_minimapa.add_theme_stylebox_override("panel", _estilo_painel(Color(0.05, 0.06, 0.11, 0.84), Color(0.82, 0.68, 0.36, 0.9), 8, 2))
	add_child(_painel_minimapa)

	_canvas_minimapa = Control.new()
	_canvas_minimapa.custom_minimum_size = Vector2(156, 156)
	_canvas_minimapa.draw.connect(_desenhar_minimapa)
	_painel_minimapa.add_child(_canvas_minimapa)

func _alternar_tamanho_minimapa() -> void:
	if not Global.jogo_iniciado:
		return
	_minimapa_expandido = not _minimapa_expandido
	if _minimapa_expandido:
		_painel_minimapa.set_anchors_preset(Control.PRESET_CENTER)
		_painel_minimapa.offset_left = -230
		_painel_minimapa.offset_top = -230
		_painel_minimapa.offset_right = 230
		_painel_minimapa.offset_bottom = 230
	else:
		_painel_minimapa.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		_painel_minimapa.offset_left = -200
		_painel_minimapa.offset_top = 152
		_painel_minimapa.offset_right = -20
		_painel_minimapa.offset_bottom = 332
	AudioFX.tocar("ui_click", 0.05, -4.0)

func _desenhar_minimapa() -> void:
	var tam := _canvas_minimapa.size
	var centro := tam * 0.5
	var escala := 0.085 if _minimapa_expandido else 0.032
	_canvas_minimapa.draw_rect(Rect2(Vector2.ZERO, tam), Color(0.08, 0.13, 0.11, 0.95))

	if _player == null:
		return
	var pos_p := _player.global_position

	# Grade sutil
	for g in range(1, 4):
		var px := tam.x * float(g) / 4.0
		var py := tam.y * float(g) / 4.0
		_canvas_minimapa.draw_line(Vector2(px, 0), Vector2(px, tam.y), Color(1, 1, 1, 0.06), 1.0)
		_canvas_minimapa.draw_line(Vector2(0, py), Vector2(tam.x, py), Color(1, 1, 1, 0.06), 1.0)

	# NPCs (verde claro)
	for npc in get_tree().get_nodes_in_group("npcs"):
		if npc is Node2D:
			var pt := centro + (npc.global_position - pos_p) * escala
			if Rect2(Vector2(4, 4), tam - Vector2(8, 8)).has_point(pt):
				_canvas_minimapa.draw_circle(pt, 2.5, Color(0.35, 0.92, 0.45, 0.85))

	# Itens (amarelo)
	for item in get_tree().get_nodes_in_group("itens"):
		if item is Node2D:
			var pt := centro + (item.global_position - pos_p) * escala
			if Rect2(Vector2(4, 4), tam - Vector2(8, 8)).has_point(pt):
				_canvas_minimapa.draw_circle(pt, 2.2, Color(1.0, 0.88, 0.3, 0.8))

	# Inimigos (vermelho)
	for ini in get_tree().get_nodes_in_group("inimigos"):
		if ini is Node2D:
			var pt := centro + (ini.global_position - pos_p) * escala
			if Rect2(Vector2(4, 4), tam - Vector2(8, 8)).has_point(pt):
				_canvas_minimapa.draw_circle(pt, 3.0, Color(1.0, 0.28, 0.28, 0.92))

	# Fragmentos de Skar (sempre visíveis — presos à borda se fora do alcance!)
	for frag in get_tree().get_nodes_in_group("fragmentos"):
		if frag is Node2D:
			var rel := (frag.global_position - pos_p) * escala
			var pt := centro + rel
			pt.x = clampf(pt.x, 8.0, tam.x - 8.0)
			pt.y = clampf(pt.y, 8.0, tam.y - 8.0)
			var id_f: int = int(frag.get("id_fragmento"))
			var cor_f: Color = Global.ELEMENTOS_INFO.get(id_f, Global.ELEMENTOS_INFO[0])["cor_clara"]
			var diam := PackedVector2Array([
				pt + Vector2(0, -5),
				pt + Vector2(5, 0),
				pt + Vector2(0, 5),
				pt + Vector2(-5, 0)
			])
			_canvas_minimapa.draw_colored_polygon(diam, cor_f)

	# Aja (ponto branco central)
	_canvas_minimapa.draw_circle(centro, 4.2, Color.WHITE)
	_canvas_minimapa.draw_circle(centro, 2.5, Color(0.95, 0.35, 0.22))

	var lbl_leg := "MAPA [M]" if not _minimapa_expandido else "MAPA DE NIX [M] • Diamantes = Skar"
	_canvas_minimapa.draw_string(ThemeDB.fallback_font, Vector2(6, tam.y - 6), lbl_leg, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.94, 0.72, 0.9))

func _construir_tela_titulo() -> void:
	_tela_titulo = Control.new()
	_tela_titulo.name = "TelaTitulo"
	_tela_titulo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_tela_titulo)

	var fundo := ColorRect.new()
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.color = Color(0.04, 0.04, 0.09, 0.62)
	_tela_titulo.add_child(fundo)

	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tela_titulo.add_child(centro)

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _estilo_painel(Color(0.07, 0.06, 0.14, 0.88), Color(0.95, 0.76, 0.34), 14, 3))
	card.custom_minimum_size = Vector2(460, 0)
	centro.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	card.add_child(vb)

	var sub := Label.new()
	sub.text = "REINO DE NIX"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 14)
	sub.add_theme_color_override("font_color", Color(0.92, 0.78, 0.42))
	vb.add_child(sub)

	var titulo := Label.new()
	titulo.text = "AJA"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 64)
	titulo.add_theme_color_override("font_color", Color(1.0, 0.94, 0.74))
	titulo.add_theme_color_override("font_outline_color", Color(0.28, 0.12, 0.04))
	titulo.add_theme_constant_override("outline_size", 6)
	vb.add_child(titulo)

	var legenda := Label.new()
	legenda.text = "A Lenda de Skar"
	legenda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	legenda.add_theme_font_size_override("font_size", 22)
	legenda.add_theme_color_override("font_color", Color(0.76, 0.9, 1.0))
	vb.add_child(legenda)

	var sep := HSeparator.new()
	vb.add_child(sep)

	var btn_novo := Button.new()
	btn_novo.text = "Novo Jogo"
	_estilizar_botao(btn_novo, true)
	btn_novo.pressed.connect(func():
		AudioFX.tocar("ui_click")
		Global.reiniciar_novo_jogo()
		if _player and _player.has_method("reviver"):
			_player.reviver()
		_iniciar_partida()
	)
	vb.add_child(btn_novo)

	if Global.tem_save():
		var btn_cont := Button.new()
		btn_cont.text = "Continuar Jornada"
		_estilizar_botao(btn_cont)
		btn_cont.pressed.connect(func():
			AudioFX.tocar("ui_click")
			if Global.carregar_jogo() and _player:
				_player.global_position = Global.posicao_salva
				if _health_comp:
					_health_comp.vida_atual = clampi(Global.vida_atual_salva, 1, _health_comp.vida_maxima)
					_health_comp.vida_mudou.emit(_health_comp.vida_atual)
			_iniciar_partida()
		)
		vb.add_child(btn_cont)

	var btn_ctrl := Button.new()
	btn_ctrl.text = "Controles"
	_estilizar_botao(btn_ctrl)
	btn_ctrl.pressed.connect(func():
		AudioFX.tocar("ui_click")
		_painel_controles.visible = not _painel_controles.visible
	)
	vb.add_child(btn_ctrl)

	var btn_sair := Button.new()
	btn_sair.text = "Sair"
	_estilizar_botao(btn_sair)
	btn_sair.pressed.connect(func():
		get_tree().quit()
	)
	vb.add_child(btn_sair)

func _construir_painel_controles() -> void:
	_painel_controles = PanelContainer.new()
	_painel_controles.set_anchors_preset(Control.PRESET_CENTER)
	_painel_controles.offset_left = -260
	_painel_controles.offset_top = -180
	_painel_controles.offset_right = 260
	_painel_controles.offset_bottom = 180
	_painel_controles.visible = false
	_painel_controles.z_index = 20
	_painel_controles.add_theme_stylebox_override("panel", _estilo_painel(Color(0.06, 0.05, 0.13, 0.96), Color(0.95, 0.78, 0.36), 12, 3))
	add_child(_painel_controles)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	_painel_controles.add_child(vb)

	var tit := Label.new()
	tit.text = "CONTROLES"
	tit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tit.add_theme_font_size_override("font_size", 22)
	tit.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45))
	vb.add_child(tit)

	var texto := Label.new()
	texto.text = "WASD / Setas — Mover Aja\nJ / Z / Clique Esq. — Golpe de Espada (combo de 3)\nK / X / Clique Dir. — Arco e Flecha\nL / Q / E — Magia Elemental de Skar\n1 / 2 / 3 / 4 / Scroll — Trocar Elemento (Fogo, Gelo, Raio, Água)\nEspaço / Shift — Esquiva Rápida (invencibilidade)\nC / H — Usar Poção de Cura\nF — Falar com NPCs\nI / Tab — Inventário\nM — Expandir / Minimizar Mapa\nEsc — Pausar e Salvar"
	texto.add_theme_font_size_override("font_size", 15)
	texto.add_theme_color_override("font_color", Color(0.95, 0.94, 0.88))
	vb.add_child(texto)

	var btn_fechar := Button.new()
	btn_fechar.text = "Fechar"
	_estilizar_botao(btn_fechar, true)
	btn_fechar.pressed.connect(func(): _painel_controles.visible = false)
	vb.add_child(btn_fechar)

func _construir_tela_gameover() -> void:
	_tela_gameover = Control.new()
	_tela_gameover.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tela_gameover.visible = false
	add_child(_tela_gameover)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.14, 0.02, 0.03, 0.72)
	_tela_gameover.add_child(bg)

	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tela_gameover.add_child(centro)

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _estilo_painel(Color(0.1, 0.04, 0.06, 0.95), Color(0.92, 0.3, 0.32), 12, 3))
	card.custom_minimum_size = Vector2(400, 0)
	centro.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	card.add_child(vb)

	var tit := Label.new()
	tit.text = "VOCÊ CAIU"
	tit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tit.add_theme_font_size_override("font_size", 40)
	tit.add_theme_color_override("font_color", Color(1.0, 0.42, 0.42))
	vb.add_child(tit)

	_lbl_gameover_stats = Label.new()
	_lbl_gameover_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_gameover_stats.add_theme_font_size_override("font_size", 16)
	vb.add_child(_lbl_gameover_stats)

	var btn_retry := Button.new()
	btn_retry.text = "Tentar Novamente"
	_estilizar_botao(btn_retry, true)
	btn_retry.pressed.connect(func():
		AudioFX.tocar("ui_click")
		_tela_gameover.visible = false
		if _player and _player.has_method("reviver"):
			_player.reviver()
	)
	vb.add_child(btn_retry)

	var btn_menu := Button.new()
	btn_menu.text = "Voltar ao Início"
	_estilizar_botao(btn_menu)
	btn_menu.pressed.connect(func():
		_tela_gameover.visible = false
		Global.jogo_iniciado = false
		_set_hud_visivel(false)
		_tela_titulo.visible = true
	)
	vb.add_child(btn_menu)

func _construir_tela_vitoria() -> void:
	_tela_vitoria = Control.new()
	_tela_vitoria.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tela_vitoria.visible = false
	add_child(_tela_vitoria)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.06, 0.04, 0.14, 0.72)
	_tela_vitoria.add_child(bg)

	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tela_vitoria.add_child(centro)

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _estilo_painel(Color(0.08, 0.06, 0.16, 0.96), Color(1.0, 0.85, 0.36), 14, 3))
	card.custom_minimum_size = Vector2(460, 0)
	centro.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	card.add_child(vb)

	var tit := Label.new()
	tit.text = "SKAR RESTAURADO!"
	tit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tit.add_theme_font_size_override("font_size", 34)
	tit.add_theme_color_override("font_color", Color(1.0, 0.9, 0.45))
	vb.add_child(tit)

	var desc := Label.new()
	desc.text = "Você uniu os quatro Fragmentos Elementais e libertou o Reino de Nix!\nA Lâmina Final agora brilha em suas mãos."
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.add_theme_font_size_override("font_size", 16)
	vb.add_child(desc)

	_lbl_vitoria_stats = Label.new()
	_lbl_vitoria_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_vitoria_stats.add_theme_font_size_override("font_size", 15)
	_lbl_vitoria_stats.add_theme_color_override("font_color", Color(0.76, 0.94, 1.0))
	vb.add_child(_lbl_vitoria_stats)

	var btn_explorar := Button.new()
	btn_explorar.text = "Continuar Explorando"
	_estilizar_botao(btn_explorar, true)
	btn_explorar.pressed.connect(func():
		AudioFX.tocar("ui_click")
		_tela_vitoria.visible = false
	)
	vb.add_child(btn_explorar)

func _construir_vagalumes() -> void:
	_camada_vagalumes = Control.new()
	_camada_vagalumes.set_anchors_preset(Control.PRESET_FULL_RECT)
	_camada_vagalumes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_camada_vagalumes.draw.connect(_desenhar_vagalumes)
	add_child(_camada_vagalumes)
	move_child(_camada_vagalumes, 0)
	for i in range(22):
		_vagalumes.append({
			"pos": Vector2(randf_range(0, 1920), randf_range(0, 1080)),
			"vel": Vector2(randf_range(-14, 14), randf_range(-12, 12)),
			"fase": randf_range(0, TAU),
			"tam": randf_range(2.0, 4.0)
		})

func _desenhar_vagalumes() -> void:
	var t := Time.get_ticks_msec() * 0.002
	for v in _vagalumes:
		var a := 0.18 + 0.32 * (0.5 + 0.5 * sin(t + float(v["fase"])))
		_camada_vagalumes.draw_circle(v["pos"], v["tam"], Color(1.0, 0.94, 0.62, a))

func _iniciar_partida() -> void:
	_tela_titulo.visible = false
	_painel_controles.visible = false
	Global.jogo_iniciado = true
	_set_hud_visivel(true)
	Global.jogo_comecou.emit()
	_mostrar_toast("Encontre os 4 Fragmentos de Skar! [M] Mapa", Color(1.0, 0.92, 0.58))

func _set_hud_visivel(vis: bool) -> void:
	if barra_vida:
		barra_vida.visible = vis
	var nomes := ["StatusContainer", "PainelInfo", "HotbarAcoes", "HintControles", "Minimapa"]
	for n in nomes:
		var node := get_node_or_null(n)
		if node:
			node.visible = vis

func _process(delta: float) -> void:
	# Atualiza vagalumes
	if _camada_vagalumes:
		var sz := get_viewport_rect().size
		for v in _vagalumes:
			v["pos"] += v["vel"] * delta
			if v["pos"].x < 0: v["pos"].x = sz.x
			if v["pos"].x > sz.x: v["pos"].x = 0
			if v["pos"].y < 0: v["pos"].y = sz.y
			if v["pos"].y > sz.y: v["pos"].y = 0
		_camada_vagalumes.queue_redraw()

	# Pulso dos corações com vida baixa
	if barra_vida and _vida_atual_cache > 0 and _vida_atual_cache <= 4 and Global.jogo_iniciado:
		_pulso_vida_baixa += delta * 6.0
		var s := 1.4 + sin(_pulso_vida_baixa) * 0.08
		barra_vida.scale = Vector2(s, s)
	elif barra_vida:
		barra_vida.scale = Vector2(1.4, 1.4)

	# Atualiza bioma e minimapa
	if Global.jogo_iniciado and _canvas_minimapa:
		_canvas_minimapa.queue_redraw()
	if _lbl_bioma:
		_lbl_bioma.text = Global.bioma_atual

	# Efeito máquina de escrever no diálogo
	if _digitando and _lbl_dialogo_texto:
		_caracteres_visiveis += delta * 46.0
		var qtd := mini(int(_caracteres_visiveis), _texto_alvo.length())
		_lbl_dialogo_texto.text = _texto_alvo.substr(0, qtd)
		if qtd >= _texto_alvo.length():
			_digitando = false

func _unhandled_input(event: InputEvent) -> void:
	if not Global.em_dialogo:
		return
	var avancar := event.is_action_pressed("interagir") or event.is_action_pressed("ui_accept")
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		avancar = true
	if avancar:
		get_viewport().set_input_as_handled()
		if _digitando:
			_digitando = false
			_lbl_dialogo_texto.text = _texto_alvo
		else:
			_avancar_dialogo()

func _iniciar_dialogo(nome_npc: String, falas: Array) -> void:
	if falas.is_empty():
		Global.em_dialogo = false
		return
	_falas_fila = falas
	_fala_indice = 0
	_lbl_npc_nome.text = nome_npc
	_painel_dialogo.visible = true
	_exibir_fala_atual()

func _exibir_fala_atual() -> void:
	_texto_alvo = str(_falas_fila[_fala_indice])
	_caracteres_visiveis = 0.0
	_digitando = true
	_lbl_dialogo_texto.text = ""
	AudioFX.tocar("dialogo_blip", 0.08, -5.0)

func _avancar_dialogo() -> void:
	_fala_indice += 1
	if _fala_indice >= _falas_fila.size():
		_painel_dialogo.visible = false
		Global.em_dialogo = false
		Global.dialogo_finalizado.emit()
	else:
		_exibir_fala_atual()

func atualizar_vida(vida_atual: int) -> void:
	_vida_atual_cache = vida_atual
	if not barra_vida:
		return
	var coracoes := barra_vida.get_children()
	for i in range(coracoes.size()):
		var valor_base := i * 2
		if vida_atual >= valor_base + 2:
			coracoes[i].texture = tex_cheio
		elif vida_atual == valor_base + 1:
			coracoes[i].texture = tex_metade
		else:
			coracoes[i].texture = tex_vazio

func _on_energia_mudou(mana: float, mana_max: float, estamina: float, estamina_max: float) -> void:
	if _barra_mana:
		_barra_mana.max_value = mana_max
		_barra_mana.value = mana
	if _barra_estamina:
		_barra_estamina.max_value = estamina_max
		_barra_estamina.value = estamina

func _atualizar_todos_contadores() -> void:
	if _lbl_moedas:
		_lbl_moedas.text = str(Global.moedas)
	if _lbl_flechas_hud:
		_lbl_flechas_hud.text = str(Global.flecha)
	if _lbl_pocoes_hud:
		_lbl_pocoes_hud.text = str(Global.pocao)
	if _lbl_abates:
		_lbl_abates.text = "Derrotados: %d" % Global.inimigos_derrotados
	if _hotbar_flecha_lbl:
		_hotbar_flecha_lbl.text = str(Global.flecha)
	if _hotbar_pocao_lbl:
		_hotbar_pocao_lbl.text = str(Global.pocao)
	if _hotbar_espada_icon:
		_hotbar_espada_icon.texture = tex_arma_final if Global.tem_arma_final else tex_espada

	var info: Dictionary = Global.info_elemento_atual()
	var cor_elem: Color = info["cor"]
	if _lbl_elemento:
		_lbl_elemento.text = "Elemento: %s [1-4]" % info["nome"]
		_lbl_elemento.add_theme_color_override("font_color", info["cor_clara"])
	if _painel_elemento:
		_painel_elemento.add_theme_stylebox_override("panel", _estilo_painel(Color(0.08, 0.07, 0.14, 0.88), cor_elem, 6, 2))
	if _hotbar_magia_panel:
		_hotbar_magia_panel.add_theme_stylebox_override("panel", _estilo_painel(Color(0.08, 0.07, 0.14, 0.88), cor_elem, 8, 2))
	if _hotbar_magia_icon:
		_hotbar_magia_icon.modulate = info["cor_clara"]

	var qtd_f := Global.fragmentos_coletados.size()
	if _lbl_skar:
		_lbl_skar.text = "Skar %d/4" % qtd_f
	for i in range(_cristais_skar.size()):
		if i in Global.fragmentos_coletados:
			_cristais_skar[i].color = Global.ELEMENTOS_INFO[i]["cor_clara"]
		else:
			_cristais_skar[i].color = Color(0.24, 0.24, 0.3, 0.72)

func _mostrar_toast(texto: String, cor: Color) -> void:
	if _painel_toast == null or _lbl_toast == null:
		return
	_lbl_toast.text = texto
	_lbl_toast.add_theme_color_override("font_color", cor)
	_painel_toast.visible = true
	_painel_toast.modulate.a = 1.0
	if _toast_tween and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(2.6)
	_toast_tween.tween_property(_painel_toast, "modulate:a", 0.0, 0.6)
	_toast_tween.tween_callback(func(): _painel_toast.visible = false)

func _mostrar_gameover() -> void:
	if _lbl_gameover_stats:
		_lbl_gameover_stats.text = "Inimigos derrotados: %d  •  Moedas: %d\nFragmentos de Skar: %d/4" % [
			Global.inimigos_derrotados, Global.moedas, Global.fragmentos_coletados.size()
		]
	_tela_gameover.visible = true

func _mostrar_vitoria() -> void:
	if _lbl_vitoria_stats:
		_lbl_vitoria_stats.text = "Derrotados: %d  •  Moedas: %d  •  Fragmentos: 4/4" % [
			Global.inimigos_derrotados, Global.moedas
		]
	_tela_vitoria.visible = true
