extends Area2D
class_name HitboxComponent

@export var damage: int = 1
@export var knockback: float = 180.0
@export var e_do_inimigo: bool = true
@export var elemento: int = -1 # -1 = físico/neutro, 0..3 = Global.Elemento
@export var e_projetil: bool = false
