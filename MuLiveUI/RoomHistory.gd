extends VBoxContainer

class_name RoomHistory

const ROOM_HISTORY_ITEM_SCENE: PackedScene = preload("res://scenes/RoomHistoryItem.tscn")
const SHOW_MORE_BUTTON_SCENE: PackedScene = preload("res://scenes/ShowMoreButton.tscn")
# TODO: Make and add a custom room history item skeleton
const ROOM_ITEM_SKELETON: PackedScene = preload("res://scenes/RoomItemSkeleton.tscn")

const MIN_LOADING_MSEC: int = 600
const LIST_SEPARATION: int = 15
const SCROLL_TIME: float = 0.35
const TOP_PADDING: float = 10.0

@onready var room_history_scroll_container: ScrollContainer = $RoomHistoryScrollContainer
@onready var room_history_list: VBoxContainer = $RoomHistoryScrollContainer/MarginContainer/RoomHistoryList

var show_more_button: MainButton
var history_page_number: int = 0
var _loading: bool = false
var _loading_started_msec: int = 0
var _skeleton_group: VBoxContainer
var _scroll_tween: Tween

func _ready() -> void:
	RoomRESTClient.get_rooms_completed.connect(_on_get_rooms_completed)  # connect first
	for child in room_history_list.get_children():
		room_history_list.remove_child(child)
		child.queue_free()
	_request_next_page()

func _request_next_page() -> void:
	if _loading:
		return
	_loading = true
	_loading_started_msec = Time.get_ticks_msec()
	_remove_show_more_button()
	_show_skeletons()
	RoomRESTClient.get_rooms(PlayerSession.player.id, history_page_number, PlayerSession.jwt)

func _show_skeletons() -> void:
	_skeleton_group = VBoxContainer.new()
	_skeleton_group.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_skeleton_group.add_theme_constant_override("separation", LIST_SEPARATION)
	for i in GameConstants.ROOM_HISTORY_PAGE_SIZE:
		_skeleton_group.add_child(ROOM_ITEM_SKELETON.instantiate())
	room_history_list.add_child(_skeleton_group)

	var pulse: Tween = _skeleton_group.create_tween().set_loops()   # dies with the group
	pulse.tween_property(_skeleton_group, "modulate:a", 0.15, 1.0).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(_skeleton_group, "modulate:a", 0.45, 1.0).set_trans(Tween.TRANS_SINE)

	_scroll_to_end()

func _clear_skeletons() -> void:
	if _skeleton_group:
		room_history_list.remove_child(_skeleton_group)
		_skeleton_group.queue_free()
		_skeleton_group = null
		
func _on_get_rooms_completed(res: ApiResponse) -> void:
	if not _loading:
		return   
	_loading = false

	var elapsed: int = Time.get_ticks_msec() - _loading_started_msec
	if elapsed < MIN_LOADING_MSEC:
		await get_tree().create_timer((MIN_LOADING_MSEC - elapsed) / 1000.0).timeout
	_clear_skeletons()

	if not res.success:
		PopupFactory.error("Could not load room history")
		_add_show_more_button()   # lets the player retry
		return

	history_page_number += 1
	var rooms: Array[RoomItemDto] = res.data
	var new_items: Array[RoomHistoryItem] = []
	for room in rooms:
		var item: RoomHistoryItem = ROOM_HISTORY_ITEM_SCENE.instantiate()
		item.room = room
		item.modulate.a = 0.0
		room_history_list.add_child(item)
		new_items.append(item)

	if rooms.size() >= GameConstants.ROOM_HISTORY_PAGE_SIZE:
		_add_show_more_button()
	if not new_items.is_empty():
		_reveal(new_items)

func _reveal(items: Array[RoomHistoryItem]) -> void:
	for i in items.size():                # fade the cards in one after another
		var tween: Tween = items[i].create_tween()
		tween.tween_interval(i * 0.08)
		tween.tween_property(items[i], "modulate:a", 1.0, 0.25)

	await _wait_for_layout()
	if not is_instance_valid(items[0]):
		return
	# put the first new card at the top of the visible area
	var scroll: ScrollContainer = room_history_scroll_container
	var offset: float = items[0].global_position.y - scroll.global_position.y
	_scroll_to(scroll.scroll_vertical + offset - TOP_PADDING)

# ---------- show more button ----------

func _add_show_more_button() -> void:
	_remove_show_more_button()
	show_more_button = SHOW_MORE_BUTTON_SCENE.instantiate()
	room_history_list.add_child(show_more_button)
	show_more_button.pressed.connect(_request_next_page)

func _remove_show_more_button() -> void:
	if show_more_button:
		room_history_list.remove_child(show_more_button)
		show_more_button.queue_free()
		show_more_button = null

func _wait_for_layout() -> void:
	await get_tree().process_frame
	await get_tree().process_frame

func _scroll_to_end() -> void:
	await _wait_for_layout()
	var bar: ScrollBar = room_history_scroll_container.get_v_scroll_bar()
	_scroll_to(bar.max_value - bar.page)

func _scroll_to(target: float) -> void:
	var bar: ScrollBar = room_history_scroll_container.get_v_scroll_bar()
	var max_scroll: float = maxf(bar.max_value - bar.page, 0.0)
	if _scroll_tween:
		_scroll_tween.kill()
	_scroll_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_scroll_tween.tween_property(
		room_history_scroll_container, "scroll_vertical",
		int(clampf(target, 0.0, max_scroll)), SCROLL_TIME
	)
