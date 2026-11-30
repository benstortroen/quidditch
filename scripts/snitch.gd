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


func _ready() -> void:
	# flap wings animation plays
	animation_player.play("flap_wings")

# ================================================================
# SNITCH MOVEMENT LOGIC

# small radius timer
# snitch body goes to new position within a small radius
func _on_timer_timeout() -> void:
	# prevent movement during debug mode
	if debug: return
	
	# try a few random spots; take the first one with a clear path
	for i in max_attempts:
		var x = randf_range(-small_radius, small_radius)
		var y = randf_range(-small_radius, small_radius)
		var z = randf_range(-small_radius, small_radius)
		var new_pos = Vector3(x, y, z)
		if _is_path_clear(body.global_position, to_global(new_pos)):
			var tween = create_tween()
			tween.tween_property(body, "position", new_pos, 0.5).set_trans(Tween.TRANS_CIRC)
			return
	# no clear path found this tick; stay put and try again next timeout

# TODO: big radius timer
# snitch rig goes to new position within the bounds of the arena
func _on_roam_timer_timeout() -> void:
	# prevent movement during debug mode
	if debug: return
	
	# Only attempt to move a reasonable amount of times
	for i in max_attempts:
		# find new position from bounding shape
		var new_pos = _random_point_in_bounds()
		
		# check if snitch can move towards new position without obstruction
		if _is_path_clear(body.global_position, to_global(new_pos)):
			# move snitch to new positon
			var tween = create_tween()
			var distance = (new_pos - global_position).length()
			var duration = distance / roam_speed
			tween.tween_property(self, "position", new_pos, duration).set_trans(Tween.TRANS_CIRC)
			# start next roam timer
			roam_timer.start()
			return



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
