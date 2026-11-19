class_name SonsInterface
extends Node

# --- CONSTANTES ---
const CAMINHO_SELECAO: String = "res://assets/sounds/sfx/ui_select.wav"
const CAMINHO_CONFIRMACAO: String = "res://assets/sounds/sfx/ui_choice.wav"

# --- REFERENCIAS A NODES ---
@onready var selecionar: AudioStreamPlayer = $Selecionar
@onready var confirmar: AudioStreamPlayer = $Confirmar

# --- ESTADO ---
var pode_tocar_som: bool = false

# --- INICIALIZACAO ---
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_preparar_stream(selecionar, CAMINHO_SELECAO)
	_preparar_stream(confirmar, CAMINHO_CONFIRMACAO)
	_configurar_botoes_da_cena()
	_habilitar_apos_quadro()

# --- API PUBLICA ---
func atualizar_botoes() -> void:
	_configurar_botoes_da_cena()

func tocar_selecao() -> void:
	if not pode_tocar_som or not is_inside_tree():
		return
	if selecionar != null and selecionar.stream != null:
		selecionar.play()

func tocar_confirmacao(duracao: float = 0.15) -> void:
	if not is_inside_tree():
		return
	if confirmar != null and confirmar.stream != null:
		confirmar.play()
		await get_tree().create_timer(duracao, true).timeout

# --- AUXILIARES ---
func _preparar_stream(player: AudioStreamPlayer, caminho: String) -> void:
	if player == null:
		return
	if player.stream == null and ResourceLoader.exists(caminho):
		player.stream = load(caminho) as AudioStream
	if player.stream is AudioStreamWAV:
		(player.stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_DISABLED
	elif player.stream is AudioStreamOggVorbis:
		(player.stream as AudioStreamOggVorbis).loop = false

func _habilitar_apos_quadro() -> void:
	await get_tree().process_frame
	if is_inside_tree():
		_configurar_botoes_da_cena()
		pode_tocar_som = true

# --- VINCULACAO DOS BOTOES ---
func _configurar_botoes_da_cena() -> void:
	var botoes: Array[Node] = get_tree().get_nodes_in_group(&"botoes_interface")
	var raiz_cena: Node = get_parent()
	for no: Node in botoes:
		if no is BaseButton and (raiz_cena == null or raiz_cena.is_ancestor_of(no)):
			_vincular_botao(no as BaseButton)

func _vincular_botao(botao: BaseButton) -> void:
	var callback_mouse: Callable = _ao_passar_mouse.bind(botao)
	if not botao.mouse_entered.is_connected(callback_mouse):
		botao.mouse_entered.connect(callback_mouse)
	if not botao.focus_entered.is_connected(tocar_selecao):
		botao.focus_entered.connect(tocar_selecao)

func _ao_passar_mouse(botao: BaseButton) -> void:
	if not is_inside_tree() or not is_instance_valid(botao):
		return
	if not botao.visible or botao.disabled or botao.focus_mode == Control.FOCUS_NONE:
		return
	if not botao.has_focus():
		botao.grab_focus()
