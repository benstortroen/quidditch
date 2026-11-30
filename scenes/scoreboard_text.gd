extends Label3D

func _ready() -> void:
	GameState.score_changed.connect(_on_score_changed)
	_on_score_changed(GameState.score)  # show the starting score right away

func _on_score_changed(new_score: int) -> void:
	text = str(new_score)
