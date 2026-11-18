class_name EntradaArremesso
extends Node

signal mira_movida(deslocamento: Vector2)
signal lancamento_pedido
signal reinicio_pedido

var modo_anterior: Input.MouseMode = Input.MOUSE_MODE_VISIBLE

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
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
				get_viewport().set_input_as_handled()
			KEY_R:
				get_viewport().set_input_as_handled()
				reinicio_pedido.emit()
		return

	var botao: InputEventMouseButton = evento as InputEventMouseButton
	if botao != null and botao.pressed and botao.button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			lancamento_pedido.emit()
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return

	var movimento: InputEventMouseMotion = evento as InputEventMouseMotion
	if movimento != null and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		mira_movida.emit(movimento.relative)

func foco_solicitado() -> bool:
	return Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and get_window().has_focus() and (
		Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or Input.is_physical_key_pressed(KEY_SPACE))
