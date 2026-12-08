class_name FlashImpact
extends ImpactEffect

## Destello procedural: núcleo, aura, onda expansiva y una estrella opcional.
##
## Todo lo dibuja [code]shaders/impact_flash.gdshader[/code], así que no usa
## texturas ni partículas y funciona en el renderizador *Compatibility* y en la
## exportación Web. El tamaño lo pone [member ImpactEffect.size] y la forma la
## configuran los parámetros de abajo.

const SHADER := preload("res://shaders/impact_flash.gdshader")

@export_group("Núcleo")
## Radio del punto brillante central.
@export_range(0.0, 0.8) var core_size: float = 0.34
## Intensidad del núcleo.
@export_range(0.0, 4.0) var core_strength: float = 2.4
## Intensidad del halo ancho que rodea al núcleo.
@export_range(0.0, 2.0) var aura_strength: float = 0.7

@export_group("Onda expansiva")
## Radio en el que nace la onda.
@export_range(0.0, 1.5) var ring_start: float = 0.06
## Radio máximo de la onda.
@export_range(0.0, 1.5) var ring_end: float = 0.85
## Grosor del anillo.
@export_range(0.01, 0.6) var ring_width: float = 0.24
## Intensidad del anillo.
@export_range(0.0, 4.0) var ring_strength: float = 0.9

@export_group("Estrella")
## Fuerza de los rayos; 0 los desactiva.
@export_range(0.0, 4.0) var spikes: float = 0.4
## Número de puntas.
@export_range(1.0, 12.0) var spike_lobes: float = 4.0
## Longitud de las puntas.
@export_range(0.05, 1.5) var spike_length: float = 0.4
## Cuán finas son las puntas.
@export_range(1.0, 64.0) var spike_sharpness: float = 28.0


func _create_visual() -> Node2D:
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("flash_color", color)
	material.set_shader_parameter("core_size", core_size)
	material.set_shader_parameter("core_strength", core_strength)
	material.set_shader_parameter("aura_strength", aura_strength)
	material.set_shader_parameter("ring_start", ring_start)
	material.set_shader_parameter("ring_end", ring_end)
	material.set_shader_parameter("ring_width", ring_width)
	material.set_shader_parameter("ring_strength", ring_strength)
	material.set_shader_parameter("spikes", spikes)
	material.set_shader_parameter("spike_lobes", spike_lobes)
	material.set_shader_parameter("spike_length", spike_length)
	material.set_shader_parameter("spike_sharpness", spike_sharpness)

	var visual := MeshInstance2D.new()
	visual.material = material
	visual.mesh = QuadMesh.new()
	return visual
