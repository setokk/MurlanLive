extends Popup
class_name HandLayoutEditor

## Emitted when the player presses Save after passing validation.
## `original` is null when this editor was opened via open_for_create();
## the caller adds `edited` as a new layout (HandLayoutConfig.add_layout)
## or applies it onto `original` (HandLayoutConfig.apply_edit).
signal save_requested(original: HandLayoutDto, edited: HandLayoutDto)

const PLACEMENTS_LIST_ITEM: PackedScene = preload("res://scenes/PlacementsListItem.tscn")
const AUTOSCROLL_MARGIN: float = 36.0
const AUTOSCROLL_SPEED: float = 420.0

@onready var title_label: Label = $ContentPanel/Margin/VBox/Header/TitleLabel
@onready var close_button: Button = $ContentPanel/Margin/VBox/Header/CloseButton
@onready var name_input: LineEdit = $ContentPanel/Margin/VBox/NameRow/NameInput
@onready var add_placement_button: Button = $ContentPanel/Margin/VBox/PlacementsHeaderRow/AddPlacementButton
@onready var placements_scroll: ScrollContainer = $ContentPanel/Margin/VBox/PlacementsScrollContainer
@onready var placements_list: VBoxContainer = $ContentPanel/Margin/VBox/PlacementsScrollContainer/PlacementsList
@onready var missing_default_label: Label = $ContentPanel/Margin/VBox/PreviewSection/PreviewHeaderRow/MissingDefaultLabel
@onready var preview_view: HandLayoutPreviewView = $ContentPanel/Margin/VBox/PreviewSection/PreviewPanel/PreviewScroll/PreviewMargin/PreviewView
@onready var save_button: Button = $ContentPanel/Margin/VBox/SaveButton

## The layout being edited, or null when creating a brand new one.
var original_layout: HandLayoutDto = null

var _dragged_item: PlacementsListItem = null
var _placeholder: Control = null
var _grab_offset_y: float = 0.0
var _drag_x: float = 0.0

var _drag_original_centers: Dictionary = {}

func _ready() -> void:
	popup_window = false
	close_button.pressed.connect(func(): queue_free())
	add_placement_button.pressed.connect(_on_add_placement_pressed)
	save_button.pressed.connect(_on_save_pressed)
	set_process(false)

## Opens the editor pre-filled for a brand new layout.
func open_for_create() -> void:
	original_layout = null
	title_label.text = tr("HAND_LAYOUT_EDITOR_CREATE_TITLE")
	name_input.text = ""
	_clear_rows()
	_add_placement_row(HandLayoutDto.CardCombinationPlacementType.DEFAULT, HandLayoutDto.SortMode.ASC, false)
	_refresh_preview()

## Opens the editor pre-filled with `layout`. Nothing here touches `layout` itself;
## a new HandLayoutDto is only built once Save is pressed, so closing is a clean cancel.
func open_for_edit(layout: HandLayoutDto) -> void:
	original_layout = layout
	title_label.text = tr("HAND_LAYOUT_EDITOR_EDIT_TITLE")
	name_input.text = layout.name
	_clear_rows()
	for placement in layout.card_combination_placements:
		_add_placement_row(placement.card_combination_placement_type, placement.sort_mode, false)
	if _items().is_empty():
		_add_placement_row(HandLayoutDto.CardCombinationPlacementType.DEFAULT, HandLayoutDto.SortMode.ASC, false)
	_refresh_preview()

# ---------- rows ----------

func _items() -> Array[PlacementsListItem]:
	var result: Array[PlacementsListItem] = []
	for child in placements_list.get_children():
		if child is PlacementsListItem:
			result.append(child)
	return result

func _clear_rows() -> void:
	for child in placements_list.get_children():
		placements_list.remove_child(child)
		child.queue_free()

func _add_placement_row(
	type: int = HandLayoutDto.CardCombinationPlacementType.DEFAULT,
	sort_mode: int = HandLayoutDto.SortMode.ASC,
	refresh: bool = true
) -> PlacementsListItem:
	var item: PlacementsListItem = PLACEMENTS_LIST_ITEM.instantiate()
	placements_list.add_child(item)
	item.setup(type, sort_mode)
	item.changed.connect(_refresh_preview)
	item.remove_requested.connect(_on_remove_requested)
	item.drag_requested.connect(_start_drag)
	if refresh:
		_refresh_preview()
	return item

func _on_add_placement_pressed() -> void:
	if _is_full():
		return
	var item: PlacementsListItem = _add_placement_row()
	await get_tree().process_frame
	if is_instance_valid(item):
		placements_scroll.ensure_control_visible(item)

func _on_remove_requested(item: PlacementsListItem) -> void:
	placements_list.remove_child(item)
	item.queue_free()
	_refresh_preview()

# ---------- drag and drop ----------

func _start_drag(item: PlacementsListItem) -> void:
	if _dragged_item != null:
		return
	_dragged_item = item
	var rect: Rect2 = item.get_global_rect()
	_grab_offset_y = item.get_global_mouse_position().y - rect.position.y
	_drag_x = rect.position.x
	var original_index: int = item.get_index()

	_drag_original_centers.clear()
	for sibling in _items():
		if sibling != item:
			_drag_original_centers[sibling] = sibling.position.y + sibling.size.y * 0.5

	# a translucent slot keeps the list from collapsing and shows where the item will land
	_placeholder = _make_placeholder(rect.size.y)
	placements_list.add_child(_placeholder)
	placements_list.move_child(_placeholder, original_index)

	placements_list.remove_child(item)
	add_child(item)
	item.size = rect.size
	item.global_position = rect.position
	item.set_dragging(true)
	set_process(true)

