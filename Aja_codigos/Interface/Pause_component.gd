extends Control

@onready var centro_dos_botoes: CenterContainer = $CenterContainer
@onready var fundo_transparente: ColorRect = $ColorRect
@onready var btn_menu: Button = get_node_or_null("CenterContainer/VBoxContainer/Botao_menu")
@onready var btn_salvar: Button = get_node_or_null("CenterContainer/VBoxContainer/Botao_salvar")
@onready var slider_musica: HSlider = get_node_or_null("CenterContainer/VBoxContainer/HSlider")

var _btn_continuar: Button
var _slider_sfx: HSlider

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	show()
	centro_dos_botoes.hide()
	fundo_transparente.hide()
	fundo_transparente.color = Color(0.04, 0.03, 0.09, 0.66)

	var vbox := get_node_or_null("CenterContainer/VBoxContainer")
	if vbox:
		# Estiliza o painel de pausa de forma profissional
		var titulo := Label.new()
		titulo.text = "PAUSA"
		titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		titulo.add_theme_font_size_override("font_size", 32)
		titulo.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45))
		vbox.add_child(titulo)
		vbox.move_child(titulo, 0)

		_btn_continuar = Button.new()
		_btn_continuar.text = "Continuar"
		_btn_continuar.custom_minimum_size = Vector2(240, 42)
		_btn_continuar.pressed.connect(toggle_pause)
		vbox.add_child(_btn_continuar)
		vbox.move_child(_btn_continuar, 1)

		var lbl_mus := Label.new()
		lbl_mus.text = "Volume da Música"
		lbl_mus.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vbox.add_child(lbl_mus)
		if slider_musica:
			vbox.move_child(lbl_mus, slider_musica.get_index())
			slider_musica.custom_minimum_size = Vector2(240, 20)

		var lbl_sfx := Label.new()
		lbl_sfx.text = "Volume dos Efeitos (SFX)"
		lbl_sfx.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vbox.add_child(lbl_sfx)

		_slider_sfx = HSlider.new()
		_slider_sfx.min_value = 0.0
		_slider_sfx.max_value = 1.0
		_slider_sfx.step = 0.05
		_slider_sfx.value = 1.0
		_slider_sfx.custom_minimum_size = Vector2(240, 20)
		var vol_script = load("res://Interface/Volume_component.gd")
		_slider_sfx.set_script(vol_script)
		_slider_sfx.set("bus_name", "SFX")
		vbox.add_child(_slider_sfx)

	if btn_salvar:
		btn_salvar.text = "Salvar Progresso"
		btn_salvar.custom_minimum_size = Vector2(240, 40)
		if not btn_salvar.pressed.is_connected(_on_botao_salvar_pressed):
			btn_salvar.pressed.connect(_on_botao_salvar_pressed)

	if btn_menu:
		btn_menu.text = "Sair do Jogo"
		btn_menu.custom_minimum_size = Vector2(240, 40)
		if not btn_menu.pressed.is_connected(_on_botao_menu_pressed):
			btn_menu.pressed.connect(_on_botao_menu_pressed)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and Global.jogo_iniciado and not Global.em_dialogo:
		toggle_pause()

func toggle_pause() -> void:
	var novo_estado := not get_tree().paused
	get_tree().paused = novo_estado
	centro_dos_botoes.visible = novo_estado
	fundo_transparente.visible = novo_estado
	AudioFX.tocar("ui_click", 0.05, -3.0)

func _on_botao_salvar_pressed() -> void:
	Global.salvar_jogo()
	AudioFX.tocar("item", 0.03, -2.0)

func _on_botao_menu_pressed() -> void:
	get_tree().paused = false
	get_tree().quit()
