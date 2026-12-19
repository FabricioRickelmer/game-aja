extends Sprite2D

func _ready() -> void:
	visible = false
	Global.alternar_inventario.connect(_alternar)
	Global.inventario_mudou.connect(_atualizar)
	call_deferred("_centralizar")
	_atualizar()

func _centralizar() -> void:
	var vp := get_viewport_rect().size
	global_position = vp * 0.5

func _alternar() -> void:
	if not Global.jogo_iniciado or Global.em_dialogo:
		return
	_centralizar()
	visible = not visible
	_atualizar()
	AudioFX.tocar("ui_click", 0.05, -4.0)

func _atualizar() -> void:
	# Funciona tanto com inventario.tscn (QuantFlecha) quanto Interface/inventario.tscn (NomeFlecha)
	var lbl_pocao: Label = get_node_or_null("Pocao/Nomepocao")
	if lbl_pocao:
		lbl_pocao.text = str(Global.pocao)

	var lbl_flecha: Label = get_node_or_null("Flecha/QuantFlecha")
	if lbl_flecha == null:
		lbl_flecha = get_node_or_null("Flecha/NomeFlecha")
	if lbl_flecha:
		lbl_flecha.text = str(Global.flecha)

	var lbl_machado: Label = get_node_or_null("Machado/NomedaArma2")
	if lbl_machado:
		lbl_machado.text = str(Global.machado)

	var lbl_arco: Label = get_node_or_null("Arco/NomedoArco")
	if lbl_arco:
		lbl_arco.text = "1" if Global.tem_arco else "0"

	# Esmaece itens que Aja ainda não possui (em vez de mostrar tudo como 999)
	_atualizar_slot("Espada", Global.tem_espada)
	_atualizar_slot("Arco", Global.tem_arco)
	_atualizar_slot("escudo", Global.tem_escudo)
	_atualizar_slot("Machado", Global.tem_machado)
	_atualizar_slot("ArmaFinal", Global.tem_arma_final)
	_atualizar_slot("Pocao", Global.pocao > 0)
	_atualizar_slot("Flecha", Global.flecha > 0)
	_atualizar_slot("Elmo", Global.fragmentos_coletados.size() >= 2)
	_atualizar_slot("Armadura2", Global.fragmentos_coletados.size() >= 3)

func _atualizar_slot(nome_no: String, desbloqueado: bool) -> void:
	var n := get_node_or_null(nome_no)
	if n and n is CanvasItem:
		n.modulate = Color.WHITE if desbloqueado else Color(0.28, 0.28, 0.34, 0.45)
