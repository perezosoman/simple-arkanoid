@tool
class_name LiveShaderPanel
extends PanelContainer

## Panel de programación en vivo: muestra un `.gdshader` y lo recompila cuando el
## fichero cambia en disco, sin reiniciar el juego.
##
## En el editor funciona gracias a [code]@tool[/code]: abre
## [code]scenes/lab/shaders_lab.tscn[/code], edita el shader en el editor de
## shaders y guarda; el quad del panel se actualiza en el acto. En ejecución (F6)
## además se puede arrastrar [code]progress[/code] y recargar a mano.
##
## El panel trabaja sobre el propio recurso [Shader] del fichero, no sobre una
## copia: le cambia el código con [member Shader.code]. Así el recurso conserva
## su [code]resource_path[/code] y no se incrusta en la escena al guardarla desde
## el editor.

## Shader que se edita y recarga. Desde el inspector se puede apuntar a otro
## `.gdshader`, por ejemplo el destello real, para trastear con él.
@export_file("*.gdshader") var shader_path := "res://shaders/lab_scratch.gdshader"
## Cada cuántos segundos se comprueba si el fichero cambió en disco.
@export_range(0.05, 2.0, 0.05) var poll_seconds := 0.25

@onready var _quad: MeshInstance2D = %LiveQuad
@onready var _progress: HSlider = %LiveTime
@onready var _percent: Label = %LivePercent
@onready var _status: Label = %LiveStatus
@onready var _auto: CheckBox = %LiveAuto
@onready var _reload_button: Button = %LiveReload

var _material: ShaderMaterial
var _shader: Shader
var _known_mtime := -1
var _poll_timer := 0.0


func _ready() -> void:
	_material = _quad.material as ShaderMaterial
	if _material == null:
		push_error("LiveShaderPanel: el quad necesita un ShaderMaterial.")
		return

	_shader = load(shader_path) as Shader
	if _shader == null:
		_shader = _material.shader
	if _shader == null:
		_shader = Shader.new()
	if _material.shader != _shader:
		_material.shader = _shader

	_progress.value_changed.connect(_on_progress_changed)
	_reload_button.pressed.connect(_on_reload_pressed)
	_auto.toggled.connect(_on_auto_toggled)

	reload_shader()


func _process(delta: float) -> void:
	if _material == null or not _auto.button_pressed:
		return
	_poll_timer += delta
	if _poll_timer < poll_seconds:
		return
	_poll_timer = 0.0
	if FileAccess.get_modified_time(shader_path) != _known_mtime:
		reload_shader()


## Relee el fichero y recompila el shader. Es lo que ocurre al guardar.
func reload_shader() -> void:
	if _material == null:
		return
	if not FileAccess.file_exists(shader_path):
		_set_status("no encuentro el fichero")
		return

	# La fecha se toma antes de leer: si el fichero cambia durante la lectura,
	# la siguiente comprobación verá otra fecha y volverá a cargar.
	var mtime := FileAccess.get_modified_time(shader_path)
	var code := FileAccess.get_file_as_string(shader_path)
	if code.is_empty():
		_set_status("el fichero está vacío")
		return

	if _shader == null:
		_shader = Shader.new()
		_material.shader = _shader
	_shader.code = code
	_known_mtime = mtime

	_apply_progress(_progress.value)
	_set_status("%s · %d líneas" % [Time.get_time_string_from_system(), code.count("\n") + 1])


func _apply_progress(percent: float) -> void:
	_material.set_shader_parameter(&"progress", percent / 100.0)
	_percent.text = "%d %%" % roundi(percent)


func _on_progress_changed(percent: float) -> void:
	_apply_progress(percent)


func _on_reload_pressed() -> void:
	reload_shader()


func _on_auto_toggled(enabled: bool) -> void:
	if enabled:
		reload_shader()


func _set_status(text: String) -> void:
	_status.text = text
	_status.tooltip_text = shader_path
