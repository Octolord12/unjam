extends Node2D
# Screens, drawing and input. Rules are in board.gd, puzzles in levels.gd.

const Board = preload("res://board.gd")
const Solver = preload("res://solver.gd")
const Levels = preload("res://levels.gd")
const SHEET = preload("res://assets/td_racing_assets.png")
const FONT = preload("res://assets/font/PressStart2P-Regular.ttf")
const SAVE_PATH := "user://unjam.cfg"

const CELL := 52.0
const ORIGIN := Vector2(24, 150)
const SIDE := CELL * 6
const MAX_STRIKES := 3
const DIM := Color("9aa3b2")
const GOLD := Color("ffd166")
const GREEN := Color("6fbf73")
const RED := Color("e5635b")

# The eight Random Race cars, in the order the classic levels use them.
const CARS := [
	{"name": "SUNNY", "rect": Rect2(565, 35, 6, 10)},
	{"name": "LIME", "rect": Rect2(580, 34, 8, 12)},
	{"name": "AZURE", "rect": Rect2(596, 34, 8, 12)},
	{"name": "BUBBLE", "rect": Rect2(597, 147, 6, 10)},
	{"name": "CLAY", "rect": Rect2(612, 146, 8, 12)},
	{"name": "CRIMSON", "rect": Rect2(612, 34, 8, 12)},
	{"name": "TEAL", "rect": Rect2(565, 147, 6, 10)},
	{"name": "NAVY", "rect": Rect2(580, 146, 8, 12)},
]
const SOUNDS := {
	"bump": "res://assets/sfx/crash.ogg",
	"served": "res://assets/sfx/fuel.ogg",
	"win": "res://assets/sfx/powerup.ogg",
	"leave": "res://assets/sfx/nitro.ogg",
	"arrive": "res://assets/sfx/slot.ogg",
}

var screen := "menu"        # menu, howto, levels, play, won, over
var valet := false
var board = Board.new()
var level := 0
var moves := 0
var par := 0
var history: Array = []
var stars := [0, 0, 0, 0, 0, 0, 0, 0]
var best_tips := 0
var muted := false

var time_left := 0.0
var time_total := 1.0
var arrive_in := 0.0
var arrivals := 0
var served := 0
var tips := 0
var strikes := 0
var banner := ""
var banner_time := 0.0
var search = null           # solver checking whether an arrival is fair
var search_car := {}
var search_positions: Array = []
var jam_bag: Array = []

var drag := -1
var drag_start := Vector2.ZERO
var drag_cells := 0.0
var buttons: Array = []     # [rect, action]
var players := {}
var music: AudioStreamPlayer
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.randomize()
	load_save()
	for key in SOUNDS:
		var p := AudioStreamPlayer.new()
		p.stream = load(SOUNDS[key])
		p.volume_db = -6.0
		add_child(p)
		players[key] = p
	music = AudioStreamPlayer.new()
	var song: AudioStreamOggVorbis = load("res://assets/dizzy_racing.ogg")
	song.loop = true
	music.stream = song
	music.volume_db = -12.0
	add_child(music)
	apply_mute()
	music.play()

func load_save() -> void:
	var file := ConfigFile.new()
	if file.load(SAVE_PATH) != OK:
		return
	stars = file.get_value("progress", "stars", stars)
	best_tips = file.get_value("progress", "best_tips", 0)
	muted = file.get_value("settings", "muted", false)

func store_save() -> void:
	var file := ConfigFile.new()
	file.set_value("progress", "stars", stars)
	file.set_value("progress", "best_tips", best_tips)
	file.set_value("settings", "muted", muted)
	file.save(SAVE_PATH)

func apply_mute() -> void:
	AudioServer.set_bus_mute(0, muted)

func play(sound: String) -> void:
	players[sound].play()

func unlocked(index: int) -> bool:
	return index == 0 or stars[index - 1] > 0

# --- Game flow ---------------------------------------------------------------

