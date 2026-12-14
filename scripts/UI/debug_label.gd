extends HBoxContainer
class_name DebugLabel

@onready var text: Label = $text
@onready var value: Label = $value

func set_value(v:String):
	value.text = v

func set_label(l:String):
	text.text = l
