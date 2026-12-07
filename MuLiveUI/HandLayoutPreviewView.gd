extends HFlowContainer
class_name HandLayoutPreviewView

## Read-only preview of a layout: example cards per placement, a colored line and the type name.

const CARD_SIZE: Vector2 = Vector2(34, 48)   # smaller than in the layout list, to keep the editor compact
const CARD_OVERLAP: int = -17
const GROUP_MIN_WIDTH: float = 80.0
const LABEL_COLOR: Color = Color("F6DFAE")

func _ready() -> void:
	add_theme_constant_override("h_separation", 14)
	add_theme_constant_override("v_separation", 10)

func show_layout(layout: HandLayoutDto) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	for group in HandLayoutPreview.build(layout):
		add_child(_build_group_column(group))

func _build_group_column(group: HandLayoutPreview.Group) -> Control:
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = GROUP_MIN_WIDTH
	column.add_theme_constant_override("separation", 4)

	var cards_row := HBoxContainer.new()
	cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cards_row.custom_minimum_size.y = CARD_SIZE.y
	cards_row.add_theme_constant_override("separation", CARD_OVERLAP)
	for card_data in group.cards:
		var card := TextureRect.new()
		card.texture = CardTextureLoader.CARD_TEXTURES[card_data.ordinal()]
		card.custom_minimum_size = CARD_SIZE
		card.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		card.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		cards_row.add_child(card)
	column.add_child(cards_row)

	var line := ColorRect.new()
	line.custom_minimum_size = Vector2(0, 4)
	line.color = group.color
	column.add_child(line)

	var type_label := Label.new()
	type_label.text = tr("PLACEMENT_TYPE_%s" % group.type_key)
	type_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	type_label.add_theme_font_size_override("font_size", 13)
	type_label.add_theme_color_override("font_color", LABEL_COLOR)
	column.add_child(type_label)
	return column
