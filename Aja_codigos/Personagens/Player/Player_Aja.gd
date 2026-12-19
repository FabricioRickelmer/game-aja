extends CharacterBody2D

const VELOCIDADE_BASE := 240.0
const VELOCIDADE_DASH := 620.0
const DURACAO_DASH := 0.18
const CUSTO_DASH := 28.0
const REGEN_MANA := 9.0
const REGEN_ESTAMINA := 26.0
const ACELERACAO := 1800.0
const DESACELERACAO := 1900.0

enum Estados { NORMAL, ATACANDO, ATIRANDO, DASH, MORTO }
var estado_atual: Estados = Estados.NORMAL

var animacao_direcao: String = "andar_baixo"
var direcao_disparo: Vector2 = Vector2.DOWN
var posicao_inicial: Vector2

# Combate & game feel
var _knockback_vel: Vector2 = Vector2.ZERO
var _combo_indice: int = 0
var _tempo_reset_combo: float = 0.0
var _cooldown_ataque: float = 0.0
var _cooldown_arco: float = 0.0
var _cooldown_magia: float = 0.0
var _cooldown_dash: float = 0.0
var _tempo_dash_restante: float = 0.0
var _direcao_dash: Vector2 = Vector2.DOWN
var _tempo_ghost: float = 0.0
var _tempo_passo: float = 0.0
var _piscar_invencivel: float = 0.0
var _usando_espada_visivel: bool = false

# Câmera & shake
var _shake_intensidade: float = 0.0
var _shake_duracao: float = 0.0
var _shake_tempo: float = 0.0

# Tutorial contextual
var tutorial_cura_visto: bool = false
var _bioma_ultimo: String = ""

@onready var som_passos: AudioStreamPlayer2D = get_node_or_null("SomPassos")
@onready var som_cura: AudioStreamPlayer2D = get_node_or_null("SomCura")
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var health_comp: HealthComponent = $Componente_Vida
@onready var caixa_tutorial: Label = get_node_or_null("CaixaTutorial")
@onready var anim_player: AnimationPlayer = get_node_or_null("AnimationPlayer")
@onready var pivot_arma: Node2D = $Pivot_Arma
@onready var hitbox_espada: HitboxComponent = get_node_or_null("Pivot_Arma/Hitbox_Espada")
@onready var shape_espada: CollisionShape2D = get_node_or_null("Pivot_Arma/Hitbox_Espada/CollisionShape2D")
@onready var camera: Camera2D = get_node_or_null("Camera")
@onready var sprite_arma: Sprite2D = get_node_or_null("Pivot_Arma/Sprite2D")

var cena_projetil: PackedScene = preload("res://Testes/Projetil.tscn")
var textura_flecha: Texture2D = preload("res://Itens/32x32/Flecha.png")
var textura_orbe: Texture2D = preload("res://Combate/Projetil.png")
var textura_arma_final: Texture2D = preload("res://Itens/32x32/ArmaFinal.png")

func _ready() -> void:
	add_to_group("Aja")
	posicao_inicial = global_position

	if Global.tem_posicao_salva:
		global_position = Global.posicao_salva

	if camera:
		camera.position_smoothing_enabled = true
		camera.position_smoothing_speed = 7.5
		camera.zoom = Vector2(1.75, 1.75)

	if health_comp:
		health_comp.e_player = true
		health_comp.tempo_invencibilidade = 0.75
		health_comp.vida_maxima = Global.vida_maxima_base
		health_comp.vida_atual = clampi(Global.vida_atual_salva, 1, health_comp.vida_maxima)
		health_comp.sofreu_dano.connect(_on_sofreu_dano)
		health_comp.vida_mudou.emit(health_comp.vida_atual)

	if shape_espada:
		shape_espada.disabled = true
	if pivot_arma:
		pivot_arma.visible = false
	if caixa_tutorial:
		caixa_tutorial.visible = false

	Global.elemento_mudou.connect(_on_elemento_mudou)
	Global.inventario_mudou.connect(_atualizar_visual_espada)
	_atualizar_visual_espada()

func _atualizar_visual_espada() -> void:
	if sprite_arma and Global.tem_arma_final:
		sprite_arma.texture = textura_arma_final

