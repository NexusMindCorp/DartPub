class_name EntradaArremesso
extends Node

# --- SINAIS ---
signal mira_movida(deslocamento: Vector2)
signal lancamento_pedido
signal reinicio_pedido
signal pausa_pedida
signal pular_pedido

# --- ESTADO ---
var modo_anterior: Input.MouseMode = Input.MOUSE_MODE_VISIBLE
var modo_apresentacao: bool = false

# --- INICIALIZACAO E ENTRADA ---
func _ready() -> void:
	modo_anterior = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _exit_tree() -> void:
	Input.mouse_mode = modo_anterior

func _unhandled_input(evento: InputEvent) -> void:
	var tecla: InputEventKey = evento as InputEventKey
	if tecla != null and tecla.pressed and not tecla.echo:
		match tecla.keycode:
			KEY_ESCAPE:
				get_viewport().set_input_as_handled()
				pausa_pedida.emit()
			KEY_SPACE:
				if modo_apresentacao:
					get_viewport().set_input_as_handled()
					pular_pedido.emit()
			KEY_R:
				get_viewport().set_input_as_handled()
				reinicio_pedido.emit()
		return

	var botao: InputEventMouseButton = evento as InputEventMouseButton
	if botao != null and botao.pressed and botao.button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		if modo_apresentacao:
			pular_pedido.emit()
		elif Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			lancamento_pedido.emit()
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return

	var movimento: InputEventMouseMotion = evento as InputEventMouseMotion
	if movimento != null and not modo_apresentacao and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		mira_movida.emit(movimento.relative)

# --- API PUBLICA ---
func definir_modo_apresentacao(ativo: bool) -> void:
	modo_apresentacao = ativo

func liberar_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func capturar_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func foco_solicitado() -> bool:
	return not modo_apresentacao and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and get_window().has_focus() and (
		Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or Input.is_physical_key_pressed(KEY_SPACE))
