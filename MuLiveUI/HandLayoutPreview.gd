class_name HandLayoutPreview
extends RefCounted

## Pure data: turns a layout into example card groups for the preview. No UI in here.

class Group:
	var type_key: String = ""
	var placement: HandLayoutDto.CardCombinationPlacementDto
	var info: Dictionary = {}
	var units: Array[Array] = []   # each unit is one combination, e.g. a pair, as ordinals
	var cards: Array[int] = []     # the units flattened in display order

const CARDS_PER_SUIT: int = 13     # ordinal = suit * 13 + rank (as in your old preview data)
const CARD_BUDGET: int = 15
const MIN_DEFAULT_CARDS: int = 2
const MAX_DEFAULT_CARDS: int = 7

# IMPORTANT: the keys must match the names in HandLayoutDto.CardCombinationPlacementType
# (the same names your editor uses for the PLACEMENT_TYPE_%s translations). Rename if they differ.
const TYPE_INFO: Dictionary = {
	"DEFAULT": {"kind": "default", "color": Color("808080")},
	"DOUBLE_CARDS": {"kind": "set", "size": 2, "color": Color("DAA52F")},
	"TRIPLE_CARDS": {"kind": "set", "size": 3, "color": Color("2FBF4A")},
	"KOLOR": {"kind": "run", "size": 5, "same_suit": false, "color": Color("1F6FE5")},
	"BOMB": {"kind": "set", "size": 4, "color": Color("F5921E")},
	"BOMB_KOLOR": {"kind": "run", "size": 5, "same_suit": true, "color": Color("C8402F")},
}
const FALLBACK_INFO: Dictionary = {"kind": "set", "size": 3, "color": Color("808080")}

const SET_RANKS: Array[int] = [3, 9, 6, 11, 1]
const RUN_STARTS: Array[int] = [2, 5, 7]
# spaced by 2, so the default singles never form a pair or a run
const DEFAULT_RANKS: Array[int] = [0, 2, 4, 6, 8, 10, 12]

static func build(layout: HandLayoutDto, nonce: int = 0) -> Array[Group]:
	var groups: Array[Group] = []

	var non_default_count: int = 0
	for placement in layout.card_combination_placements:
		if _info_for(_type_key(placement))["kind"] != "default":
			non_default_count += 1
	var units_per_group: int = 2 if non_default_count <= 3 else 1

	var used_cards: int = 0
	var occurrences: Dictionary = {}   # type_key -> how many were built, so repeats use other ranks
	for placement in layout.card_combination_placements:
		var group := Group.new()
		group.placement = placement
		group.type_key = _type_key(placement)
		group.info = _info_for(group.type_key)
		var occurrence: int = occurrences.get(group.type_key, 0)
		occurrences[group.type_key] = occurrence + 1
		if group.info["kind"] != "default":
			group.units = _make_units(group.info, units_per_group, occurrence)
			for unit in group.units:
				used_cards += unit.size()
		groups.append(group)

	# default takes what is left of the budget
	var default_cards: int = clampi(CARD_BUDGET - used_cards, MIN_DEFAULT_CARDS, MAX_DEFAULT_CARDS)
	for group in groups:
		if group.info["kind"] == "default":
			group.units = _make_default_units(default_cards)

	for group in groups:
		group.cards = arranged_cards(group, nonce)
	return groups

## Applies the placement's sort mode to a group's units. Call again after the sort mode changes.
static func arranged_cards(group: Group, nonce: int = 0) -> Array[int]:
	var mode_key: String = HandLayoutDto.SortMode.keys()[group.placement.sort_mode]
	var result: Array[int] = []

	if group.info["kind"] == "run":
		# a run is a single combination, so the sort mode decides its direction
		var run: Array = group.units[0].duplicate()
		match mode_key:
			"DESC":
				run.reverse()
			"RANDOM":
				_shuffle(run, _rng_for(group, nonce))
		for ordinal in run:
			result.append(ordinal)
		return result

	var units: Array = group.units.duplicate()
	match mode_key:
		"ASC":
			units.sort_custom(func(a: Array, b: Array) -> bool: return _unit_rank(a) < _unit_rank(b))
		"DESC":
			units.sort_custom(func(a: Array, b: Array) -> bool: return _unit_rank(a) > _unit_rank(b))
		_:
			_shuffle(units, _rng_for(group, nonce))
	for unit in units:
		for ordinal in unit:
			result.append(ordinal)
	return result

# --- helpers ---

static func _type_key(placement: HandLayoutDto.CardCombinationPlacementDto) -> String:
	return HandLayoutDto.CardCombinationPlacementType.keys()[placement.card_combination_placement_type]

static func _info_for(key: String) -> Dictionary:
	if TYPE_INFO.has(key):
		return TYPE_INFO[key]
	push_warning("HandLayoutPreview: unknown placement type '%s', check TYPE_INFO" % key)
	return FALLBACK_INFO

## Replace with your game's own rank order if it isn't simply ordinal % 13.
static func _unit_rank(unit: Array) -> int:
	return int(unit[0]) % CARDS_PER_SUIT

static func _make_units(info: Dictionary, count: int, occurrence: int) -> Array[Array]:
	var units: Array[Array] = []
	if info["kind"] == "set":
		for i in count:
			var rank: int = SET_RANKS[(i + occurrence * 2) % SET_RANKS.size()]
			var unit: Array = []
			for suit in int(info["size"]):
				unit.append(suit * CARDS_PER_SUIT + rank)
			units.append(unit)
	else:   # run: consecutive ranks, one combination
		var start: int = RUN_STARTS[occurrence % RUN_STARTS.size()]
		var unit: Array = []
		for i in int(info["size"]):
			var suit: int = (occurrence % 4) if info["same_suit"] else ((i + 1) % 4)
			unit.append(suit * CARDS_PER_SUIT + start + i)
		units.append(unit)
	return units

static func _make_default_units(count: int) -> Array[Array]:
	var units: Array[Array] = []
	var last: int = DEFAULT_RANKS.size() - 1
	for i in count:
		var index: int = 0 if count == 1 else roundi(float(i) * last / (count - 1))
		units.append([((i + 1) % 4) * CARDS_PER_SUIT + DEFAULT_RANKS[index]])
	return units

static func _rng_for(group: Group, nonce: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(group.type_key) + nonce * 7919   # a new nonce re-rolls the random preview
	return rng

static func _shuffle(items: Array, rng: RandomNumberGenerator) -> void:
	for i in range(items.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: Variant = items[i]
		items[i] = items[j]
		items[j] = tmp
