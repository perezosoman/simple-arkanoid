class_name ShadersLab
extends Control

## Laboratorio para estudiar los shaders de impacto sin jugar.
##
## Cada panel escribe el uniform [code]progress[/code] de su shader: la barra de
## tiempo lo lleva de 0 (instante del golpe) a 1 (efecto terminado), y
## «Reproducir» anima esa misma barra para ver el ritmo real del efecto. Los
## mandos de debajo cambian los uniforms que dan forma al efecto, para comparar
## el código del shader con lo que aparece en pantalla.
##
## Se ejecuta sola con F6; no forma parte de la partida.

## Segundos que tarda «Reproducir» en llevar la barra del destello de 0 a 100 %.
const FLASH_PLAY_SECONDS := 0.45
## Segundos que tarda «Reproducir» en llevar la barra de las chispas de 0 a 100 %.
const SPARKS_PLAY_SECONDS := 0.40

# Destello. El material vive en la escena (sub_recurso del quad) para poder
# retocar sus uniforms en el inspector sin tocar el código.
@onready var _flash_quad: MeshInstance2D = %FlashQuad
@onready var _flash_material: ShaderMaterial = _flash_quad.material as ShaderMaterial
@onready var _flash_time: HSlider = %FlashTime
@onready var _flash_percent: Label = %FlashPercent
@onready var _flash_play: Button = %FlashPlay
@onready var _flash_spikes: HSlider = %FlashSpikes
@onready var _flash_spikes_value: Label = %FlashSpikesValue
@onready var _flash_ring_width: HSlider = %FlashRingWidth
@onready var _flash_ring_width_value: Label = %FlashRingWidthValue

# Chispas.
@onready var _sparks_quad: MeshInstance2D = %SparksQuad
@onready var _sparks_material: ShaderMaterial = _sparks_quad.material as ShaderMaterial
@onready var _sparks_time: HSlider = %SparksTime
@onready var _sparks_percent: Label = %SparksPercent
@onready var _sparks_play: Button = %SparksPlay
@onready var _sparks_seed_button: Button = %SparksSeed
@onready var _sparks_seed_value: Label = %SparksSeedValue
@onready var _sparks_spread: HSlider = %SparksSpread
@onready var _sparks_spread_value: Label = %SparksSpreadValue
@onready var _sparks_tail: HSlider = %SparksTail
@onready var _sparks_tail_value: Label = %SparksTailValue

var _flash_tween: Tween
var _sparks_tween: Tween


func _ready() -> void:
	_flash_time.value_changed.connect(_on_flash_time_changed)
	_sparks_time.value_changed.connect(_on_sparks_time_changed)
	_flash_play.pressed.connect(_on_flash_play_pressed)
	_sparks_play.pressed.connect(_on_sparks_play_pressed)
	_sparks_seed_button.pressed.connect(_on_sparks_seed_pressed)

	# Los mandos arrancan con el valor que ya tiene el material (0,4; 0,24...),
	# así la escena y el shader no pueden desincronizarse.
	_bind_param(_flash_spikes, _flash_material, &"spikes", _flash_spikes_value, "%.2f")
	_bind_param(_flash_ring_width, _flash_material, &"ring_width", _flash_ring_width_value, "%.2f")
	_bind_param(_sparks_spread, _sparks_material, &"spread", _sparks_spread_value, "%.2f")
	_bind_param(_sparks_tail, _sparks_material, &"tail", _sparks_tail_value, "%.2f")

	_apply_time(_flash_material, _flash_percent, _flash_time.value)
	_apply_time(_sparks_material, _sparks_percent, _sparks_time.value)
	_update_seed_label(float(_sparks_material.get_shader_parameter(&"seed")))


# --- Tiempo (uniform progress) ----------------------------------------------


func _apply_time(material: ShaderMaterial, percent_label: Label, percent: float) -> void:
	material.set_shader_parameter(&"progress", percent / 100.0)
	percent_label.text = "%d %%" % roundi(percent)


func _on_flash_time_changed(percent: float) -> void:
	_apply_time(_flash_material, _flash_percent, percent)


func _on_sparks_time_changed(percent: float) -> void:
	_apply_time(_sparks_material, _sparks_percent, percent)


## Anima la barra del destello de 0 a 100 %; la barra, al cambiar, actualiza el
## shader. Así «Reproducir» y arrastrar a mano pasan por el mismo camino.
func _on_flash_play_pressed() -> void:
	_flash_tween = _restart_tween(_flash_tween)
	_flash_time.value = 0.0
	_flash_tween.tween_property(_flash_time, "value", 100.0, FLASH_PLAY_SECONDS)


func _on_sparks_play_pressed() -> void:
	_sparks_tween = _restart_tween(_sparks_tween)
	_sparks_time.value = 0.0
	_sparks_tween.tween_property(_sparks_time, "value", 100.0, SPARKS_PLAY_SECONDS)


## Cancela la reproducción anterior para que dos clics seguidos no se peleen.
func _restart_tween(tween: Tween) -> Tween:
	if tween != null and tween.is_valid():
		tween.kill()
	return create_tween()


# --- Uniforms de forma -------------------------------------------------------


## Conecta un slider a un uniform: al moverlo escribe el valor en el material y
## lo muestra en su etiqueta. [param format] da el formato del número (p. ej.
## [code]"%.2f"[/code]).
func _bind_param(slider: HSlider, material: ShaderMaterial, param: StringName, value_label: Label, format: String) -> void:
	slider.set_value_no_signal(float(material.get_shader_parameter(param)))
	value_label.text = format % slider.value
	slider.value_changed.connect(_on_param_changed.bind(material, param, value_label, format))


func _on_param_changed(value: float, material: ShaderMaterial, param: StringName, value_label: Label, format: String) -> void:
	material.set_shader_parameter(param, value)
	value_label.text = format % value


## Nueva semilla: las chispas se generan a partir de un hash, así que cambiarla
## dibuja otro abanico sin tocar la animación.
func _on_sparks_seed_pressed() -> void:
	var new_seed := randf() * 100.0
	_sparks_material.set_shader_parameter(&"seed", new_seed)
	_update_seed_label(new_seed)


func _update_seed_label(seed_value: float) -> void:
	_sparks_seed_value.text = "semilla %.1f" % seed_value
