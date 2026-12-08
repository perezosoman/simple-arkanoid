class_name SparksImpact
extends ImpactEffect

## Chispas procedurales: cada píxel calcula la cabeza y la estela de un puñado
## de chispas, sin partículas ni texturas ([code]shaders/impact_sparks.gdshader[/code]).
##
## Cada impacto usa una semilla aleatoria, así que no hay dos abanicos iguales.
## El abanico se abre alrededor del eje +X, que es la normal del impacto.

const SHADER := preload("res://shaders/impact_sparks.gdshader")

## Color del punto caliente de cada chispa.
@export var core_color: Color = Color(1.0, 0.97, 0.85)
## Número de chispas del abanico.
@export_range(1, 24) var spark_count: int = 16
## Apertura del abanico, en radianes.
@export_range(0.0, 6.283) var spread: float = 2.1
## Distancia que recorren las chispas.
@export_range(0.0, 1.5) var travel: float = 1.0
## Cuánto caen las chispas según avanza el efecto.
@export_range(-1.0, 1.0) var gravity: float = 0.24
## Longitud de la estela.
@export_range(0.0, 1.0) var tail: float = 0.4
## Grosor de la estela.
@export_range(0.001, 0.1) var thickness: float = 0.02


func _create_visual() -> Node2D:
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("spark_color", color)
	material.set_shader_parameter("core_color", core_color)
	material.set_shader_parameter("spark_count", spark_count)
	material.set_shader_parameter("spread", spread)
	material.set_shader_parameter("travel", travel)
	material.set_shader_parameter("gravity", gravity)
	material.set_shader_parameter("tail", tail)
	material.set_shader_parameter("thickness", thickness)
	material.set_shader_parameter("seed", randf() * 100.0)

	var visual := MeshInstance2D.new()
	visual.material = material
	visual.mesh = QuadMesh.new()
	return visual
