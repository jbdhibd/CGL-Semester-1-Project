extends Control

@onready var section_one: VBoxContainer = $SectionOne
const DEBUG_LABEL = preload("uid://ciya8pq5gfho")

var labelCount:int = 0
var init:bool = false

var texts:Array[DebugLabel]

func _ready() -> void:
	visible = false

func _process(delta: float) -> void:
	while Debug.debugUiDict.size()-1 >= texts.size():
		var l = DEBUG_LABEL.instantiate()
		section_one.add_child(l)
		texts.append(l)
	
	if Input.is_action_just_pressed("debug"):
		visible = !visible
	
	if visible:
		for i in texts.size():
				texts[i].set_label(Debug.debugUiDict.keys()[i-1])
				texts[i].set_value(Debug.debugUiDict.values()[i-1])
