class_name ImpactEmitter
extends Node

## Componente que hace que una superficie "tenga efecto" al recibir un impacto.
##
## Se añade como hijo del cuerpo (ladrillo, paleta, pared) y se le asignan los
## recursos de [ImpactEffect] (visual) y [ImpactSound] (audio) en el inspector.
## La pelota solo busca este componente: no sabe qué tipo de cuerpo ha golpeado,
## así que para que una superficie nueva tenga efecto basta con añadirle el nodo
## y elegir los recursos.

## Efecto que se dibuja en cada impacto. Si no se asigna, la superficie no tiene efecto.
@export var effect: ImpactEffect
## Sonido que suena en cada impacto. Si no se asigna, la superficie no suena.
@export var sound: ImpactSound
## Tiempo mínimo entre dos efectos sobre esta misma superficie. Evita apilar
## efectos si la pelota se queda pegada al mismo cuerpo.
@export var cooldown_ms: int = 60

var _last_play_ms: int = -1_000_000


## Dibuja el efecto y reproduce el sonido en [param point], orientado según
## [param normal].
func play(point: Vector2, normal: Vector2) -> void:
	if effect == null and sound == null:
		return
	var now := Time.get_ticks_msec()
	if now - _last_play_ms < cooldown_ms:
		return
	_last_play_ms = now

	var host := get_parent()
	if host == null:
		return
	# El efecto cuelga del padre de la superficie (el nivel) y no del cuerpo: los
	# ladrillos se liberan al romperse y el impacto debe sobrevivirles. El audio
	# usa el mismo padre por la misma razón (un ladrillo vive 0,3 s más).
	if effect != null:
		effect.play(host, point, normal)
	if sound != null:
		sound.play(host)


## Devuelve el [ImpactEmitter] que tenga [param body] entre sus hijos, o
## [code]null[/code] si esa superficie no tiene efecto.
static func find_in(body: Node) -> ImpactEmitter:
	for child in body.get_children():
		if child is ImpactEmitter:
			return child as ImpactEmitter
	return null
