extends Node2D

# Construtor e decorador procedural do mundo de Aja (com Y-Sort, colisões e zero risco ao TileMapLayer)
var _tex_casas: Texture2D = preload("res://Mapa/premade_buildings_demo.png")
var _tex_arvores: Texture2D = preload("res://Mapa/Premium_Trees_Black_Outline.png")
var _tex_inverno: Texture2D = preload("res://Mapa/winter items.png")
var _tex_overworld: Texture2D = preload("res://Mapa/Overworld.png")
var _tex_castelo_real: Texture2D = preload("res://Mapa/pixellab-castle-1779056925023.png")
var _tex_castelo_floresta: Texture2D = preload("res://Mapa/pixellab-florest-castle-1779057249886.png")
var _tex_castelos_gelo: Texture2D = preload("res://Mapa/pixellab-castel-2d-ice-1782592093905.png")
var _tex_castelo_fogo: Texture2D = preload("res://Mapa/Mapa_fogo/castelo_de_fogo.png")

var _script_prop: GDScript = preload("res://Mapa/PropDestrutivel.gd")
var _script_placa: GDScript = preload("res://Mapa/PlacaInterativa.gd")
var _script_fx: GDScript = preload("res://Mapa/FogueiraAnimada.gd")

# AtlasTexture recortes pixel-perfeitos
var _at_chale: AtlasTexture
var _at_casa_l: AtlasTexture
var _at_mansao: AtlasTexture
var _at_mercado: AtlasTexture
var _at_casa_neve: AtlasTexture
var _at_pinheiro_neve1: AtlasTexture
var _at_pinheiro_neve2: AtlasTexture
var _at_arbusto_neve: AtlasTexture
var _at_gato_neve: AtlasTexture
var _at_bonecos_neve: Array[AtlasTexture] = []
var _at_castelos_gelo: Array[AtlasTexture] = []
var _at_arvores_verdes: Array[AtlasTexture] = []
var _at_arvores_secas: Array[AtlasTexture] = []
var _at_broto: AtlasTexture
var _at_toco: AtlasTexture

var _camada_chao: Node2D
var _camada_objetos: Node2D
var _zonas_ocupadas: Array[Rect2] = []
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 4242
	_preparar_atlas()

	_camada_chao = Node2D.new()
	_camada_chao.name = "DecoracaoChao"
	_camada_chao.z_index = -1
	add_child(_camada_chao)

	_camada_objetos = Node2D.new()
	_camada_objetos.name = "EstruturasYsort"
	_camada_objetos.y_sort_enabled = true
	add_child(_camada_objetos)

	# Reserva spawn de Aja e região inicial dos NPCs para nunca bloquear o jogador
	_reservar_circulo(Vector2(726, 519), 115.0)

	_construir_praca_e_bairro_sul()
	_construir_castelo_norte()
	_construir_floresta_de_skar()
	_construir_entroncamento_leste()
	_construir_reino_do_gelo()
	_construir_reino_do_fogo()
	_construir_altares_fragmentos()
	_espalhar_natureza_e_detalhes()

func _atlas(tex: Texture2D, rect: Rect2) -> AtlasTexture:
	var a := AtlasTexture.new()
	a.atlas = tex
	a.region = rect
	return a

