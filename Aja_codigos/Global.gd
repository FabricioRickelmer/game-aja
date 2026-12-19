extends Node

signal inventario_mudou
signal moedas_mudaram(total: int)
signal elemento_mudou(elemento: int)
signal energia_mudou(mana: float, mana_max: float, estamina: float, estamina_max: float)
signal fragmentos_mudaram(coletados: Array)
signal estatisticas_mudaram
signal mensagem_sistema(texto: String, cor: Color)
signal dialogo_iniciado(nome_npc: String, falas: Array)
signal dialogo_finalizado
signal jogo_comecou
signal game_over_acionado
signal vitoria_acionada
signal alternar_minimapa
signal alternar_inventario

enum Elemento { FOGO, GELO, RAIO, AGUA }

const CAMINHO_SAVE := "user://aja_save.cfg"

const ELEMENTOS_INFO := {
	Elemento.FOGO: {
		"nome": "Fogo",
		"cor": Color(1.0, 0.42, 0.16, 1.0),
		"cor_clara": Color(1.0, 0.80, 0.35, 1.0),
		"custo_mana": 18.0,
		"som": "magia_fogo",
		"descricao": "Bola de fogo que queima inimigos"
	},
	Elemento.GELO: {
		"nome": "Gelo",
		"cor": Color(0.32, 0.82, 1.0, 1.0),
		"cor_clara": Color(0.78, 0.96, 1.0, 1.0),
		"custo_mana": 16.0,
		"som": "magia_gelo",
		"descricao": "Lança glacial que desacelera inimigos"
	},
	Elemento.RAIO: {
		"nome": "Raio",
		"cor": Color(1.0, 0.92, 0.25, 1.0),
		"cor_clara": Color(1.0, 1.0, 0.78, 1.0),
		"custo_mana": 22.0,
		"som": "magia_raio",
		"descricao": "Relâmpago veloz de alto impacto"
	},
	Elemento.AGUA: {
		"nome": "Água",
		"cor": Color(0.24, 0.56, 1.0, 1.0),
		"cor_clara": Color(0.65, 0.85, 1.0, 1.0),
		"custo_mana": 20.0,
		"som": "magia_agua",
		"descricao": "Onda tripla que repele inimigos"
	}
}

# Equipamentos e inventário
var tem_espada: bool = true
var tem_arco: bool = true
var tem_escudo: bool = false
var tem_machado: bool = false
var tem_arma_final: bool = false
var espada: int = 1
var arco: int = 1
var machado: int = 0
var pocao: int = 3
var flecha: int = 20
var moedas: int = 0

# Progressão & Skar
var fragmentos_coletados: Array[int] = [] # IDs 0..3 (Fogo, Gelo, Raio, Água)
var inimigos_derrotados: int = 0
var dano_espada_base: int = 5
var vida_maxima_base: int = 20
var vida_atual_salva: int = 20

# Recursos
var elemento_atual: int = Elemento.FOGO
var mana_maxima: float = 100.0
var mana_atual: float = 100.0
var estamina_maxima: float = 100.0
var estamina_atual: float = 100.0

# Estado da partida
var jogo_iniciado: bool = false
var em_dialogo: bool = false
var vitoria_exibida: bool = false
var velho_curou: bool = false
var soldado_deu_flechas: bool = false
var posicao_salva: Vector2 = Vector2.ZERO
var tem_posicao_salva: bool = false
var bioma_atual: String = "Reino de Nix"

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func reiniciar_novo_jogo() -> void:
	tem_espada = true
	tem_arco = true
	tem_escudo = false
	tem_machado = false
	tem_arma_final = false
	espada = 1
	arco = 1
	machado = 0
	pocao = 3
	flecha = 20
	moedas = 0
	fragmentos_coletados.clear()
	inimigos_derrotados = 0
	dano_espada_base = 5
	vida_maxima_base = 20
	vida_atual_salva = 20
	elemento_atual = Elemento.FOGO
	mana_atual = mana_maxima
	estamina_atual = estamina_maxima
	em_dialogo = false
	vitoria_exibida = false
	velho_curou = false
	soldado_deu_flechas = false
	tem_posicao_salva = false
	bioma_atual = "Reino de Nix"
	emitir_tudo()

func emitir_tudo() -> void:
	inventario_mudou.emit()
	moedas_mudaram.emit(moedas)
	elemento_mudou.emit(elemento_atual)
	energia_mudou.emit(mana_atual, mana_maxima, estamina_atual, estamina_maxima)
	fragmentos_mudaram.emit(fragmentos_coletados)
	estatisticas_mudaram.emit()

func selecionar_elemento(novo_elemento: int) -> void:
	if novo_elemento < 0 or novo_elemento > 3:
		return
	if elemento_atual != novo_elemento:
		elemento_atual = novo_elemento
		elemento_mudou.emit(elemento_atual)
		var info: Dictionary = ELEMENTOS_INFO[elemento_atual]
		notificar("Elemento: " + str(info["nome"]), info["cor_clara"])
		if has_node("/root/AudioFX"):
			AudioFX.tocar("ui_click", 0.08, -4.0)

func info_elemento_atual() -> Dictionary:
	return ELEMENTOS_INFO[elemento_atual]

func adicionar_pocao(qtd: int = 1) -> void:
	pocao = maxi(0, pocao + qtd)
	inventario_mudou.emit()

func adicionar_flecha(qtd: int = 1) -> void:
	flecha = maxi(0, flecha + qtd)
	inventario_mudou.emit()

func adicionar_moedas(qtd: int = 1) -> void:
	moedas = maxi(0, moedas + qtd)
	moedas_mudaram.emit(moedas)

