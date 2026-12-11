extends Node

## Segundos de espera para que termine la animación del último bloque antes de
## mostrar el aviso de nivel completado.
const LAST_BLOCK_ANIMATION_DELAY := 0.35

@export var levels: Array[PackedScene]

# -----------------------------------
@onready var welcome: Welcome = $Welcome
@onready var ui: UI_Points = $UI
@onready var game_over: GameOver = $GameOver
@onready var level_completed: MessagePanel = $LevelCompleted
@onready var ball_lost: MessagePanel = $BallLost
var current_level: LevelBase
var current_level_index: int = 0
var is_game_over := false
var _is_changing_level := false
var _is_waiting_ball := false
# -----------------------------------
func _ready() -> void:
	welcome.visible = true
	ui.visible = false
	game_over.visible = false
	Global.score_changed.connect(ui.update_score)
	Global.lives_changed.connect(ui.update_lives)

# ---------------------------------

func start_game() -> void:
	is_game_over = false
	_cancel_notices()
	welcome.visible = false
	ui.visible = true
	game_over.visible = false
	
	current_level_index = 0
	Global.lives = 5
	Global.score = 0
	load_level()


func load_level() -> void:
	if current_level:
		current_level.queue_free()
		current_level = null
	if current_level_index < levels.size():
		current_level = levels[current_level_index].instantiate()
		current_level.increase_point.connect(_on_level_increase_points)
		current_level.lost_life.connect(_on_level_lost_life)
		current_level.next_level.connect(_on_level_completed)
		add_child(current_level)
	else:
		welcome.visible = true
		game_over.visible = false
		ui.visible = false
		

func show_game_over() -> void:
	welcome.visible = false
	game_over.visible = true


func return_to_welcome() -> void:
	_cancel_notices()
	if current_level:
		current_level.queue_free()
		current_level = null
	current_level_index = 0
	is_game_over = false
	Global.score = 0
	Global.lives = 5
	welcome.visible = true
	ui.visible = false
	game_over.visible = false


## Reanuda el juego y oculta los avisos pendientes. Se usa al reiniciar la
## partida y al volver al menú.
func _cancel_notices() -> void:
	get_tree().paused = false
	_is_changing_level = false
	_is_waiting_ball = false
	level_completed.hide_message()
	ball_lost.hide_message()
	
# ------------------------------------------------


func _on_level_increase_points() -> void:
	Global.score += 1

func _on_level_lost_life() -> void:
	# Durante un aviso o un cambio de nivel no se pierde otra vida.
	if is_game_over or _is_changing_level or _is_waiting_ball:
		return
	# Pierde una vida
	Global.lives = max(0, Global.lives - 1)
	# Pausa el nivel para que la bola nueva no empiece de inmediato.
	_is_waiting_ball = true
	get_tree().paused = true
	if Global.lives > 0:
		var remaining := "Te queda 1 vida" if Global.lives == 1 else "Te quedan %d vidas" % Global.lives
		ball_lost.show_message("¡BOLA PERDIDA!", remaining, "Siguiente bola")
	else:
		ball_lost.show_message("¡BOLA PERDIDA!", "Te has quedado sin vidas", "Fin de la partida")
	
func _on_level_completed() -> void:
	if is_game_over or _is_changing_level or _is_waiting_ball:
		return
	_is_changing_level = true
	# El último bloque tarda 0.3 s en desaparecer: deja terminar su animación
	# antes de congelar el nivel y taparlo con el aviso.
	await get_tree().create_timer(LAST_BLOCK_ANIMATION_DELAY).timeout
	# La partida pudo reiniciarse o volver al menú durante la espera.
	if not is_inside_tree() or not _is_changing_level:
		return
	get_tree().paused = true
	var level_number := current_level_index + 1
	var is_last_level := level_number >= levels.size()
	var subtitle := "¡Último nivel superado!" if is_last_level else "Nivel %d de %d" % [level_number, levels.size()]
	var next_step := "Volviendo al menú" if is_last_level else "Siguiente nivel"
	level_completed.show_message("¡NIVEL COMPLETADO!", subtitle, next_step)

## Se llama desde el aviso de nivel completado tras la cuenta atrás.
func _on_level_completed_timeout() -> void:
	if not _is_changing_level:
		return
	level_completed.hide_message()
	get_tree().paused = false
	_is_changing_level = false
	current_level_index += 1
	load_level()

## Se llama desde el aviso de bola perdida tras la cuenta atrás.
func _on_ball_lost_timeout() -> void:
	if not _is_waiting_ball:
		return
	ball_lost.hide_message()
	get_tree().paused = false
	_is_waiting_ball = false
	if Global.lives > 0:
		current_level.start_new_game()
	else:
		is_game_over = true
		show_game_over()
	

func _on_welcome_start_game() -> void:
	start_game()


func _on_game_over_exit_game() -> void:
	if OS.has_feature("web"):
		return_to_welcome()
	else:
		get_tree().quit(0)


func _on_game_over_repeat_level() -> void:
	start_game()
