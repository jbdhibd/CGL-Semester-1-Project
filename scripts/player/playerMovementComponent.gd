extends PlayerComponent
class_name PlayerMovementComponent

#NEEDED: ledge grab, wall sliding, maybe mounting but kinda unnecessary
#jump queueing, camera bobs and effects, crouching
#maybe make raycasts to detect if on wall too so as to make it feel snappier 
#("bug" sometimes lets you fall for a second before clinging onto the wall)
#prob happening due to needing to check positions when in contact with wall, so checking ahead with rays would fix
#INCONSISTENCIES on wallrunning no clue why, is kinda a bug, could be this ^
#sticking on wall and not moving during wallriding caused by improper wall riding directions due to camera flicking, fix by checking velocity during wallrun, wallrun velocity always has x and z ~ 3
#sometimes slideSpeedAmount is stuck at 0.0 and slide still continues after letting go of shift


@export_group("Initialize")
@export var InputComponent:PlayerInputComponent
@export var CameraComponent:PlayerCameraComponent
@export var JumpRay:RayCast3D


@export_group("Speeds")
@export var walkSpeed:float = 16.0 ##Speed the player moves at while only pressing ASD keys
@export var runSpeed:float = 21.0 ##Speed the player moves at if W is being pressed
@export var airSpeed:float = 28.0 ##Speed the player moves at if touching nothing


@export_group("Jump")
@export var jumpStrength:float = 17.0
@export var jumpCoyoteTime:float = 0.25
@export var bHopSpeedStrength = 0.8 ##Add or reduce the extra speed gained from bunny hopping/jumping and strafing consecutively
@export var fallGravityMultiplier:float = 0.9 ##When falling, the value of gravity chnages by this ratio so as to make the jump feel tighter


@export_group("Friction")
@export var groundAccel:float = 6.5
@export var groundDecel:float = 12.5

@export var airAccel:float = 0.4
@export var airDecel:float = 0.2


@export_group("Strafing")
@export var baseAirStrafe = 6.0 ##Increasing this value makes it easier to start air strafing, 
@export var maxStrafeAdditionalSpeed = 4.0 ##Maximum speed that air straffing can add to the player


@export_group("Wallrunning")
@export var wallRunSpeed:float = 27.5
@export var wallRunJumpStrength:float = 30.0
@export var minimumSpeedNeededToWallRun:float = 10.0
@export var maxWallRunTime:float = 1.8

@export var wallRunYPositionCurve:Curve
@export var wallRunCurveSampleStrength:float = 3.5


@export_group("Sliding")
@export var addedSlideSpeed:float = 20
@export var minimumSpeedNeededToSlide:float = 15.0
@export var maxSlideTime:float = 1.5 
@export var slideEndSpeed:float = 5.0 ## Speed at which slide state ends
@export var slideCooldown:float = 0.5 ##Only happens when a slide is fully exhausted
@export var slideSpeedPenalty:float = -10.0 ## If the player spams sliding, the amount which added slide speed can dip and slow them down
@export var slideRechargeStrength:float = 10 ##Strength at which the slide recharges its maximum speed, higher is faster
@export var slideFrictionCurve:Curve ## Curve of friction over time


@export_group("Physics")
@export var gravity = 2.9 ##Negative Y velocity pulling down when player isn't on the ground


var baseSpeed:float ##Speed used for linear movements
var aimVelocity:Vector3 ##Velocity using base speed

var gravityVector:Vector3

var inputDirection:Vector2
var moveDirection:Vector3

var canJump:bool = false

var minWallRunPlaneAmount:float = 1.0 ##Volume between start of wallrun, end, and the new wall is used to determine whether or not the player is allowed to wallrun again
var wallRunAngleCheck:float = 0.8 ##Dot product check between wall normal and look direction
var wallRunStartDirection:Vector3
var possibleWallRunDirection:Vector3
var startWallRunPosition:Vector3
var previousWallRunPosition:Vector3
var canWallrun:bool = true
var wallRunTimer:float

var canSlide:bool = true

var slideSpeedAmount:float = addedSlideSpeed
var slideDirection:Vector3
var slideTime:float


