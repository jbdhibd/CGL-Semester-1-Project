extends PlayerComponent
class_name PLAYER_STATE_MACHINE

@export_group("Initialize")
@export var MovementComponent:PlayerMovementComponent
@export var CameraComponent:PlayerCameraComponent
@export var CollisionComponent:PlayerCollisionComponent

enum STATE{
	GROUND,
	AIR,
	SLIDING,
	WALLRUNNING
}


var currentState:STATE = STATE.GROUND
var previousState:STATE


func change_state(newState:STATE):
	if currentState != newState:
		previousState = currentState
		currentState = newState
		initialize_state()
	
	Debug.add_debug_value(STATE.keys()[currentState], "current state: ")
	Debug.add_debug_value(STATE.keys()[previousState], "previous state: ")


func initialize_state():
	if previousState == STATE.GROUND and currentState == STATE.AIR and MovementComponent.canJump:
		MovementComponent.activateCoyoteTime()
	
	if currentState == STATE.WALLRUNNING:
		MovementComponent.startOfWallRunInitialize()
	
	if currentState == STATE.SLIDING:
		MovementComponent.slideInitialize()
		CameraComponent.calculateSlideTiltSign()
	
	if currentState == STATE.GROUND: CameraComponent.enableHeadbob = true
	else: CameraComponent.enableHeadbob = false
	
	if currentState == STATE.GROUND:
		CameraComponent.landKick(MovementComponent.getPlayerMaxHeighReached())


func manage_states(delta:float):
	if currentState != STATE.SLIDING:
		MovementComponent.slideReset(delta)
		CollisionComponent.normalCollider(delta)
		
		if player.is_on_floor():
			change_state(STATE.GROUND)
		elif !player.is_on_wall():
			change_state(STATE.AIR)
	
	if currentState == STATE.GROUND or currentState == STATE.AIR:
		if MovementComponent.canSlide:
			MovementComponent.calculatePossibleSlideDirection()
			if MovementComponent.checkCanSlide():
				change_state(STATE.SLIDING)
	
	match currentState:
		STATE.GROUND:
			MovementComponent.ground_movement(delta)
			
			if player.is_on_wall_only():
				change_state(STATE.AIR)
			
		STATE.AIR:
			MovementComponent.air_movement(delta)
			
			#Calculate ahead of time
			MovementComponent.calculatePossibleWallRunDirection()
			
			if previousState == STATE.WALLRUNNING and !MovementComponent.canWallrun:
				if MovementComponent.checkWallPlane() and !MovementComponent.checkWallrunTimeOver():
					MovementComponent.canWallrun = true
			
			var wallrunChecks = MovementComponent.canWallrun and MovementComponent.checkWallrunSpeed() and MovementComponent.checkWallrunInput() and MovementComponent.checkWallrunAngle()
			
			if player.is_on_wall_only():
				if wallrunChecks:
				#if (MovementComponent.canWallrun 
				#and MovementComponent.checkWallrunSpeed()
				#and MovementComponent.checkWallrunInput() 
				#and MovementComponent.checkWallrunAngle()):
					change_state(STATE.WALLRUNNING)
			
		STATE.WALLRUNNING:
			MovementComponent.wallrunning(delta)
			CameraComponent.wallRunTilt(-1)
			
			if (!MovementComponent.checkWallrunInput() 
			or !MovementComponent.canWallrun):
				change_state(STATE.AIR)
		
		STATE.SLIDING:
			MovementComponent.sliding(delta)
			CollisionComponent.crouchCollider(delta)
			CameraComponent.slideTilt()
			
			if (!MovementComponent.checkCanSlide(true)) or (!MovementComponent.canSlide):
				if player.is_on_floor(): change_state(STATE.GROUND)
				#else: change_state(STATE.AIR)


func check_current_state_is(stateName:String):
	if currentState == STATE[stateName]: return true
	else: return false

func check_previous_state_is(stateName:String):
	if str(previousState) == STATE[stateName]: return true
	else: return false
