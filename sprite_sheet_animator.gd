extends Sprite2D
class_name SpriteSheetAnimator

## Automatically splits a SpriteSheet texture into per-row animations.
## Each row of the grid becomes a separate animation.
## Place on any Sprite2D node and set the texture + grid size.

@export var grid_cols: int = 4
@export var grid_rows: int = 1
@export var default_fps: float = 8.0
@export var autoplay: String = ""

var _animations: Dictionary = {}
var _fps: Dictionary = {}
var _current_anim: String = ""
var _frame_index: int = 0
var _anim_timer: float = 0.0

func _ready() -> void:
	region_enabled = true
	centered = false
	if texture:
		_setup_spritesheet()
	if autoplay and _animations.has(autoplay):
		_current_anim = autoplay


func _setup_spritesheet() -> void:
	if not texture:
		return

	var frame_w: float = float(texture.get_width()) / float(grid_cols)
	var frame_h: float = float(texture.get_height()) / float(grid_rows)
	assert(frame_w > 0 and frame_h > 0, "Invalid frame size: texture %dx%d / grid %dx%d" % [
		texture.get_width(), texture.get_height(), grid_cols, grid_rows
	])

	var row_names: PackedStringArray = ["front", "back", "right", "left",
		"front_extra", "back_extra", "right_extra", "left_extra"]

	for row in range(grid_rows):
		var anim_name: String = row_names[row] if row < row_names.size() else "row_%d" % row
		var frames: Array[Rect2] = []
		for col in range(grid_cols):
			frames.append(Rect2(col * frame_w, row * frame_h, frame_w, frame_h))
		_animations[anim_name] = frames
		_fps[anim_name] = default_fps

	if _animations.has("front"):
		_current_anim = "front"


func _process(delta: float) -> void:
	if _current_anim.is_empty() or not _animations.has(_current_anim):
		return
	var frames: Array[Rect2] = _animations[_current_anim]
	if frames.is_empty():
		return
	var frame_duration: float = 1.0 / _fps[_current_anim]
	_anim_timer += delta
	while _anim_timer >= frame_duration:
		_anim_timer -= frame_duration
		_frame_index = (_frame_index + 1) % frames.size()
	region_rect = frames[_frame_index]


func play(anim_name: String) -> void:
	if _animations.has(anim_name) and _current_anim != anim_name:
		_current_anim = anim_name
		_frame_index = 0
		_anim_timer = 0.0


func get_animation_names() -> PackedStringArray:
	var names: PackedStringArray = []
	for key in _animations:
		names.append(key)
	return names
