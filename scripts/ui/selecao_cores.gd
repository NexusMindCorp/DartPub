class_name SelecaoCores
extends Control

# --- CONSTANTES ---
const CENA_PARTIDA: String = "res://scenes/levels/partida.tscn"
const CENA_MENU: String = "res://scenes/ui/menu_principal.tscn"
const OPCOES_CORES: Array[Dictionary] = [
	{"nome": "Azul", "cor": Color("#3b82f6")},
	{"nome": "Vermelho", "cor": Color("#ef4444")},
	{"nome": "Verde", "cor": Color("#22c55e")},
	{"nome": "Amarelo", "cor": Color("#eab308")},
	{"nome": "Roxo", "cor": Color("#a855f7")},
	{"nome": "Laranja", "cor": Color("#f97316")}
]

# --- PARAMETROS CONFIGURAVEIS ---
@export var permitir_cores_iguais: bool = false

# --- REFERENCIAS A NODES ---
@onready var amostra_um: ColorRect = %AmostraUm
@onready var nome_cor_um: Label = %NomeCorUm
@onready var amostra_dois: ColorRect = %AmostraDois
@onready var nome_cor_dois: Label = %NomeCorDois
@onready var seletor_double_out: OptionButton = %SeletorDoubleOut
@onready var descricao_double_out: Label = %DescricaoDoubleOut
@onready var botao_iniciar: Button = %BotaoIniciar
@onready var botao_voltar: Button = %BotaoVoltar
@onready var botoes_um_container: HBoxContainer = %BotoesUm
@onready var botoes_dois_container: HBoxContainer = %BotoesDois
@onready var sons: SonsInterface = $SonsInterface

# --- ESTADO ---
var indice_um: int = 0
var indice_dois: int = 1
var botoes_um: Array[Button] = []
var botoes_dois: Array[Button] = []

# --- INICIALIZACAO ---
func _ready() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_popular_paleta(botoes_um_container, botoes_um, 0)
	_popular_paleta(botoes_dois_container, botoes_dois, 1)
	_atualizar_visual()
	_on_double_out_selecionado(seletor_double_out.selected)
	botao_iniciar.grab_focus()

# --- CALLBACKS ---
func _on_cor_selecionada(jogador: int, indice: int) -> void:
	if jogador == 0:
		if not permitir_cores_iguais and indice == indice_dois:
			indice_dois = indice_um
		indice_um = indice
	else:
		if not permitir_cores_iguais and indice == indice_um:
			indice_um = indice_dois
		indice_dois = indice
	if sons != null:
		sons.tocar_selecao()
	_atualizar_visual()

func _on_double_out_selecionado(indice: int) -> void:
	descricao_double_out.text = "Double Out: fechar com dobro ou bullseye" if indice == 0 else "Double Out: fechar zerando o saldo"

# --- NAVEGACAO ---
func _on_iniciar_pressed() -> void:
	var cor_um: Color = OPCOES_CORES[indice_um]["cor"] as Color
	var cor_dois: Color = OPCOES_CORES[indice_dois]["cor"] as Color
	Partida.definir_configuracao([cor_um, cor_dois], seletor_double_out.selected == 0)
	_transicionar_para(CENA_PARTIDA)

func _on_voltar_pressed() -> void:
	_transicionar_para(CENA_MENU)

# --- AUXILIARES ---
func _popular_paleta(container: HBoxContainer, destino: Array[Button], jogador: int) -> void:
	for i: int in range(OPCOES_CORES.size()):
		var opcao: Dictionary = OPCOES_CORES[i]
		var btn: Button = Button.new()
		btn.text = opcao["nome"] as String
		btn.custom_minimum_size = Vector2(96, 38)
		btn.add_to_group(&"botoes_interface")
		var estilo_normal: StyleBoxFlat = _criar_estilo_cor(opcao["cor"] as Color, false)
		var estilo_foco: StyleBoxFlat = _criar_estilo_cor(opcao["cor"] as Color, true)
		btn.add_theme_stylebox_override(&"normal", estilo_normal)
		btn.add_theme_stylebox_override(&"hover", estilo_foco)
		btn.add_theme_stylebox_override(&"focus", estilo_foco)
		btn.add_theme_stylebox_override(&"disabled", estilo_foco)
		btn.pressed.connect(_on_cor_selecionada.bind(jogador, i))
		container.add_child(btn)
		destino.append(btn)

func _criar_estilo_cor(cor: Color, destacado: bool) -> StyleBoxFlat:
	var estilo: StyleBoxFlat = StyleBoxFlat.new()
	estilo.bg_color = cor.darkened(0.22 if destacado else 0.48)
	estilo.border_width_left = 3 if destacado else 2
	estilo.border_width_top = 3 if destacado else 2
	estilo.border_width_right = 3 if destacado else 2
	estilo.border_width_bottom = 3 if destacado else 2
	estilo.border_color = Color.WHITE if destacado else cor
	estilo.set_corner_radius_all(6)
	return estilo

# --- ATUALIZACAO DAS AMOSTRAS ---
func _atualizar_visual() -> void:
	var info_um: Dictionary = OPCOES_CORES[indice_um]
	var info_dois: Dictionary = OPCOES_CORES[indice_dois]
	amostra_um.color = info_um["cor"] as Color
	nome_cor_um.text = "Jogador 1: %s" % (info_um["nome"] as String)
	amostra_dois.color = info_dois["cor"] as Color
	nome_cor_dois.text = "Jogador 2: %s" % (info_dois["nome"] as String)

	for i: int in range(OPCOES_CORES.size()):
		botoes_um[i].disabled = (i == indice_um)
		botoes_dois[i].disabled = (i == indice_dois)

# --- TROCA DE CENA ---
func _transicionar_para(caminho_cena: String) -> void:
	botao_iniciar.disabled = true
	botao_voltar.disabled = true
	if sons != null:
		await sons.tocar_confirmacao()
	if is_inside_tree():
		get_tree().paused = false
		get_tree().change_scene_to_file(caminho_cena)
