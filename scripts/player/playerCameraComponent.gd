extends PlayerComponent
class_name PlayerCameraComponent

@export_group("Initialize")
@export var pivot:Node3D

@export var mouseMode:Input.MouseMode = Input.MOUSE_MODE_CAPTURED

@export_group("Camera Look Limits")
@export_range(-90, -60) var maxBottomViewingAngle :int = -80
@export_range(90, 60) var maxTopViewingAngle :int = 90

@export_group("Player Setings")
@export var mouseSensitivity = 0.15

@export_group("Camera Effects")
@export_subgroup("Camera WASD Tilt")

@export var forwardTilt:float = 0.6
@export var sidewaysTilt:float = 0.4
@export var maxForwardTilt:float = 1.2
@export var maxSidewaysTilt:float = 1.4
@export var tiltSmoothingWeight:float = 0.1
@export var tiltStopMinSpeed:float = 15

@export_subgroup("Camera Headbob")
@export var bobSideTilt:float = 0.015
@export var bobForwardTilt:float = 0.03
@export var bobFrequency:float = 7.5
@export var bobHeight:float = 0.015
@export var minimumSpeedForBob:float = 1.5

@export_subgroup("Camera FOV Scaling")
@export var baseFov = 75
@export var maxFov = 110
@export var fovSmoothing:float = 3.6
@export var fovScaleStrengthReduction:float = 2


var enableHeadbob:bool = false
var enableTilt:bool = true

var camera:Camera3D

var lookAround:bool = true
var mouseDirection:Vector2

var rotation:Vector3

var cameraDirection:Vector3
var cameraAngle:Vector3
var cameraOffset:Vector3


func _ready() -> void:
	super()
	Input.set_mouse_mode(mouseMode)
	
	camera = pivot.find_children("*", "Camera3D")[0]


func _update(delta: float = 0.0) -> void:
	cameraAngle = Vector3.ZERO
	cameraOffset = Vector3.ZERO
	
	if lookAround:
		rotation.y += mouseDirection.x
		rotation.x += mouseDirection.y
		rotation.x = clamp(rotation.x, deg_to_rad(maxBottomViewingAngle), deg_to_rad(maxTopViewingAngle))
		
		mouseDirection = Vector2.ZERO
		
		rotation.z = 0
		
		##Set Rotations of Head and Player
		pivot.transform.basis = Basis.from_euler(Vector3(rotation.x,0,0))
		player.transform.basis = Basis.from_euler(Vector3(0,rotation.y,0))
		
		cameraDirection = player.global_transform.basis.z
	
	if enableTilt:
		cameraTilt()
	if enableHeadbob:
		cameraBob(delta)
	
	#cameraLandingEffect(delta)
	#cameraJumpingEffect(delta)
	
	fovScaling(delta)
	
	#cameraSlideEffect(delta)
	
	#cameraWallrunEffect(delta)
	
	camera.rotation = cameraAngle
	camera.position.y = cameraOffset.y


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and mouseMode == Input.MOUSE_MODE_CAPTURED:
		if lookAround:
			mouseDirection.x += -event.screen_relative.x * mouseSensitivity/100
			mouseDirection.y += -event.screen_relative.y * mouseSensitivity/100


var bobStepTimer:float
func cameraBob(delta:float):
	var horizontalSpeed = Vector2(player.velocity.x, player.velocity.z).length()
	
	if horizontalSpeed > minimumSpeedForBob:
		bobStepTimer += delta * (horizontalSpeed/bobFrequency)
		bobStepTimer = fmod(bobStepTimer, 1.0) ##Loop timer around
	else:
		bobStepTimer = 0.0
	
	var bobSin = sin(bobStepTimer * 2.0 * PI)/2
	
	var bobForwardTiltAmount = bobSin * deg_to_rad(bobForwardTilt) * horizontalSpeed
	var bobSideTiltAmount = bobSin * deg_to_rad(bobSideTilt) * horizontalSpeed
	
	var bobHeightAmount = bobSin * horizontalSpeed * bobHeight
	
	cameraAngle.x -= bobForwardTiltAmount
	cameraAngle.z -= bobSideTiltAmount
	
	cameraOffset.y += bobHeightAmount