func _on_elemento_mudou(_elem: int) -> void:
	var info: Dictionary = Global.info_elemento_atual()
	EfeitosVisuais.criar_anel_expansao(get_tree(), global_position + Vector2(0, 22), info["cor"], 28.0)

func _unhandled_input(event: InputEvent) -> void:
	if not Global.jogo_iniciado or Global.em_dialogo or estado_atual == Estados.MORTO:
		return
	if get_tree().paused:
		return

	# Cliques do mouse para atacar / mirar
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_apontar_para_mouse()
			if estado_atual == Estados.NORMAL and _cooldown_ataque <= 0.0:
				atacar_espada()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_apontar_para_mouse()
			if estado_atual == Estados.NORMAL and _cooldown_arco <= 0.0:
				atirar_arco()
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			Global.selecionar_elemento((Global.elemento_atual + 1) % 4)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			Global.selecionar_elemento((Global.elemento_atual + 3) % 4)

func _apontar_para_mouse() -> void:
	var dir_mouse := (get_global_mouse_position() - (global_position + Vector2(0, 24))).normalized()
	if dir_mouse != Vector2.ZERO:
		direcao_disparo = dir_mouse
		atualizar_animacao_por_direcao(dir_mouse)

func _physics_process(delta: float) -> void:
	_atualizar_camera_shake(delta)

	if not Global.jogo_iniciado or Global.em_dialogo or estado_atual == Estados.MORTO:
		velocity = velocity.move_toward(Vector2.ZERO, DESACELERACAO * delta)
		move_and_slide()
		if sprite and sprite.is_playing():
			sprite.stop()
			sprite.frame = 0
		return

	# Cooldowns e regeneração
	_cooldown_ataque = maxf(0.0, _cooldown_ataque - delta)
	_cooldown_arco = maxf(0.0, _cooldown_arco - delta)
	_cooldown_magia = maxf(0.0, _cooldown_magia - delta)
	_cooldown_dash = maxf(0.0, _cooldown_dash - delta)
	if _tempo_reset_combo > 0.0:
		_tempo_reset_combo -= delta
		if _tempo_reset_combo <= 0.0:
			_combo_indice = 0

	var energia_antes_m := Global.mana_atual
	var energia_antes_e := Global.estamina_atual
	Global.mana_atual = minf(Global.mana_maxima, Global.mana_atual + REGEN_MANA * delta)
	if estado_atual != Estados.DASH:
		Global.estamina_atual = minf(Global.estamina_maxima, Global.estamina_atual + REGEN_ESTAMINA * delta)
	if not is_equal_approx(energia_antes_m, Global.mana_atual) or not is_equal_approx(energia_antes_e, Global.estamina_atual):
		Global.energia_mudou.emit(Global.mana_atual, Global.mana_maxima, Global.estamina_atual, Global.estamina_maxima)

	# Efeito visual de invencibilidade
	if health_comp and health_comp.invencivel and estado_atual != Estados.DASH:
		_piscar_invencivel += delta * 24.0
		sprite.modulate.a = 0.45 if int(_piscar_invencivel) % 2 == 0 else 1.0
	else:
		sprite.modulate.a = 1.0

	_checar_atalhos_globais()

	match estado_atual:
		Estados.NORMAL:
			processar_movimento(delta)
			checar_acoes()
		Estados.ATACANDO, Estados.ATIRANDO:
			velocity = velocity.move_toward(Vector2.ZERO, DESACELERACAO * delta * 0.7)
		Estados.DASH:
			processar_dash(delta)

	# Aplica knockback amortecido
	if _knockback_vel.length() > 12.0:
		velocity += _knockback_vel
		_knockback_vel = _knockback_vel.move_toward(Vector2.ZERO, 950.0 * delta)
	else:
		_knockback_vel = Vector2.ZERO

	move_and_slide()
	_atualizar_passos(delta)
	_atualizar_bioma()

func _checar_atalhos_globais() -> void:
	if Input.is_action_just_pressed("elemento_fogo"):
		Global.selecionar_elemento(Global.Elemento.FOGO)
	elif Input.is_action_just_pressed("elemento_gelo"):
		Global.selecionar_elemento(Global.Elemento.GELO)
	elif Input.is_action_just_pressed("elemento_raio"):
		Global.selecionar_elemento(Global.Elemento.RAIO)
	elif Input.is_action_just_pressed("elemento_agua"):
		Global.selecionar_elemento(Global.Elemento.AGUA)
	elif Input.is_action_just_pressed("minimapa"):
		Global.alternar_minimapa.emit()
	elif Input.is_action_just_pressed("inventario"):
		Global.alternar_inventario.emit()

