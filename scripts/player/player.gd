extends CharacterBody3D
class_name Player

var movementComponent:PlayerMovementComponent
var cameraComponent:PlayerCameraComponent
var stateMachine:PLAYER_STATE_MACHINE


func _ready() -> void:
	movementComponent = find_children("*", "PlayerMovementComponent")[0]
	cameraComponent = find_children("*", "PlayerCameraComponent")[0]
	stateMachine = find_children("*", "PLAYER_STATE_MACHINE")[0]


func _physics_process(delta: float) -> void:
	movementComponent._physics_update(delta)
	cameraComponent._update(delta)
	
	stateMachine.manage_states(delta)


func _process(delta: float) -> void:
	Debug.add_debug_value(velocity, "velocity: ")
	Debug.add_debug_value(movementComponent.moveDirection, "move direction: ")
	Debug.add_debug_value(movementComponent.baseSpeed, "current base speed: ")
	Debug.add_debug_value(velocity.length(), "current speed: ")
