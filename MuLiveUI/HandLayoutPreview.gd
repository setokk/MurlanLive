class_name HandLayoutPreview
extends RefCounted
# TODO: Fix the card bugs

## Builds the example cards shown in a hand layout item. Pure data, no UI.
## Cards are real _Card objects (CardEnum), so ranks, suits and ordinals match the game.

const KIND_DEFAULT: String = "default"   # single cards, no combination
const KIND_SET: String = "set"           # double / triple / bomb: N cards of the same rank
const KIND_RUN: String = "run"           # kolor / bomb kolor: 5+ consecutive ranks

class Group:
	var placement: HandLayoutDto.CardCombinationPlacementDto
	var type_key: String = ""      # enum name, used for the PLACEMENT_TYPE_%s translation
	var kind: String = "default"
	var size: int = 0
	var same_suit: bool = false
	var color: Color = Color("808080")
	var base_cards: Array[_Card] = []   # the chosen example cards, unsorted
	var cards: Array[_Card] = []        # in display order (after the sort mode)

const TARGET_TOTAL: int = 13        # cards in the whole preview
const RUN_BASE: int = 5             # a kolor is at least 5 cards
const RUN_MAX: int = 9
const DEFAULT_MIN: int = 2
const DEFAULT_MAX: int = 13
const DEFAULT_WITH_RUNS: int = 7    # with a kolor present, extra cards go to the kolor, not to default
const LAST_RUN_RANK: int = 10       # runs stay within 3..K (rank ordinals 0..10)
const NORMAL_RANKS: int = 13        # 3..2 (rank ordinals 0..12)
const NORMAL_SUITS: int = 4         # H, D, C, S (suit ordinals 0..3)

static var _lookup: Dictionary = {}

static func build(layout: HandLayoutDto, nonce: int = 0) -> Array[Group]:
	var groups: Array[Group] = []
	for placement in layout.card_combination_placements:
		groups.append(_new_group(placement))

	_allocate_sizes(groups)

	var used: Dictionary = {}             # card ordinal -> true, so no card appears twice
	var run_ranks: Dictionary = {}        # rank ordinals used by kolors
	var reserved_ranks: Dictionary = {}   # rank ordinals default singles must avoid

	# kolors first (they need the most cards in a row), then sets, then default
	for group in groups:
		if group.kind == KIND_RUN:
			group.base_cards = _take_run(group, used)
			for card in group.base_cards:
				run_ranks[card.rank().ordinal()] = true
	for group in groups:
		if group.kind == KIND_SET:
			group.base_cards = _take_set(group, used, run_ranks)
			for card in group.base_cards:
				reserved_ranks[card.rank().ordinal()] = true
	for group in groups:
		if group.kind == KIND_DEFAULT:
			group.base_cards = _take_default(group, used, reserved_ranks, run_ranks)
			for card in group.base_cards:
				reserved_ranks[card.rank().ordinal()] = true

	for group in groups:
		group.cards = arranged_cards(group, nonce)
	return groups

## Applies the placement's sort mode. Like HandLayoutResolver, the sort mode orders whole
## combinations, so doubles, triples, bombs and a single kolor always show in one fixed order.
## Only default (many single cards) visibly changes. Call again after the sort mode changes.
## Applies the placement's sort mode to ANY group.
## - default and kolor groups sort by rank (3 lowest ... 2 highest)
## - double / triple / bomb are N cards of the same rank, so what changes is the suit order:
##   ASC = hearts, diamonds, clubs, spades (CardEnum order), DESC = the reverse
## - RANDOM shuffles the group (a new nonce re-rolls it)
static func arranged_cards(group: Group, _nonce: int = 0, _avoid_current: bool = false) -> Array[_Card]:
	var cards: Array[_Card] = []
	for card in group.base_cards:
		cards.append(card)

	var mode: int = group.placement.sort_mode
	if mode == HandLayoutDto.SortMode.RANDOM:
		cards.shuffle()   # plain random shuffle every time, repeats are fine
		return cards

	var ascending := func(a: _Card, b: _Card) -> bool:
		if group.kind == KIND_SET:
			return a.ordinal() < b.ordinal()   # same-rank sets: the suit order changes
		return a.compare_rank(b) < 0
	if mode == HandLayoutDto.SortMode.DESC:
		cards.sort_custom(func(a: _Card, b: _Card) -> bool: return ascending.call(b, a))
	else:
		cards.sort_custom(ascending)
	return cards

