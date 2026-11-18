class_name MenuPrincipal
extends Control

# --- CONSTANTES ---
const CENA_SELECAO: String = "res://scenes/ui/selecao_cores.tscn"
const CENA_CREDITOS: String = "res://scenes/ui/creditos.tscn"

# --- REFERENCIAS A NODES ---
@onready var botao_jogar: Button = %BotaoJogar
@onready var botao_creditos: Button = %BotaoCreditos
@onready var botao_sair: Button = %BotaoSair
@onready var sons: SonsInterface = $SonsInterface

# --- INICIALIZACAO ---
func _ready() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	AudioManager.iniciar_ambiente()
	botao_jogar.grab_focus()

# --- NAVEGACAO E BOTOES ---
func _on_jogar_pressed() -> void:
	_transicionar_para(CENA_SELECAO)

func _on_creditos_pressed() -> void:
	Creditos.definir_retorno("res://scenes/ui/menu_principal.tscn")
	_transicionar_para(CENA_CREDITOS)

func _on_sair_pressed() -> void:
	_travar_botoes()
	if sons != null:
		await sons.tocar_confirmacao()
	if is_inside_tree():
		get_tree().quit()

# --- AUXILIARES ---
func _transicionar_para(caminho_cena: String) -> void:
	_travar_botoes()
	if sons != null:
		await sons.tocar_confirmacao()
	if is_inside_tree():
		get_tree().paused = false
		get_tree().change_scene_to_file(caminho_cena)

func _travar_botoes() -> void:
	botao_jogar.disabled = true
	botao_creditos.disabled = true
	botao_sair.disabled = true
