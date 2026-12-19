extends Area2D
class_name HurtboxComponent

@export var health_component: HealthComponent

func _ready() -> void:
	if not area_entered.is_connected(_on_area_entered):
		area_entered.connect(_on_area_entered)

func _on_area_entered(area: Area2D) -> void:
	if not (area is HitboxComponent):
		return
	if health_component == null:
		return

	var hb := area as HitboxComponent
	# Evita fogo amigo (garantia extra além das collision layers)
	var alvo_eh_player: bool = get_parent() != null and get_parent().is_in_group("Aja")
	if alvo_eh_player and not hb.e_do_inimigo:
		return
	if not alvo_eh_player and hb.e_do_inimigo:
		return

	var aplicou: bool = health_component.receber_dano(hb.damage, hb.global_position)
	if not aplicou:
		return

	var pai_alvo := get_parent()
	if pai_alvo and pai_alvo.has_method("receber_knockback"):
		var dir := (pai_alvo.global_position - hb.global_position).normalized()
		if dir == Vector2.ZERO:
			dir = Vector2.UP
		pai_alvo.receber_knockback(dir * hb.knockback)

	if pai_alvo and hb.elemento >= 0 and pai_alvo.has_method("aplicar_efeito_elemental"):
		pai_alvo.aplicar_efeito_elemental(hb.elemento)

	# Feedback visual de impacto
	var cor_fx := Color(1.0, 0.92, 0.72) if not alvo_eh_player else Color(1.0, 0.35, 0.35)
	if hb.elemento >= 0 and Global.ELEMENTOS_INFO.has(hb.elemento):
		cor_fx = Global.ELEMENTOS_INFO[hb.elemento]["cor_clara"]
	EfeitosVisuais.criar_faiscas(get_tree(), global_position, cor_fx, 7 if not alvo_eh_player else 9)
	EfeitosVisuais.criar_numero_dano(get_tree(), global_position + Vector2(0, -18), hb.damage, cor_fx)

	if alvo_eh_player:
		AudioFX.tocar("dano_player", 0.08, -2.0)
	else:
		AudioFX.tocar("acerto_crit" if hb.damage >= 5 else "acerto", 0.1, -2.0)
		EfeitosVisuais.hitstop(get_tree(), 0.035 if hb.damage >= 5 else 0.02)

	# Se o ataque veio de um projétil, destrói após causar dano
	var proj := hb.get_parent()
	if hb.e_projetil and proj and proj.has_method("destruir"):
		proj.destruir()
