extends PlayerComponent
class_name PlayerCollisionComponent

@export var collisionShape:CollisionShape3D
@export var headPosition:Node3D
@export var jumpRay:RayCast3D
@export var leftWallRay:RayCast3D
@export var rightWallRay:RayCast3D
@export var CollisionDetector:Area3D


var baseHeight:float = 2.5
var baseHeadPositionY:float

var crouchHeight:float = baseHeight/2
var crouchHeadPositionY:float

var crouchChangeWeight = 0.2

var crouchCollisionPositionY


func _ready() -> void:
	super()
	baseHeight = collisionShape.shape.height
	baseHeadPositionY = headPosition.position.y
	crouchCollisionPositionY = -crouchHeight/2
	crouchHeadPositionY = baseHeadPositionY-crouchHeight


func crouchCollider(delta:float):
	collisionShape.shape.height = lerp(collisionShape.shape.height, crouchHeight, crouchChangeWeight)
	collisionShape.position.y = lerp(collisionShape.position.y, crouchCollisionPositionY, crouchChangeWeight)
	headPosition.position.y = lerp(headPosition.position.y, crouchHeadPositionY, crouchChangeWeight)

func normalCollider(delta:float):
	collisionShape.shape.height = lerp(collisionShape.shape.height, baseHeight, crouchChangeWeight)
	collisionShape.position.y = lerp(collisionShape.position.y, 0.0, crouchChangeWeight)
	headPosition.position.y = lerp(headPosition.position.y, baseHeadPositionY, crouchChangeWeight)

func checkJumpRay():
	return jumpRay.is_colliding()

func checkWallrunRays():
	return leftWallRay.is_colliding() or rightWallRay.is_colliding()