func _preparar_atlas() -> void:
	_at_chale = _atlas(_tex_casas, Rect2(33, 37, 94, 123))
	_at_casa_l = _atlas(_tex_casas, Rect2(161, 29, 158, 131))
	_at_mansao = _atlas(_tex_casas, Rect2(17, 181, 190, 123))
	_at_mercado = _atlas(_tex_overworld, Rect2(288, 359, 80, 82))

	_at_casa_neve = _atlas(_tex_inverno, Rect2(11, 0, 76, 92))
	_at_pinheiro_neve1 = _atlas(_tex_inverno, Rect2(60, 144, 36, 64))
	_at_pinheiro_neve2 = _atlas(_tex_inverno, Rect2(12, 160, 36, 48))
	_at_arbusto_neve = _atlas(_tex_inverno, Rect2(97, 179, 30, 21))
	_at_gato_neve = _atlas(_tex_inverno, Rect2(0, 105, 16, 20))
	_at_bonecos_neve = [
		_atlas(_tex_inverno, Rect2(16, 107, 16, 18)),
		_atlas(_tex_inverno, Rect2(32, 100, 16, 25)),
		_atlas(_tex_inverno, Rect2(48, 107, 16, 18)),
	]

	_at_castelos_gelo = [
		_atlas(_tex_castelos_gelo, Rect2(13, 5, 104, 109)),
		_atlas(_tex_castelos_gelo, Rect2(138, 17, 110, 95)),
		_atlas(_tex_castelos_gelo, Rect2(12, 138, 104, 106)),
		_atlas(_tex_castelos_gelo, Rect2(145, 143, 97, 99)),
	]

	_at_arvores_verdes = [
		_atlas(_tex_arvores, Rect2(392, 145, 46, 63)),
		_atlas(_tex_arvores, Rect2(455, 121, 48, 87)),
		_atlas(_tex_arvores, Rect2(392, 29, 45, 67)),
		_atlas(_tex_arvores, Rect2(456, 13, 45, 83)),
	]
	_at_arvores_secas = [
		_atlas(_tex_arvores, Rect2(140, 147, 39, 61)),
		_atlas(_tex_arvores, Rect2(200, 127, 44, 81)),
		_atlas(_tex_arvores, Rect2(203, 18, 40, 78)),
	]
	_at_broto = _atlas(_tex_arvores, Rect2(355, 176, 24, 32))
	_at_toco = _atlas(_tex_arvores, Rect2(100, 180, 21, 27))

func _reservar_circulo(pos: Vector2, raio: float) -> void:
	_zonas_ocupadas.append(Rect2(pos - Vector2(raio, raio), Vector2(raio * 2.0, raio * 2.0)))

func _esta_livre(pos: Vector2, margem: float = 36.0) -> bool:
	var r := Rect2(pos - Vector2(margem, margem), Vector2(margem * 2.0, margem * 2.0))
	for z in _zonas_ocupadas:
		if z.intersects(r):
			return false
	return true

func _construir_praca_e_bairro_sul() -> void:
	# Placa de boas-vindas visível logo abaixo do spawn de Aja!
	_adicionar_placa(Vector2(726, 646), "Praça de Nix", [
		"Bem-vinda à Praça Sul de Nix, Aja!",
		"Ao Sul: Bairro das Casas e Floresta de Skar. A Leste: Mercado, Reino do Gelo e Fortaleza de Fogo.",
		"Quebre arbustos, caixotes e vasos com sua espada [J] para achar moedas e flechas!"
	], false)

	# Praça pavimentada com fonte animada central
	_adicionar_caminho_pedras(Vector2(726, 640), Vector2(726, 1080), 42.0, 18.0)
	_adicionar_caminho_pedras(Vector2(470, 860), Vector2(1020, 860), 38.0, 18.0)
	_adicionar_fx(Vector2(726, 860), 2, Color(0.25, 0.72, 1.0), 1.0) # Fonte
	_reservar_circulo(Vector2(726, 860), 68.0)

	# 4 postes de luz dourados em volta da fonte
	for p in [Vector2(635, 810), Vector2(817, 810), Vector2(635, 920), Vector2(817, 920)]:
		_adicionar_fx(p, 1, Color(1.0, 0.85, 0.4), 1.0)

	# 3 casas medievais lindas formando um bairro vivo logo ao lado do spawn
	_adicionar_estrutura(_at_chale, Vector2(455, 790), Vector2(1.45, 1.45), Vector2(112, 74))
	_adicionar_estrutura(_at_casa_l, Vector2(1035, 800), Vector2(1.25, 1.25), Vector2(150, 74))
	_adicionar_estrutura(_at_mansao, Vector2(726, 1180), Vector2(1.3, 1.3), Vector2(205, 78))

	# Barraca do Mercado com suprimentos e objetos quebráveis
	_adicionar_estrutura(_at_mercado, Vector2(535, 1030), Vector2(1.35, 1.35), Vector2(96, 56))
	_adicionar_prop_destrutivel(Vector2(455, 1045), 1)
	_adicionar_prop_destrutivel(Vector2(482, 1052), 2)
	_adicionar_prop_destrutivel(Vector2(605, 1046), 1)
	_adicionar_prop_destrutivel(Vector2(628, 1036), 2)

	# Fogueira aconchegante perto das casas
	_adicionar_fx(Vector2(920, 1040), 0, Color(1.0, 0.55, 0.16), 1.05)
	_adicionar_prop_destrutivel(Vector2(965, 1030), 1)
	_adicionar_prop_destrutivel(Vector2(972, 1060), 2)

	# Canteiros de flores e arbustos cortáveis ao redor da praça
	_adicionar_flores_grupo(Vector2(650, 760), 8, 52.0)
	_adicionar_flores_grupo(Vector2(810, 760), 8, 52.0)
	_adicionar_flores_grupo(Vector2(590, 1140), 10, 62.0)
	_adicionar_flores_grupo(Vector2(860, 1140), 10, 62.0)
	for pos_arb in [Vector2(570, 880), Vector2(595, 905), Vector2(880, 885), Vector2(855, 912), Vector2(615, 1185), Vector2(835, 1185)]:
		_adicionar_prop_destrutivel(pos_arb, 0)

	# Pequeno lago sereno a Oeste da Praça
	_adicionar_fx(Vector2(300, 1020), 4, Color(0.2, 0.6, 0.9), 1.15)
	_reservar_circulo(Vector2(300, 1020), 75.0)
	_adicionar_flores_grupo(Vector2(300, 960), 7, 65.0)