func start_level(index: int) -> void:
	valet = false
	level = index
	var data: Dictionary = Levels.CLASSIC[index]
	board.load_cars(data.cars)
	par = data.par
	dress(index)
	moves = 0
	history.clear()
	drag = -1
	screen = "play"

func start_valet() -> void:
	valet = true
	served = 0
	tips = 0
	strikes = 0
	jam_bag.clear()
	banner_time = 0.0
	next_jam()
	screen = "play"

func tier() -> int:
	return mini(int(served / 3.0), Levels.VALET.size() - 1)

func next_jam() -> void:
	var t := tier()
	# Do not repeat a jam until the whole tier has been seen.
	var left: Array = jam_bag.filter(func(j): return j[0] == t)
	if left.is_empty():
		for i in Levels.VALET[t].size():
			jam_bag.append([t, i])
			left.append(jam_bag.back())
	var pick: Array = left[rng.randi_range(0, left.size() - 1)]
	jam_bag.erase(pick)
	var data: Dictionary = Levels.VALET[t][pick[1]]
	board.load_cars(data.cars)
	par = data.par
	dress((served + strikes) % CARS.size())
	moves = 0
	drag = -1
	search = null
	arrivals = 0
	time_total = maxf(12.0 + par * 3.0 - served * 0.4, 8.0 + par * 1.8)
	time_left = time_total
	arrive_in = arrival_gap()

func arrival_gap() -> float:
	return maxf(4.0, 9.0 - served * 0.4)

# Give the customer the chosen car and everyone else a different one.
func dress(skin: int) -> void:
	for i in board.cars.size():
		board.cars[i].skin = skin if i == 0 else (skin + 1 + (i - 1) % (CARS.size() - 1)) % CARS.size()
		board.cars[i].born = 0.0

func drive_out() -> void:
	moves += 1
	play("leave")
	if valet:
		var earned := par * 5 + int(time_left)
		served += 1
		tips += earned
		show_banner("SERVED! +$%d" % earned)
		play("served")
		next_jam()
	else:
		var won := 3 if moves <= par else (2 if moves <= par + 3 else 1)
		stars[level] = maxi(stars[level], won)
		store_save()
		play("win")
		screen = "won"

func miss_customer() -> void:
	strikes += 1
	play("bump")
	if strikes >= MAX_STRIKES:
		best_tips = maxi(best_tips, tips)
		store_save()
		drag = -1
		screen = "over"
		return
	show_banner("CUSTOMER LEFT!")
	next_jam()

func show_banner(text: String) -> void:
	banner = text
	banner_time = 1.6

func _process(delta: float) -> void:
	banner_time = maxf(0.0, banner_time - delta)
	if screen == "play":
		for car in board.cars:
			car.born = minf(1.0, car.born + delta * 3.0)
		if valet:
			time_left -= delta
			if time_left <= 0.0:
				miss_customer()
			else:
				update_arrivals(delta)
	queue_redraw()

# A new car only parks if the jam can still be solved with it there.
func update_arrivals(delta: float) -> void:
	if search == null:
		arrive_in -= delta
		if arrive_in > 0.0 or arrivals >= 3 or drag >= 0:
			return
		var spots: Array = board.free_spots()
		if spots.is_empty() or board.cars.size() >= Board.MAX_VEHICLES:
			arrive_in = 2.0
			return
		search_car = spots[rng.randi_range(0, spots.size() - 1)]
		search_positions = board.positions()
		search = Solver.new()
		search.limit = 25000
		search.setup(board.cars + [search_car])
		return
	var result: int = search.step(350)
	if result == Solver.PENDING:
		return
	search = null
	if result == Solver.IMPOSSIBLE:
		arrive_in = 1.0
	elif drag < 0 and board.positions() == search_positions:
		var customer: int = board.cars[0].skin
		search_car.skin = (customer + rng.randi_range(1, CARS.size() - 1)) % CARS.size()
		search_car.born = 0.0
		board.cars.append(search_car)
		arrivals += 1
		arrive_in = arrival_gap()
		play("arrive")
	else:
		arrive_in = 0.3     # the player moved meanwhile, so check again