func _ler_vetor_movimento() -> Vector2:
	var entrada := Input.get_vector("mover_esquerda", "mover_direita", "mover_cima", "mover_baixo")
	return entrada

func processar_movimento(delta: float) -> void:
	var entrada := _ler_vetor_movimento()
	if entrada != Vector2.ZERO:
		velocity = velocity.move_toward(entrada * VELOCIDADE_BASE, ACELERACAO * delta)
		atualizar_animacao_por_direcao(entrada)
		sprite.speed_scale = 1.65
		sprite.play(animacao_direcao)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, DESACELERACAO * delta)
		sprite.stop()
		sprite.frame = 0

func atualizar_animacao_por_direcao(dir: Vector2) -> void:
	direcao_disparo = dir.normalized()
	if absf(dir.x) > absf(dir.y):
		animacao_direcao = "andar_direita" if dir.x > 0.0 else "andar_esquerda"
	else:
		animacao_direcao = "andar_baixo" if dir.y > 0.0 else "andar_cima"

func checar_acoes() -> void:
	if Input.is_action_just_pressed("dash") and _cooldown_dash <= 0.0 and Global.estamina_atual >= CUSTO_DASH:
		iniciar_dash()
		return
	if Input.is_action_just_pressed("ataque_espada") and _cooldown_ataque <= 0.0:
		atacar_espada()
		return
	if Input.is_action_just_pressed("ataque_arco") and _cooldown_arco <= 0.0:
		atirar_arco()
		return
	if Input.is_action_just_pressed("magia_elemental") and _cooldown_magia <= 0.0:
		lancar_magia_elemental()
		return
	if Input.is_action_just_pressed("usar_pocao"):
		checar_cura()
	if Input.is_action_just_pressed("interagir"):
		tentar_interagir_npc()

func iniciar_dash() -> void:
	var entrada := _ler_vetor_movimento()
	_direcao_dash = entrada.normalized() if entrada != Vector2.ZERO else direcao_disparo
	if _direcao_dash == Vector2.ZERO:
		_direcao_dash = Vector2.DOWN

	estado_atual = Estados.DASH
	_tempo_dash_restante = DURACAO_DASH
	_cooldown_dash = 0.42
	Global.estamina_atual = maxf(0.0, Global.estamina_atual - CUSTO_DASH)
	Global.energia_mudou.emit(Global.mana_atual, Global.mana_maxima, Global.estamina_atual, Global.estamina_maxima)

	if health_comp:
		health_comp.ativar_invencibilidade(DURACAO_DASH + 0.08)

	AudioFX.tocar("dash", 0.08, -2.0)
	EfeitosVisuais.criar_faiscas(get_tree(), global_position + Vector2(0, 34), Color(0.92, 0.9, 0.82, 0.8), 6)

func processar_dash(delta: float) -> void:
	_tempo_dash_restante -= delta
	velocity = _direcao_dash * VELOCIDADE_DASH
	_tempo_ghost -= delta
	if _tempo_ghost <= 0.0:
		_tempo_ghost = 0.04
		_spawnar_ghost()
	if _tempo_dash_restante <= 0.0:
		estado_atual = Estados.NORMAL
		velocity = _direcao_dash * VELOCIDADE_BASE * 0.45

func _spawnar_ghost() -> void:
	if sprite == null or sprite.sprite_frames == null:
		return
	var anim_nome := sprite.animation
	if not sprite.sprite_frames.has_animation(anim_nome):
		return
	var tex := sprite.sprite_frames.get_frame_texture(anim_nome, sprite.frame)
	if tex == null:
		return
	var g := Sprite2D.new()
	g.texture = tex
	g.global_position = sprite.global_position
	g.scale = sprite.scale
	g.modulate = Color(0.55, 0.88, 1.0, 0.55)
	g.z_index = z_index - 1
	get_tree().current_scene.add_child(g)
	var tw := g.create_tween()
	tw.tween_property(g, "modulate:a", 0.0, 0.22)
	tw.tween_callback(g.queue_free)