func _construir_castelo_norte() -> void:
	# Cidadela Real de Nix na clareira Norte
	_adicionar_estrutura(_tex_castelo_real, Vector2(920, -640), Vector2(1.45, 1.45), Vector2(260, 120))
	_adicionar_fx(Vector2(760, -540), 1, Color(1.0, 0.85, 0.4), 1.0)
	_adicionar_fx(Vector2(1080, -540), 1, Color(1.0, 0.85, 0.4), 1.0)
	_adicionar_fx(Vector2(825, -510), 0, Color(1.0, 0.55, 0.16), 0.95)
	_adicionar_fx(Vector2(1015, -510), 0, Color(1.0, 0.55, 0.16), 0.95)
	_adicionar_placa(Vector2(920, -495), "Cidadela Real de Nix", [
		"Antigo lar da Guarda Real de Nix.",
		"Os corredores foram selados após o ataque do usurpador. Recolha os 4 Fragmentos de Skar!"
	], false)
	_adicionar_prop_destrutivel(Vector2(720, -515), 2)
	_adicionar_prop_destrutivel(Vector2(1120, -515), 2)

func _construir_floresta_de_skar() -> void:
	# Castelo da Floresta ao Sul
	_adicionar_estrutura(_tex_castelo_floresta, Vector2(1380, 1790), Vector2(1.45, 1.45), Vector2(240, 120))
	_adicionar_fx(Vector2(1240, 1890), 0, Color(1.0, 0.58, 0.18), 1.0)
	_adicionar_fx(Vector2(1520, 1890), 0, Color(1.0, 0.58, 0.18), 1.0)
	_adicionar_placa(Vector2(1380, 1935), "Castelo da Floresta", [
		"Fortaleza ancestral guardada pelo espírito verde de Skar.",
		"Aventureiros encontram poções e moedas escondidas nos arbustos desta mata!"
	], false)

	# Pequena aldeia florestal perto do Fragmento de Água (633, 1701)
	_adicionar_estrutura(_at_chale, Vector2(400, 1620), Vector2(1.35, 1.35), Vector2(104, 68))
	_adicionar_estrutura(_at_chale, Vector2(880, 1600), Vector2(1.35, 1.35), Vector2(104, 68))
	_adicionar_fx(Vector2(490, 1720), 0, Color(1.0, 0.55, 0.16), 0.95)
	_adicionar_fx(Vector2(1020, 1680), 4, Color(0.2, 0.6, 0.9), 1.3)
	_reservar_circulo(Vector2(1020, 1680), 85.0)
	_adicionar_caminho_pedras(Vector2(440, 1690), Vector2(1320, 1870), 34.0, 16.0)
	_adicionar_flores_grupo(Vector2(633, 1701), 16, 120.0)
	for pos_p in [Vector2(465, 1660), Vector2(815, 1650), Vector2(842, 1662), Vector2(1180, 1760), Vector2(1210, 1785)]:
		_adicionar_prop_destrutivel(pos_p, _rng.randi_range(0, 2))

