extends PanelContainer
class_name HandLayoutItem

signal active_requested(item: HandLayoutItem)
signal edit_requested(item: HandLayoutItem)
signal delete_requested(item: HandLayoutItem)

@onready var name_label: Label = $PanelContainer/MarginContainer/VBoxContainer/Header/NameLabel
@onready var groups_flow: HFlowContainer = $PanelContainer/MarginContainer/VBoxContainer/PreviewPanel/MarginContainer/GroupsFlow
@onready var active_checkbox: CheckBox = $PanelContainer/MarginContainer/VBoxContainer/ActiveContainer/ActiveCheckbox
@onready var active_label: Label = $PanelContainer/MarginContainer/VBoxContainer/ActiveContainer/ActiveLabel
@onready var edit_button: TextureButton = $PanelContainer/MarginContainer/VBoxContainer/Header/ActionsContainer/EditButton
@onready var delete_button: TextureButton = $PanelContainer/MarginContainer/VBoxContainer/Header/ActionsContainer/DeleteButton

const CARD_TEXTURE_PATH_FORMAT: String = "res://assets/images/decks/0/%d.png"
const CARD_SIZE: Vector2 = Vector2(46, 64)
const CARD_OVERLAP: int = -24
const GROUP_MIN_WIDTH: float = 96.0

# Optional sort icons (for example Tabler's sort-ascending, sort-descending and arrows-shuffle SVGs).
# Missing files fall back to the translated text.
const SORT_ICON_PATHS: Dictionary = {
	"ASC": "res://assets/images/sort-ascending.svg",
	"DESC": "res://assets/images/sort-descending.svg",
	"RANDOM": "res://assets/images/shuffle.svg",
}

const INK: Color = Color("0F1012")
const LABEL_COLOR: Color = Color("F6DFAE")   # text on the dark preview panel

var layout: HandLayoutDto
var _shuffle_nonce: int = 0

func _ready() -> void:
	active_checkbox.toggled.connect(_on_active_toggled)
	edit_button.pressed.connect(func(): edit_requested.emit(self))
	delete_button.pressed.connect(func(): delete_requested.emit(self))
	refresh()

func refresh(rebuild_preview: bool = true) -> void:
	if layout == null:
		return

	name_label.text = layout.name
	active_checkbox.set_pressed_no_signal(layout.is_active)
	active_label.visible = layout.is_active

	var is_protected: bool = HandLayoutConfig.is_protected(layout)
	edit_button.visible = not is_protected
	delete_button.visible = not is_protected
	delete_button.disabled = layout.is_active
	delete_button.tooltip_text = tr("HAND_LAYOUT_DELETE_ACTIVE_TOOLTIP") if layout.is_active else ""

	if rebuild_preview:
		_refresh_card_preview()

func set_active(is_active: bool) -> void:
	if layout == null:
		return
	layout.is_active = is_active
	refresh(false)   # the preview doesn't change when only the active state does

# ---------- preview ----------

func _refresh_card_preview() -> void:
	for child in groups_flow.get_children():
		groups_flow.remove_child(child)
		child.queue_free()
	for group in HandLayoutPreview.build(layout, _shuffle_nonce):
		groups_flow.add_child(_build_group_column(group))

func _build_group_column(group: HandLayoutPreview.Group) -> Control:
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = GROUP_MIN_WIDTH
	column.add_theme_constant_override("separation", 4)

	var cards_row := HBoxContainer.new()
	cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cards_row.custom_minimum_size.y = CARD_SIZE.y
	cards_row.add_theme_constant_override("separation", CARD_OVERLAP)
	_fill_cards_row(cards_row, group.cards)
	column.add_child(cards_row)

	var line := ColorRect.new()
	line.custom_minimum_size = Vector2(0, 4)
	line.color = group.info["color"]
	column.add_child(line)

	var type_label := Label.new()
	type_label.text = tr("PLACEMENT_TYPE_%s" % group.type_key)
	type_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	type_label.add_theme_font_size_override("font_size", 14)
	type_label.add_theme_color_override("font_color", LABEL_COLOR)
	column.add_child(type_label)

	column.add_child(_build_sort_buttons(group, cards_row))
	return column

func _build_sort_buttons(group: HandLayoutPreview.Group, cards_row: HBoxContainer) -> Control:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 3)

	var button_group := ButtonGroup.new()
	for key in HandLayoutDto.SortMode.keys():
		var mode: int = HandLayoutDto.SortMode[key]
		var button := Button.new()
		button.toggle_mode = true
		button.button_group = button_group
		button.custom_minimum_size = Vector2(28, 26)
		button.tooltip_text = tr("SORT_MODE_%s" % key)
		var icon_path: String = SORT_ICON_PATHS.get(key, "")
		if icon_path != "" and ResourceLoader.exists(icon_path):
			button.icon = load(icon_path)
			button.expand_icon = true
		else:
			button.text = tr("SORT_MODE_%s" % key)
			button.add_theme_font_size_override("font_size", 11)
		_style_sort_button(button)
		button.button_pressed = group.placement.sort_mode == mode
		button.pressed.connect(_on_sort_pressed.bind(group, mode, cards_row))
		row.add_child(button)
	return row

func _on_sort_pressed(group: HandLayoutPreview.Group, mode: int, cards_row: HBoxContainer) -> void:
	var is_random: bool = HandLayoutDto.SortMode.keys()[mode] == "RANDOM"
	if group.placement.sort_mode == mode and not is_random:
		return   # tapping RANDOM again re-rolls the preview, anything else is a no-op
	group.placement.sort_mode = mode
	_shuffle_nonce += 1
	group.cards = HandLayoutPreview.arranged_cards(group, _shuffle_nonce)
	_fill_cards_row(cards_row, group.cards)   # only this column changes

	HandLayoutConfig.is_dirty = true          # the server still needs to hear about it
	HandLayoutConfig.save_layouts()

func _fill_cards_row(row: HBoxContainer, ordinals: Array[int]) -> void:
	for child in row.get_children():
		row.remove_child(child)
		child.queue_free()
	for ordinal in ordinals:
		var card := TextureRect.new()
		card.texture = load(CARD_TEXTURE_PATH_FORMAT % ordinal)
		card.custom_minimum_size = CARD_SIZE
		card.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		card.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(card)

func _style_sort_button(button: Button) -> void:
	button.add_theme_stylebox_override("normal", _button_style(Color("F5F5F5")))
	button.add_theme_stylebox_override("hover", _button_style(Color("D8D8D8")))
	button.add_theme_stylebox_override("pressed", _button_style(Color("DAA52F")))
	button.add_theme_stylebox_override("hover_pressed", _button_style(Color("E3B856")))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.add_theme_color_override("font_color", INK)
	button.add_theme_color_override("font_pressed_color", INK)
	button.add_theme_color_override("font_hover_color", INK)
	button.add_theme_color_override("font_hover_pressed_color", INK)

func _button_style(fill: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_border_width_all(2)
	style.border_color = INK
	style.set_corner_radius_all(4)
	return style

func _on_active_toggled(toggled_on: bool) -> void:
	if not toggled_on:
		active_checkbox.set_pressed_no_signal(true)
		return
	active_requested.emit(self)