func _input(event: InputEvent) -> void:
	if _dragged_item == null:
		return
	if event is InputEventMouseMotion:
		_update_drag()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		_finish_drag()
		get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if _dragged_item == null:
		set_process(false)
		return
	# scroll the list when the mouse is near its top or bottom edge
	var scroll_rect: Rect2 = placements_scroll.get_global_rect()
	var mouse_y: float = _dragged_item.get_global_mouse_position().y
	if mouse_y < scroll_rect.position.y + AUTOSCROLL_MARGIN:
		placements_scroll.scroll_vertical -= int(AUTOSCROLL_SPEED * delta)
	elif mouse_y > scroll_rect.end.y - AUTOSCROLL_MARGIN:
		placements_scroll.scroll_vertical += int(AUTOSCROLL_SPEED * delta)
	_update_drag()

func _update_drag() -> void:
	if _dragged_item == null or _placeholder == null:
		return
	var mouse: Vector2 = _dragged_item.get_global_mouse_position()

	# the dragged item follows the mouse vertically, inside the visible list area
	var scroll_rect: Rect2 = placements_scroll.get_global_rect()
	var half_height: float = _dragged_item.size.y * 0.5
	var y: float = clampf(mouse.y - _grab_offset_y,
		scroll_rect.position.y - half_height, scroll_rect.end.y - half_height)
	_dragged_item.global_position = Vector2(_drag_x, y)

	var dragged_center_y: float = y + half_height
	var local_dragged_center_y: float = dragged_center_y - placements_list.get_global_rect().position.y
	var slot: int = 0
	for item in _items():
		if local_dragged_center_y > _drag_original_centers.get(item, 0.0):
			slot += 1
	if slot != _placeholder.get_index():
		placements_list.move_child(_placeholder, slot)

func _finish_drag() -> void:
	var item: PlacementsListItem = _dragged_item
	_dragged_item = null
	set_process(false)
	_drag_original_centers.clear()
	if item == null or _placeholder == null:
		return

	var slot_rect: Rect2 = _placeholder.get_rect()
	var slot_index: int = _placeholder.get_index()
	placements_list.remove_child(_placeholder)
	_placeholder.queue_free()
	_placeholder = null

	remove_child(item)                            # pull it back out of the editor's own children
	placements_list.add_child(item)
	placements_list.move_child(item, slot_index)  # take the placeholder's slot

	item.position = slot_rect.position     # no one-frame jump before the container re-sorts
	item.size = slot_rect.size
	item.set_dragging(false)
	_refresh_preview()

func _make_placeholder(height: float) -> Control:
	var panel := Panel.new()
	panel.custom_minimum_size = Vector2(0, height)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.059, 0.063, 0.071, 0.18)
	style.set_border_width_all(2)
	style.border_color = Color(0.059, 0.063, 0.071, 0.5)
	style.set_corner_radius_all(4)
	panel.add_theme_stylebox_override("panel", style)
	return panel

# ---------- layout and preview ----------

## The layout exactly as the rows currently describe it (list order = placement order).
func _build_layout(layout_name: String) -> HandLayoutDto:
	var layout := HandLayoutDto.new()
	layout.name = layout_name
	for item in _items():
		layout.card_combination_placements.append(
			HandLayoutDto.CardCombinationPlacementDto.create(item.get_type(), item.get_sort_mode())
		)
	return layout

func _refresh_preview() -> void:
	var layout: HandLayoutDto = _build_layout(name_input.text)
	missing_default_label.visible = not layout.has_default_placement()
	preview_view.show_layout(layout)
	_update_add_button()

func _on_save_pressed() -> void:
	var trimmed_name: String = name_input.text.strip_edges()
	if trimmed_name.is_empty():
		PopupFactory.error(tr("HAND_LAYOUT_NAME_EMPTY_ERROR"), tr("INPUT_ERROR_TITLE"))
		return

	var existing: HandLayoutDto = HandLayoutConfig.find_by_name(trimmed_name)
	if existing != null and existing != original_layout:
		PopupFactory.error(tr("HAND_LAYOUT_DUPLICATE_NAME_ERROR"), tr("INPUT_ERROR_TITLE"))
		return

	var edited: HandLayoutDto = _build_layout(trimmed_name)
	edited.is_active = original_layout.is_active if original_layout != null else false

	var seen_types: Array = []
	for placement in edited.card_combination_placements:
		if seen_types.has(placement.card_combination_placement_type):
			PopupFactory.error(tr("HAND_LAYOUT_DUPLICATE_PLACEMENT_TYPE_ERROR"), tr("INPUT_ERROR_TITLE"))
			return
		seen_types.append(placement.card_combination_placement_type)

	if not edited.has_default_placement():
		PopupFactory.error(tr("HAND_LAYOUT_MISSING_DEFAULT_ERROR"), tr("INPUT_ERROR_TITLE"))
		return

	save_requested.emit(original_layout, edited)
	queue_free()
	
func _is_full() -> bool:
	return _items().size() >= HandLayoutDto.CardCombinationPlacementType.keys().size()

func _update_add_button() -> void:
	# Disable the button if user has added enough items for all options
	add_placement_button.disabled = _is_full()