var tiltAngle:Vector3
func cameraTilt():
	var forward = camera.global_transform.basis.z
	var side = camera.global_transform.basis.x
	
	var baseAngle:Vector3 = Vector3.ZERO
	
	var forwardDot = player.velocity.dot(forward)
	var forwardTiltAmount = clampf(forwardDot * deg_to_rad(forwardTilt), deg_to_rad(-maxForwardTilt), deg_to_rad(maxForwardTilt))
	
	baseAngle.x = forwardTiltAmount
	
	var sideDot = player.velocity.dot(side)
	var sideTiltAmount = clampf(sideDot * deg_to_rad(sidewaysTilt), deg_to_rad(-maxSidewaysTilt), deg_to_rad(maxSidewaysTilt))
	
	baseAngle.z = sideTiltAmount
	
	if player.movementComponent.moveDirection != Vector3.ZERO:
		tiltAngle = lerp(tiltAngle, baseAngle, tiltSmoothingWeight)
	else:
		tiltAngle = lerp(tiltAngle, Vector3.ZERO, tiltSmoothingWeight)
	
	cameraAngle.x += tiltAngle.x
	cameraAngle.z -= tiltAngle.z


func fovScaling(delta:float):
	var velocity = Vector2(player.velocity.x, player.velocity.z)
	camera.fov = lerp(camera.fov, baseFov + velocity.length()/fovScaleStrengthReduction, (1 - exp(-fovSmoothing * delta)))
	camera.fov = clampf(camera.fov, baseFov, maxFov)


var fallMaxTime:float = 0.6
var fallTimer:float
var fallValue:float
var fallHeight:float = 3.8
func cameraLandingEffect(delta):
	fallTimer -= delta
	
	var fallKickRatio = max(0.0, fallTimer/fallMaxTime)
	var fallKickAmount = fallKickRatio * fallValue
	
	cameraAngle.x -= lerp(cameraAngle.x, fallKickAmount, 0.25)
	cameraOffset.y -= lerp(cameraOffset.y, fallKickAmount * fallHeight, 0.4)


var jumpKickAngle:Vector3
func cameraJumpingEffect(delta:float):
	cameraAngle += jumpKickAngle


func landKick(strength:float):
	strength = strength/8
	strength = clampf(strength, 0.0, 10.0)
	fallValue = deg_to_rad(strength)
	fallTimer = fallMaxTime


var jumpKickAmount:float
func jumpKick():
	var t:Tween
	if t:
		t.kill()
	t = create_tween()
	t.set_ease(Tween.EASE_OUT)
	t.set_trans(Tween.TRANS_EXPO)
	t.tween_property(self, "jumpKickAngle", Vector3(0.4, 0, 0.1)/15, 0.2)
	t.set_trans(Tween.TRANS_CIRC)
	t.set_ease(Tween.EASE_IN)
	t.tween_property(self, "jumpKickAngle", Vector3.ZERO, 0.5)


var slideTiltMax:float = 25
var slideTiltAmount:float
var slideTiltSign:float = 1.0
func cameraSlideEffect(delta:float):
	cameraAngle.z += lerp(cameraAngle.z, deg_to_rad(slideTiltMax * slideTiltSign), (1 - exp(-2 * delta))) * slideTiltAmount
	slideTiltAmount = lerp(slideTiltAmount, 0.0, (1 - exp(-6 * delta)))

func slideTilt(amount:float = 1.0):
	slideTiltAmount = amount

func calculateSlideTiltSign():
	slideTiltSign = 1.0 if randf() > 0.5 else -1.0

var wallRunTiltAmount:float 
var wallRunTiltMax:float = 60
var wallRunFlip:float = 1.0
func cameraWallrunEffect(delta):
	pass

func wallRunTilt(flip:float):
	pass
