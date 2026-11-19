extends Node

# --- CONSTANTES ---
const CAMINHO_AMBIENTE: String = "res://assets/sounds/ambience/pub_ambiente.ogg"
const CAMINHO_TRILHA_PUB: String = "res://assets/sounds/music/pub_funk.mp3"
const VOLUME_AMBIENTE_DB: float = -8.0
const CAMINHO_MUSICA_VITORIA: String = "res://assets/sounds/music/vitoria.ogg"
const CAMINHO_ARREMESSO: String = "res://assets/sounds/sfx/arremesso.wav"
const CAMINHO_BUST: String = "res://assets/sounds/sfx/bust.wav"
const CAMINHO_VITORIA: String = "res://assets/sounds/sfx/vitoria.wav"

# --- ESTADO ---
var player_ambiente: AudioStreamPlayer = null
var player_trilha_pub: AudioStreamPlayer = null
var player_musica: AudioStreamPlayer = null
var player_arremesso: AudioStreamPlayer = null
var player_bust: AudioStreamPlayer = null
var player_vitoria: AudioStreamPlayer = null
var todos_players: Array[AudioStreamPlayer] = []
var volumes_usuario: Dictionary = {
	&"Master": 1.0,
	&"Musica": 1.0,
	&"Ambiente": 1.0,
	&"SFX": 1.0,
	&"UI": 1.0
}
var audio_pausado: bool = false
var tween_ducking: Tween = null

# --- INICIALIZACAO E LOOP ---
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	player_ambiente = _criar_player("AudioAmbiente", CAMINHO_AMBIENTE, VOLUME_AMBIENTE_DB, &"Ambiente", true)
	player_trilha_pub = _criar_player("TrilhaPub", CAMINHO_TRILHA_PUB, -22.0, &"Musica", true)
	player_musica = _criar_player("AudioMusica", CAMINHO_MUSICA_VITORIA, -6.0, &"Musica", false)
	player_arremesso = _criar_player("AudioArremesso", CAMINHO_ARREMESSO, -8.0, &"SFX", false)
	player_bust = _criar_player("AudioBust", CAMINHO_BUST, -2.0, &"SFX", false)
	player_vitoria = _criar_player("AudioVitoria", CAMINHO_VITORIA, -2.0, &"SFX", false)

func _process(_delta: float) -> void:
	var pausado_agora: bool = get_tree().paused
	if pausado_agora != audio_pausado:
		pausar_audio_jogo(pausado_agora)

# --- AMBIENTE E TRILHA DO PUB ---
func iniciar_ambiente() -> void:
	for player: AudioStreamPlayer in [player_ambiente, player_trilha_pub]:
		if player.stream != null and not player.playing:
			_tocar_player(player)

func parar_ambiente() -> void:
	if tween_ducking != null and tween_ducking.is_valid():
		tween_ducking.kill()
	player_ambiente.volume_db = VOLUME_AMBIENTE_DB
	player_ambiente.stop()
	player_trilha_pub.stop()

# --- EFEITOS E VITORIA ---

func tocar_musica_vitoria() -> void:
	if player_musica != null and player_musica.stream != null and not player_musica.playing:
		player_musica.play()

func tocar_arremesso() -> void:
	_tocar_player(player_arremesso)

func interromper_arremesso() -> void:
	if player_arremesso != null and player_arremesso.playing:
		player_arremesso.stop()

func aplicar_ducking_impacto() -> void:
	interromper_arremesso()
	_aplicar_ducking()

func tocar_bust() -> void:
	_tocar_player(player_bust)
	_aplicar_ducking()

func tocar_vitoria() -> void:
	_tocar_player(player_vitoria)
	_aplicar_ducking()

func parar_todos() -> void:
	parar_ambiente()
	for player: AudioStreamPlayer in todos_players:
		if is_instance_valid(player):
			player.stop()

# --- PAUSA E CONTROLES DE VOLUME ---
func pausar_audio_jogo(pausar: bool) -> void:
	audio_pausado = pausar
	_aplicar_estado_bus(&"SFX")
	_aplicar_estado_bus(&"Ambiente")
	for player: AudioStreamPlayer in todos_players:
		if is_instance_valid(player) and player.bus != &"UI":
			player.stream_paused = pausar

func definir_volume_bus(nome_bus: StringName, valor_linear: float) -> void:
	var nivel: float = clampf(valor_linear, 0.0, 1.0)
	volumes_usuario[nome_bus] = nivel
	_aplicar_estado_bus(nome_bus)

func obter_volume_bus(nome_bus: StringName) -> float:
	if volumes_usuario.has(nome_bus):
		return volumes_usuario[nome_bus] as float
	var indice: int = AudioServer.get_bus_index(nome_bus)
	if indice < 0 or AudioServer.is_bus_mute(indice):
		return 0.0 if indice >= 0 and AudioServer.is_bus_mute(indice) else 1.0
	return clampf(db_to_linear(AudioServer.get_bus_volume_db(indice)), 0.0, 1.0)

# --- AUXILIARES ---
func _aplicar_estado_bus(nome_bus: StringName) -> void:
	var indice: int = AudioServer.get_bus_index(nome_bus)
	if indice < 0:
		return
	var nivel: float = volumes_usuario.get(nome_bus, 1.0) as float
	var mudo_pausa: bool = audio_pausado and (nome_bus == &"SFX" or nome_bus == &"Ambiente")
	var mudo_usuario: bool = nivel <= 0.001
	AudioServer.set_bus_mute(indice, mudo_pausa or mudo_usuario)
	if not mudo_usuario:
		AudioServer.set_bus_volume_db(indice, linear_to_db(nivel))

func _criar_player(nome: String, caminho: String, volume_db: float, barramento: StringName, loop_ativo: bool) -> AudioStreamPlayer:
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.name = nome
	player.volume_db = volume_db
	player.bus = barramento
	if ResourceLoader.exists(caminho):
		var stream_carregado: AudioStream = load(caminho) as AudioStream
		if stream_carregado is AudioStreamOggVorbis:
			(stream_carregado as AudioStreamOggVorbis).loop = loop_ativo
		elif stream_carregado is AudioStreamMP3:
			(stream_carregado as AudioStreamMP3).loop = loop_ativo
		elif stream_carregado is AudioStreamWAV:
			(stream_carregado as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD if loop_ativo else AudioStreamWAV.LOOP_DISABLED
		player.stream = stream_carregado
	add_child(player)
	todos_players.append(player)
	return player

func _tocar_player(player: AudioStreamPlayer) -> void:
	if player != null and player.stream != null and not get_tree().paused:
		player.play()

func _aplicar_ducking() -> void:
	if player_ambiente == null or not player_ambiente.playing:
		return
	if tween_ducking != null and tween_ducking.is_valid():
		tween_ducking.kill()
	tween_ducking = create_tween()
	tween_ducking.tween_property(player_ambiente, "volume_db", VOLUME_AMBIENTE_DB - 6.0, 0.12)
	tween_ducking.tween_interval(0.9)
	tween_ducking.tween_property(player_ambiente, "volume_db", VOLUME_AMBIENTE_DB, 0.4)
