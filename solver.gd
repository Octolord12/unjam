extends RefCounted
# Breadth-first search for the fewest moves that let the customer drive out.
# Call step() until it stops returning PENDING, so long searches can be spread
# over several frames.

const PENDING := -2
const IMPOSSIBLE := -1
const Board = preload("res://board.gd")

var flat: Array = []
var lane: Array = []
var length: Array = []
var frontier: Array = []
var upcoming: Array = []
var seen := {}
var at := 0
var depth := 0
var limit := 60000

func setup(cars: Array) -> void:
	var start := 0
	for i in cars.size():
		flat.append(cars[i].flat)
		lane.append(cars[i].lane)
		length.append(cars[i].len)
		start |= cars[i].pos << (3 * i)
	frontier = [start]
	seen = {start: true}

func _bits(i: int, p: int) -> int:
	var m := 0
	for k in length[i]:
		var x: int = p + k if flat[i] else lane[i]
		var y: int = lane[i] if flat[i] else p + k
		m |= 1 << (y * Board.SIZE + x)
	return m

func step(budget: int = 400) -> int:
	var count := length.size()
	while budget > 0:
		if at >= frontier.size():
			if upcoming.is_empty() or seen.size() > limit:
				return IMPOSSIBLE
			frontier = upcoming
			upcoming = []
			at = 0
			depth += 1
		var state: int = frontier[at]
		at += 1
		budget -= 1
		if (state & 7) == Board.SIZE - length[0]:
			return depth
		var masks := []
		var all := 0
		for i in count:
			var m := _bits(i, (state >> (3 * i)) & 7)
			masks.append(m)
			all |= m
		for i in count:
			var p: int = (state >> (3 * i)) & 7
			var others: int = all ^ masks[i]
			for dir in [-1, 1]:
				var q: int = p + dir
				while q >= 0 and q <= Board.SIZE - length[i] and (_bits(i, q) & others) == 0:
					var next: int = state + ((q - p) << (3 * i))
					if not seen.has(next):
						seen[next] = true
						upcoming.append(next)
					q += dir
	return PENDING

func solve() -> int:
	var result := PENDING
	while result == PENDING:
		result = step(5000)
	return result
