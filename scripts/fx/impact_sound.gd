class_name ImpactSound
extends Resource

## Sonido de un impacto.
##
## Es un recurso para que cada superficie tenga su propio audio, volumen y
## variación de tono ajustados desde el inspector, igual que [ImpactEffect] hace
## con el efecto visual. Lo reproduce [ImpactEmitter] en cada golpe.

## Audio que se escucha; sin stream no suena nada.
@export var stream: AudioStream
## Volumen del impacto, en decibelios. Los sonidos más frecuentes van más bajos.
@export_range(-40.0, 6.0, 0.5) var volume_db: float = 0.0
## Variación aleatoria de tono (0.06 ≈ ±6 %). Evita que dos golpes seguidos
## suenen idénticos cuando se repiten muchas veces por segundo.
@export_range(0.0, 0.5, 0.01) var pitch_variation: float = 0.06


## Reproduce el sonido colgándolo de [param host]. Cada golpe usa su propio
## reproductor para poder solaparse con el anterior, y se libera solo al terminar.
func play(host: Node) -> void:
	if stream == null:
		return
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = 1.0 + randf_range(-pitch_variation, pitch_variation)
	player.finished.connect(player.queue_free)
	host.add_child(player)
	player.play()