static func _same_order(cards: Array[_Card], ordinals: Array[int]) -> bool:
	for i in cards.size():
		if cards[i].ordinal() != ordinals[i]:
			return false
	return true

# ---------- groups and sizes ----------

static func _new_group(placement: HandLayoutDto.CardCombinationPlacementDto) -> Group:
	var group := Group.new()
	group.placement = placement
	group.type_key = HandLayoutDto.CardCombinationPlacementType.keys()[placement.card_combination_placement_type]
	match placement.card_combination_placement_type:
		HandLayoutDto.CardCombinationPlacementType.BOMB_KOLOR:
			group.kind = KIND_RUN
			group.same_suit = true
			group.color = Color("C8402F")
		HandLayoutDto.CardCombinationPlacementType.KOLOR:
			group.kind = KIND_RUN
			group.color = Color("1F6FE5")
		HandLayoutDto.CardCombinationPlacementType.BOMB:
			group.kind = KIND_SET
			group.size = 4
			group.color = Color("F5921E")
		HandLayoutDto.CardCombinationPlacementType.TRIPLE_CARDS:
			group.kind = KIND_SET
			group.size = 3
			group.color = Color("2FBF4A")
		HandLayoutDto.CardCombinationPlacementType.DOUBLE_CARDS:
			group.kind = KIND_SET
			group.size = 2
			group.color = Color("DAA52F")
		_:
			group.kind = KIND_DEFAULT
	return group

## Sets have fixed sizes. Kolors start at 5, default takes what is left of TARGET_TOTAL,
## and when a kolor is present the surplus grows the kolor instead of default.
static func _allocate_sizes(groups: Array[Group]) -> void:
	var fixed: int = 0
	var runs: Array[Group] = []
	var defaults: Array[Group] = []
	for group in groups:
		if group.kind == KIND_SET:
			fixed += group.size
		elif group.kind == KIND_RUN:
			group.size = RUN_BASE
			runs.append(group)
		else:
			defaults.append(group)

	var remaining: int = TARGET_TOTAL - fixed - RUN_BASE * runs.size()
	var default_total: int = clampi(remaining, DEFAULT_MIN, DEFAULT_MAX)

	if not runs.is_empty():
		default_total = clampi(remaining, DEFAULT_MIN, DEFAULT_WITH_RUNS)
		var leftover: int = remaining - default_total
		while leftover > 0:
			var grew: bool = false
			for run in runs:
				if leftover > 0 and run.size < RUN_MAX:
					run.size += 1
					leftover -= 1
					grew = true
			if not grew:
				break
		default_total = mini(default_total + maxi(leftover, 0), DEFAULT_MAX)

	if not defaults.is_empty():
		var per_group: int = maxi(DEFAULT_MIN, roundi(float(default_total) / defaults.size()))
		for group in defaults:
			group.size = per_group

# ---------- picking cards ----------

static func _card(rank_index: int, suit_index: int) -> _Card:
	if _lookup.is_empty():
		for card in CardEnum.VALUES:
			_lookup[card.rank().ordinal() * NORMAL_SUITS + card.suit().ordinal()] = card
	return _lookup[rank_index * NORMAL_SUITS + suit_index]

static func _free_cards_of_rank(rank_index: int, used: Dictionary) -> Array[_Card]:
	var result: Array[_Card] = []
	for suit_index in NORMAL_SUITS:
		var card: _Card = _card(rank_index, suit_index)
		if not used.has(card.ordinal()):
			result.append(card)
	return result

static func _take_set(group: Group, used: Dictionary, run_ranks: Dictionary) -> Array[_Card]:
	var order: Array[int] = []
	for rank_index in _preferred_set_ranks(group):
		order.append(rank_index)
	for rank_index in NORMAL_RANKS:
		if not order.has(rank_index):
			order.append(rank_index)

	# prefer a rank no kolor already uses, so the preview never looks like a hidden bomb
	for avoid_runs in [true, false]:
		for rank_index in order:
			if avoid_runs and run_ranks.has(rank_index):
				continue
			var free: Array[_Card] = _free_cards_of_rank(rank_index, used)
			if free.size() >= group.size:
				var taken: Array[_Card] = []
				for i in group.size:
					taken.append(free[i])
					used[free[i].ordinal()] = true
				return taken
	return []

