class_name PauseMenu
extends CanvasLayer

# --- SINAIS ---
signal continuar_pedido
signal reiniciar_pedido
signal menu_pedido

# --- REFERENCIAS A NODES ---
@onready var botao_continuar: Button = %BotaoContinuar
@onready var botao_reiniciar: Button = %BotaoReiniciar
@onready var botao_menu: Button = %BotaoMenu
@onready var slider_master: HSlider = %SliderMaster
@onready var slider_musica: HSlider = %SliderMusica
@onready var slider_sfx: HSlider = %SliderSFX
@onready var sons: SonsInterface = $SonsInterface

# --- INICIALIZACAO E ENTRADA ---
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	visible = false
	_sincronizar_volumes()

func _unhandled_input(evento: InputEvent) -> void:
	if not visible:
		return
	var tecla: InputEventKey = evento as InputEventKey
	if tecla != null and tecla.pressed and not tecla.echo and tecla.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_on_continuar_pressed()

# --- API PUBLICA ---
func abrir() -> void:
	_sincronizar_volumes()
	_definir_botoes_ativos(true)
	visible = true
	botao_continuar.grab_focus()

func fechar() -> void:
	visible = false

# --- CALLBACKS ---
func _on_continuar_pressed() -> void:
	_definir_botoes_ativos(false)
	if sons != null:
		await sons.tocar_confirmacao(0.1)
	if is_inside_tree():
		continuar_pedido.emit()

func _on_reiniciar_pressed() -> void:
	_definir_botoes_ativos(false)
	if sons != null:
		await sons.tocar_confirmacao(0.12)
	if is_inside_tree():
		reiniciar_pedido.emit()

func _on_menu_pressed() -> void:
	_definir_botoes_ativos(false)
	if sons != null:
		await sons.tocar_confirmacao(0.12)
	if is_inside_tree():
		menu_pedido.emit()

# --- CONTROLES DE VOLUME ---
func _on_slider_master_value_changed(valor: float) -> void:
	AudioManager.definir_volume_bus(&"Master", valor)

func _on_slider_musica_value_changed(valor: float) -> void:
	AudioManager.definir_volume_bus(&"Musica", valor)
	AudioManager.definir_volume_bus(&"Ambiente", valor)

func _on_slider_sfx_value_changed(valor: float) -> void:
	AudioManager.definir_volume_bus(&"SFX", valor)
	AudioManager.definir_volume_bus(&"UI", valor)

# --- AUXILIARES ---
func _sincronizar_volumes() -> void:
	if slider_master != null:
		slider_master.set_value_no_signal(AudioManager.obter_volume_bus(&"Master"))
	if slider_musica != null:
		slider_musica.set_value_no_signal(AudioManager.obter_volume_bus(&"Musica"))
	if slider_sfx != null:
		slider_sfx.set_value_no_signal(AudioManager.obter_volume_bus(&"SFX"))

func _definir_botoes_ativos(ativos: bool) -> void:
	botao_continuar.disabled = not ativos
	botao_reiniciar.disabled = not ativos
	botao_menu.disabled = not ativos