func undo() -> void:
	if history.is_empty():
		return
	var last: Array = history.pop_back()
	board.cars[last[0]].pos -= last[1]
	moves -= 1
	drag = -1

func do_action(action: String) -> void:
	buttons.clear()    # the old screen's buttons must not take the next click
	match action:
		"levels", "howto", "menu":
			screen = action
			drag = -1
		"valet":
			start_valet()
		"mute":
			muted = not muted
			apply_mute()
			store_save()
		"undo":
			undo()
		"restart":
			start_level(level)
		"next":
			if level + 1 < Levels.CLASSIC.size():
				start_level(level + 1)
			else:
				screen = "levels"
		_:
			if action.begins_with("level:"):
				start_level(int(action.get_slice(":", 1)))

# --- Input ---------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			press(event.position)
		else:
			release()
	elif event is InputEventMouseMotion and drag >= 0:
		drag_to(event.position)

func car_rect(car: Dictionary, offset: float = 0.0) -> Rect2:
	var p: float = car.pos + offset
	var at := Vector2(p, car.lane) if car.flat else Vector2(car.lane, p)
	var size := Vector2(car.len, 1) if car.flat else Vector2(1, car.len)
	return Rect2(ORIGIN + at * CELL, size * CELL)

func press(point: Vector2) -> void:
	for b in buttons:
		if b[0].has_point(point):
			do_action(b[1])
			return
	if screen != "play":
		return
	for i in board.cars.size():
		if car_rect(board.cars[i]).has_point(point):
			drag = i
			drag_start = point
			drag_cells = 0.0

func drag_to(point: Vector2) -> void:
	var car: Dictionary = board.cars[drag]
	var delta := (point - drag_start) / CELL
	var r: Vector2i = board.slide_range(drag)
	var high := float(r.y)
	if drag == 0 and board.can_exit():
		high += car.len
	drag_cells = clampf(delta.x if car.flat else delta.y, r.x, high)

func release() -> void:
	if drag < 0:
		return
	var index := drag
	drag = -1
	if screen != "play":
		return
	var r: Vector2i = board.slide_range(index)
	if index == 0 and board.can_exit() and drag_cells > r.y + 0.5:
		drive_out()
		return
	var amount := clampi(roundi(drag_cells), r.x, r.y)
	if board.move(index, amount):
		moves += 1
		history.append([index, amount])

# --- Drawing ---------------------------------------------------------------

