extends Node

# Gerador procedural de efeitos sonoros estilo Zelda (zero dependências externas)
const TAXA_AMOSTRAGEM := 22050
const MAX_PLAYERS := 12

var _sons: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _indice_pool := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in range(MAX_PLAYERS):
		var player := AudioStreamPlayer.new()
		player.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
		add_child(player)
		_pool.append(player)
	_gerar_todos_sons()

func _gerar_todos_sons() -> void:
	_sons["espada"] = _criar_varredura_ruido(0.14, 0.42, 1800.0, 420.0)
	_sons["espada_combo"] = _criar_varredura_ruido(0.18, 0.5, 2400.0, 300.0)
	_sons["arco"] = _criar_varredura(0.12, 0.35, 520.0, 160.0, "triangle")
	_sons["acerto"] = _criar_impacto(0.11, 0.48, 220.0, 75.0)
	_sons["acerto_crit"] = _criar_impacto(0.16, 0.55, 360.0, 90.0)
	_sons["dano_player"] = _criar_varredura(0.22, 0.45, 260.0, 90.0, "sawtooth")
	_sons["inimigo_morreu"] = _criar_varredura(0.28, 0.42, 340.0, 65.0, "square")
	_sons["dash"] = _criar_varredura_ruido(0.15, 0.30, 900.0, 260.0)
	_sons["moeda"] = _criar_arpejo([987.77, 1318.51], 0.08, 0.30, "sine")
	_sons["item"] = _criar_arpejo([523.25, 659.25, 783.99], 0.075, 0.32, "triangle")
	_sons["cura"] = _criar_arpejo([523.25, 659.25, 783.99, 1046.50], 0.09, 0.30, "sine")
	_sons["magia_fogo"] = _criar_varredura_ruido(0.24, 0.40, 700.0, 140.0)
	_sons["magia_gelo"] = _criar_arpejo([1174.66, 1567.98, 2093.0], 0.06, 0.25, "sine")
	_sons["magia_raio"] = _criar_varredura(0.18, 0.36, 1600.0, 220.0, "square")
	_sons["magia_agua"] = _criar_varredura(0.22, 0.30, 460.0, 180.0, "sine")
	_sons["fragmento"] = _criar_arpejo([523.25, 659.25, 783.99, 1046.5, 1318.5], 0.11, 0.38, "triangle")
	_sons["vitoria"] = _criar_arpejo([523.25, 659.25, 783.99, 1046.5, 783.99, 1046.5, 1318.5], 0.12, 0.40, "triangle")
	_sons["ui_click"] = _criar_varredura(0.05, 0.22, 740.0, 520.0, "sine")
	_sons["ui_erro"] = _criar_varredura(0.12, 0.25, 220.0, 140.0, "sawtooth")
	_sons["dialogo_blip"] = _criar_varredura(0.035, 0.14, 620.0, 660.0, "square")
	_sons["passo"] = _criar_impacto(0.05, 0.10, 140.0, 60.0)

func tocar(nome: String, pitch_aleatorio: float = 0.06, volume_db: float = 0.0) -> void:
	if not _sons.has(nome):
		return
	var player: AudioStreamPlayer = _pool[_indice_pool]
	_indice_pool = (_indice_pool + 1) % MAX_PLAYERS
	player.stream = _sons[nome]
	player.volume_db = volume_db
	if pitch_aleatorio > 0.0:
		player.pitch_scale = randf_range(1.0 - pitch_aleatorio, 1.0 + pitch_aleatorio)
	else:
		player.pitch_scale = 1.0
	player.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
	player.play()

func _empacotar_wav(amostras: PackedByteArray) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = TAXA_AMOSTRAGEM
	wav.stereo = false
	wav.data = amostras
	return wav

func _onda(fase: float, tipo: String) -> float:
	match tipo:
		"square":
			return 1.0 if sin(fase) >= 0.0 else -1.0
		"triangle":
			return (2.0 / PI) * asin(sin(fase))
		"sawtooth":
			return 2.0 * fmod(fase / TAU, 1.0) - 1.0
		_:
			return sin(fase)

func _escrever_amostra(buf: PackedByteArray, idx: int, valor: float) -> void:
	var s := clampi(int(valor * 32767.0), -32768, 32767)
	buf[idx * 2] = s & 0xFF
	buf[idx * 2 + 1] = (s >> 8) & 0xFF

func _criar_varredura(duracao: float, amplitude: float, freq_ini: float, freq_fim: float, tipo: String) -> AudioStreamWAV:
	var total := int(duracao * TAXA_AMOSTRAGEM)
	var buf := PackedByteArray()
	buf.resize(total * 2)
	var fase := 0.0
	for i in range(total):
		var t := float(i) / maxf(1.0, float(total - 1))
		var freq := lerpf(freq_ini, freq_fim, t)
		fase += TAU * freq / TAXA_AMOSTRAGEM
		var env := (1.0 - t) * minf(1.0, t * 25.0)
		_escrever_amostra(buf, i, _onda(fase, tipo) * amplitude * env)
	return _empacotar_wav(buf)

func _criar_varredura_ruido(duracao: float, amplitude: float, freq_ini: float, freq_fim: float) -> AudioStreamWAV:
	var total := int(duracao * TAXA_AMOSTRAGEM)
	var buf := PackedByteArray()
	buf.resize(total * 2)
	var ultimo := 0.0
	for i in range(total):
		var t := float(i) / maxf(1.0, float(total - 1))
		var corte := clampf(lerpf(freq_ini, freq_fim, t) / float(TAXA_AMOSTRAGEM), 0.02, 0.9)
		var ruido := randf_range(-1.0, 1.0)
		ultimo = lerpf(ultimo, ruido, corte)
		var env := sin(t * PI) * (1.0 - t * 0.4)
		_escrever_amostra(buf, i, ultimo * amplitude * env * 1.8)
	return _empacotar_wav(buf)

func _criar_impacto(duracao: float, amplitude: float, freq_ini: float, freq_fim: float) -> AudioStreamWAV:
	var total := int(duracao * TAXA_AMOSTRAGEM)
	var buf := PackedByteArray()
	buf.resize(total * 2)
	var fase := 0.0
	for i in range(total):
		var t := float(i) / maxf(1.0, float(total - 1))
		var freq := lerpf(freq_ini, freq_fim, t)
		fase += TAU * freq / TAXA_AMOSTRAGEM
		var env := pow(1.0 - t, 2.0)
		var mix := sin(fase) * 0.65 + randf_range(-1.0, 1.0) * 0.35
		_escrever_amostra(buf, i, mix * amplitude * env)
	return _empacotar_wav(buf)

func _criar_arpejo(notas: Array, duracao_nota: float, amplitude: float, tipo: String) -> AudioStreamWAV:
	var por_nota := int(duracao_nota * TAXA_AMOSTRAGEM)
	var total := por_nota * notas.size()
	var buf := PackedByteArray()
	buf.resize(total * 2)
	var fase := 0.0
	for i in range(total):
		var idx_nota := mini(i / por_nota, notas.size() - 1)
		var t_local := float(i % por_nota) / maxf(1.0, float(por_nota - 1))
		var freq: float = float(notas[idx_nota])
		fase += TAU * freq / TAXA_AMOSTRAGEM
		var env := (1.0 - t_local * 0.65) * minf(1.0, t_local * 20.0)
		_escrever_amostra(buf, i, _onda(fase, tipo) * amplitude * env)
	return _empacotar_wav(buf)
