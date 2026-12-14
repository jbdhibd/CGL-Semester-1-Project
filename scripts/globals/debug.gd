extends Node

var debugUiDict:Dictionary[String,String]


func verify_type(node:Node, check:String):
	if node.get_class() == check:
		return
	else:
		print(str(self) + " is asking for Node: " + str(node) + " is not of type " + check)

func add_debug_value(value, text:String):
	if value is Vector3 and value.length() > 1.0:
		value = Vector3i(value)
	elif value is float:
		value = snappedf(value, 0.01)
	debugUiDict[text] = str(value)
