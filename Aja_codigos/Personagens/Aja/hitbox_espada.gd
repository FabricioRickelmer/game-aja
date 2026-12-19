extends HitboxComponent

func _ready() -> void:
	damage = Global.dano_espada_base
	knockback = 260.0
	e_do_inimigo = false
	elemento = -1
	e_projetil = false