func words(y: float, text: String, size: int = 10, color: Color = Color.WHITE, x: float = 0.0, width: float = 360.0, align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	draw_string(FONT, Vector2(x, y), text, align, width, size, color)

func button(rect: Rect2, label: String, action: String, color: Color = Color("3b4250"), enabled: bool = true) -> void:
	draw_rect(rect, color if enabled else Color("2b2f38"))
	draw_rect(rect, Color(1, 1, 1, 0.15), false, 2.0)
	words(rect.position.y + rect.size.y / 2 + 5, label, 10, Color.WHITE if enabled else Color("5c6370"), rect.position.x, rect.size.x)
	if enabled:
		buttons.append([rect, action])

func draw_vehicle(car: Dictionary, rect: Rect2, customer: bool) -> void:
	var length: float = (rect.size.x if car.flat else rect.size.y) - 8.0
	draw_set_transform(rect.get_center(), PI / 2 if car.flat else 0.0, Vector2.ONE * (0.6 + 0.4 * car.born))
	if car.len == 3:
		# The Random Race truck, which is drawn in code.
		var s := Vector2(4.4, length / 22.0)
		var part := func(x, y, w, h, color): draw_rect(Rect2(Vector2(x, y) * s, Vector2(w, h) * s), color)
		part.call(-5, -5, 10, 16, Color(0.82, 0.84, 0.86))
		part.call(-5, -5, 10, 1, Color(0.6, 0.62, 0.66))
		part.call(-5, 3, 10, 1, Color(0.6, 0.62, 0.66))
		part.call(-5, 10, 10, 1, Color(0.5, 0.52, 0.56))
		part.call(-4, -11, 8, 6, Color(0.85, 0.35, 0.15))
		part.call(-3, -10, 6, 2, Color(0.6, 0.85, 0.95))
	else:
		var region: Rect2 = CARS[car.skin].rect
		var width := 44.0 if region.size.x > 6 else 38.0
		draw_texture_rect_region(SHEET, Rect2(-width / 2, -length / 2, width, length), region)
	draw_set_transform(Vector2.ZERO)
	if customer:
		draw_rect(rect.grow(-2), GOLD, false, 3.0)

func draw_lot() -> void:
	draw_rect(Rect2(ORIGIN, Vector2(SIDE, SIDE)).grow(8), Color("5b6270"))
	draw_rect(Rect2(ORIGIN, Vector2(SIDE, SIDE)), Color("32363f"))
	for i in range(1, 6):
		draw_line(ORIGIN + Vector2(i * CELL, 0), ORIGIN + Vector2(i * CELL, SIDE), Color(1, 1, 1, 0.07), 2.0)
		draw_line(ORIGIN + Vector2(0, i * CELL), ORIGIN + Vector2(SIDE, i * CELL), Color(1, 1, 1, 0.07), 2.0)
	# The one exit.
	var gap := Vector2(SIDE, Board.EXIT_ROW * CELL)
	draw_rect(Rect2(ORIGIN + gap, Vector2(12, CELL)), Color("32363f"))
	draw_rect(Rect2(ORIGIN + gap + Vector2(8, 0), Vector2(4, CELL)), GREEN)
	for i in board.cars.size():
		var car: Dictionary = board.cars[i]
		draw_vehicle(car, car_rect(car, drag_cells if i == drag else 0.0), i == 0)

func draw_menu() -> void:
	words(130, "UNJAM", 40, GOLD)
	words(165, "VALET PARKING PUZZLE", 10, DIM)
	for i in CARS.size():
		var region: Rect2 = CARS[i].rect
		draw_texture_rect_region(SHEET, Rect2(28 + i * 40.0, 205, region.size.x * 4, region.size.y * 4), region)
	button(Rect2(70, 300, 220, 48), "CLASSIC LEVELS", "levels", Color("3d6ea5"))
	button(Rect2(70, 364, 220, 48), "VALET RUSH", "valet", Color("a5603d"))
	button(Rect2(70, 428, 220, 48), "HOW TO PLAY", "howto")
	button(Rect2(70, 492, 220, 40), "SOUND: OFF" if muted else "SOUND: ON", "mute")
	words(575, "BEST TIPS $%d" % best_tips, 10, DIM)

func draw_howto() -> void:
	words(60, "HOW TO PLAY", 18, GOLD)
	var lines := [
		"DRAG CARS ALONG THE WAY", "THEY FACE.", "",
		"THE GOLD CAR IS YOUR", "CUSTOMER'S. CLEAR ITS ROW", "AND DRAG IT OUT OF THE", "GREEN EXIT.", "",
		"CLASSIC LEVELS:", "USE FEW MOVES FOR 3 STARS.", "",
		"VALET RUSH:", "BEAT THE CLOCK. NEW CARS", "KEEP PULLING IN.", "MISS 3 CUSTOMERS AND", "YOUR SHIFT IS OVER.",
	]
	for i in lines.size():
		words(110 + i * 24, lines[i], 11, DIM if lines[i] != "" and lines[i].ends_with(":") == false else GOLD)
	button(Rect2(90, 550, 180, 44), "BACK", "menu")

func draw_levels() -> void:
	words(60, "CLASSIC LEVELS", 16, GOLD)
	for i in Levels.CLASSIC.size():
		var rect := Rect2(30 + (i % 2) * 156, 100 + floorf(i / 2.0) * 108, 144, 96)
		var open := unlocked(i)
		button(rect, "", "level:%d" % i, Color("3b4250"), open)
		var region: Rect2 = CARS[i].rect
		draw_texture_rect_region(SHEET, Rect2(rect.position + Vector2(14, 24), region.size * 4), region, Color.WHITE if open else Color(0.25, 0.25, 0.25))
		words(rect.position.y + 30, "LEVEL %d" % (i + 1), 10, Color.WHITE if open else DIM, rect.position.x + 50, 90)
		words(rect.position.y + 52, CARS[i].name if open else "LOCKED", 8, DIM, rect.position.x + 50, 90)
		for s in 3:
			draw_circle(rect.position + Vector2(72 + s * 22, 72), 7, GOLD if stars[i] > s else Color("262a32"))
	button(Rect2(90, 560, 180, 44), "BACK", "menu")

func draw_play() -> void:
	if valet:
		words(40, "TIPS $%d" % tips, 14, GOLD, 24, 200, HORIZONTAL_ALIGNMENT_LEFT)
		words(40, "SERVED %d" % served, 10, DIM, 200, 136, HORIZONTAL_ALIGNMENT_RIGHT)
		for i in MAX_STRIKES:
			draw_circle(Vector2(34 + i * 24, 70), 8, RED if i < strikes else Color("3b4250"))
		words(108, "%s IS WAITING" % CARS[board.cars[0].skin].name, 10)
		var frac := clampf(time_left / time_total, 0.0, 1.0)
		draw_rect(Rect2(24, 120, SIDE, 10), Color("3b4250"))
		draw_rect(Rect2(24, 120, SIDE * frac, 10), GREEN if frac > 0.3 else RED)
		button(Rect2(110, 560, 140, 44), "END SHIFT", "menu")
	else:
		words(50, "LEVEL %d" % (level + 1), 18, GOLD)
		words(84, CARS[board.cars[0].skin].name, 10, DIM)
		words(118, "MOVES %d   BEST %d" % [moves, par], 11)
		button(Rect2(24, 510, 96, 44), "UNDO", "undo")
		button(Rect2(132, 510, 96, 44), "RESTART", "restart")
		button(Rect2(240, 510, 96, 44), "LEVELS", "levels")
	draw_lot()
	if banner_time > 0.0 and valet:
		words(498, banner, 14, Color(1, 1, 1, minf(1.0, banner_time)))

func _draw() -> void:
	buttons.clear()
	match screen:
		"menu": draw_menu()
		"howto": draw_howto()
		"levels": draw_levels()
		"play": draw_play()
		"won":
			words(150, "LEVEL CLEAR!", 22, GOLD)
			words(200, "%d MOVES (BEST %d)" % [moves, par], 11)
			for s in 3:
				draw_circle(Vector2(130 + s * 50, 260), 18, GOLD if moves <= par + (0 if s == 2 else (3 if s == 1 else 999)) else Color("3b4250"))
			button(Rect2(70, 330, 220, 48), "NEXT LEVEL" if level + 1 < Levels.CLASSIC.size() else "ALL LEVELS", "next", Color("3d6ea5"))
			button(Rect2(70, 394, 220, 48), "REPLAY", "restart")
			button(Rect2(70, 458, 220, 48), "MENU", "menu")
		"over":
			words(150, "SHIFT OVER", 22, RED)
			words(220, "TIPS $%d" % tips, 16, GOLD)
			words(255, "%d CUSTOMERS SERVED" % served, 10)
			words(285, "BEST $%d" % best_tips, 10, DIM)
			button(Rect2(70, 340, 220, 48), "PLAY AGAIN", "valet", Color("a5603d"))
			button(Rect2(70, 404, 220, 48), "MENU", "menu")
