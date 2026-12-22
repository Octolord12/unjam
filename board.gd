extends RefCounted
# Grid rules only. A vehicle is {flat, lane, len, pos, kind, used}. Vehicle 0 is
# the customer's car: it lies in the exit row and leaves through the right edge.

const SIZE := 6
const EXIT_ROW := 2
const MAX_VEHICLES := 16
const PLAIN := 0
const LOCKED := 1    # cannot move until some vehicle has driven over the key
const ONCE := 2      # can make one move and then stays put

var cars: Array = []
var oneway: Array = []   # [flat, lane, dir]: vehicles in that lane only go dir
var key := -1            # cell (y * SIZE + x) the key lies on, or -1
var has_key := true
var active := -1         # the vehicle that made the latest move

func load_cars(list: Array, lanes: Array = [], key_cell: int = -1) -> void:
	cars.clear()
	for c in list:
		cars.append({"flat": c[0] == 1, "lane": c[1], "len": c[2], "pos": c[3], "kind": c[4] if c.size() > 4 else PLAIN, "used": false})
	oneway = lanes.duplicate(true)
	key = key_cell
	has_key = key_cell < 0
	active = -1

static func cells_of(car: Dictionary) -> Array:
	var out := []
	for i in car.len:
		out.append(Vector2i(car.pos + i, car.lane) if car.flat else Vector2i(car.lane, car.pos + i))
	return out

func occupied(ignore: int = -1) -> Dictionary:
	var used := {}
	for i in cars.size():
		if i != ignore:
			for cell in cells_of(cars[i]):
				used[cell] = true
	return used

# The only direction allowed in this vehicle's lane, or 0 for both.
func lane_dir(car: Dictionary) -> int:
	for lane in oneway:
		if (lane[0] == 1) == car.flat and lane[1] == car.lane:
			return lane[2]
	return 0

# Why a special vehicle cannot move right now, or "" if nothing stops it.
func stuck_reason(index: int) -> String:
	var car: Dictionary = cars[index]
	if car.get("kind", PLAIN) == LOCKED and not has_key:
		return "LOCKED! FETCH THE KEY"
	if car.get("kind", PLAIN) == ONCE and car.get("used", false) and active != index:
		return "THAT CAR MOVES ONLY ONCE"
	return ""

# x = how far the car can slide back (<= 0), y = how far forward (>= 0).
func slide_range(index: int) -> Vector2i:
	if stuck_reason(index) != "":
		return Vector2i.ZERO
	var car: Dictionary = cars[index]
	var used := occupied(index)
	var dir := lane_dir(car)
	var back := 0
	while dir <= 0 and car.pos + back - 1 >= 0 and not used.has(_cell(car, car.pos + back - 1)):
		back -= 1
	var ahead := 0
	while dir >= 0 and car.pos + car.len + ahead < SIZE and not used.has(_cell(car, car.pos + car.len + ahead)):
		ahead += 1
	return Vector2i(back, ahead)

static func _cell(car: Dictionary, p: int) -> Vector2i:
	return Vector2i(p, car.lane) if car.flat else Vector2i(car.lane, p)

func can_exit() -> bool:
	var car: Dictionary = cars[0]
	return car.pos + car.len + slide_range(0).y == SIZE

func move(index: int, amount: int) -> bool:
	var r := slide_range(index)
	if amount == 0 or amount < r.x or amount > r.y:
		return false
	var car: Dictionary = cars[index]
	if not has_key:
		for p in range(mini(car.pos, car.pos + amount), maxi(car.pos, car.pos + amount) + car.len):
			var cell := _cell(car, p)
			if cell.y * SIZE + cell.x == key:
				has_key = true
	car.pos += amount
	car.used = true
	active = index
	return true

func positions() -> Array:
	return cars.map(func(c): return c.pos)

# Every free place a new 2-space vehicle could park, outside the exit row
# for sideways ones so it can never block the exit for good.
func free_spots() -> Array:
	var used := occupied()
	var out := []
	for flat in [true, false]:
		for lane in SIZE:
			if flat and lane == EXIT_ROW:
				continue
			for p in SIZE - 1:
				var car := {"flat": flat, "lane": lane, "len": 2, "pos": p, "kind": PLAIN, "used": false}
				if cells_of(car).all(func(c): return not used.has(c)):
					out.append(car)
	return out