func _construir_entroncamento_leste() -> void:
	# Vila do Entroncamento na grande clareira Leste (caminho para o Gelo e o Fogo!)
	_adicionar_caminho_pedras(Vector2(2400, 820), Vector2(4550, 820), 44.0, 20.0)
	_adicionar_estrutura(_at_mansao, Vector2(2880, 620), Vector2(1.3, 1.3), Vector2(205, 78))
	_adicionar_estrutura(_at_casa_l, Vector2(3350, 640), Vector2(1.25, 1.25), Vector2(150, 74))
	_adicionar_estrutura(_at_mercado, Vector2(3100, 960), Vector2(1.4, 1.4), Vector2(98, 56))
	_adicionar_fx(Vector2(3100, 820), 0, Color(1.0, 0.55, 0.16), 1.15)
	_adicionar_fx(Vector2(2980, 790), 1, Color(1.0, 0.85, 0.4), 1.0)
	_adicionar_fx(Vector2(3220, 790), 1, Color(1.0, 0.85, 0.4), 1.0)
	_adicionar_fx(Vector2(3540, 1020), 4, Color(0.2, 0.6, 0.9), 1.25)
	_reservar_circulo(Vector2(3540, 1020), 82.0)

	_adicionar_placa(Vector2(3100, 745), "Vila do Entroncamento", [
		"← Oeste: Vila de Nix e Floresta de Skar",
		"→ Leste: Reino do Gelo (Cidadela Glacial)  |  ↗ Nordeste: Fortaleza do Fogo"
	], false)

	for pos_p in [Vector2(3020, 975), Vector2(3045, 992), Vector2(3175, 975), Vector2(3202, 965), Vector2(2790, 700), Vector2(3440, 705)]:
		_adicionar_prop_destrutivel(pos_p, _rng.randi_range(1, 2))

	# Posto avançado perto do Fragmento de Fogo (4008, 1442)
	_adicionar_estrutura(_at_chale, Vector2(3820, 1320), Vector2(1.35, 1.35), Vector2(104, 68))
	_adicionar_fx(Vector2(3920, 1420), 0, Color(1.0, 0.42, 0.12), 1.15)
	_adicionar_fx(Vector2(4100, 1420), 0, Color(1.0, 0.42, 0.12), 1.15)

func _construir_reino_do_gelo() -> void:
	# 4 Castelos de Gelo distintos + Aldeia Nevada dentro de Cenario_Gelo (4648..10744)
	_adicionar_estrutura(_at_castelos_gelo[0], Vector2(5600, 180), Vector2(2.2, 2.2), Vector2(190, 100))
	_adicionar_estrutura(_at_castelos_gelo[1], Vector2(7400, -450), Vector2(2.2, 2.2), Vector2(195, 95))
	_adicionar_estrutura(_at_castelos_gelo[2], Vector2(6800, 1450), Vector2(2.1, 2.1), Vector2(180, 95))
	_adicionar_estrutura(_at_castelos_gelo[3], Vector2(8800, 620), Vector2(2.2, 2.2), Vector2(180, 95))

	# Aldeia de Neve aconchegante
	var casas_neve := [Vector2(5320, 820), Vector2(5660, 860), Vector2(6050, 740), Vector2(7900, 980), Vector2(8280, 1040)]
	for cn in casas_neve:
		_adicionar_estrutura(_at_casa_neve, cn, Vector2(1.85, 1.85), Vector2(120, 72))
		_adicionar_fx(cn + Vector2(90, 62), 0, Color(1.0, 0.65, 0.25), 0.9)

	# Bonecos de neve & Gato de neve adoráveis!
	var bonecos_pos := [Vector2(5440, 885), Vector2(5520, 895), Vector2(5760, 920), Vector2(6160, 810), Vector2(8020, 1055)]
	for i in range(bonecos_pos.size()):
		var tex_b: Texture2D = _at_gato_neve if i == 1 else _at_bonecos_neve[i % _at_bonecos_neve.size()]
		_adicionar_sprite_estatico(tex_b, bonecos_pos[i], Vector2(2.2, 2.2), false)

	_adicionar_placa(Vector2(5480, 740), "Reino do Gelo", [
		"As neves eternas protegem o Palácio de Cristal.",
		"Use magia de Fogo [1] para causar queimaduras nos inimigos glaciais!"
	], true)

	# Pinheiros nevados e arbustos com neve espalhados
	for i in range(52):
		var px := _rng.randf_range(4850.0, 9800.0)
		var py := _rng.randf_range(-950.0, 2250.0)
		var pos := Vector2(px, py)
		if not _esta_livre(pos, 75.0):
			continue
		var tex_p: Texture2D = _at_pinheiro_neve1 if i % 2 == 0 else _at_pinheiro_neve2
		_adicionar_estrutura(tex_p, pos, Vector2(1.85, 1.85), Vector2(24, 18))
		if i % 3 == 0:
			_adicionar_sprite_estatico(_at_arbusto_neve, pos + Vector2(_rng.randf_range(-42, 42), 26), Vector2(1.5, 1.5), false)

