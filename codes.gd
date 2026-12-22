extends RefCounted
# Turns a puzzle {cars, oneway, key} into a short code and back. Cars are
# [flat, lane, length, position, kind]; the first one is the customer's.

const Board = preload("res://board.gd")
const ALPHABET := "0123456789ABCDEFGHJKMNPQRSTVWXYZ"
const VERSION := 1
const MAX_ONCE := 8

# "" when the puzzle is well formed, otherwise what is wrong with it.
static func problem(puzzle: Dictionary) -> String:
	var cars: Array = puzzle.cars
	if cars.is_empty() or cars.size() > Board.MAX_VEHICLES:
		return "TOO MANY CARS"
	var first: Array = cars[0]
	if first[0] != 1 or first[1] != Board.EXIT_ROW or first[2] != 2 or first[4] != Board.PLAIN:
		return "NO CUSTOMER CAR"
	var taken := {}
	var once := 0
	var has_locked := false
	for c in cars:
		if c[1] < 0 or c[1] >= Board.SIZE or c[2] < 2 or c[2] > 3 or c[3] < 0 or c[3] + c[2] > Board.SIZE or c[4] < 0 or c[4] > Board.ONCE:
			return "A CAR IS OFF THE LOT"
		once += 1 if c[4] == Board.ONCE else 0
		has_locked = has_locked or c[4] == Board.LOCKED
		for i in c[2]:
			var cell: int = c[1] * Board.SIZE + c[3] + i if c[0] == 1 else (c[3] + i) * Board.SIZE + c[1]
			if taken.has(cell):
				return "TWO CARS OVERLAP"
			taken[cell] = true
	if once > MAX_ONCE:
		return "TOO MANY 1-MOVE CARS"
	if puzzle.key >= Board.SIZE * Board.SIZE or taken.has(puzzle.key):
		return "THE KEY IS UNDER A CAR"
	if has_locked and puzzle.key < 0:
		return "LOCKED CARS NEED A KEY"
	var lanes := {}
	for l in puzzle.oneway:
		var id: int = l[0] * Board.SIZE + l[1]
		if l[1] < 0 or l[1] >= Board.SIZE or lanes.has(id):
			return "BAD ONE-WAY LANE"
		lanes[id] = true
	return ""

static func _push(bits: Array, value: int, width: int) -> void:
	for i in width:
		bits.append((value >> (width - 1 - i)) & 1)

static func _take(bits: Array, at: Array, width: int) -> int:
	var value := 0
	for i in width:
		if at[0] >= bits.size():
			at[0] = 1 << 20      # ran off the end
			return 0
		value = (value << 1) | bits[at[0]]
		at[0] += 1
	return value

static func _sum(bits: Array, count: int) -> int:
	var sum := 17
	for i in count:
		sum = (sum * 31 + bits[i] + 1) % 1021
	return sum

static func encode(puzzle: Dictionary) -> String:
	var bits := []
	_push(bits, VERSION, 3)
	_push(bits, puzzle.cars.size() - 1, 4)
	for c in puzzle.cars:
		_push(bits, c[0], 1)
		_push(bits, c[1], 3)
		_push(bits, c[2] - 2, 1)
		_push(bits, c[3], 3)
		_push(bits, c[4], 2)
	_push(bits, 1 if puzzle.key >= 0 else 0, 1)
	if puzzle.key >= 0:
		_push(bits, puzzle.key, 6)
	_push(bits, puzzle.oneway.size(), 4)
	for l in puzzle.oneway:
		_push(bits, l[0], 1)
		_push(bits, l[1], 3)
		_push(bits, 1 if l[2] > 0 else 0, 1)
	_push(bits, _sum(bits, bits.size()), 10)
	while bits.size() % 5 != 0:
		bits.append(0)
	var out := ""
	for i in range(0, bits.size(), 5):
		if i > 0 and i % 20 == 0:
			out += "-"
		var n := 0
		for k in 5:
			n = (n << 1) | bits[i + k]
		out += ALPHABET[n]
	return out

# The puzzle behind a code, or {} if the code is mistyped or not ours.
static func decode(code: String) -> Dictionary:
	var text := code.to_upper().replace("-", "").replace(" ", "").replace("\n", "").replace("\t", "").replace("O", "0").replace("I", "1").replace("L", "1")
	if text.is_empty() or text.length() > 80:
		return {}
	var bits := []
	for ch in text:
		var n := ALPHABET.find(ch)
		if n < 0:
			return {}
		_push(bits, n, 5)
	var at := [0]
	if _take(bits, at, 3) != VERSION:
		return {}
	var cars := []
	for i in _take(bits, at, 4) + 1:
		var flat := _take(bits, at, 1)
		var lane := _take(bits, at, 3)
		var length := _take(bits, at, 1) + 2
		var pos := _take(bits, at, 3)
		cars.append([flat, lane, length, pos, _take(bits, at, 2)])
	var key := -1
	if _take(bits, at, 1) == 1:
		key = _take(bits, at, 6)
	var lanes := []
	for i in _take(bits, at, 4):
		var flat := _take(bits, at, 1)
		var lane := _take(bits, at, 3)
		lanes.append([flat, lane, 1 if _take(bits, at, 1) == 1 else -1])
	var body: int = at[0]
	if body > bits.size() or _take(bits, at, 10) != _sum(bits, mini(body, bits.size())) or at[0] > bits.size():
		return {}
	var puzzle := {"cars": cars, "oneway": lanes, "key": key}
	return puzzle if problem(puzzle) == "" else {}