func atacar_espada() -> void:
	if not Global.tem_espada:
		Global.notificar("Você precisa de uma espada!", Color(1.0, 0.5, 0.4))
		AudioFX.tocar("ui_erro")
		return

	estado_atual = Estados.ATACANDO
	_cooldown_ataque = 0.24
	_tempo_reset_combo = 0.75
	_combo_indice = (_combo_indice % 3) + 1
	var eh_finalizador := _combo_indice == 3

	var dir := direcao_disparo if direcao_disparo != Vector2.ZERO else Vector2.DOWN
	var angulo_base := dir.angle()
	var centro_aja := global_position + Vector2(0, 24)

	# Configura dano da espada com bônus de combo
	if hitbox_espada:
		hitbox_espada.damage = Global.dano_espada_base + (3 if eh_finalizador else 0)
		hitbox_espada.knockback = 360.0 if eh_finalizador else 240.0
		hitbox_espada.e_do_inimigo = false
		hitbox_espada.elemento = -1

	# Micro impulso à frente
	velocity = dir * (260.0 if eh_finalizador else 170.0)

	# Mostra e varre a espada suavemente
	pivot_arma.position = Vector2(0, 24) + dir * 8.0
	pivot_arma.visible = true
	var arco_ini := angulo_base - (1.25 if _combo_indice % 2 == 1 else -1.25)
	var arco_fim := angulo_base + (1.25 if _combo_indice % 2 == 1 else -1.25)
	pivot_arma.rotation = arco_ini

	if shape_espada:
		shape_espada.disabled = false

	_criar_rastro_corte(centro_aja, angulo_base, eh_finalizador)
	AudioFX.tocar("espada_combo" if eh_finalizador else "espada", 0.09, -1.0)
	if eh_finalizador:
		aplicar_shake(3.5, 0.1)

	var tw := create_tween()
	tw.tween_property(pivot_arma, "rotation", arco_fim, 0.16 if not eh_finalizador else 0.21).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await tw.finished

	if shape_espada:
		shape_espada.disabled = true
	pivot_arma.visible = false
	pivot_arma.rotation = 0.0

	if estado_atual == Estados.ATACANDO:
		estado_atual = Estados.NORMAL

func _criar_rastro_corte(centro: Vector2, angulo: float, finalizador: bool) -> void:
	var corte := Node2D.new()
	corte.global_position = centro
	corte.rotation = angulo
	corte.z_index = 90
	var s := GDScript.new()
	var raio := 38.0 if finalizador else 30.0
	var cor_str := "Color(1.0, 0.88, 0.45, 0.9)" if finalizador else "Color(0.75, 0.94, 1.0, 0.85)"
	if Global.tem_arma_final:
		cor_str = "Color(1.0, 0.72, 1.0, 0.92)"
	s.source_code = """extends Node2D
var alpha: float = 1.0
func _draw() -> void:
	var c: Color = %s
	c.a *= alpha
	draw_arc(Vector2.ZERO, %.1f, -1.15, 1.15, 22, c, %.1f)
func _process(_d: float) -> void:
	queue_redraw()
""" % [cor_str, raio, 8.0 if finalizador else 5.5]
	s.reload()
	corte.set_script(s)
	get_tree().current_scene.add_child(corte)
	var tw := corte.create_tween()
	tw.tween_property(corte, "alpha", 0.0, 0.18)
	tw.tween_callback(corte.queue_free)