func _construir_reino_do_fogo() -> void:
	# Fortaleza de Fogo dentro de Grama_Cenario_Fogo (9312..14080, -3473..-769)
	_adicionar_estrutura(_tex_castelo_fogo, Vector2(11550, -2100), Vector2(1.55, 1.55), Vector2(420, 140))
	for offset in [Vector2(-240, 110), Vector2(240, 110), Vector2(-120, 160), Vector2(120, 160)]:
		_adicionar_fx(Vector2(11550, -2100) + offset, 0, Color(1.0, 0.36, 0.08), 1.45)

	_adicionar_placa(Vector2(11550, -1870), "Fortaleza de Fogo", [
		"A cidadela flamejante do usurpador!",
		"Cuidado com as rajadas de fogo — use magia de Água [4] ou Gelo [2] para se proteger!"
	], false)

	# Árvores secas e braseiros vulcânicos espalhados
	for i in range(38):
		var px := _rng.randf_range(9550.0, 13450.0)
		var py := _rng.randf_range(-3150.0, -1020.0)
		var pos := Vector2(px, py)
		if not _esta_livre(pos, 85.0):
			continue
		var tex_s: Texture2D = _at_arvores_secas[i % _at_arvores_secas.size()]
		_adicionar_estrutura(tex_s, pos, Vector2(1.35, 1.35), Vector2(22, 16))
		if i % 5 == 0:
			_adicionar_fx(pos + Vector2(36, 20), 0, Color(1.0, 0.38, 0.08), 1.05)

func _construir_altares_fragmentos() -> void:
	var altares := {
		Global.Elemento.RAIO: Vector2(931, -421),
		Global.Elemento.GELO: Vector2(2334, 673),
		Global.Elemento.AGUA: Vector2(633, 1701),
		Global.Elemento.FOGO: Vector2(4008, 1442),
	}
	for id_elem in altares.keys():
		var cor: Color = Global.ELEMENTOS_INFO[id_elem]["cor_clara"]
		_adicionar_fx(altares[id_elem], 3, cor, 1.15)
		_reservar_circulo(altares[id_elem], 58.0)

func _espalhar_natureza_e_detalhes() -> void:
	# Bosques de árvores variadas, brotos, tocos, arbustos destrutíveis e flores na área central/floresta/leste
	var regioes := [
		Rect2(-220, 620, 2600, 1550),
		Rect2(2450, -350, 2050, 2400),
		Rect2(250, -680, 1800, 260),
	]
	for reg in regioes:
		for _i in range(44):
			var pos := Vector2(
				_rng.randf_range(reg.position.x, reg.end.x),
				_rng.randf_range(reg.position.y, reg.end.y)
			)
			if not _esta_livre(pos, 72.0):
				continue
			var r := _rng.randf()
			if r < 0.62:
				var tex_a: Texture2D = _at_arvores_verdes[_rng.randi() % _at_arvores_verdes.size()]
				var esc := _rng.randf_range(1.15, 1.48)
				_adicionar_estrutura(tex_a, pos, Vector2(esc, esc), Vector2(24, 18))
			elif r < 0.78:
				_adicionar_prop_destrutivel(pos, 0) # Arbusto cortável!
			elif r < 0.88:
				_adicionar_sprite_estatico(_at_broto, pos, Vector2(1.2, 1.2), false)
			elif r < 0.94:
				_adicionar_sprite_estatico(_at_toco, pos, Vector2(1.25, 1.25), true)
			else:
				_adicionar_flores_grupo(pos, 7, 45.0)

