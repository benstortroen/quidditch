extends Node3D

@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var body: MeshInstance3D = $Body

var small_radius: float = 5.0
var max_attempts: int = 8 # random spots to try per timeout
var clearance: float = 0.5 # extra ray length past the target, keeps snitch off walls

func _ready() -> void:
	# flap wings always
	animation_player.play("flap_wings")
	
func _on_grab():
	GameState.add_points(150)


# small radius timer
# snitch body goes to new position within a small radius
func _on_timer_timeout() -> void:
	# try a few random spots; take the first one with a clear path
	for i in max_attempts:
		var x = randf_range(-small_radius, small_radius)
		var y = randf_range(-small_radius, small_radius)
		var z = randf_range(-small_radius, small_radius)
		var final_pos = Vector3(x, y, z)
		if _is_path_clear(body.global_position, to_global(final_pos)):
			var tween = create_tween()
			tween.tween_property(body, "position", final_pos, 0.5).set_trans(Tween.TRANS_CIRC)
			return
	# no clear path found this tick; stay put and try again next timeout


# shoot a ray from `from` to `to` (global space), extended by clearance
# so the snitch doesn't end up stopping right against a surface
func _is_path_clear(from: Vector3, to: Vector3) -> bool:
	var dir := to - from
	if dir.is_zero_approx():
		return true
	var query := PhysicsRayQueryParameters3D.create(from, to + dir.normalized() * clearance)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty()

# big radius timer
# snitch rig goes to new position within the bounds of the arena
