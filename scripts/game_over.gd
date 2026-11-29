extends Control
class_name GameOver

signal exit_game
signal repeat_level

@onready var exit_button: Button = $MarginContainer/VBoxContainer/Exit

func _ready() -> void:
	# En la versión web no existe "salir": la pestaña no se puede cerrar y el
	# motor se quedaría congelado. El mismo botón vuelve al menú principal.
	if OS.has_feature("web"):
		exit_button.text = "MENU"
		exit_button.icon = null

func _on_repeat_pressed() -> void:
	repeat_level.emit()	


func _on_exit_pressed() -> void:
	exit_game.emit()