func _adicionar_estrutura(tex: Texture2D, pos_base: Vector2, escala: Vector2, tam_colisao: Vector2) -> void:
	var corpo := StaticBody2D.new()
	corpo.position = pos_base
	corpo.collision_layer = 1
	corpo.collision_mask = 0

	var sp := Sprite2D.new()
	sp.texture = tex
	sp.scale = escala
	sp.centered = true
	var alt := tex.get_height() * escala.y
	sp.position = Vector2(0, -alt * 0.42)
	corpo.add_child(sp)

	var col := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = tam_colisao
	col.shape = sh
	col.position = Vector2(0, -tam_colisao.y * 0.25)
	corpo.add_child(col)

	_camada_objetos.add_child(corpo)
	var raio := maxf(tam_colisao.x, tam_colisao.y) * 0.62 + 28.0
	_reservar_circulo(pos_base, raio)

func _adicionar_sprite_estatico(tex: Texture2D, pos: Vector2, escala: Vector2, com_colisao: bool) -> void:
	if com_colisao:
		_adicionar_estrutura(tex, pos, escala, Vector2(18, 12))
		return
	var sp := Sprite2D.new()
	sp.texture = tex
	sp.position = pos
	sp.scale = escala
	sp.centered = true
	_camada_objetos.add_child(sp)

func _adicionar_prop_destrutivel(pos: Vector2, tipo_int: int) -> void:
	var prop := StaticBody2D.new()
	prop.position = pos
	prop.set_script(_script_prop)
	prop.set("tipo", tipo_int)
	_camada_objetos.add_child(prop)

func _adicionar_placa(pos: Vector2, titulo: String, msgs: Array[String], neve: bool) -> void:
	var placa := StaticBody2D.new()
	placa.position = pos
	placa.set_script(_script_placa)
	placa.set("titulo", titulo)
	placa.set("mensagens", msgs)
	placa.set("com_neve", neve)
	_camada_objetos.add_child(placa)
	_reservar_circulo(pos, 32.0)

func _adicionar_fx(pos: Vector2, estilo: int, cor: Color, esc: float) -> void:
	var fx := Node2D.new()
	fx.position = pos
	fx.set_script(_script_fx)
	fx.set("estilo", estilo)
	fx.set("cor_principal", cor)
	fx.set("escala_extra", esc)
	if estilo == 4 or estilo == 3:
		_camada_chao.add_child(fx)
	else:
		_camada_objetos.add_child(fx)

func _adicionar_caminho_pedras(inicio: Vector2, fim: Vector2, largura: float, passo: float) -> void:
	var dist := inicio.distance_to(fim)
	var dir := inicio.direction_to(fim)
	var perp := dir.orthogonal()
	var n := int(dist / passo)
	for i in range(n + 1):
		var base := inicio + dir * (float(i) * passo)
		for _j in range(2):
			var ped := ColorRect.new()
			var w := _rng.randf_range(12.0, 22.0)
			var h := _rng.randf_range(8.0, 14.0)
			ped.size = Vector2(w, h)
			ped.position = base + perp * _rng.randf_range(-largura * 0.45, largura * 0.45) - ped.size * 0.5
			var tom := _rng.randf_range(0.56, 0.72)
			ped.color = Color(tom, tom * 0.94, tom * 0.80, 0.55)
			_camada_chao.add_child(ped)

func _adicionar_flores_grupo(centro: Vector2, quantidade: int, raio: float) -> void:
	var cores := [
		Color(1.0, 0.88, 0.25),
		Color(1.0, 0.45, 0.62),
		Color(0.95, 0.95, 1.0),
		Color(0.55, 0.82, 1.0),
		Color(1.0, 0.62, 0.25),
	]
	for _i in range(quantidade):
		var fl := ColorRect.new()
		var t := _rng.randf_range(3.5, 5.5)
		fl.size = Vector2(t, t)
		var ang := _rng.randf_range(0.0, TAU)
		var d := _rng.randf_range(8.0, raio)
		fl.position = centro + Vector2(cos(ang), sin(ang)) * d
		fl.color = cores[_rng.randi() % cores.size()]
		_camada_chao.add_child(fl)