func atirar_arco() -> void:
	if Global.flecha <= 0:
		Global.notificar("Sem flechas! Colete mais pelo mapa ou derrote inimigos.", Color(1.0, 0.65, 0.35))
		AudioFX.tocar("ui_erro", 0.05, -2.0)
		_cooldown_arco = 0.25
		return

	estado_atual = Estados.ATIRANDO
	_cooldown_arco = 0.28
	Global.adicionar_flecha(-1)

	var dir := direcao_disparo if direcao_disparo != Vector2.ZERO else Vector2.DOWN
	var flecha = cena_projetil.instantiate()
	flecha.e_do_inimigo = false
	flecha.global_position = global_position + Vector2(0, 22) + dir * 16.0
	flecha.direcao = dir
	flecha.velocidade = 560.0
	flecha.dano = 4 + Global.fragmentos_coletados.size()
	flecha.knockback = 180.0
	flecha.elemento = -1
	flecha.cor_efeito = Color.WHITE
	get_tree().current_scene.add_child(flecha)
	if flecha.has_method("configurar_visual"):
		flecha.configurar_visual(textura_flecha, Vector2(0.72, 0.72), Color.WHITE)

	AudioFX.tocar("arco", 0.08, -1.0)
	await get_tree().create_timer(0.14).timeout
	if estado_atual == Estados.ATIRANDO:
		estado_atual = Estados.NORMAL

func lancar_magia_elemental() -> void:
	var elem := Global.elemento_atual
	var info: Dictionary = Global.ELEMENTOS_INFO[elem]
	var custo: float = float(info["custo_mana"])
	if Global.mana_atual < custo:
		Global.notificar("Mana insuficiente!", Color(0.55, 0.78, 1.0))
		AudioFX.tocar("ui_erro", 0.05, -3.0)
		_cooldown_magia = 0.2
		return

	estado_atual = Estados.ATIRANDO
	_cooldown_magia = 0.34
	Global.mana_atual = maxf(0.0, Global.mana_atual - custo)
	Global.energia_mudou.emit(Global.mana_atual, Global.mana_maxima, Global.estamina_atual, Global.estamina_maxima)

	var dir := direcao_disparo if direcao_disparo != Vector2.ZERO else Vector2.DOWN
	var origem := global_position + Vector2(0, 22) + dir * 16.0

	match elem:
		Global.Elemento.FOGO:
			_instanciar_magia(origem, dir, 460.0, 6 + Global.fragmentos_coletados.size(), 240.0, elem, info["cor_clara"], Vector2(1.4, 1.4), false)
		Global.Elemento.GELO:
			_instanciar_magia(origem, dir, 500.0, 4 + Global.fragmentos_coletados.size(), 160.0, elem, info["cor_clara"], Vector2(1.25, 1.25), false)
		Global.Elemento.RAIO:
			_instanciar_magia(origem, dir, 760.0, 7 + Global.fragmentos_coletados.size(), 300.0, elem, info["cor_clara"], Vector2(1.3, 1.3), true)
			aplicar_shake(3.0, 0.1)
		Global.Elemento.AGUA:
			for ang_offset in [-0.26, 0.0, 0.26]:
				_instanciar_magia(origem, dir.rotated(ang_offset), 440.0, 3 + int(Global.fragmentos_coletados.size() * 0.5), 320.0, elem, info["cor_clara"], Vector2(1.15, 1.15), false)

	EfeitosVisuais.criar_anel_expansao(get_tree(), origem, info["cor"], 24.0)
	AudioFX.tocar(str(info["som"]), 0.08, -1.0)
	await get_tree().create_timer(0.18).timeout
	if estado_atual == Estados.ATIRANDO:
		estado_atual = Estados.NORMAL

func _instanciar_magia(pos: Vector2, dir: Vector2, vel: float, dano: int, kb: float, elem: int, cor: Color, esc: Vector2, perfura: bool) -> void:
	var p = cena_projetil.instantiate()
	p.e_do_inimigo = false
	p.global_position = pos
	p.direcao = dir.normalized()
	p.velocidade = vel
	p.dano = dano
	p.knockback = kb
	p.elemento = elem
	p.perfurante = perfura
	p.cor_efeito = cor
	get_tree().current_scene.add_child(p)
	if p.has_method("configurar_visual"):
		p.configurar_visual(textura_orbe, esc, cor)

func checar_cura() -> void:
	if Global.pocao <= 0:
		Global.notificar("Sem poções no inventário!", Color(1.0, 0.55, 0.45))
		AudioFX.tocar("ui_erro", 0.05, -2.0)
		return
	if health_comp.vida_atual >= health_comp.vida_maxima:
		Global.notificar("Sua vida já está cheia!", Color(0.75, 1.0, 0.78))
		return

	Global.adicionar_pocao(-1)
	health_comp.curar(6)
	if som_cura:
		som_cura.play()
	AudioFX.tocar("cura", 0.03, -2.0)
	EfeitosVisuais.criar_anel_expansao(get_tree(), global_position + Vector2(0, 22), Color(0.35, 1.0, 0.55, 0.9), 44.0)
	EfeitosVisuais.criar_texto_flutuante(get_tree(), global_position, "+6 Vida", Color(0.45, 1.0, 0.55))

