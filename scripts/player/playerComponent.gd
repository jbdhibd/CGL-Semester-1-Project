extends Component
class_name PlayerComponent

var player:Player

func _ready() -> void:
	if entity is Player: player = entity
	else: Debug.verify_type(player, "Player")