func _physics_update(delta: float = 0.0) -> void:
	inputDirection = InputComponent.get_WASD_input()
	moveDirection = player.transform.basis * Vector3(inputDirection.x, 0, inputDirection.y)
	aimVelocity = moveDirection * baseSpeed
	
	player.velocity += gravityVector * delta
	
	jump_movement()
	
	player.move_and_slide()
	
	Debug.add_debug_value(InputComponent.direction, "input direction: ")
	Debug.add_debug_value(canJump, "canJump: ")
	Debug.add_debug_value(canWallrun, "canWallrun: ")
	Debug.add_debug_value(checkWallPlane(), "getWallPlane: ")
	Debug.add_debug_value(possibleWallRunDirection, "possibleWallRunDirection")
	Debug.add_debug_value(-(CameraComponent.cameraDirection), "camera direction negative: ")
	Debug.add_debug_value(wallRunTimer, "wallruntimer: ")
	Debug.add_debug_value(slideTime, "slideTime: ")
	Debug.add_debug_value(slideSpeedAmount, "slideSpeedAmount: ")
	Debug.add_debug_value(canSlide, "canSlide: ")
	Debug.add_debug_value(wallRunStartDirection, "wallRunStartDirection: ")
	Debug.add_debug_value(player.get_wall_normal(), "wall normal: ")


func ground_movement(delta:float):
	playerMaxHeightReached = 0.0
	
	gravityVector = Vector3.ZERO
	canJump = true
	canWallrun = true
	baseSpeed = walkSpeed
	
	if inputDirection != Vector2.ZERO:
		if inputDirection.y < 0 and player.velocity.length() >= walkSpeed-0.1:
			baseSpeed = runSpeed
		else:
			baseSpeed = walkSpeed
		
		player.velocity = lerp(player.velocity, aimVelocity, groundAccel * delta)
	else:
		player.velocity = lerp(player.velocity, Vector3.ZERO, groundDecel * delta)
	
	var dotMoveSpeed = player.velocity.dot(moveDirection)
	var bHopVaryingSpeed = baseSpeed - dotMoveSpeed
	if bHopVaryingSpeed > 0:
		var bHopAddedSpeed = groundAccel * baseSpeed * delta
		bHopAddedSpeed = min(bHopAddedSpeed, bHopVaryingSpeed)
		player.velocity += bHopAddedSpeed * moveDirection * bHopSpeedStrength
		
		Debug.add_debug_value(bHopAddedSpeed*bHopSpeedStrength, "bHopAddedSpeed: ")


func air_movement(delta:float):
	baseSpeed = airSpeed
	
	if inputDirection != Vector2.ZERO:
		player.velocity = lerp(player.velocity, aimVelocity, airAccel * delta)
	else:
		player.velocity = lerp(player.velocity, Vector3.ZERO, airDecel * delta)
	
	if player.velocity.y <= 0.0: gravityVector.y -= gravity * fallGravityMultiplier
	else: gravityVector.y -= gravity
	
	var dotCurrentDirection = player.velocity.dot(moveDirection)
	var strafeSpeed = baseAirStrafe - dotCurrentDirection
	
	if strafeSpeed > 0:
		var strafeAccel = maxStrafeAdditionalSpeed
		strafeAccel = min(strafeAccel, strafeSpeed)
		player.velocity += strafeAccel * moveDirection
	
	
	findPlayerMaxHeightReached()
	
	Debug.add_debug_value(dotCurrentDirection, "dotCurrentDirection: ")
	Debug.add_debug_value(strafeSpeed, "additional air speed: ")


func jump_movement():
	if Input.is_action_just_pressed("jump") and canJump:
		CameraComponent.jumpKick()
		player.velocity.y = 0
		gravityVector.y = 0
		
		player.velocity.y += jumpStrength
		canJump = false


