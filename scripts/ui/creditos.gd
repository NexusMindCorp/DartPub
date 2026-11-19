class_name Creditos
extends Control

# --- CONSTANTES ---
const CENA_MENU: String = "res://scenes/ui/menu_principal.tscn"

# --- REFERENCIAS A NODES ---
@onready var botao_voltar: Button = %BotaoVoltar
@onready var sons: SonsInterface = $SonsInterface

# --- INICIALIZACAO ---
func _ready() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	botao_voltar.grab_focus()

# --- CALLBACKS ---
func _on_voltar_pressed() -> void:
	if botao_voltar.disabled:
		return
	botao_voltar.disabled = true
	if sons != null:
		await sons.tocar_confirmacao()
	if is_inside_tree():
		get_tree().paused = false
		var erro: Error = get_tree().change_scene_to_file(CENA_MENU)
		if erro != OK:
			botao_voltar.disabled = false
			botao_voltar.grab_focus()
			push_error("Falha ao voltar dos créditos ao menu: %s" % error_string(erro))
