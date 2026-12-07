extends PanelContainer
class_name PlacementsListItem

signal changed                                   # the type or the sort mode changed
signal remove_requested(item: PlacementsListItem)
signal drag_requested(item: PlacementsListItem)  # the player pressed the drag handle

const HANDLE_COLOR: Color = Color("0F1012")

@onready var drag_handle: TextureRect = $MarginContainer/HBoxContainer/DragHandle
@onready var type_option_button: OptionButton = $MarginContainer/HBoxContainer/TypeOptionButton
@onready var sort_option_button: OptionButton = $MarginContainer/HBoxContainer/SortOptionButton
@onready var remove_button: TextureButton = $MarginContainer/HBoxContainer/RemoveButton

func _ready() -> void:
	drag_handle.gui_input.connect(_on_handle_gui_input)
	type_option_button.item_selected.connect(func(_index: int) -> void: changed.emit())
	sort_option_button.item_selected.connect(func(_index: int) -> void: changed.emit())
	remove_button.tooltip_text = tr("REMOVE_PLACEMENT_TOOLTIP")
	remove_button.pressed.connect(func() -> void: remove_requested.emit(self))

## Call after the item has been added to the tree.
func setup(type: int, sort_mode: int) -> void:
	type_option_button.clear()
	for key in HandLayoutDto.CardCombinationPlacementType.keys():
		type_option_button.add_item(tr("PLACEMENT_TYPE_%s" % key))
	type_option_button.select(type)

	sort_option_button.clear()
	for key in HandLayoutDto.SortMode.keys():
		sort_option_button.add_item(tr("SORT_MODE_%s" % key))
	sort_option_button.select(sort_mode)

func get_type() -> int:
	return type_option_button.get_selected_id()

func get_sort_mode() -> int:
	return sort_option_button.get_selected_id()

## Visual state while the item is being dragged.
func set_dragging(dragging: bool) -> void:
	modulate.a = 0.9 if dragging else 1.0
	z_index = 20 if dragging else 0

func _on_handle_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		drag_handle.accept_event()
		drag_requested.emit(self)
