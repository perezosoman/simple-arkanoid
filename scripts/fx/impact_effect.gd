@abstract
class_name ImpactEffect
extends Resource

## Efecto visual de un impacto.
##
## Es un recurso para que cada superficie tenga su propia variante (color,
## tamaño, duración...) editada desde el inspector, sin código. Lo reproduce
## [ImpactEmitter] cuando la pelota choca contra su cuerpo.
##
## Para una forma nueva no hay que tocar nada existente: hereda de esta clase,
## sobrescribe [method _create_visual] y crea un [code].tres[/code] de ese tipo
## para asignarlo al [ImpactEmitter] de las superficies que lo usen.

## Los efectos se dibujan por encima de bloques, paredes y paleta.
const DRAW_ORDER := 5

## Escala del quad del efecto, en píxeles. Su eje +X se orienta hacia fuera de
## la superficie, así que un valor mayor en Y alarga el efecto a lo largo de la
## superficie (útil para la paleta, que es ancha y plana).
@export var size: Vector2 = Vector2(58.0, 58.0)
## Color base del efecto.
@export var color: Color = Color(0.82, 0.92, 1.0)
## Segundos que tarda el efecto en apagarse y liberarse.
@export var duration: float = 0.18
## Separación respecto al punto de contacto, para que la superficie no lo tape.
@export var surface_offset: float = 5.0


## Reproduce el efecto en [param point], orientado según [param normal].
## El nodo visual se cuelga de [param host] y se libera solo al terminar.
func play(host: Node, point: Vector2, normal: Vector2) -> void:
	var visual := _create_visual()
	if visual == null:
		push_error("ImpactEffect: _create_visual() debe devolver el nodo visual del efecto.")
		return

	visual.z_index = DRAW_ORDER
	host.add_child(visual)
	visual.global_position = point + normal * surface_offset
	# La normal sale de la superficie, así que el eje +X del quad mira hacia fuera.
	visual.rotation = normal.angle()
	visual.scale = size

	var tween := visual.create_tween()
	tween.tween_method(_set_progress.bind(visual), 0.0, 1.0, duration)
	tween.tween_callback(visual.queue_free)


## Crea el nodo visual ya configurado, sin añadirlo al árbol.
## Los tipos de efecto deben implementarlo.
@abstract
func _create_visual() -> Node2D


## Aplica el avance de la animación, de 0 a 1. Por defecto mueve el uniform
## [code]progress[/code] del [ShaderMaterial] del visual; un efecto que no use
## ese uniform puede sobrescribirlo.
func _set_progress(value: float, visual: Node2D) -> void:
	var material := visual.material as ShaderMaterial
	if material != null:
		material.set_shader_parameter("progress", value)
