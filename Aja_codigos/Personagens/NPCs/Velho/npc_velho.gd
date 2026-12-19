extends "res://Personagens/NPCs/npc_base.gd"

func _ready() -> void:
	nome_npc = "Sábio de Skar"
	falas = [
		"Apenas unindo os quatro Fragmentos de Skar você poderá enfrentar o usurpador.",
		"O Fogo queima inimigos, o Gelo os desacelera, o Raio atravessa alvos e a Água empurra todos para longe."
	]
	super._ready()

func _preparar_falas() -> Array:
	if not Global.velho_curou and _player:
		var hc = _player.get_node_or_null("Componente_Vida")
		if hc and hc.vida_atual < hc.vida_maxima:
			Global.velho_curou = true
			hc.curar(hc.vida_maxima)
			AudioFX.tocar("cura", 0.02, 0.0)
			EfeitosVisuais.criar_anel_expansao(get_tree(), _player.global_position + Vector2(0, 22), Color(0.4, 1.0, 0.6), 48.0)
			return [
				"Você está ferida, jovem guardiã. Deixe-me restaurar suas forças...",
				"Sua vida foi completamente restaurada! Que Skar ilumine sua jornada."
			]
	if Global.fragmentos_coletados.size() >= 4:
		return [
			"Incrível! Você reuniu todos os Fragmentos de Skar!",
			"A Lâmina Final agora brilha em suas mãos. O Reino de Nix está salvo!"
		]
	var faltam := 4 - Global.fragmentos_coletados.size()
	return [
		"Ainda faltam %d Fragmento(s) de Skar para completar a lenda." % faltam,
		"Explore o Norte, o Leste, o Sul e o Extremo Leste. Os cristais brilham no seu minimapa [M]!"
	]
