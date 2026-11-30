extends Node3D

@export var is_on: bool = false
@onready var arrow: Node3D = $Arrow
@onready var snitch: Node3D = get_tree().get_first_node_in_group("snitch")

# Controller Input
@onready var XROrigin : XROrigin3D = get_tree().get_first_node_in_group("player")
@onready var LeftHand : XRController3D = XROrigin.get_node("LeftHand")
@onready var RightHand : XRController3D = XROrigin.get_node("RightHand")

func _ready() -> void:
	# connect controller input
	RightHand.button_pressed.connect(_on_button_pressed)
	
	visible = false

func _on_button_pressed(action: String):
	match action:
		"ax_button":
			visible = !visible
		"by_button":
			visible = !visible

func _process(_delta: float) -> void:
	if !snitch: return # null safeguard
	var body = snitch.get_node("Body")
	arrow.look_at(body.global_position, Vector3.UP, true)