func tentar_interagir_npc() -> void:
	var mais_proximo: Node2D = null
	var menor_dist := 88.0
	for npc in get_tree().get_nodes_in_group("npcs"):
		if npc is Node2D:
			var d := global_position.distance_to(npc.global_position)
			if d < menor_dist:
				menor_dist = d
				mais_proximo = npc
	if mais_proximo and mais_proximo.has_method("interagir"):
		mais_proximo.interagir(self)

func receber_knockback(impulso: Vector2) -> void:
	_knockback_vel = impulso

func aplicar_shake(intensidade: float, duracao: float) -> void:
	if intensidade >= _shake_intensidade:
		_shake_intensidade = intensidade
		_shake_duracao = duracao
		_shake_tempo = duracao

func _atualizar_camera_shake(delta: float) -> void:
	if camera == null:
		return
	if _shake_tempo > 0.0:
		_shake_tempo -= delta
		var fator := _shake_tempo / maxf(0.001, _shake_duracao)
		var mag := _shake_intensidade * fator
		camera.offset = Vector2(randf_range(-mag, mag), randf_range(-mag, mag))
	else:
		camera.offset = Vector2.ZERO
		_shake_intensidade = 0.0

func _atualizar_passos(delta: float) -> void:
	if velocity.length() > 35.0 and estado_atual == Estados.NORMAL:
		_tempo_passo -= delta
		if _tempo_passo <= 0.0:
			_tempo_passo = 0.28
			if som_passos and not som_passos.playing:
				som_passos.volume_db = -14.0
				som_passos.pitch_scale = randf_range(0.92, 1.08)
				som_passos.play()
	else:
		_tempo_passo = 0.05

func _atualizar_bioma() -> void:
	var novo_bioma := "Vila de Nix"
	if global_position.x >= 9200.0 and global_position.y <= -600.0:
		novo_bioma = "Reino do Fogo"
	elif global_position.x >= 4600.0:
		novo_bioma = "Reino do Gelo"
	elif global_position.x >= 2500.0:
		novo_bioma = "Vila do Entroncamento"
	elif global_position.y >= 1350.0:
		novo_bioma = "Floresta de Skar"
	elif global_position.y <= -480.0:
		novo_bioma = "Cidadela Real de Nix"
	if novo_bioma != _bioma_ultimo:
		_bioma_ultimo = novo_bioma
		Global.bioma_atual = novo_bioma
		if Global.jogo_iniciado:
			Global.notificar(novo_bioma, Color(1.0, 0.94, 0.72))

func _on_sofreu_dano(_qtd: int, _origem: Vector2) -> void:
	aplicar_shake(6.5, 0.2)
	EfeitosVisuais.flash_branco(sprite, 0.14)

func _on_componente_vida_morreu() -> void:
	estado_atual = Estados.MORTO
	EfeitosVisuais.criar_faiscas(get_tree(), global_position + Vector2(0, 22), Color(1.0, 0.3, 0.3), 18)
	Global.game_over_acionado.emit()

func reviver() -> void:
	global_position = posicao_inicial
	_knockback_vel = Vector2.ZERO
	estado_atual = Estados.NORMAL
	Global.mana_atual = Global.mana_maxima
	Global.estamina_atual = Global.estamina_maxima
	if health_comp:
		health_comp.restaurar_completo()
		health_comp.ativar_invencibilidade(1.5)
	Global.emitir_tudo()
	Global.notificar("Aja retornou à Vila de Nix!", Color(0.8, 0.95, 1.0))

func _on_componente_vida_vida_mudou(vida_atual: Variant) -> void:
	if int(vida_atual) < health_comp.vida_maxima and not tutorial_cura_visto and caixa_tutorial:
		tutorial_cura_visto = true
		caixa_tutorial.visible = true
		await get_tree().create_timer(4.5).timeout
		if is_instance_valid(caixa_tutorial):
			caixa_tutorial.visible = false
