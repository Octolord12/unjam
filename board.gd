extends RefCounted
# Grid rules only. A vehicle is {flat, lane, len, pos}. Vehicle 0 is the
# customer's car: it lies in the exit row and leaves through the right edge.

const SIZE := 6
const EXIT_ROW := 2
const MAX_VEHICLES := 16

var cars: Array = []

func load_cars(list: Array) -> void:
	cars.clear()
	for c in list:
		cars.append({"flat": c[0] == 1, "lane": c[1], "len": c[2], "pos": c[3]})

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

# x = how far the car can slide back (<= 0), y = how far forward (>= 0).
func slide_range(index: int) -> Vector2i:
	var car: Dictionary = cars[index]
	var used := occupied(index)
	var back := 0
	while car.pos + back - 1 >= 0 and not used.has(_cell(car, car.pos + back - 1)):
		back -= 1
	var ahead := 0
	while car.pos + car.len + ahead < SIZE and not used.has(_cell(car, car.pos + car.len + ahead)):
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
	cars[index].pos += amount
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
				var car := {"flat": flat, "lane": lane, "len": 2, "pos": p}
				if cells_of(car).all(func(c): return not used.has(c)):
					out.append(car)
	return out
