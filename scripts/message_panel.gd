extends Control
class_name MessagePanel

## Aviso a pantalla completa con pausa y cuenta atrás. [Main] lo reutiliza
## para dos momentos: el fin de nivel y la pérdida de la bola. Mientras está
## visible deja el árbol en pausa y, al terminar la cuenta atrás, emite
## [signal completed].
##
## La raíz usa [constant Node.PROCESS_MODE_ALWAYS] para que el contador y el
## fundido sigan avanzando con [member SceneTree.paused] activo.

## Se emite al terminar la cuenta atrás.
signal completed

## Segundos que el aviso permanece en pantalla antes de continuar.
@export var duration: float = 3.0

@onready var title_label: Label = %Title
@onready var subtitle_label: Label = %Subtitle
@onready var countdown_label: Label = %Countdown

var _remaining: float = 0.0
var _counting := false
var _next_step_text := ""


func _ready() -> void:
	visible = false
	set_process(false)


## Muestra el aviso. [param title] es el titular, [param subtitle] la línea
## informativa y [param next_step] el texto que precede a la cuenta atrás
## (por ejemplo "Siguiente nivel" o "Siguiente bola").
func show_message(title: String, subtitle: String, next_step: String) -> void:
	title_label.text = title
	subtitle_label.text = subtitle
	_next_step_text = next_step
	_remaining = maxf(duration, 0.0)
	_counting = true
	visible = true
	modulate.a = 0.0
	create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).tween_property(self, "modulate:a", 1.0, 0.25)
	_update_countdown()
	set_process(true)


## Oculta el aviso y detiene la cuenta atrás sin emitir [signal completed].
func hide_message() -> void:
	_counting = false
	set_process(false)
	visible = false


func _process(delta: float) -> void:
	if not _counting:
		return
	_remaining = maxf(_remaining - delta, 0.0)
	_update_countdown()
	if _remaining <= 0.0:
		_counting = false
		set_process(false)
		completed.emit()


func _update_countdown() -> void:
	countdown_label.text = "%s en %d" % [_next_step_text, ceili(_remaining)]
