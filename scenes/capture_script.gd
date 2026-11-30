extends Node3D

# Controller Input
@onready var XROrigin : XROrigin3D = get_tree().get_first_node_in_group("player")
@onready var LeftHand : XRController3D = XROrigin.get_node("LeftHand")
@onready var RightHand : XRController3D = XROrigin.get_node("RightHand")

@export var snitch_body : Node3D
var capture_radius := 1.5

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	# connect controller input
	LeftHand.button_pressed.connect(_on_button_pressed.bind(LeftHand))
	RightHand.button_pressed.connect(_on_button_pressed.bind(RightHand))
	
	LeftHand.button_released.connect(_on_button_released.bind(LeftHand))
	RightHand.button_released.connect(_on_button_released.bind(RightHand))
	
	
# ================================================================
# SNITCH CAPTURE LOGIC

func _on_button_pressed(action: String, hand: XRController3D) -> void:
	match action:
		"grip_click":
			try_capture(hand)
	
func _on_button_released(action: String, hand: XRController3D) -> void:
	match action:
		"grip_click":
			try_release(hand)
	
# Capture Snitch if hand that grabbed is within capture radius
func try_capture(hand: XRController3D):
	var distance = (hand.global_position - snitch_body.global_position).length()
	if distance <= capture_radius:
		capture_snitch(hand)

# Release Snitch only if it's being held by the hand that let go
func try_release(hand: XRController3D):
	if get_parent().caught and get_parent().held_by == hand:
		get_parent().release()

func capture_snitch(hand: XRController3D):
	if get_parent().caught:
		return  # already caught; don't score again
	GameState.add_points(150)
	get_parent().catch(hand)
