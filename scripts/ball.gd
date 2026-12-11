extends CharacterBody2D
class_name Ball

## Rebota contra las superficies y delega el efecto de impacto en el componente
## [ImpactEmitter] del cuerpo golpeado. La pelota no sabe de qué tipo es: solo
## busca el componente y le pasa el punto y la normal del choque.

var direction: Vector2 = Vector2(1, 1)
@export var speed: float = 5


func _physics_process(_delta: float) -> void:
	velocity = direction * speed
	move_and_slide()
	var collision_count := get_slide_collision_count()
	if collision_count == 0:
		return
	var collision : KinematicCollision2D = get_slide_collision(0)
	direction = direction.bounce(collision.get_normal())
	var collider := collision.get_collider()
	if collider is Block:
		(collider as Block).hit()
	# Un impacto por colisión: un mismo frame puede tocar varias superficies.
	for index in collision_count:
		_emit_impact(get_slide_collision(index))


func _emit_impact(collision: KinematicCollision2D) -> void:
	var body := collision.get_collider() as Node
	if body == null:
		return
	var emitter : ImpactEmitter = ImpactEmitter.find_in(body)
	if emitter == null:
		return
	emitter.play(collision.get_position(), collision.get_normal())