static func _preferred_set_ranks(group: Group) -> Array[int]:
	var ranks: Array[int] = []
	match group.placement.card_combination_placement_type:
		HandLayoutDto.CardCombinationPlacementType.BOMB:
			ranks.append(RankEnum.JACK.ordinal())
			ranks.append(RankEnum.EIGHT.ordinal())
			ranks.append(RankEnum.KING.ordinal())
		HandLayoutDto.CardCombinationPlacementType.TRIPLE_CARDS:
			ranks.append(RankEnum.SEVEN.ordinal())
			ranks.append(RankEnum.TEN.ordinal())
			ranks.append(RankEnum.KING.ordinal())
		_:
			ranks.append(RankEnum.NINE.ordinal())
			ranks.append(RankEnum.QUEEN.ordinal())
			ranks.append(RankEnum.FIVE.ordinal())
	return ranks

static func _take_run(group: Group, used: Dictionary) -> Array[_Card]:
	var starts: Array[int] = [1, 0, 2, 3, 4, 5, 6]   # 4, 3, 5, 6, ...
	for start in starts:
		if start + group.size - 1 > LAST_RUN_RANK:
			continue

		if group.same_suit:
			for suit_index in [0, 3, 1, 2]:           # hearts first, then spades, diamonds, clubs
				var cards: Array[_Card] = []
				var free: bool = true
				for i in group.size:
					var card: _Card = _card(start + i, suit_index)
					if used.has(card.ordinal()):
						free = false
						break
					cards.append(card)
				if free:
					_mark_used(cards, used)
					return cards
		else:
			var cards: Array[_Card] = []
			var free: bool = true
			for i in group.size:
				var card: _Card = _free_mixed_run_card(start + i, i, used)
				if card == null:
					free = false
					break
				cards.append(card)
			if free and _has_two_suits(cards):
				_mark_used(cards, used)
				return cards
	return []

## Diamonds, clubs, spades in rotation (so the run has mixed suits); hearts only as a last resort.
static func _free_mixed_run_card(rank_index: int, i: int, used: Dictionary) -> _Card:
	var suit_order: Array[int] = [1, 2, 3]
	for k in 3:
		var card: _Card = _card(rank_index, suit_order[(i + k) % 3])
		if not used.has(card.ordinal()):
			return card
	var hearts: _Card = _card(rank_index, 0)
	return null if used.has(hearts.ordinal()) else hearts

static func _has_two_suits(cards: Array[_Card]) -> bool:
	for card in cards:
		if card.suit() != cards[0].suit():
			return true
	return false

static func _mark_used(cards: Array[_Card], used: Dictionary) -> void:
	for card in cards:
		used[card.ordinal()] = true

## Default shows single cards with different ranks (no pair, triple or bomb hiding in it),
## spread over the rank range. Ranks used by sets are never reused.
static func _take_default(group: Group, used: Dictionary, reserved_ranks: Dictionary, run_ranks: Dictionary) -> Array[_Card]:
	var free_ranks: Array[int] = []
	var shared_ranks: Array[int] = []   # ranks a kolor uses (still fine as a single of another suit)
	for rank_index in NORMAL_RANKS:
		if reserved_ranks.has(rank_index):
			continue
		if run_ranks.has(rank_index):
			shared_ranks.append(rank_index)
		else:
			free_ranks.append(rank_index)

	var chosen: Array[int] = _spread(free_ranks, group.size)
	if chosen.size() < group.size:
		for rank_index in _spread(shared_ranks, group.size - chosen.size()):
			chosen.append(rank_index)

	var result: Array[_Card] = []
	for i in chosen.size():
		var rank_index: int = chosen[i]
		for k in NORMAL_SUITS:
			var card: _Card = _card(rank_index, (rank_index + i + k) % NORMAL_SUITS)
			if not used.has(card.ordinal()):
				used[card.ordinal()] = true
				result.append(card)
				break
	return result

## `count` entries evenly spaced over `list` (all of it if count >= list.size()).
static func _spread(list: Array[int], count: int) -> Array[int]:
	var result: Array[int] = []
	if count <= 0 or list.is_empty():
		return result
	if count >= list.size():
		for value in list:
			result.append(value)
		return result
	for i in count:
		var index: int = 0 if count == 1 else roundi(float(i) * (list.size() - 1) / (count - 1))
		result.append(list[index])
	return result

static func _shuffle(items: Array, rng: RandomNumberGenerator) -> void:
	for i in range(items.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: Variant = items[i]
		items[i] = items[j]
		items[j] = tmp
