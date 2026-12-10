extends Node3D

@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var body: MeshInstance3D = $Body
@export var debug: bool = false


# jitter
var small_radius: float = 5.0
var max_attempts: int = 8 # random spots to try per timeout
var clearance: float = 0.5 # extra ray length past the target, keeps snitch off walls

# roaming
@export var bounds_shape : CollisionShape3D
@onready var roam_timer: Timer = $RoamTimer
var roam_speed: float = 15.0

# capture
var caught := false
var held_by: XRController3D = null   # hand currently holding the snitch
var _home_parent: Node               # where the snitch lives in the scene when free
var _home_scale: Vector3
var _jitter_tween: Tween
var _roam_tween: Tween

# hand pose while the right hand holds the snitch
@export var held_pose_right: XRToolsHandPoseSettings = preload("res://poses/pose_pingpong_right.tres")
var _posed_hand: XRToolsHand = null


func _ready() -> void:
	# flap wings animation plays
	animation_player.play("flap_wings")

# ================================================================
# SNITCH MOVEMENT LOGIC

# small radius timer
# snitch body goes to new position within a small radius
func _on_timer_timeout() -> void:
	# prevent movement during debug mode or once caught
	if debug or caught: return
	
	# try a few random spots; take the first one with a clear path
	for i in max_attempts:
		var x = randf_range(-small_radius, small_radius)
		var y = randf_range(-small_radius, small_radius)
		var z = randf_range(-small_radius, small_radius)
		var new_pos = Vector3(x, y, z)
		if _is_path_clear(body.global_position, to_global(new_pos)):
			_jitter_tween = create_tween()
			_jitter_tween.tween_property(body, "position", new_pos, 0.5).set_trans(Tween.TRANS_CIRC)
			return
	# no clear path found this tick; stay put and try again next timeout

# TODO: big radius timer
# snitch rig goes to new position within the bounds of the arena
func _on_roam_timer_timeout() -> void:
	# prevent movement during debug mode or once caught
	if debug or caught: return
	
	# Only attempt to move a reasonable amount of times
	for i in max_attempts:
		# find new position from bounding shape
		var new_pos = _random_point_in_bounds()
		
		# check if snitch can move towards new position without obstruction
		# new_pos is already in world space
		if _is_path_clear(body.global_position, new_pos):
			# move snitch to new positon
			_roam_tween = create_tween()
			var distance = (new_pos - global_position).length()
			var duration = distance / roam_speed
			_roam_tween.tween_property(self, "global_position", new_pos, duration).set_trans(Tween.TRANS_CIRC)
			# start next roam timer
			roam_timer.start()
			return



# ================================================================
# CAPTURE: stop moving and attach to the hand that caught it
func catch(hand: XRController3D) -> void:
	if caught:
		return
	caught = true
	held_by = hand
	_home_parent = get_parent()
	_home_scale = scale

	# stop everything that moves the snitch
	$JitterTimer.stop()
	roam_timer.stop()
	if _jitter_tween: _jitter_tween.kill()
	if _roam_tween: _roam_tween.kill()

	# move into the hand
	var snitch_marker: Node3D = hand.get_node("SnitchMarker")
	reparent(hand, false)                # false = snap to the hand instead of keeping world transform
	transform = snitch_marker.transform
	body.position = Vector3.ZERO         # undo any jitter offset on the body

	# switch the right hand to the PingPong pose while holding
	if hand.tracker == &"right_hand" and held_pose_right:
		_posed_hand = XRTools.find_xr_child(hand, "*", "XRToolsHand") as XRToolsHand
		if _posed_hand:
			_posed_hand.add_pose_override(self, 0, held_pose_right)


# RELEASE: let go from the hand and resume flying from where it was dropped
func release() -> void:
	if not caught:
		return

	# put the hand back to its default pose
	if _posed_hand:
		_posed_hand.remove_pose_override(self)
		_posed_hand = null

	reparent(_home_parent, true)         # true = keep current world position (where the hand is)
	rotation = Vector3.ZERO              # fly upright again
	scale = _home_scale                  # undo any scale picked up from the hand marker

	caught = false
	held_by = null

	# force a roam 
	_on_roam_timer_timeout()

	# resume movement
	$JitterTimer.start()
	roam_timer.start()


# CHECK IF SNITCH CAN MOVE IN DIRECTION WITHOUT INTERRUPTION
# shoot a ray from `from` to `to` (global space), extended by clearance
# so the snitch doesn't end up stopping right against a surface
func _is_path_clear(from: Vector3, to: Vector3) -> bool:
	var dir := to - from
	if dir.is_zero_approx():
		return true
	var query := PhysicsRayQueryParameters3D.create(from, to + dir.normalized() * clearance)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty()
	
func _random_point_in_bounds() -> Vector3:
	# find a point in box's local space, then use the box's global
	# transform to convert it to world space
	var box := bounds_shape.shape as BoxShape3D
	var half := box.size / 2.0
	var local_point := Vector3(
		randf_range(-half.x, half.x),
		randf_range(-half.y, half.y),
		randf_range(-half.z, half.z)
	)
	return bounds_shape.global_transform * local_point