func wallrunning(delta:float):
	gravityVector = Vector3.ZERO
	canJump = false
	
	##Stop bug from happening where you can walk along the opposite of the normal
	if wallRunStartDirection.length() == player.get_wall_normal().length():
		if wallRunStartDirection == -player.get_wall_normal():
			var buffer = -wallRunStartDirection.x
			wallRunStartDirection.x = -wallRunStartDirection.z
			wallRunStartDirection.z = buffer
	
	player.velocity = -player.get_wall_normal() * 2
	player.velocity += Vector3(wallRunStartDirection.x,0,wallRunStartDirection.z) * wallRunSpeed
	
	if Input.is_action_just_pressed("jump"):
		previousWallRunPosition = player.position
		
		player.velocity += (Vector3.UP + player.get_wall_normal()).normalized() * wallRunJumpStrength
		
		canWallrun = false
	
	wallRunTimer += delta / maxWallRunTime
	
	player.velocity.y += wallRunYPositionCurve.sample(wallRunTimer/maxWallRunTime) * wallRunCurveSampleStrength
	
	if checkWallrunTimeOver():
		canWallrun = false


func sliding(delta:float):
	if !player.is_on_floor():
		gravityVector.y -= gravity
	
	if (player.velocity.length() < slideEndSpeed) or slideTime >= maxSlideTime:
		canSlide = false
		await get_tree().create_timer(slideCooldown).timeout
		canSlide = true
	else:
		slideTime += delta / maxSlideTime
	
	var slideSpeedDecay = clampf((1-slideTime/(maxSlideTime/2)), 0.0, 1.0)
	slideSpeedAmount = slideSpeedAmount * slideSpeedDecay
	
	var friction = slideFrictionCurve.sample(slideTime/maxSlideTime)
	
	player.velocity = lerp(player.velocity, Vector3.ZERO, friction * delta)


##Helper Functions##
##Many called by State machine

func activateCoyoteTime():
	await get_tree().create_timer(jumpCoyoteTime).timeout
	canJump = false

func checkWallPlane() -> bool:
	var check = abs(startWallRunPosition.dot(previousWallRunPosition.cross(player.global_position)))/1000
	return check >= minWallRunPlaneAmount

func checkWallrunAngle() -> bool:
	var check = CameraComponent.cameraDirection.dot(player.get_wall_normal())
	if check > -wallRunAngleCheck and check < wallRunAngleCheck: return true
	else: return false

func checkWallrunSpeed() -> bool:
	return player.velocity.length() >= minimumSpeedNeededToWallRun

func checkWallrunInput() -> bool:
	return inputDirection.y < 0

func startOfWallRunInitialize():
	wallRunTimer = 0.0
	wallRunStartDirection = possibleWallRunDirection
	startWallRunPosition = player.global_position

func checkWallrunTimeOver():
	return wallRunTimer >= maxWallRunTime

##Exists to make the wall running direction not be 0 ever and to find the correct x or z direction
func calculatePossibleWallRunDirection():
	if (CameraComponent.cameraDirection).x != 0:
		if abs(CameraComponent.cameraDirection.x) > abs(CameraComponent.cameraDirection.z):
			possibleWallRunDirection = Vector3(sign(-CameraComponent.cameraDirection.x),0,0)
	if (CameraComponent.cameraDirection).z != 0:
		if abs(CameraComponent.cameraDirection.z) > abs(CameraComponent.cameraDirection.x):
			possibleWallRunDirection = Vector3(0,0,sign(-CameraComponent.cameraDirection.z))

func checkCanSlide(isInSlideState:bool = false):
	if isInSlideState:
		return (Input.is_action_pressed("slide") and canSlide)
	else:
		return (Input.is_action_just_pressed("slide") 
		and player.velocity.length() > minimumSpeedNeededToSlide)

func slideInitialize():
	player.velocity += slideDirection * slideSpeedAmount
	
	slideSpeedAmount -= addedSlideSpeed/4
	slideSpeedAmount = clampf(slideSpeedAmount, slideSpeedPenalty, addedSlideSpeed)
	
	slideTime = 0.0

func calculatePossibleSlideDirection():
	if moveDirection!= Vector3.ZERO:
		slideDirection = moveDirection

##call when NOT sliding
func slideReset(delta:float):
	slideSpeedAmount += delta * slideRechargeStrength
	slideSpeedAmount = clampf(slideSpeedAmount, slideSpeedPenalty, addedSlideSpeed)

var playerMaxHeightReached:float ##Used for camera fall kick
##Used for camera fall kick
func getPlayerMaxHeighReached(): 
	return playerMaxHeightReached

func findPlayerMaxHeightReached():
	if abs(player.velocity.y) > playerMaxHeightReached:
		playerMaxHeightReached = abs(player.velocity.y)