func coletar_fragmento(id_fragmento: int) -> void:
	if id_fragmento in fragmentos_coletados:
		return
	fragmentos_coletados.append(id_fragmento)
	fragmentos_coletados.sort()
	# Cada fragmento fortalece Aja!
	dano_espada_base += 2
	mana_maxima += 15.0
	mana_atual = mana_maxima
	var info: Dictionary = ELEMENTOS_INFO.get(id_fragmento, ELEMENTOS_INFO[Elemento.FOGO])
	notificar("Fragmento de Skar (%s) obtido! +2 Dano" % info["nome"], info["cor_clara"])
	fragmentos_mudaram.emit(fragmentos_coletados)
	energia_mudou.emit(mana_atual, mana_maxima, estamina_atual, estamina_maxima)
	inventario_mudou.emit()
	estatisticas_mudaram.emit()
	if has_node("/root/AudioFX"):
		AudioFX.tocar("fragmento", 0.0, 2.0)

	if fragmentos_coletados.size() >= 4 and not vitoria_exibida:
		vitoria_exibida = true
		tem_arma_final = true
		dano_espada_base += 5
		if has_node("/root/AudioFX"):
			AudioFX.tocar("vitoria", 0.0, 2.0)
		vitoria_acionada.emit()

func registrar_inimigo_derrotado() -> void:
	inimigos_derrotados += 1
	estatisticas_mudaram.emit()
	if inimigos_derrotados == 10 and not tem_escudo:
		tem_escudo = true
		notificar("Conquista: Escudo de Nix desbloqueado!", Color(0.5, 0.9, 1.0))
		inventario_mudou.emit()

func notificar(texto: String, cor: Color = Color(1.0, 0.95, 0.78)) -> void:
	mensagem_sistema.emit(texto, cor)

func tem_save() -> bool:
	return FileAccess.file_exists(CAMINHO_SAVE)

func salvar_jogo(player: Node2D = null) -> bool:
	var cfg := ConfigFile.new()
	cfg.set_value("inventario", "tem_espada", tem_espada)
	cfg.set_value("inventario", "tem_arco", tem_arco)
	cfg.set_value("inventario", "tem_escudo", tem_escudo)
	cfg.set_value("inventario", "tem_machado", tem_machado)
	cfg.set_value("inventario", "tem_arma_final", tem_arma_final)
	cfg.set_value("inventario", "pocao", pocao)
	cfg.set_value("inventario", "flecha", flecha)
	cfg.set_value("inventario", "moedas", moedas)
	cfg.set_value("progresso", "fragmentos", fragmentos_coletados)
	cfg.set_value("progresso", "inimigos_derrotados", inimigos_derrotados)
	cfg.set_value("progresso", "dano_espada_base", dano_espada_base)
	cfg.set_value("progresso", "elemento_atual", elemento_atual)
	cfg.set_value("progresso", "velho_curou", velho_curou)
	cfg.set_value("progresso", "soldado_deu_flechas", soldado_deu_flechas)

	if player == null and get_tree().current_scene:
		player = get_tree().current_scene.find_child("Aja", true, false)
	if player:
		cfg.set_value("player", "pos_x", player.global_position.x)
		cfg.set_value("player", "pos_y", player.global_position.y)
		var hc = player.get_node_or_null("Componente_Vida")
		if hc:
			cfg.set_value("player", "vida_atual", hc.vida_atual)
			cfg.set_value("player", "vida_maxima", hc.vida_maxima)

	var err := cfg.save(CAMINHO_SAVE)
	if err == OK:
		notificar("Jogo salvo com sucesso!", Color(0.55, 1.0, 0.65))
		return true
	notificar("Erro ao salvar o jogo.", Color(1.0, 0.45, 0.45))
	return false

func carregar_jogo() -> bool:
	if not tem_save():
		return false
	var cfg := ConfigFile.new()
	if cfg.load(CAMINHO_SAVE) != OK:
		return false
	tem_espada = bool(cfg.get_value("inventario", "tem_espada", true))
	tem_arco = bool(cfg.get_value("inventario", "tem_arco", true))
	tem_escudo = bool(cfg.get_value("inventario", "tem_escudo", false))
	tem_machado = bool(cfg.get_value("inventario", "tem_machado", false))
	tem_arma_final = bool(cfg.get_value("inventario", "tem_arma_final", false))
	pocao = int(cfg.get_value("inventario", "pocao", 3))
	flecha = int(cfg.get_value("inventario", "flecha", 20))
	moedas = int(cfg.get_value("inventario", "moedas", 0))

	fragmentos_coletados.clear()
	var frags = cfg.get_value("progresso", "fragmentos", [])
	for f in frags:
		fragmentos_coletados.append(int(f))
	inimigos_derrotados = int(cfg.get_value("progresso", "inimigos_derrotados", 0))
	dano_espada_base = int(cfg.get_value("progresso", "dano_espada_base", 5))
	elemento_atual = int(cfg.get_value("progresso", "elemento_atual", 0))
	velho_curou = bool(cfg.get_value("progresso", "velho_curou", false))
	soldado_deu_flechas = bool(cfg.get_value("progresso", "soldado_deu_flechas", false))

	if cfg.has_section_key("player", "pos_x"):
		posicao_salva = Vector2(
			float(cfg.get_value("player", "pos_x", 726.0)),
			float(cfg.get_value("player", "pos_y", 519.0))
		)
		tem_posicao_salva = true
	vida_atual_salva = int(cfg.get_value("player", "vida_atual", 20))
	vida_maxima_base = int(cfg.get_value("player", "vida_maxima", 20))
	mana_maxima = 100.0 + fragmentos_coletados.size() * 15.0
	mana_atual = mana_maxima
	estamina_atual = estamina_maxima
	emitir_tudo()
	return true
