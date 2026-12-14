extends ItemList

## The player's paint bucket storage component.
@export var player_paint_bucket_storage : PaintBucketStorage
## The icon to display in the UI.
@export var paint_bucket_icon : Texture2D

var current_idx: int = -1
var active_count: int = 0

func _ready() -> void:
	clear()
	for i in range(player_paint_bucket_storage.max_paint_buckets):
		current_idx = add_icon_item(paint_bucket_icon, false)
		set_item_disabled(current_idx, true)
	player_paint_bucket_storage.paint_buckets_changed.connect(_on_paint_buckets_changed)
	current_idx = 0

func _on_paint_buckets_changed(count: int) -> void:
	active_count = clampi(active_count + count, 0, player_paint_bucket_storage.max_paint_buckets)
	print("Paint Buckets Changed: ", count)
	if count < 0:
		for i in range(-count):
			current_idx -= 1
			set_item_disabled(current_idx, true)
	else:
		for i in range(count):
			set_item_disabled(current_idx, false)
			current_idx += 1
