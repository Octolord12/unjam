extends RefCounted
# Breadth-first search for the fewest moves that let the customer drive out.
# Call step() until it stops returning PENDING, so long searches can be spread
# over several frames. first_move() then gives the opening of a best solution.

const PENDING := -2
const IMPOSSIBLE := -1
const Board = preload("res://board.gd")
# A state is 3 bits of position per vehicle, one bit for "has the key" and one
# bit for every one-move car that has already made its move.
const KEY_BIT := 1 << 48
const FIRST_ONCE_BIT := 49

var flat: Array = []
var lane: Array = []
var length: Array = []
var dirs: Array = []
var locked: Array = []
var once: Array = []     # the vehicle's used bit, or 0 for ordinary ones
var key_mask := 0
var frontier: Array = []
var upcoming: Array = []
var seen := {}          # state -> the state it was reached from
var at := 0
var depth := 0
var limit := 60000
var gave_up := false
var start := 0
var goal := -1
var table: Array = []    # table[vehicle][position] = cells covered

func setup(board, extra: Dictionary = {}) -> void:
	var cars: Array = board.cars + ([] if extra.is_empty() else [extra])
	start = KEY_BIT if board.has_key else 0
	key_mask = 0 if board.key < 0 else 1 << board.key
	var next_bit := FIRST_ONCE_BIT
	for i in cars.size():
		var car: Dictionary = cars[i]
		flat.append(car.flat)
		lane.append(car.lane)
		length.append(car.len)
		dirs.append(board.lane_dir(car))
		locked.append(car.get("kind", Board.PLAIN) == Board.LOCKED)
		var bit := 0
		if car.get("kind", Board.PLAIN) == Board.ONCE:
			bit = 1 << next_bit
			next_bit += 1
			if car.get("used", false) and board.active != i:
				start |= bit
		once.append(bit)
		start |= car.pos << (3 * i)
	for i in length.size():
		var row := PackedInt64Array()
		for p in Board.SIZE - length[i] + 1:
			row.append(_bits(i, p))
		table.append(row)
	frontier = [start]
	seen = {start: -1}

func _bits(i: int, p: int) -> int:
	var m := 0
	for k in length[i]:
		var x: int = p + k if flat[i] else lane[i]
		var y: int = lane[i] if flat[i] else p + k
		m |= 1 << (y * Board.SIZE + x)
	return m

func _add(next: int, from: int) -> void:
	if not seen.has(next):
		seen[next] = from
		upcoming.append(next)

func step(budget: int = 400) -> int:
	var count := length.size()
	while budget > 0:
		if at >= frontier.size():
			if upcoming.is_empty() or seen.size() > limit:
				gave_up = not upcoming.is_empty()
				return IMPOSSIBLE
			frontier = upcoming
			upcoming = []
			at = 0
			depth += 1
		var state: int = frontier[at]
		at += 1
		budget -= 1
		if (state & 7) == Board.SIZE - length[0]:
			goal = state
			return depth
		var masks := []
		var all := 0
		for i in count:
			var m: int = table[i][(state >> (3 * i)) & 7]
			masks.append(m)
			all |= m
		var need_key := (state & KEY_BIT) == 0
		for i in count:
			if (need_key and locked[i]) or (state & once[i]) != 0:
				continue
			var p: int = (state >> (3 * i)) & 7
			var others: int = all ^ masks[i]
			var reach := [p, p]       # furthest back and furthest ahead
			var swept: int = masks[i]
			for side in 2:
				var dir := -1 if side == 0 else 1
				if dirs[i] == -dir:
					continue
				var q: int = p + dir
				while q >= 0 and q <= Board.SIZE - length[i] and (table[i][q] & others) == 0:
					reach[side] = q
					swept |= table[i][q]
					q += dir
			# A two-way car that can touch the key may pick it up and then stop
			# anywhere it can reach, all as one move.
			var detour: bool = need_key and dirs[i] == 0 and (swept & key_mask) != 0
			for q in range(reach[0], reach[1] + 1):
				if q == p and not detour:
					continue
				var next: int = state + ((q - p) << (3 * i))
				next |= once[i]
				if detour:
					next |= KEY_BIT
				elif need_key and dirs[i] != 0:
					for s in range(mini(p, q), maxi(p, q) + 1):
						if table[i][s] & key_mask:
							next |= KEY_BIT
				_add(next, state)
	return PENDING

# [vehicle, amount, fetches_key] that starts a shortest solution, or [] if
# already solved. fetches_key means: touch the key on the way.
func first_move() -> Array:
	if goal < 0 or goal == start:
		return []
	var state := goal
	while seen[state] != start:
		state = seen[state]
	var fetches := (state & KEY_BIT) != 0 and (start & KEY_BIT) == 0
	for i in length.size():
		var amount: int = ((state >> (3 * i)) & 7) - ((start >> (3 * i)) & 7)
		if amount != 0:
			return [i, amount, fetches]
	# Out to the key and back again: find which car can do that.
	for i in length.size():
		var p: int = (start >> (3 * i)) & 7
		for q in table[i].size():
			if (table[i][q] & key_mask) != 0 and _clear(i, p, q):
				return [i, 0, true]
	return []

func _clear(i: int, p: int, q: int, state: int = start) -> bool:
	if locked[i] or (state & once[i]) != 0:
		return false
	var others := 0
	for j in length.size():
		if j != i:
			others |= table[j][(state >> (3 * j)) & 7]
	for s in range(mini(p, q), maxi(p, q) + 1):
		if table[i][s] & others:
			return false
	return true

# Every move of the best solution in order: [vehicle, position, via, fetched].
# via is a square to visit first to pick up the key, or -1.
func path() -> Array:
	var out := []
	var state := goal
	while goal >= 0 and state != start:
		out.push_front(_step_between(seen[state], state))
		state = seen[state]
	return out

func _step_between(prev: int, next: int) -> Array:
	var fetched := (next & KEY_BIT) != 0 and (prev & KEY_BIT) == 0
	var who := -1
	for i in length.size():
		if ((next ^ prev) >> (3 * i)) & 7 or (next ^ prev) & once[i]:
			who = i
	for i in length.size():
		if who >= 0 and i != who:
			continue
		var p: int = (prev >> (3 * i)) & 7
		var q: int = (next >> (3 * i)) & 7
		if not fetched:
			return [i, q, -1, false]
		var via := -1
		for s in table[i].size():
			if (table[i][s] & key_mask) != 0 and _clear(i, p, s, prev) and (via < 0 or absi(s - p) < absi(via - p)):
				via = s
		if via >= 0:
			var passed := via >= mini(p, q) and via <= maxi(p, q)
			return [i, q, -1 if passed else via, true]
	return []

func solve() -> int:
	var result := PENDING
	while result == PENDING:
		result = step(5000)
	return result
