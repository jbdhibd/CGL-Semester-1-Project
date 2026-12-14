extends PlayerComponent
class_name PlayerInputComponent

var direction:Vector2

func get_WASD_input():
	direction = Input.get_vector("left", "right", "forward", "backward")
	return direction
