extends ScrollContainer

const ROOM_ITEM_SKELETON: PackedScene = preload("res://scenes/RoomItemSkeleton.tscn")
const LIST_SIZE = 4

var _pulse: Tween

@onready var loading_room_list: VBoxContainer = $MarginContainer/LoadingRoomList

func _ready() -> void:
	for i in range(LIST_SIZE):
		var item = ROOM_ITEM_SKELETON.instantiate()
		loading_room_list.add_child(item)
	hide()
		

func start_loading() -> void:
	show()
	if _pulse:
		_pulse.kill()
	_pulse = create_tween().set_loops()
	_pulse.tween_property(loading_room_list, "modulate:a", 0.1, 1.0).set_trans(Tween.TRANS_SINE)
	_pulse.tween_property(loading_room_list, "modulate:a", 0.45, 1.0).set_trans(Tween.TRANS_SINE)

func stop_loading() -> void:
	# Stops immediately when the response arrives, no artificial minimum wait.
	if _pulse:
		_pulse.kill()
	loading_room_list.modulate.a = 1.0
	hide()
