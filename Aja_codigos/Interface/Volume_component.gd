extends HSlider

@export var bus_name: String = "Master"
var bus_index: int = 0

func _ready() -> void:
	bus_index = AudioServer.get_bus_index(bus_name)
	if bus_index < 0:
		bus_index = 0
	value_changed.connect(_on_value_changed)
	value = db_to_linear(AudioServer.get_bus_volume_db(bus_index))

func _on_value_changed(novo_valor: float) -> void:
	if novo_valor <= 0.001:
		AudioServer.set_bus_mute(bus_index, true)
		AudioServer.set_bus_volume_db(bus_index, -60.0)
	else:
		AudioServer.set_bus_mute(bus_index, false)
		AudioServer.set_bus_volume_db(bus_index, linear_to_db(novo_valor))
