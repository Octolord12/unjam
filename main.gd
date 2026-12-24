extends Node2D
# Screens, drawing and input. Rules are in board.gd, puzzles in levels.gd.

const Board = preload("res://board.gd")
const Solver = preload("res://solver.gd")
const Levels = preload("res://levels.gd")
const Codes = preload("res://codes.gd")
const SHEET = preload("res://assets/td_racing_assets.png")
const FONT = preload("res://assets/font/PressStart2P-Regular.ttf")
const SAVE_PATH := "user://unjam.cfg"

const CELL := 52.0
const ORIGIN := Vector2(24, 150)
const SIDE := CELL * 6
const MAX_STRIKES := 3
const HINT_PENALTY := 6.0
const EXIT_TIME := 0.6
const SPRING := 420.0        # how hard a car is pulled to its new spot
const DAMPING := 30.0        # low enough to leave a tiny bounce
const BG := Color("1e2129")
const DIM := Color("b7bfcd")
const GOLD := Color("ffd166")
const GREEN := Color("6fbf73")
const RED := Color("e5635b")
const BLUE := Color("3d6ea5")
const ORANGE := Color("a5603d")
const GREY := Color("3b4250")

# The eight Random Race cars.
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
const CABS := [Color("d9591f"), Color("3f7fc4"), Color("4f9a55"), Color("8a62b8"), Color("c9a227")]
# Stars needed before each car can be picked in the garage.
const EXPERT_GATE := 36      # classic stars that open the expert pack
const DAYS := ["MONDAY", "TUESDAY", "WEDNESDAY", "THURSDAY", "FRIDAY", "SATURDAY", "SUNDAY"]
const TIERS := ["EASY", "MEDIUM", "HARD", "TOUGH"]
const UNLOCK := [0, 6, 12, 20, 30, 40, 52, 66]
# The level map: six parking bays to a floor, four floors to a screen.
const PER_FLOOR := 6
const FLOOR_NAMES := ["STREET LEVEL", "MEZZANINE", "LOADING DECK", "MIDTOWN", "EXPRESS", "SKY DECK", "PENTHOUSE", "ROOFTOP", "KEY VAULT", "ONE-WAY LOOP", "ONE-SHOT ALLEY"]
const DECK_GATES := [6, 12, 18]   # stars that open each special floor
# Valet upgrades, bought with tips.
const TIME_COSTS := [200, 350, 550, 800, 1100]
const HINT_COST := 120
const MAX_FREE_HINTS := 9
const VIP_CHANCE := 0.25
const VIP_PAY := 3
const PURPLE := Color("b77bff")
const MAX_TOWS := 3
const TOW_EVERY := 4        # customers served for each new tow truck
const TOW_TIME := 0.8
const RUSH_CYCLE := 8       # the last RUSH_LENGTH of every cycle are rush hour
const RUSH_LENGTH := 3
const SITE := "https://unjam-delta.vercel.app/"  # where shared puzzle links point
# Screens with a side-by-side layout for wide windows:
# [the area to fit in the window, then how far each block moves]
const WIDE := {
	"menu": [Rect2(0, 200, 720, 360), Vector2(0, 170), Vector2(360, 0), Vector2(0, -150)],
	"play": [Rect2(0, 136, 720, 352), Vector2(366, 130), Vector2(366, -160), Vector2.ZERO],
	"replay": [Rect2(0, 136, 720, 352), Vector2(366, 130), Vector2(366, -160), Vector2.ZERO],
	"won": [Rect2(0, 100, 720, 360), Vector2.ZERO, Vector2(360, -130), Vector2(0, -190)],
	"levels": [Rect2(0, 80, 720, 464), Vector2.ZERO, Vector2(360, 150), Vector2(360, -230)],
	"shop": [Rect2(0, 44, 720, 370), Vector2.ZERO, Vector2(360, -250), Vector2.ZERO],
	"style": [Rect2(0, 96, 720, 420), Vector2(0, 170), Vector2(360, -50), Vector2(0, -200)],
	"garage": [Rect2(0, 40, 720, 380), Vector2(0, 90), Vector2(360, -120), Vector2(0, -220)],
	"collection": [Rect2(0, 24, 720, 342), Vector2.ZERO, Vector2(360, -300), Vector2.ZERO],
	"stats": [Rect2(0, 36, 720, 360), Vector2.ZERO, Vector2(360, -300), Vector2.ZERO],
	"pick": [Rect2(0, 100, 720, 310), Vector2(0, 130), Vector2(360, -60), Vector2(0, -230)],
	"code": [Rect2(0, 36, 720, 330), Vector2(0, 40), Vector2(360, -250), Vector2.ZERO],
	"editor": [Rect2(0, 136, 720, 352), Vector2(360, 130), Vector2(360, -226), Vector2.ZERO],
	"pause": [Rect2(0, 170, 360, 290), Vector2.ZERO, Vector2.ZERO, Vector2.ZERO],
	"over": [Rect2(0, 110, 720, 300), Vector2.ZERO, Vector2(0, -150), Vector2(360, -190)],
}
# Valet ranks by customers served over all shifts.
const RANKS := [[0, "TRAINEE"], [10, "ATTENDANT"], [30, "VALET"], [75, "HEAD VALET"], [150, "PARKING LEGEND"]]
const SOUNDS := {
	"bump": "res://assets/sfx/crash.ogg",
	"served": "res://assets/sfx/fuel.ogg",
	"win": "res://assets/sfx/powerup.ogg",
	"leave": "res://assets/sfx/nitro.ogg",
	"arrive": "res://assets/sfx/slot.ogg",
	"slide": "res://assets/sfx/slot.ogg",
	"tick": "res://assets/sfx/slot.ogg",
	"thud": "res://assets/sfx/crash.ogg",
}

var screen := "menu"        # menu, howto, levels, play, pause, won, over
var mode := "classic"       # classic, daily, valet
var board = Board.new()
var level := 0
var moves := 0
var par := 0
var history: Array = []     # [vehicle, amount]; repeat slides of one car merge
var won_stars := 0
var used_hint := false
var selected := 0

var dailies: Array = []     # daily puzzles, easiest first
var puffs: Array = []       # exhaust: [position, life]
var specks: PackedVector2Array = PackedVector2Array()
var book: Array = []        # classic levels followed by the expert pack
var page := 0               # 0 classic, 1 expert
var practice_data := {}
var practice_tier := 0
var practice_id := 0
var solved_total := 0
var moves_total := 0
var hints_total := 0
var best_streak := 0
var shake_on := true
var confirm_reset := false
var confirm_at := 0.0       # when the first "are you sure" tap happened
var sure := ""              # restart or leave button waiting for a second tap
var sure_time := 0.0
var wiggle := -1            # vehicle shaking to show which way it goes
var wiggle_time := 0.0
var nudged := false
var new_car := -1           # car just unlocked, shown on the win screen
var hint_age := 0.0
var intro := false          # valet explanation before the very first shift
var stars: Array = []
var best_moves: Array = []
var best_tips := 0
var best_served := 0
var daily_day := -1         # last day the daily puzzle was solved
var daily_moves := 0
var streak := 0
var sfx_on := true
var music_on := true

var time_left := 0.0
var time_total := 1.0
var ready_time := 0.0
var arrive_in := 0.0
var arrivals := 0
var served := 0
var tips := 0
var strikes := 0
var combo := 1
var new_best := false
var banner := ""
var banner_time := 0.0
var search = null           # solver checking whether an arrival is fair
var search_car := {}
var search_positions: Array = []
var jam_bag: Array = []
var hinter = null           # solver looking for a hint
var hint: Array = []        # [vehicle, amount], or [0, 0] for "drive out"

var exit_time := -1.0       # >= 0 while the customer is driving away
var drag := -1
var drag_start := Vector2.ZERO
var drag_from := 0.0
var drag_cells := 0.0
var sparks: Array = []      # confetti: [position, velocity, colour, life]
var clock := 0.0
var last_tick := -1
var copied := false
var fade := 0.0
var last_screen := ""
var car_choice := -1        # -1 keeps each puzzle's own car
var lifetime := 0           # customers served over all shifts
var daily_log := {}         # day -> stars earned
var best_before := 0
var resuming := false       # keeps the lot covered after a pause
var shake := 0.0
var floats: Array = []      # [position, text, life]
var locked_for := 0.0       # ignores taps right after a result screen appears
var flash := 0.0            # red flash after a lost customer
var bumped := false         # one bump sound per drag
var hint_key := ""          # the puzzle a hint was used on
var stars_shown := 0
var won_time := 0.0
var auto_pause := true
var save_path := SAVE_PATH
var taught := {}             # special pieces already explained
var freed := {}              # boss jams already rewarded
var boss_bonus := 0
var best_search = null       # solver working out the replay
var best_path: Array = []
var best_at := 0
var best_wait := 0.0
var best_via := false       # halfway through a trip to the key
var owned := {}              # "paint:gold" style items bought with tips
var worn := {"paint": "", "horn": "", "exit": ""}
var style_tab := 0
var trail: Array = []        # [position, velocity, colour, life, size, kind]
var gold_sheet: ImageTexture
var pale_sheet: ImageTexture
var horn_player: AudioStreamPlayer
var horn_sounds := {}
var buttons: Array = []     # [rect, action]
var players := {}

var wallet := 0             # tips saved up for upgrades
var perk_time := 0          # extra seconds for every valet customer
var free_hints := 0
var vip := false            # the waiting customer pays extra
var last_vip := false
var tows := 0                # tow trucks ready to call
var towing := false          # waiting for the player to pick a car
var towed: Array = []        # [rect, seconds, skin, flat] of cars being hauled off
var rush := false
var honk_in := 0.0
var shift_a := Vector2.ZERO  # how far each block of a screen moves on a wide window
var shift_b := Vector2.ZERO
var shift_c := Vector2.ZERO
var wide := false
var block := Vector2.ZERO     # where the block being drawn has been moved to

var custom_data := {}       # the built or shared puzzle being played
var custom_from := "editor" # where leaving a custom jam goes
var draft := {"cars": [[1, 2, 2, 0, 0]], "oneway": [], "key": -1}
var tool := "car"
var tool_down := false
var tool_kind := 0
var verdict := ""           # what the editor says about the draft
var draft_par := -1         # fewest moves, once the solver has checked
var checker = null          # solver working through the draft
var checking := {}          # the puzzle being checked
var after_check := ""       # "", "play", "share" or "friend"
var share_code := ""
var code_note := ""
var code_box: LineEdit
var music: AudioStreamPlayer
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.randomize()
	get_tree().quit_on_go_back = false
	RenderingServer.set_default_clear_color(BG)
	book = Levels.CLASSIC + Levels.EXPERT + Levels.SPECIAL
	for n in Levels.BOSSES.size():
		book[n * PER_FLOOR + PER_FLOOR - 1] = Levels.BOSSES[n]
	dailies = Levels.DAILY.duplicate()
	dailies.sort_custom(func(a, b): return a.par < b.par or (a.par == b.par and str(a.cars) < str(b.cars)))
	# Fixed speckles so the asphalt does not look flat.
	var grain := RandomNumberGenerator.new()
	grain.seed = 7
	for i in 140:
		specks.append(ORIGIN + Vector2(grain.randf(), grain.randf()) * (SIDE - 3.0))
	load_save()
	for id in SOUNDS:
		var p := AudioStreamPlayer.new()
		p.stream = load(SOUNDS[id])
		p.volume_db = -6.0
		add_child(p)
		players[id] = p
	players.slide.pitch_scale = 0.6
	players.slide.volume_db = -12.0
	players.tick.pitch_scale = 1.8
	players.thud.pitch_scale = 1.6
	players.thud.volume_db = -13.0
	code_box = LineEdit.new()
	code_box.position = Vector2(24, 330)
	code_box.size = Vector2(312, 34)
	code_box.placeholder_text = "TYPE OR PASTE"
	code_box.alignment = HORIZONTAL_ALIGNMENT_CENTER
	code_box.add_theme_font_override("font", FONT)
	code_box.add_theme_font_size_override("font_size", 8)
	code_box.visible = false
	code_box.text_submitted.connect(func(_t): do_action("load"))
	add_child(code_box)
	music = AudioStreamPlayer.new()
	var song: AudioStreamOggVorbis = load("res://assets/dizzy_racing.ogg")
	song.loop = true
	music.stream = song
	music.volume_db = -12.0
	add_child(music)
	setup_style()
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	fit_window()
	horn_sounds["vip"] = horn_stream([[587, 0.09], [0, 0.05], [587, 0.16]])
	apply_music()
	open_from_link()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if screen == "menu":
			get_tree().quit()
		else:
			key(KEY_ESCAPE)
	# Never let the valet clock run while the player is looking elsewhere.
	var away := what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]
	if away and auto_pause:
		if screen == "play" and mode == "valet":
			screen = "pause"
			drag = -1

# --- Saving ------------------------------------------------------------------

func load_save() -> void:
	stars.resize(book.size())
	stars.fill(0)
	best_moves.resize(book.size())
	best_moves.fill(0)
	var file := ConfigFile.new()
	if file.load(save_path) != OK:
		return
	# Version 1 had eight other levels, so only "progress2" counts for stars.
	var saved: Array = file.get_value("progress2", "stars", [])
	var saved_moves: Array = file.get_value("progress2", "moves", [])
	for i in mini(saved.size(), stars.size()):
		stars[i] = saved[i]
	for i in mini(saved_moves.size(), best_moves.size()):
		best_moves[i] = saved_moves[i]
	best_tips = file.get_value("progress", "best_tips", 0)
	best_served = file.get_value("progress2", "best_served", 0)
	daily_day = file.get_value("daily", "day", -1)
	daily_moves = file.get_value("daily", "moves", 0)
	streak = file.get_value("daily", "streak", 0)
	car_choice = file.get_value("progress2", "car", -1)
	lifetime = file.get_value("progress2", "lifetime", 0)
	daily_log = file.get_value("daily", "log", {})
	solved_total = file.get_value("stats", "solved", 0)
	moves_total = file.get_value("stats", "moves", 0)
	hints_total = file.get_value("stats", "hints", 0)
	best_streak = file.get_value("stats", "streak", 0)
	shake_on = file.get_value("settings", "shake", true)
	taught = file.get_value("settings", "taught", {})
	freed = file.get_value("progress2", "freed", {})
	best_streak = maxi(best_streak, streak)
	sfx_on = file.get_value("settings", "sfx", true)
	music_on = file.get_value("settings", "music", not file.get_value("settings", "muted", false))
	wallet = file.get_value("shop", "wallet", 0)
	perk_time = file.get_value("shop", "time", 0)
	free_hints = file.get_value("shop", "hints", 0)
	owned = file.get_value("shop", "owned", {})
	worn.merge(file.get_value("shop", "worn", {}), true)
	var kept: Dictionary = file.get_value("editor", "draft", {})
	if not kept.is_empty() and Codes.problem(kept) == "":
		draft = kept

func store_save() -> void:
	var file := ConfigFile.new()
	file.set_value("progress2", "stars", stars)
	file.set_value("progress2", "moves", best_moves)
	file.set_value("progress2", "best_served", best_served)
	file.set_value("progress", "best_tips", best_tips)
	file.set_value("daily", "day", daily_day)
	file.set_value("daily", "moves", daily_moves)
	file.set_value("daily", "streak", streak)
	file.set_value("progress2", "car", car_choice)
	file.set_value("progress2", "lifetime", lifetime)
	file.set_value("daily", "log", daily_log)
	file.set_value("stats", "solved", solved_total)
	file.set_value("stats", "moves", moves_total)
	file.set_value("stats", "hints", hints_total)
	file.set_value("stats", "streak", best_streak)
	file.set_value("settings", "shake", shake_on)
	file.set_value("settings", "sfx", sfx_on)
	file.set_value("settings", "music", music_on)
	file.set_value("settings", "taught", taught)
	file.set_value("progress2", "freed", freed)
	file.set_value("shop", "wallet", wallet)
	file.set_value("shop", "time", perk_time)
	file.set_value("shop", "hints", free_hints)
	file.set_value("shop", "owned", owned)
	file.set_value("shop", "worn", worn)
	file.set_value("editor", "draft", draft)
	file.save(save_path)

func apply_music() -> void:
	if music_on and not music.playing:
		music.play()
	elif not music_on:
		music.stop()

func play(sound: String) -> void:
	if sfx_on:
		players[sound].play()

func first_special() -> int:
	return Levels.CLASSIC.size() + Levels.EXPERT.size()

func unlocked(index: int) -> bool:
	var first_expert: int = Levels.CLASSIC.size()
	if index >= first_special():
		var n := index - first_special()
		if total_stars() < DECK_GATES[int(n / float(PER_FLOOR))]:
			return false
		var bay := n % PER_FLOOR
		return bay == 0 or stars[index - 1] > 0 or (bay > 1 and stars[index - 2] > 0)
	if index >= first_expert:
		if total_stars() < EXPERT_GATE:
			return false
		if index == first_expert:
			return true
	# One level may be skipped, so a single hard one never blocks the game.
	return index == 0 or stars[index - 1] > 0 or (index > 1 and stars[index - 2] > 0)

func next_level() -> int:
	for i in stars.size():
		if stars[i] == 0 and unlocked(i):
			return i
	return -1

func car_unlocked(index: int) -> bool:
	return total_stars() >= UNLOCK[index]

func rank() -> int:
	var at := 0
	for i in RANKS.size():
		if lifetime >= RANKS[i][0]:
			at = i
	return at

func level_name(index: int) -> String:
	if index % PER_FLOOR == PER_FLOOR - 1:
		return STORIES[mini(floor_of(index), STORIES.size() - 1)][0]
	var first_expert: int = Levels.CLASSIC.size()
	if index >= first_special():
		var n := index - first_special()
		return "%s %d" % [["KEY", "ONE-WAY", "ONE-SHOT"][int(n / float(PER_FLOOR))], n % PER_FLOOR + 1]
	if index >= first_expert:
		return "EXPERT %d" % (index - first_expert + 1)
	return "LEVEL %d" % (index + 1)

func total_stars() -> int:
	var total := 0
	for s in stars:
		total += s
	return total

# Whole days since 1970 in the player's own time zone.
func today() -> int:
	return floori(Time.get_unix_time_from_datetime_dict(Time.get_date_dict_from_system()) / 86400.0)

func current_streak() -> int:
	return streak if daily_day >= today() - 1 else 0

# --- Game flow ---------------------------------------------------------------

func start_puzzle(data: Dictionary, skin: int) -> void:
	load_board(data)
	par = data.par
	dress(skin)
	reset_attempt()
	banner_time = 0.0    # nothing left over from the last puzzle
	screen = "play"

func load_board(data: Dictionary) -> void:
	board.load_cars(data.cars, data.get("oneway", []), data.get("key", -1))

func reset_attempt() -> void:
	moves = 0
	history.clear()
	drag = -1
	exit_time = -1.0
	resuming = false
	hinter = null
	hint = []
	used_hint = mode != "valet" and hint_key == puzzle_key()
	selected = 0
	copied = false
	sparks.clear()
	puffs.clear()
	trail.clear()
	towing = false
	towed.clear()
	locked_for = 0.0

func puzzle_key() -> String:
	if mode == "custom":
		return "custom " + Codes.encode(custom_data)
	return "%s %d" % [mode, level if mode != "practice" else practice_id]

func start_level(index: int) -> void:
	mode = "classic"
	level = index
	start_puzzle(book[index], car_choice if car_choice >= 0 else index % CARS.size())

# 0 is Monday. Day 0 (1 January 1970) was a Thursday.
func weekday(day: int) -> int:
	return posmod(day + 3, 7)

func daily_puzzle(day: int) -> Dictionary:
	var per_day: int = int(dailies.size() / 7.0)
	var week := floori((day + 3) / 7.0)
	return dailies[weekday(day) * per_day + posmod(week, per_day)]

func start_daily() -> void:
	mode = "daily"
	level = today()
	start_puzzle(daily_puzzle(level), car_choice if car_choice >= 0 else posmod(level, CARS.size()))

# An untimed random jam of the chosen difficulty.
func start_practice(t: int) -> void:
	mode = "practice"
	practice_tier = t
	var pool: Array = Levels.VALET[t]
	var pick: int = rng.randi_range(0, pool.size() - 1)
	if t * 100 + pick == practice_id:
		pick = (pick + 1) % pool.size()
	practice_id = t * 100 + pick
	practice_data = pool[pick]
	level = t
	start_puzzle(practice_data, car_choice if car_choice >= 0 else rng.randi_range(0, CARS.size() - 1))

func start_custom(data: Dictionary, from: String) -> void:
	mode = "custom"
	custom_data = data
	custom_from = from
	start_puzzle(data, car_choice if car_choice >= 0 else 0)

func start_valet() -> void:
	mode = "valet"
	served = 0
	tips = 0
	strikes = 0
	combo = 1
	new_best = false
	best_before = best_tips
	resuming = false
	floats.clear()
	jam_bag.clear()
	banner_time = 0.0
	ready_time = 1.5
	intro = lifetime == 0
	vip = false
	last_vip = false
	tows = 1
	rush = false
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
	load_board(data)
	par = data.par
	dress((served + strikes) % CARS.size())
	reset_attempt()
	search = null
	arrivals = 0
	last_tick = -1
	# Now and then a VIP turns up: less patient, much better tips.
	vip = served >= 2 and not last_vip and rng.randf() < VIP_CHANCE
	last_vip = vip
	time_total = maxf(14.0 + par * 3.0 - served * 0.4, 9.0 + par * 1.8)
	if vip:
		time_total *= 0.85
	time_total += perk_time
	time_left = time_total
	arrive_in = 5.0      # the first newcomer comes early enough to be seen
	honk_in = 2.0
	var was_rush := rush
	rush = served % RUSH_CYCLE >= RUSH_CYCLE - RUSH_LENGTH
	if rush:
		arrive_in = 2.5
		if not was_rush:
			show_banner("RUSH HOUR! TIPS x2")
			play("arrive")

func arrival_gap() -> float:
	var gap := maxf(4.0, 9.0 - served * 0.4)
	return gap * 0.5 if rush else gap

# Give the customer the chosen car and everyone else a different one.
func dress(skin: int) -> void:
	for i in board.cars.size():
		var car: Dictionary = board.cars[i]
		car.skin = skin if i == 0 else (skin + 1 + (i - 1) % (CARS.size() - 1)) % CARS.size()
		car.born = 0.0
		car.show = float(car.pos)
		car.cab = i
		car.vel = 0.0
		car.thud = false

# The customer pulls out: count the move, then let the car roll off screen.
func drive_out() -> void:
	if history.is_empty() or history.back()[0] != 0:
		moves += 1
	exit_time = 0.0
	moves_total += moves
	drag = -1
	hint = []
	hinter = null
	search = null
	play("leave")
	honk(worn.horn)

func finish_drive_out() -> void:
	exit_time = -1.0
	if mode == "valet":
		# Quick work builds a tip multiplier.
		var quick := time_left > time_total * 0.5
		combo = mini(combo + 1, 3) if quick else 1
		var earned := (par * 5 + int(time_left)) * combo * (VIP_PAY if vip else 1) * (2 if rush else 1)
		served += 1
		tips += earned
		wallet += earned
		lifetime += 1
		best_tips = maxi(best_tips, tips)
		best_served = maxi(best_served, served)
		store_save()
		floats.append([ORIGIN + Vector2(SIDE - 70, Board.EXIT_ROW * CELL + 20), "+$%d" % earned, 1.2])
		players.served.pitch_scale = 1.0 + 0.15 * (combo - 1)
		show_banner(("VIP " if vip else "") + "+$%d" % earned + ("  QUICK x%d" % combo if combo > 1 else ""))
		play("served")
		if served % TOW_EVERY == 0 and tows < MAX_TOWS:
			tows += 1
			floats.append([Vector2(150, 480), "+1 TOW", 1.2])
		next_jam()
		ready_time = 0.8
		return
	won_stars = 3 if moves <= par else (2 if moves <= par + 3 else 1)
	if used_hint:
		won_stars = mini(won_stars, 2)
	solved_total += 1
	if hint_key == puzzle_key():
		hint_key = ""  # an honest replay can earn the third star
	var had := total_stars()
	new_car = -1
	boss_bonus = 0
	if boss() >= 0 and not freed.has(boss()):
		boss_bonus = 200 + 50 * boss()
		freed[boss()] = true
		wallet += boss_bonus
	if mode == "classic":
		stars[level] = maxi(stars[level], won_stars)
		if best_moves[level] == 0 or moves < best_moves[level]:
			best_moves[level] = moves
	elif mode == "daily" and daily_day != level:
		streak = streak + 1 if daily_day == level - 1 else 1
		daily_day = level
		daily_moves = moves
		best_streak = maxi(best_streak, streak)
	elif mode == "daily" and moves < daily_moves:
		daily_moves = moves
	for i in CARS.size():
		if had < UNLOCK[i] and total_stars() >= UNLOCK[i]:
			new_car = i
	if mode == "daily":
		daily_log[level] = maxi(daily_log.get(level, 0), won_stars)
	store_save()
	play("win")
	screen = "won"
	locked_for = 0.5
	stars_shown = 0
	won_time = 0.0
	burst(Vector2(180, 250), 90)

func miss_customer() -> void:
	strikes += 1
	combo = 1
	play("bump")
	flash = 0.6
	shake = 0.4
	if strikes >= MAX_STRIKES:
		end_shift()
		return
	show_banner("CUSTOMER LEFT!")
	next_jam()
	ready_time = 0.9

func end_shift() -> void:
	new_best = tips > best_before
	best_tips = maxi(best_tips, tips)
	best_served = maxi(best_served, served)
	store_save()
	drag = -1
	screen = "over"
	locked_for = 0.8
	if new_best:
		burst(Vector2(180, 220), 90)

func show_banner(text: String) -> void:
	banner = text
	banner_time = 1.6

func burst(from: Vector2, count: int) -> void:
	for i in count:
		var push := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(40, 260)
		var colour := Color.from_hsv(rng.randf(), 0.65, 1.0)
		sparks.append([from, push + Vector2(0, -120), colour, rng.randf_range(0.8, 1.8)])

func _process(delta: float) -> void:
	fit_window()
	clock += delta
	if screen != last_screen:
		last_screen = screen
		fade = 1.0
	fade = move_toward(fade, 0.0, delta * 5.0)
	banner_time = maxf(0.0, banner_time - delta)
	for s in sparks:
		s[0] += s[1] * delta
		s[1].y += 300.0 * delta
		s[3] -= delta
	sparks = sparks.filter(func(s): return s[3] > 0.0)
	locked_for = maxf(0.0, locked_for - delta)
	flash = maxf(0.0, flash - delta)
	wiggle_time = maxf(0.0, wiggle_time - delta)
	for p in puffs:
		p[1] -= delta
	puffs = puffs.filter(func(p): return p[1] > 0.0)
	step_trail(delta)
	for t in towed:
		t[1] += delta
	towed = towed.filter(func(t): return t[1] < TOW_TIME)
	sure_time = maxf(0.0, sure_time - delta)
	if sure_time == 0.0:
		sure = ""
	if confirm_reset and clock - confirm_at > 4.0:
		confirm_reset = false
	shake = maxf(0.0, shake - delta)
	for f in floats:
		f[0].y -= 40.0 * delta
		f[2] -= delta
	floats = floats.filter(func(f): return f[2] > 0.0)
	update_check()
	if screen == "play":
		update_play(delta)
	elif screen == "won":
		won_time += delta
		if stars_shown < won_stars and won_time > 0.35 * (stars_shown + 1):
			stars_shown += 1
			play("arrive")
	elif screen == "replay":
		update_replay(delta)
	queue_redraw()

# Cars ease into place on a spring, and thud when they meet something.
func ease_car(car: Dictionary, delta: float) -> void:
	var before: float = car.show
	var target := float(car.pos)
	if before == target and car.vel == 0.0:
		return
	var left := minf(delta, 0.1)
	while left > 0.0:
		var dt := minf(left, 1.0 / 120.0)
		car.vel += ((target - car.show) * SPRING - car.vel * DAMPING) * dt
		car.show += car.vel * dt
		left -= dt
	if car.thud and (before - target) * (car.show - target) <= 0.0:
		bump(car)
	if absf(car.show - target) < 0.004 and absf(car.vel) < 0.1:
		car.show = target
		car.vel = 0.0
		if car.thud:
			bump(car)
	elif absf(car.vel) > 2.0 and rng.randf() < 0.5:
		puff(car, signf(car.vel))

func bump(car: Dictionary) -> void:
	car.thud = false
	play("thud")
	shake = maxf(shake, 0.07)

func update_play(delta: float) -> void:
	if intro and mode == "valet":
		return
	for i in board.cars.size():
		var car: Dictionary = board.cars[i]
		car.born = minf(1.0, car.born + delta * 3.0)
		if i != drag and not (i == 0 and exit_time >= 0.0):
			ease_car(car, delta)
	if exit_time >= 0.0:
		exit_time += delta
		if exit_time > EXIT_TIME * 0.25:
			puff(board.cars[0], 1.0, exit_offset())
			emit_trail()
		if exit_time >= EXIT_TIME:
			finish_drive_out()
		return
	update_hint()
	hint_age = hint_age + delta if not hint.is_empty() else 0.0
	if mode == "valet" and hint_age > 4.0:
		hint = []
	if mode == "classic" and level == 0 and stars[0] == 0 and hint.is_empty() and drag < 0:
		var coach = Solver.new()
		coach.setup(board)
		coach.solve()
		var step: Array = coach.first_move()
		hint = step if not step.is_empty() else [0, 0]
	if mode != "valet":
		return
	if ready_time > 0.0:
		ready_time -= delta
		return
	resuming = false
	time_left -= delta
	if time_left <= 0.0:
		miss_customer()
		return
	var second := int(ceil(time_left))
	if second <= 5 and second != last_tick:
		last_tick = second
		play("tick")
	if vip:
		update_honk(delta)
	update_arrivals(delta)

# A waiting VIP leans on the horn, faster as their patience runs out.
func update_honk(delta: float) -> void:
	honk_in -= delta
	if honk_in > 0.0:
		return
	honk_in = 1.5 + 3.0 * clampf(time_left / time_total, 0.0, 1.0)
	var rect := car_rect(board.cars[0], board.cars[0].show)
	floats.append([rect.get_center() + Vector2(-30, -30), "HONK!", 0.8])
	shake = maxf(shake, 0.05)
	honk("vip")

# Press TOW, then tap the car to haul away.
func toggle_tow() -> void:
	if mode != "valet" or exit_time >= 0.0 or ready_time > 0.0:
		return
	if towing:
		towing = false
		return
	if tows <= 0:
		show_banner("NO TOW TRUCKS LEFT")
		return
	towing = true

func tow(index: int) -> void:
	if index == 0:
		show_banner("NOT THE CUSTOMER!")
		return
	var car: Dictionary = board.cars[index]
	towed.append([car_rect(car, car.show), 0.0, car.skin, car.flat])
	board.cars.remove_at(index)
	board.active = -1
	tows -= 1
	towing = false
	# Vehicle numbers have shifted, so forget anything that used them.
	history.clear()
	selected = 0
	wiggle = -1
	drag = -1
	hint = []
	hinter = null
	search = null
	arrive_in = maxf(arrive_in, 2.5)
	play("leave")

# A car that was towed, sliding off to the left behind the truck.
func draw_towed() -> void:
	for t in towed:
		var done: float = t[1] / TOW_TIME
		var rect: Rect2 = t[0]
		var away := Vector2(-420.0 * done * done, 0)
		var size: Vector2 = rect.size
		var box := Rect2(-size.x / 2, -size.y / 2, size.x, size.y)
		if t[3]:
			box = Rect2(-size.y / 2, -size.x / 2, size.y, size.x)
		draw_set_transform(rect.get_center() + away, PI / 2 if t[3] else 0.0)
		draw_car_art(t[2], box)
		draw_set_transform(Vector2.ZERO)
		var at := Vector2(rect.position.x - 52, rect.get_center().y - 16) + away
		draw_line(at + Vector2(34, 16), Vector2(rect.position.x + 6, rect.get_center().y) + away, DIM, 3.0)
		draw_rect(Rect2(at, Vector2(20, 30)), ORANGE.lightened(0.2))
		draw_rect(Rect2(at + Vector2(20, 8), Vector2(20, 22)), ORANGE)
		draw_rect(Rect2(at + Vector2(3, 4), Vector2(9, 9)), Color("8fb4ff"))
		var lamp := GOLD if int(clock * 10.0) % 2 == 0 else RED
		draw_rect(Rect2(at + Vector2(5, -5), Vector2(10, 5)), lamp)
		for x in [8.0, 32.0]:
			draw_circle(at + Vector2(x, 31), 5.0, Color("15161c"))

# A new car only parks if the jam can still be solved with it there.
func update_arrivals(delta: float) -> void:
	if hinter != null or not hint.is_empty():
		return
	if search == null:
		arrive_in -= delta
		if arrive_in > 0.0 or arrivals >= (5 if rush else 3) or drag >= 0:
			return
		var spots: Array = board.free_spots()
		if spots.is_empty() or board.cars.size() >= Board.MAX_VEHICLES:
			arrive_in = 2.0
			return
		search_car = spots[rng.randi_range(0, spots.size() - 1)]
		search_positions = board.positions()
		search = Solver.new()
		search.limit = 25000
		search.setup(board, search_car)
		return
	var result := think(search, 4000)
	if result == Solver.PENDING:
		return
	search = null
	if result == Solver.IMPOSSIBLE:
		arrive_in = 1.0
	elif drag < 0 and board.positions() == search_positions:
		var customer: int = board.cars[0].skin
		search_car.skin = (customer + rng.randi_range(1, CARS.size() - 1)) % CARS.size()
		search_car.born = 0.0
		search_car.cab = board.cars.size()
		search_car.show = float(search_car.pos)
		search_car.vel = 0.0
		search_car.thud = false
		board.cars.append(search_car)
		arrivals += 1
		arrive_in = arrival_gap()
		time_left = minf(time_total, time_left + 3.0)
		show_banner("NEW CAR  +3S")
		hint = []
		hinter = null
		play("arrive")
	else:
		arrive_in = 0.3     # the player moved meanwhile, so check again

# A little exhaust at the back end of a car moving in direction dir.
func puff(car: Dictionary, dir: float, extra: float = 0.0) -> void:
	var rect := car_rect(car, car.show + extra)
	var way := Vector2.RIGHT if car.flat else Vector2.DOWN
	var reach: float = (rect.size.x if car.flat else rect.size.y) / 2.0 - 4.0
	var side := way.orthogonal() * rng.randf_range(-9.0, 9.0)
	puffs.append([rect.get_center() - way * dir * reach + side, 0.45])

func ask_hint() -> void:
	if exit_time >= 0.0 or hinter != null or not hint.is_empty():
		return
	search = null
	hinter = Solver.new()
	hinter.limit = 200000
	hinter.setup(board)

# Run a search for at most this many microseconds of the current frame.
func think(solver, budget: int) -> int:
	var until := Time.get_ticks_usec() + budget
	var result: int = solver.step(100)
	while result == Solver.PENDING and Time.get_ticks_usec() < until:
		result = solver.step(100)
	return result

func update_hint() -> void:
	if hinter == null:
		return
	var result := think(hinter, 6000)
	if result == Solver.PENDING:
		return
	if result != Solver.IMPOSSIBLE:
		var move: Array = hinter.first_move()
		hint = move if not move.is_empty() else [0, 0]
		used_hint = true
		hints_total += 1
		hint_key = puzzle_key()
		if mode == "valet":
			if free_hints > 0:
				free_hints -= 1
			else:
				time_left = maxf(minf(time_left, 1.0), time_left - HINT_PENALTY)
		store_save()
	else:
		show_banner("NO HINT THIS TIME" if mode == "valet" else "STUCK! TRY UNDO")
	hinter = null

# Slide one vehicle. Sliding the same one again is still the same move.
func slide(index: int, amount: int) -> bool:
	var car: Dictionary = board.cars[index]
	var had_key: bool = board.has_key
	var had_moved: bool = car.used
	var learned := lesson()
	if not board.move(index, amount):
		return false
	if learned != "":
		taught[learned] = true
		store_save()
	var fetched: bool = board.has_key and not had_key
	if not history.is_empty() and history.back()[0] == index:
		var entry: Array = history.back()
		entry[1] += amount
		entry[2] = entry[2] or fetched
		# Back where it started is no move at all, unless it grabbed the key.
		if entry[1] == 0 and not entry[2]:
			history.pop_back()
			moves -= 1
			car.used = entry[3]
			board.active = -1 if history.is_empty() else history.back()[0]
	else:
		history.append([index, amount, fetched, had_moved])
		moves += 1
	hint = []
	hinter = null
	car.thud = board.slide_range(index)[1 if amount > 0 else 0] == 0
	players.slide.pitch_scale = 0.45 if car.len == 3 else 0.6
	play("slide")
	if fetched:
		show_banner("GOT THE KEY!")
		burst(key_point(), 24)
		play("arrive")
	return true

func undo() -> void:
	if history.is_empty() or exit_time >= 0.0:
		return
	var last: Array = history.pop_back()
	var car: Dictionary = board.cars[last[0]]
	car.pos -= last[1]
	car.used = last[3]
	car.thud = false
	if last[2]:
		board.has_key = false
	board.active = -1 if history.is_empty() else history.back()[0]
	moves -= 1
	drag = -1
	hint = []
	hinter = null

func restart() -> void:
	if mode == "daily":
		# The same jam, even if midnight has passed since it was opened.
		start_puzzle(daily_puzzle(level), board.cars[0].skin)
	elif mode == "practice":
		start_puzzle(practice_data, board.cars[0].skin)
	elif mode == "custom":
		start_puzzle(custom_data, board.cars[0].skin)
	else:
		start_level(level)

func reset_progress() -> void:
	DirAccess.remove_absolute(save_path)
	var kept := [sfx_on, music_on, shake_on]
	stars.fill(0)
	best_moves.fill(0)
	daily_log.clear()
	best_tips = 0
	best_served = 0
	daily_day = -1
	daily_moves = 0
	streak = 0
	best_streak = 0
	lifetime = 0
	solved_total = 0
	moves_total = 0
	hints_total = 0
	car_choice = -1
	hint_key = ""
	wallet = 0
	perk_time = 0
	free_hints = 0
	owned.clear()
	worn = {"paint": "", "horn": "", "exit": ""}
	taught.clear()
	freed.clear()
	sfx_on = kept[0]
	music_on = kept[1]
	shake_on = kept[2]
	confirm_reset = false
	store_save()

# Stars won on each of the seven days ending on the given one.
func week_stars(last: int) -> Array:
	return range(last - 6, last + 1).map(func(day): return daily_log.get(day, 0))

# A result to paste to friends: today's score over a week-long grid of stars.
func share_text() -> String:
	var date := Time.get_date_string_from_unix_time(level * 86400)
	var help := "with a hint" if used_hint else "no hints"
	var week := week_stars(level)
	week[6] = won_stars
	var grid := ""
	for row in [3, 2, 1]:
		grid += "\n"
		for earned in week:
			grid += "⭐" if earned >= row else "⬛"
	return "UNJAM daily %s\n%s %d moves (par %d), %s\n🔥 streak %d%s\n%s" % [date, "⭐".repeat(won_stars), moves, par, help, current_streak(), grid, SITE]

# --- Level editor and share codes --------------------------------------------

func draft_changed() -> void:
	verdict = ""
	draft_par = -1
	checker = null
	store_save()

func draft_car_at(cell: Vector2i) -> int:
	for i in draft.cars.size():
		var c: Array = draft.cars[i]
		for k in c[2]:
			var at := Vector2i(c[3] + k, c[1]) if c[0] == 1 else Vector2i(c[1], c[3] + k)
			if at == cell:
				return i
	return -1

# Apply a change to the draft only if the result is a sensible lot.
func try_draft(changed: Dictionary) -> bool:
	var wrong: String = Codes.problem(changed)
	# A locked car may be placed first and given its key afterwards.
	if wrong != "" and wrong != "LOCKED CARS NEED A KEY":
		verdict = wrong
		play("thud")
		return false
	draft = changed
	draft_changed()
	play("slide")
	return true

func edit_cell(cell: Vector2i) -> void:
	var next: Dictionary = draft.duplicate(true)
	var found := draft_car_at(cell)
	var index := cell.y * Board.SIZE + cell.x
	match tool:
		"car", "truck":
			var length := 2 if tool == "car" else 3
			var flat := 0 if tool_down else 1
			if found > 0:
				# Tapping a parked car gives it the chosen kind.
				next.cars[found][4] = tool_kind
			elif found == 0:
				verdict = "USE GOLD TO MOVE THAT ONE"
				return
			else:
				var lane := cell.x if tool_down else cell.y
				var pos := mini(cell.y if tool_down else cell.x, Board.SIZE - length)
				next.cars.append([flat, lane, length, pos, tool_kind])
				if next.key == index:
					next.key = -1
		"gold":
			if cell.y != Board.EXIT_ROW:
				verdict = "GOLD CAR STAYS IN THE EXIT ROW"
				return
			next.cars[0][3] = mini(cell.x, Board.SIZE - 2)
		"key":
			if found >= 0:
				verdict = "PUT THE KEY ON AN EMPTY SPACE"
				return
			next.key = -1 if next.key == index else index
		"oneway":
			# Each tap cycles the lane: forward, backward, two-way.
			var flat := 0 if tool_down else 1
			var lane := cell.x if tool_down else cell.y
			var was := 0
			for l in next.oneway:
				if l[0] == flat and l[1] == lane:
					was = l[2]
					next.oneway.erase(l)
					break
			if was == 0:
				next.oneway.append([flat, lane, 1])
			elif was == 1:
				next.oneway.append([flat, lane, -1])
		"erase":
			if found > 0:
				next.cars.remove_at(found)
			elif next.key == index:
				next.key = -1
			else:
				return
	try_draft(next)

func check_puzzle(puzzle: Dictionary, then: String) -> void:
	var wrong: String = Codes.problem(puzzle)
	if wrong != "":
		verdict = wrong
		play("thud")
		return
	checking = puzzle.duplicate(true)
	after_check = then
	var lot = Board.new()
	lot.load_cars(checking.cars, checking.oneway, checking.key)
	checker = Solver.new()
	checker.limit = 250000
	checker.setup(lot)
	verdict = "CHECKING..."

func update_check() -> void:
	if checker == null:
		return
	var result := think(checker, 9000)
	if result == Solver.PENDING:
		return
	var gave_up: bool = checker.gave_up
	checker = null
	if result == Solver.IMPOSSIBLE:
		verdict = "TOO TANGLED TO CHECK" if gave_up else "CAN'T BE CLEARED!"
		play("thud")
		return
	# Driving out from the very edge still takes one move.
	var best := maxi(result, 1)
	checking.par = best
	draft_par = best if after_check != "friend" else draft_par
	verdict = "SOLVABLE IN %d MOVE%s" % [best, "" if best == 1 else "S"]
	play("arrive")
	if after_check == "play":
		start_custom(checking, "editor")
	elif after_check == "friend":
		start_custom(checking, "menu")
	elif after_check == "share":
		open_code(Codes.encode(checking))

func open_code(code: String) -> void:
	share_code = code
	code_note = ""
	code_box.text = ""
	if code != "":
		DisplayServer.clipboard_set(puzzle_link(code))
		code_note = "COPIED LINK TO CLIPBOARD"
	screen = "code"

# A web address that opens the game straight into a puzzle.
func puzzle_link(code: String) -> String:
	return SITE + "?code=" + code

# The code inside whatever was typed: a bare code or a whole link.
func code_from(text: String) -> String:
	if "code=" in text:
		text = text.get_slice("code=", 1).get_slice("&", 0).get_slice("#", 0)
	return text.strip_edges()

# In a browser, ?code= in the address loads that puzzle right away.
func open_from_link() -> void:
	if not OS.has_feature("web"):
		return
	var code := str(JavaScriptBridge.eval("new URLSearchParams(window.location.search).get('code') || ''", true))
	if code != "":
		open_code("")
		code_box.text = code
		load_code()

func load_code() -> void:
	var puzzle: Dictionary = Codes.decode(code_from(code_box.text))
	if puzzle.is_empty():
		code_note = "THAT CODE ISN'T RIGHT"
		play("thud")
		return
	code_box.release_focus()
	code_note = "CHECKING..."
	draft_par = -1
	check_puzzle(puzzle, "friend")

func editor_action(action: String) -> void:
	match action:
		"ed:down":
			tool_down = not tool_down
		"ed:kind":
			tool_kind = (tool_kind + 1) % 3
			if not tool in ["car", "truck"]:
				tool = "car"
		"ed:check":
			check_puzzle(draft, "")
		"ed:play":
			check_puzzle(draft, "play")
		"ed:share":
			check_puzzle(draft, "share")
		"ed:clear":
			draft = {"cars": [draft.cars[0]], "oneway": [], "key": -1}
			draft_changed()
		_:
			tool = action.get_slice(":", 1)

func buy(item: String) -> void:
	if item == "time" and perk_time < TIME_COSTS.size() and wallet >= TIME_COSTS[perk_time]:
		wallet -= TIME_COSTS[perk_time]
		perk_time += 1
	elif item == "hint" and free_hints < MAX_FREE_HINTS and wallet >= HINT_COST:
		wallet -= HINT_COST
		free_hints += 1
	else:
		return
	play("served")
	store_save()

func do_action(action: String) -> void:
	buttons.clear()    # the old screen's buttons must not take the next click
	var leaving := action == "restart" or action == "menu" or action == "levels" or action == "editor"
	if screen == "play" and mode != "valet" and leaving and moves >= 3 and sure != action:
		sure = action
		sure_time = 2.0
		return
	sure = ""
	if screen == "code" or screen == "editor":
		# Leaving cancels a check, so it cannot start a game behind your back.
		if not action.begins_with("ed:") and not action in ["load", "paste", "copy"]:
			checker = null
			code_box.release_focus()
	match action:
		"end":
			end_shift()
		"levels", "howto", "menu", "garage", "stats", "pick", "shop", "editor", "style", "collection":
			confirm_reset = false
			page = 0
			if action == "levels":
				var at_level: int = level if mode == "classic" and screen != "menu" else maxi(next_level(), 0)
				page = int(floor_of(at_level) / 4.0)
			screen = action
			drag = -1
			sparks.clear()
		"valet":
			start_valet()
		"daily":
			start_daily()
		"sfx":
			sfx_on = not sfx_on
			store_save()
		"music":
			music_on = not music_on
			apply_music()
			store_save()
		"pause":
			screen = "pause"
			drag = -1
		"resume":
			screen = "play"
			ready_time = 1.0
			resuming = true
		"undo":
			undo()
		"tow":
			toggle_tow()
		"hint":
			ask_hint()
		"restart":
			restart()
		"watch":
			watch_best()
		"back":
			screen = "won"
			locked_for = 0.3
		"next":
			if level + 1 < book.size() and unlocked(level + 1):
				start_level(level + 1)
			else:
				screen = "levels"
		"another":
			start_practice(practice_tier)
		"shake":
			shake_on = not shake_on
			store_save()
		"reset":
			if not confirm_reset:
				confirm_reset = true
				confirm_at = clock
			elif clock - confirm_at >= 1.0:
				reset_progress()
			if confirm_reset:
				buttons.clear()
		"page:0", "page:1", "page:2":
			page = int(action.get_slice(":", 1))
		"code":
			open_code("")
		"load":
			load_code()
		"paste":
			code_box.text = DisplayServer.clipboard_get().strip_edges()
			load_code()
		"copy":
			DisplayServer.clipboard_set(puzzle_link(share_code if screen == "code" else Codes.encode(custom_data)))
			code_note = "COPIED LINK TO CLIPBOARD"
			copied = true
		"buy:time", "buy:hint":
			buy(action.get_slice(":", 1))
		"share":
			DisplayServer.clipboard_set(share_text())
			copied = true
		_:
			if action.begins_with("tab:"):
				style_tab = int(action.get_slice(":", 1))
				screen = "style"
			elif action.begins_with("style:"):
				pick_style(action.get_slice(":", 1), action.get_slice(":", 2))
			elif action.begins_with("hear:"):
				honk(action.get_slice(":", 1))
			elif action.begins_with("car:"):
				car_choice = int(action.get_slice(":", 1))
				store_save()
			elif action.begins_with("practice:"):
				start_practice(int(action.get_slice(":", 1)))
			elif action.begins_with("ed:"):
				editor_action(action)
			elif action.begins_with("level:"):
				start_level(int(action.get_slice(":", 1)))

# --- Best solution replay ----------------------------------------------------

func puzzle_data() -> Dictionary:
	match mode:
		"daily": return daily_puzzle(level)
		"practice": return practice_data
		"custom": return custom_data
	return book[level]

# Park the jam as it started and let the solver drive it perfectly.
func watch_best() -> void:
	var skin: int = board.cars[0].skin
	load_board(puzzle_data())
	dress(skin)
	exit_time = -1.0
	wiggle_time = 0.0
	puffs.clear()
	sparks.clear()
	best_path = []
	best_at = 0
	best_wait = 0.9
	best_via = false
	best_search = Solver.new()
	best_search.limit = 400000
	best_search.setup(board)
	screen = "replay"

func update_replay(delta: float) -> void:
	for i in board.cars.size():
		var parked: Dictionary = board.cars[i]
		parked.born = minf(1.0, parked.born + delta * 3.0)
		if not (i == 0 and exit_time >= 0.0):
			ease_car(parked, delta)
	if exit_time >= 0.0:
		if exit_time > EXIT_TIME * 0.25 and exit_time < EXIT_TIME:
			emit_trail()
		exit_time = minf(EXIT_TIME, exit_time + delta)
		return
	if best_search != null:
		if think(best_search, 6000) == Solver.PENDING:
			return
		best_path = best_search.path()
		best_search = null
	best_wait -= delta
	if best_wait > 0.0 or best_path.is_empty():
		return
	if best_at >= best_path.size():
		exit_time = 0.0
		play("leave")
		return
	var step: Array = best_path[best_at]
	var car: Dictionary = board.cars[step[0]]
	if step[3]:
		board.has_key = true
		burst(key_point(), 16)
		play("arrive")
	car.used = true
	board.active = step[0]
	play("slide")
	if step[2] >= 0 and not best_via:
		# Off to the key first, then on to where it parks.
		best_via = true
		car.pos = step[2]
		best_wait = 0.45
		return
	car.pos = step[1]
	best_via = false
	best_at += 1
	best_wait = 0.75

func draw_replay() -> void:
	draw_backdrop()
	words(50 + shift_a.y, "BEST SOLUTION", 18, GOLD, shift_a.x)
	words(84 + shift_a.y, level_name(level) if mode == "classic" else "WATCH CLOSELY", 10, DIM, shift_a.x)
	var shown := mini(best_at + (1 if best_via else 0), best_path.size())
	words(116 + shift_a.y, "MOVE %d OF %d" % [shown, par], 12, Color.WHITE, shift_a.x)
	draw_lot()
	if best_search != null:
		words(496 + shift_b.y, "THINKING...", 11, DIM, shift_b.x)
	elif best_path.is_empty():
		words(496 + shift_b.y, "COULD NOT WORK IT OUT", 11, DIM, shift_b.x)
	elif exit_time >= EXIT_TIME:
		words(496 + shift_b.y, "OUT IN %d MOVES!" % par, 14, GREEN, shift_b.x)
	words(514 + shift_b.y, "YOU TOOK %d" % moves, 10, DIM, shift_b.x)
	button(moved(24, 530, 150, 40, shift_b), "AGAIN", "watch")
	button(moved(186, 530, 150, 40, shift_b), "BACK", "back", BLUE)

# --- Style shop --------------------------------------------------------------

const STYLE_KINDS := ["paint", "horn", "exit"]
# [id, name, price] in the order the shop lists them.
const STYLE := {
	"paint": [["", "STOCK", 0], ["stripes", "STRIPES", 200], ["checker", "CHECKER", 300], ["flames", "FLAMES", 450], ["rainbow", "RAINBOW", 800], ["gold", "SOLID GOLD", 1500]],
	"horn": [["", "NO HORN", 0], ["beep", "BEEP BEEP", 150], ["clown", "CLOWN", 250], ["truck", "BIG TRUCK", 400], ["fanfare", "FANFARE", 600]],
	"exit": [["", "PLAIN", 0], ["smoke", "BURNOUT", 200], ["fire", "FIRE TRAIL", 450], ["stars", "STARDUST", 600], ["rainbow", "RAINBOW ROAD", 900]],
}
# Each horn is a list of [pitch in Hz, seconds]; 0 is a gap.
const HORNS := {
	"beep": [[440, 0.11], [0, 0.06], [440, 0.18]],
	"clown": [[330, 0.14], [247, 0.3]],
	"truck": [[165, 0.65]],
	"fanfare": [[392, 0.1], [523, 0.1], [659, 0.1], [784, 0.3]],
}
const BANDS := [Color("e5635b"), Color("f29f4b"), Color("ffd166"), Color("6fbf73"), Color("5aa9e6"), Color("b77bff")]

func setup_style() -> void:
	gold_sheet = recolour(Color("3d2600"), Color("ffd83d"))
	pale_sheet = recolour(Color("15161c"), Color.WHITE)
	horn_player = AudioStreamPlayer.new()
	horn_player.volume_db = -10.0
	add_child(horn_player)
	for id in HORNS:
		horn_sounds[id] = horn_stream(HORNS[id])

# A copy of the car sprites shaded from one colour to another.
func recolour(dark: Color, light: Color) -> ImageTexture:
	var image := SHEET.get_image()
	if image.is_compressed():
		image.decompress()
	image.convert(Image.FORMAT_RGBA8)
	for car in CARS:
		var area := Rect2i(car.rect)
		for x in range(area.position.x, area.end.x):
			for y in range(area.position.y, area.end.y):
				var c := image.get_pixel(x, y)
				if c.a > 0.0:
					var shade := dark.lerp(light, clampf(c.get_luminance() * 1.3, 0.0, 1.0))
					image.set_pixel(x, y, Color(shade, c.a))
	return ImageTexture.create_from_image(image)

func horn_stream(notes: Array) -> AudioStreamWAV:
	var rate := 22050
	var data := PackedByteArray()
	for note in notes:
		var count := int(rate * note[1])
		var start := data.size()
		data.resize(start + count * 2)
		for i in count:
			var t := float(i) / rate
			var wave := 0.0
			if note[0] > 0:
				# Two square waves a third apart sound like a car horn.
				wave = signf(sin(TAU * note[0] * t)) + signf(sin(TAU * note[0] * 1.26 * t))
			var edge := minf(1.0, minf(i, count - i) / 200.0)
			data.encode_s16(start + i * 2, int(wave * edge * 6000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.data = data
	return stream

func honk(id: String) -> void:
	if sfx_on and horn_sounds.has(id):
		horn_player.stream = horn_sounds[id]
		horn_player.play()

func has_style(kind: String, id: String) -> bool:
	return id == "" or owned.has(kind + ":" + id)

func style_total() -> int:
	var count := 0
	for kind in STYLE_KINDS:
		count += STYLE[kind].size() - 1
	return count

# Buy it if it is new and affordable, then put it on.
func pick_style(kind: String, id: String) -> void:
	for item in STYLE[kind]:
		if item[0] != id:
			continue
		if not has_style(kind, id):
			if wallet < item[2]:
				return
			wallet -= item[2]
			owned[kind + ":" + id] = true
			play("served")
		worn[kind] = id
		if kind == "horn":
			honk(id)
		store_save()

# The gold-boxed car, wearing whatever paint is on. Nose points up.
func draw_painted(skin: int, box: Rect2, paint: String) -> void:
	var at := box.position
	var w := box.size.x
	var h := box.size.y
	match paint:
		"gold":
			draw_texture_rect_region(gold_sheet, box, CARS[skin].rect)
			var glint := fmod(clock * 0.7, 1.0)
			draw_star(at + Vector2(w * 0.7, h * glint), 1.5 + 3.0 * sin(glint * PI), true)
		"rainbow":
			draw_texture_rect_region(pale_sheet, box, CARS[skin].rect, Color.from_hsv(fmod(clock * 0.3, 1.0), 0.6, 1.0))
		_:
			draw_car_art(skin, box)
	match paint:
		"stripes":
			for x in [0.32, 0.56]:
				draw_rect(Rect2(at + Vector2(w * x, h * 0.06), Vector2(w * 0.12, h * 0.88)), Color(1, 1, 1, 0.85))
		"checker":
			for i in 4:
				for j in 4:
					var colour := Color.WHITE if (i + j) % 2 == 0 else Color("15161c")
					draw_rect(Rect2(at + Vector2(w * 0.24 + i * w * 0.13, h * 0.38 + j * h * 0.075), Vector2(w * 0.13, h * 0.075)), colour)
		"flames":
			for layer in [[Color("e5482f"), 1.0], [Color("ffd166"), 0.6]]:
				for x in [0.28, 0.5, 0.72]:
					var tip: float = h * (0.12 + (0.5 if x == 0.5 else 0.36) * layer[1])
					draw_colored_polygon(PackedVector2Array([at + Vector2(w * (x - 0.12), h * 0.12), at + Vector2(w * (x + 0.12), h * 0.12), at + Vector2(w * x, tip)]), layer[0])

# The winner leaves something behind as it goes.
func emit_trail() -> void:
	var kind: String = worn.exit
	if kind == "":
		return
	var car: Dictionary = board.cars[0]
	var rect := car_rect(car, car.show + exit_offset())
	var rear := Vector2(minf(rect.position.x + 8.0, 352.0), rect.get_center().y)
	if kind == "rainbow":
		for i in BANDS.size():
			trail.append([rear + Vector2(-14, -18 + i * 6), Vector2.ZERO, BANDS[i], 0.8, 6.0, kind])
		return
	for i in 3:
		var from := rear + Vector2(rng.randf_range(-8, 4), rng.randf_range(-14, 14))
		var push := Vector2(rng.randf_range(-90, -10), rng.randf_range(-40, 40))
		if kind == "smoke":
			trail.append([from, push, Color("d5d9e0"), rng.randf_range(0.5, 0.9), 6.0, kind])
		elif kind == "fire":
			var colour: Color = [Color("e5482f"), Color("f29f4b"), Color("ffd166")][i]
			trail.append([from, push * 0.5, colour, rng.randf_range(0.3, 0.7), 12.0, kind])
		else:
			trail.append([from, push + Vector2(0, -60), GOLD, rng.randf_range(0.7, 1.2), 9.0, kind])

func step_trail(delta: float) -> void:
	for t in trail:
		t[0] += t[1] * delta
		if t[5] == "stars":
			t[1].y += 220.0 * delta
		t[3] -= delta
	trail = trail.filter(func(t): return t[3] > 0.0)

func draw_trail() -> void:
	for t in trail:
		var fade_out := minf(1.0, t[3] * 2.0)
		if t[5] == "stars":
			draw_star(t[0], maxf(2.0, t[4] * fade_out), true)
		elif t[5] == "smoke":
			draw_circle(t[0], t[4] + (1.0 - t[3]) * 8.0, Color(t[2], fade_out * 0.5))
		elif t[5] == "rainbow":
			draw_rect(Rect2(t[0], Vector2(24, t[4])), Color(t[2], fade_out))
		else:
			var size: float = t[4] * fade_out
			draw_rect(Rect2(t[0] - Vector2(size, size) / 2, Vector2(size, size)), t[2])

# A small picture of one item, for the shop rows and the collection.
func draw_item(kind: String, id: String, at: Vector2, lit: bool = true) -> void:
	var dim := Color("2b2f38")
	if kind == "paint":
		var skin := maxi(car_choice, 0)
		var size: Vector2 = CARS[skin].rect.size * 4.2
		var box := Rect2(at - size / 2, size)
		if lit:
			draw_painted(skin, box, id)
		else:
			draw_car_art(skin, box, Color(0.18, 0.18, 0.2))
	elif kind == "horn":
		var colour: Color = dim if not lit else {"": GREY, "beep": GREEN, "clown": RED, "truck": DIM, "fanfare": GOLD}[id]
		draw_circle(at + Vector2(-14, 0), 9.0, colour)
		draw_colored_polygon(PackedVector2Array([at + Vector2(-12, -5), at + Vector2(12, -16), at + Vector2(12, 16), at + Vector2(-12, 5)]), colour)
		if lit and id != "":
			for r in [20.0, 27.0]:
				draw_arc(at, r, -0.5, 0.5, 8, colour, 3.0)
	else:
		var colours: Array = {"": [GREY], "smoke": [Color("d5d9e0")], "fire": [Color("e5482f"), Color("f29f4b"), GOLD], "stars": [GOLD], "rainbow": BANDS}[id]
		if id == "stars":
			for p in [Vector3(-14, 6, 6), Vector3(0, -8, 9), Vector3(14, 8, 7)]:
				draw_star(at + Vector2(p.x, p.y), p.z, lit)
		elif id == "smoke" or id == "fire":
			for i in 5:
				draw_circle(at + Vector2(-18 + i * 8, sin(i * 2.0) * 5.0), 3.0 + i * 1.4, dim if not lit else colours[i % colours.size()])
		else:
			for i in colours.size():
				var tall := 24.0 / colours.size()
				draw_rect(Rect2(at + Vector2(-24, -12 + i * tall), Vector2(48, tall)), dim if not lit else colours[i])

func draw_style() -> void:
	use_block(shift_a)
	words(46, "STYLE SHOP", 18, GOLD)
	words(74, "TIP JAR $%d" % wallet, 14, GREEN)
	words(94, "EARN TIPS IN VALET RUSH", 9, DIM)
	for i in 3:
		button(Rect2(24 + i * 106, 108, 100, 34), ["PAINT", "HORNS", "EXITS"][i], "tab:%d" % i, BLUE if style_tab == i else GREY)
	use_block(shift_b)
	var kind: String = STYLE_KINDS[style_tab]
	for i in STYLE[kind].size():
		var item: Array = STYLE[kind][i]
		var id: String = item[0]
		var y: int = 156 + i * 68
		draw_rect(Rect2(24, y, 312, 62), Color("262a34"))
		draw_item(kind, id, Vector2(58, y + 31))
		words(y + 36, item[1], 10, Color.WHITE, 90, 140, HORIZONTAL_ALIGNMENT_LEFT)
		if kind == "horn" and id != "":
			buttons.append([Rect2(Vector2(24, y) + block, Vector2(200, 62)), "hear:" + id])
		var label := "BUY $%d" % item[2]
		var colour := ORANGE
		if worn[kind] == id:
			label = "ON"
			colour = Color("5b7f45")
		elif has_style(kind, id):
			label = "USE"
			colour = BLUE
		button(Rect2(232, y + 12, 96, 38), label, "style:%s:%s" % [kind, id], colour, has_style(kind, id) or wallet >= item[2])
	if kind == "horn":
		words(512, "TAP A HORN TO HEAR IT", 9, DIM)
	use_block(shift_c)
	button(Rect2(90, 576, 180, 44), "BACK", "shop")

# Everything bought so far, hung up in your own garage.
func draw_collection() -> void:
	words(46, "MY GARAGE", 18, GOLD)
	words(72, "%d/%d COLLECTED" % [owned.size(), style_total()], 10, GREEN if owned.size() == style_total() else DIM)
	draw_rect(Rect2(12, 86, 336, 270), Color("2a2f3a"))
	use_block(shift_b)
	draw_rect(Rect2(12, 356, 336, 208), Color("3a3f4a"))
	use_block(Vector2.ZERO)
	var titles := {"horn": [104, "HORNS"], "exit": [190, "EXITS"], "paint": [276, "PAINT JOBS"]}
	for kind in titles:
		words(titles[kind][0], titles[kind][1], 9, DIM, 24, 312, HORIZONTAL_ALIGNMENT_LEFT)
		var count: int = STYLE[kind].size() - 1
		var wide := 324.0 / count
		for i in count:
			var item: Array = STYLE[kind][i + 1]
			var id: String = item[0]
			var has := has_style(kind, id)
			var slot := Rect2(18 + i * wide, titles[kind][0] + 8, wide - 4, 62)
			draw_rect(slot, Color(0, 0, 0, 0.3))
			if worn[kind] == id:
				draw_rect(slot, GOLD, false, 2.0)
			draw_item(kind, id, slot.get_center() - Vector2(0, 0 if has else 8), has)
			if not has:
				words(slot.end.y - 6, "$%d" % item[2], 8, DIM, slot.position.x, slot.size.x)
			var action := "style:%s:%s" % [kind, id]
			# Tapping the one that is on takes it off again.
			if worn[kind] == id:
				action = "style:%s:" % kind
			buttons.append([Rect2(slot.position + block, slot.size), action if has else "tab:%d" % STYLE_KINDS.find(kind)])
	# Your car, parked in the middle of it all.
	use_block(shift_b)
	words(386, "YOUR CAR", 9, DIM)
	for x in [118.0, 236.0]:
		draw_rect(Rect2(x, 398, 6, 150), GOLD)
	var skin := maxi(car_choice, 0)
	var size: Vector2 = CARS[skin].rect.size * 11
	draw_painted(skin, Rect2(Vector2(180, 472) - size / 2, size), worn.paint)
	button(Rect2(24, 576, 150, 44), "BACK", "garage")
	button(Rect2(186, 576, 150, 44), "SHOP", "style", ORANGE)

# --- Input -------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			press(make_input_local(event).position)
		else:
			release()
	elif event is InputEventMouseMotion and drag >= 0:
		drag_to(make_input_local(event).position)
	elif event is InputEventKey and event.pressed and not event.echo:
		key(event.keycode)

# Scales and centres the game in whatever window or screen it is on.
func fit_window() -> void:
	var view := get_viewport_rect().size
	wide = view.x >= view.y * 1.2 and WIDE.has(screen)
	var area := Rect2(0, 0, 360, 640)
	shift_a = Vector2.ZERO
	shift_b = Vector2.ZERO
	shift_c = Vector2.ZERO
	if wide:
		area = WIDE[screen][0]
		shift_a = WIDE[screen][1]
		shift_b = WIDE[screen][2]
		shift_c = WIDE[screen][3]
	var zoom := minf(view.x / area.size.x, view.y / area.size.y)
	scale = Vector2(zoom, zoom)
	position = (view - area.size * zoom) / 2.0 - area.position * zoom

# The whole window, in the game's own units.
func screen_rect() -> Rect2:
	return Rect2(-position / scale.x, get_viewport_rect().size / scale.x)

# A button moved along with its block.
func moved(x: float, y: float, w: float, h: float, by: Vector2) -> Rect2:
	return Rect2(Vector2(x, y) + by, Vector2(w, h))

# Where the back button on a puzzle leads.
func leave_action() -> String:
	if mode == "classic":
		return "levels"
	return "editor" if mode == "custom" and custom_from == "editor" else "menu"

func key(code: int) -> void:
	if screen == "play" and exit_time >= 0.0:
		return
	if screen == "play" and mode == "valet" and intro and code != KEY_ESCAPE:
		intro = false
		return
	if locked_for > 0.0:
		return
	if code == KEY_ESCAPE:
		match screen:
			"play": do_action("pause" if mode == "valet" else leave_action())
			"pause": do_action("resume")
			"replay": do_action("back")
			"levels", "howto", "won", "over", "garage", "stats", "pick", "shop", "editor", "code", "style", "collection": do_action("menu")
		return
	if code == KEY_P and mode == "valet" and screen in ["play", "pause"]:
		do_action("pause" if screen == "play" else "resume")
		return
	if screen == "won" and code in [KEY_ENTER, KEY_SPACE] and mode == "classic":
		do_action("next")
		return
	if screen == "won" and code in [KEY_ENTER, KEY_SPACE] and mode == "practice":
		do_action("another")
		return
	if screen != "play" or exit_time >= 0.0:
		return
	match code:
		KEY_Z, KEY_BACKSPACE:
			if mode != "valet":
				undo()
		KEY_R:
			if mode != "valet":
				restart()
		KEY_H:
			ask_hint()
		KEY_T:
			toggle_tow()
		KEY_TAB:
			selected = (selected + 1) % board.cars.size()
			nudge(selected)
		KEY_LEFT, KEY_A, KEY_UP, KEY_W, KEY_RIGHT, KEY_D, KEY_DOWN, KEY_S:
			arrow(code)

func arrow(code: int) -> void:
	if drag >= 0:
		return
	if ready_time > 0.0 and mode == "valet":
		return
	var car: Dictionary = board.cars[selected]
	var sideways := code in [KEY_LEFT, KEY_A, KEY_RIGHT, KEY_D]
	if sideways != car.flat:
		return
	var step := -1 if code in [KEY_LEFT, KEY_A, KEY_UP, KEY_W] else 1
	if selected == 0 and step == 1 and board.can_exit() and board.slide_range(0).y == 0:
		drive_out()
	else:
		slide(selected, step)

func car_rect(car: Dictionary, p: float) -> Rect2:
	var at := Vector2(p, car.lane) if car.flat else Vector2(car.lane, p)
	var size := Vector2(car.len, 1) if car.flat else Vector2(1, car.len)
	return Rect2(ORIGIN + at * CELL, size * CELL)

func press(point: Vector2) -> void:
	if screen == "play" and exit_time >= 0.0:
		return
	if screen == "play" and mode == "valet" and intro:
		intro = false
		buttons.clear()
		return
	if locked_for > 0.0:
		return
	for b in buttons:
		if b[0].has_point(point):
			do_action(b[1])
			return
	if screen == "editor":
		var cell := Vector2i(((point - ORIGIN) / CELL).floor())
		if Rect2i(0, 0, Board.SIZE, Board.SIZE).has_point(cell):
			edit_cell(cell)
		return
	if screen != "play" or exit_time >= 0.0 or (mode == "valet" and ready_time > 0.0):
		return
	for i in board.cars.size():
		var car: Dictionary = board.cars[i]
		if car_rect(car, car.show).has_point(point):
			if towing:
				tow(i)
				return
			drag = i
			selected = i
			bumped = false
			nudged = false
			drag_start = point
			drag_from = car.show
			drag_cells = car.show - car.pos

func drag_to(point: Vector2) -> void:
	var car: Dictionary = board.cars[drag]
	var delta := (point - drag_start) / CELL
	var r: Vector2i = board.slide_range(drag)
	var high := float(r.y)
	if drag == 0 and board.can_exit():
		high += car.len
	var wanted: float = drag_from + (delta.x if car.flat else delta.y) - car.pos
	drag_cells = clampf(wanted, r.x, high)
	var across: float = absf(delta.y if car.flat else delta.x)
	if not nudged and across > 0.6 and absf(drag_cells) < 0.2:
		nudge(drag)
	if not bumped and absf(wanted - drag_cells) > 0.35:
		bumped = true
		play("thud")
		shake = maxf(shake, 0.07)
		if board.stuck_reason(drag) != "":
			show_banner(board.stuck_reason(drag))
		Input.vibrate_handheld(20)
	car.show = car.pos + drag_cells
	car.vel = 0.0

func nudge(index: int) -> void:
	nudged = true
	wiggle = index
	wiggle_time = 0.5
	play("slide")
	if board.stuck_reason(index) != "":
		show_banner(board.stuck_reason(index))

func release() -> void:
	if drag < 0:
		return
	var index := drag
	drag = -1
	if screen != "play":
		return
	var r: Vector2i = board.slide_range(index)
	# Reaching the wall is enough, and so is tapping a car with a clear road.
	var tapped := absf(drag_cells - (drag_from - board.cars[index].pos)) < 0.1
	if index == 0 and board.can_exit() and (tapped or (drag_cells >= r.y - 0.3 and drag_cells > 0.25) or drag_cells > r.y + 0.3):
		drive_out()
		return
	if tapped and not nudged:
		nudge(index)
	var amount := clampi(roundi(drag_cells), r.x, r.y)
	slide(index, amount)

# --- Drawing -----------------------------------------------------------------

func words(y: float, text: String, size: int = 10, color: Color = Color.WHITE, x: float = 0.0, width: float = 360.0, align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	draw_string(FONT, Vector2(x, y), text, align, width, maxi(size, 10), color)

# Draws what follows moved over by this much, buttons included.
func use_block(by: Vector2) -> void:
	block = by
	draw_set_transform(by)

func button(rect: Rect2, label: String, action: String, color: Color = GREY, enabled: bool = true) -> void:
	var fill := color if enabled else Color("2b2f38")
	if enabled and rect.has_point(get_local_mouse_position() - block):
		fill = fill.lightened(0.12)
	draw_rect(Rect2(rect.position + Vector2(0, 3), rect.size), Color(0, 0, 0, 0.35))
	draw_rect(rect, fill)
	draw_rect(rect, Color(1, 1, 1, 0.15), false, 2.0)
	words(rect.position.y + rect.size.y / 2 + 5, label, 10, Color.WHITE if enabled else Color("5c6370"), rect.position.x, rect.size.x)
	if enabled:
		buttons.append([Rect2(rect.position + block, rect.size), action])

func draw_star(at: Vector2, radius: float, lit: bool) -> void:
	var points := PackedVector2Array()
	for i in 10:
		var r := radius if i % 2 == 0 else radius * 0.45
		points.append(at + Vector2.from_angle(-PI / 2 + i * PI / 5) * r)
	draw_colored_polygon(points, GOLD if lit else Color("262a32"))

func draw_car_art(skin: int, rect: Rect2, tint: Color = Color.WHITE) -> void:
	draw_texture_rect_region(SHEET, rect, CARS[skin].rect, tint)

func draw_vehicle(car: Dictionary, rect: Rect2, customer: bool) -> void:
	var length: float = (rect.size.x if car.flat else rect.size.y) - 8.0
	var angle: float = PI / 2 if car.flat else 0.0
	var grow: Vector2 = Vector2.ONE * (0.6 + 0.4 * car.born)
	# A soft shadow first, then the vehicle.
	draw_set_transform(rect.get_center() + Vector2(3, 4), angle, grow)
	draw_rect(Rect2(-18, -length / 2 + 3, 36, length - 6), Color(0, 0, 0, 0.3))
	draw_set_transform(rect.get_center(), angle, grow)
	if customer and boss() >= 0:
		draw_story_car(length, STORIES[boss()])
	elif car.len == 3:
		# The Random Race truck, which is drawn in code.
		var s := Vector2(4.4, length / 22.0)
		var part := func(x, y, w, h, color): draw_rect(Rect2(Vector2(x, y) * s, Vector2(w, h) * s), color)
		part.call(-5, -5, 10, 16, Color(0.82, 0.84, 0.86))
		part.call(-5, -5, 10, 1, Color(0.6, 0.62, 0.66))
		part.call(-5, 3, 10, 1, Color(0.6, 0.62, 0.66))
		part.call(-5, 10, 10, 1, Color(0.5, 0.52, 0.56))
		part.call(-4, -11, 8, 6, CABS[car.cab % CABS.size()])
		part.call(-3, -10, 6, 2, Color(0.6, 0.85, 0.95))
	else:
		var width := 44.0 if CARS[car.skin].rect.size.x > 6 else 38.0
		var box := Rect2(-width / 2, -length / 2, width, length)
		if customer:
			draw_painted(car.skin, box, worn.paint)
		else:
			draw_car_art(car.skin, box)
	draw_set_transform(Vector2.ZERO)
	if customer:
		var pulse := 0.75 + 0.25 * sin(clock * 5.0)
		draw_rect(rect.grow(-2), Color(GOLD, pulse), false, 3.0)

# The winning car rocks back, then rockets right off the screen.
func exit_offset() -> float:
	var t := clampf(exit_time / EXIT_TIME, 0.0, 1.0)
	if t < 0.22:
		return -0.22 * sin(t / 0.22 * PI)
	return pow((t - 0.22) / 0.78, 2.2) * 11.0

func draw_speed_lines(rect: Rect2) -> void:
	var t := exit_time / EXIT_TIME
	if t < 0.25:
		return
	for i in 4:
		var y := rect.position.y + 8.0 + i * 12.0
		var tail := 30.0 + t * 90.0 + (i % 2) * 24.0
		draw_line(Vector2(rect.position.x - tail, y), Vector2(rect.position.x - 4, y), Color(GOLD if i % 2 == 0 else Color.WHITE, 0.7), 3.0)

func key_point() -> Vector2:
	return ORIGIN + (Vector2(board.key % Board.SIZE, int(board.key / float(Board.SIZE))) + Vector2(0.5, 0.5)) * CELL

func draw_key(at: Vector2, color: Color = GOLD) -> void:
	draw_arc(at + Vector2(-9, 0), 8.0, 0, TAU, 20, color, 5.0)
	draw_line(at + Vector2(-2, 0), at + Vector2(18, 0), color, 5.0)
	draw_line(at + Vector2(10, 0), at + Vector2(10, 9), color, 4.0)
	draw_line(at + Vector2(16, 0), at + Vector2(16, 9), color, 4.0)

func draw_padlock(at: Vector2) -> void:
	draw_circle(at, 13.0, Color(0, 0, 0, 0.75))
	draw_arc(at + Vector2(0, -3), 5.0, PI, TAU, 10, GOLD, 3.0)
	draw_rect(Rect2(at + Vector2(-7, -3), Vector2(14, 11)), GOLD)

# Painted arrows along a lane that only lets cars go one way.
func draw_oneway(lanes: Array) -> void:
	for l in lanes:
		var way := (Vector2.RIGHT if l[0] == 1 else Vector2.DOWN) * float(l[2])
		var side := way.orthogonal()
		var strip := Rect2(0, l[1] * CELL, SIDE, CELL) if l[0] == 1 else Rect2(l[1] * CELL, 0, CELL, SIDE)
		draw_rect(Rect2(ORIGIN + strip.position, strip.size), Color("7fd1ff", 0.12))
		for i in Board.SIZE:
			var cell := Vector2(i, l[1]) if l[0] == 1 else Vector2(l[1], i)
			var mid := ORIGIN + (cell + Vector2(0.5, 0.5)) * CELL
			draw_polyline(PackedVector2Array([mid - way * 5 + side * 10, mid + way * 6, mid - way * 5 - side * 10]), Color("7fd1ff", 0.75), 3.0)

# Padlocks and one-move badges, drawn over the parked vehicle.
func draw_badge(kind: int, rect: Rect2, locked: bool, spent: bool) -> void:
	if kind == Board.LOCKED:
		if locked:
			draw_rect(rect.grow(-4), Color(0, 0, 0, 0.35))
			draw_padlock(rect.get_center())
	elif kind == Board.ONCE:
		var at := rect.get_center()
		if spent:
			# A wheel clamp: this one is staying put.
			draw_rect(rect.grow(-4), Color(0, 0, 0, 0.45))
			draw_line(at + Vector2(-9, -9), at + Vector2(9, 9), RED, 5.0)
			draw_line(at + Vector2(9, -9), at + Vector2(-9, 9), RED, 5.0)
		else:
			draw_circle(at, 12.0, Color(0, 0, 0, 0.75))
			words(at.y + 6, "1", 12, Color.WHITE, at.x - 9, 20)

func draw_lot() -> void:
	draw_rect(Rect2(ORIGIN, Vector2(SIDE, SIDE)).grow(8), look()[3])
	draw_rect(Rect2(ORIGIN, Vector2(SIDE, SIDE)), look()[2])
	for i in specks.size():
		draw_rect(Rect2(specks[i], Vector2(2, 2)), Color(1, 1, 1, 0.05) if i % 2 == 0 else Color(0, 0, 0, 0.18))
	for i in range(1, 6):
		draw_line(ORIGIN + Vector2(i * CELL, 0), ORIGIN + Vector2(i * CELL, SIDE), Color(1, 1, 1, 0.07), 2.0)
		draw_line(ORIGIN + Vector2(0, i * CELL), ORIGIN + Vector2(SIDE, i * CELL), Color(1, 1, 1, 0.07), 2.0)
	for x in 7:
		for y in 7:
			var at := ORIGIN + Vector2(x, y) * CELL
			draw_rect(Rect2(at - Vector2(2, 2), Vector2(4, 4)), Color(1, 1, 1, 0.14))
	# The one exit, with arrows pointing the way out.
	var gap := ORIGIN + Vector2(SIDE, Board.EXIT_ROW * CELL)
	draw_rect(Rect2(gap, Vector2(12, CELL)), look()[2])
	draw_rect(Rect2(gap + Vector2(8, 0), Vector2(4, CELL)), GREEN)
	draw_oneway(board.oneway)
	draw_route()
	if not board.has_key:
		draw_key(key_point() + Vector2(0, 2.0 * sin(clock * 5.0)))
	var bob := 2.0 * sin(clock * 4.0)
	draw_colored_polygon(PackedVector2Array([gap + Vector2(14 + bob, 18), gap + Vector2(22 + bob, 26), gap + Vector2(14 + bob, 34)]), GREEN)
	var sign_at := ORIGIN + Vector2(SIDE + 9, (Board.EXIT_ROW + 1) * CELL + 14)
	for i in 4:
		words(sign_at.y + i * 12, "EXIT"[i], 10, GREEN, sign_at.x, 12)
	for p in puffs:
		draw_circle(p[0], 3.0 + (0.45 - p[1]) * 14.0, Color(0.8, 0.82, 0.86, p[1] * 0.8))
	for i in board.cars.size():
		var car: Dictionary = board.cars[i]
		var p: float = car.show
		if i == 0 and exit_time >= 0.0:
			p += exit_offset()
			draw_speed_lines(car_rect(car, p))
		if i == wiggle and wiggle_time > 0.0:
			p += sin(clock * 40.0) * 0.08
		draw_vehicle(car, car_rect(car, p), i == 0)
		draw_badge(car.kind, car_rect(car, p), not board.has_key, car.used and board.active != i)
		if i == 0 and mode == "valet" and vip:
			var crown := car_rect(car, p)
			draw_rect(crown.grow(2), PURPLE, false, 2.0)
			draw_star(crown.get_center(), 13, true)
		if i == wiggle and wiggle_time > 0.0:
			draw_arrows(car)
	if towing:
		for i in range(1, board.cars.size()):
			var pick := car_rect(board.cars[i], board.cars[i].show)
			draw_rect(pick.grow(1), Color(GOLD, 0.5 + 0.5 * absf(sin(clock * 6.0))), false, 2.0)
	draw_towed()
	draw_floor_fx()
	if not hint.is_empty():
		draw_hint()
	draw_lesson()

# One look per garage floor: sky top, sky bottom, asphalt, kerb, accent, effect.
const FLOOR_LOOKS := [
	[Color("232936"), Color("1e2129"), Color("32363f"), Color("5b6270"), Color("ffd166"), "road"],
	[Color("33291f"), Color("211d1a"), Color("403a33"), Color("8a7a64"), Color("e0b27a"), "pillars"],
	[Color("2b2a20"), Color("1c1d18"), Color("39382f"), Color("c9a227"), Color("ffcc33"), "hazard"],
	[Color("101a3a"), Color("232042"), Color("2a3048"), Color("5865a0"), Color("8fb4ff"), "city"],
	[Color("3a1418"), Color("1d1216"), Color("36282c"), Color("a5484a"), Color("ff7a6b"), "speed"],
	[Color("23547a"), Color("1d2b40"), Color("34434f"), Color("8fb8d6"), Color("bfe4ff"), "clouds"],
	[Color("2c1747"), Color("191028"), Color("352a45"), Color("c9a227"), Color("e6c6ff"), "sparkle"],
	[Color("6e2f55"), Color("2a1a33"), Color("3d3038"), Color("e08a55"), Color("ffb073"), "sunset"],
	[Color("0d0e10"), Color("08090a"), Color("2a2b2c"), Color("4a4d50"), Color("9fb59a"), "dark"],
	[Color("07202a"), Color("140c28"), Color("16232c"), Color("19e0d0"), Color("5ffff0"), "neon"],
	[Color("1a222b"), Color("12161b"), Color("2b3138"), Color("6d5f57"), Color("9ec3dd"), "rain"],
]
const PLAIN_LOOK := [Color("1e2129"), Color("1e2129"), Color("32363f"), Color("5b6270"), Color("ffd166"), ""]

# Only the floor-by-floor levels are themed; every other mode keeps the plain lot.
func theme_floor() -> int:
	if mode == "classic" and screen in ["play", "won", "replay"]:
		return mini(floor_of(level), FLOOR_LOOKS.size() - 1)
	return -1

func look() -> Array:
	var n := theme_floor()
	return FLOOR_LOOKS[n] if n >= 0 else PLAIN_LOOK

# A number from 0 to 1 that stays the same for each i, for scattering scenery.
func scatter(i: int, salt: int) -> float:
	return fposmod(sin(i * 12.9898 + salt * 78.233) * 43758.5453, 1.0)

func draw_backdrop() -> void:
	var n := theme_floor()
	if n < 0:
		return
	var l := look()
	var accent: Color = l[4]
	var all := screen_rect()
	draw_polygon(PackedVector2Array([all.position, Vector2(all.end.x, all.position.y), all.end, Vector2(all.position.x, all.end.y)]), PackedColorArray([l[0], l[0], l[1], l[1]]))
	if wide:
		return    # the edge scenery is drawn for the tall layout
	match l[5]:
		"road":
			for i in 10:
				draw_rect(Rect2(fposmod(i * 40.0 - clock * 30.0, 400.0) - 40.0, 629, 22, 4), Color(accent, 0.5))
		"pillars":
			for x in [0.0, 348.0]:
				draw_rect(Rect2(x, 0, 12, 640), Color("6b5f4e"))
				for y in range(150, 460, 40):
					draw_rect(Rect2(x, y, 12, 14), Color(accent, 0.55))
		"hazard":
			for y in [0.0, 631.0]:
				for i in 20:
					var x := i * 20.0
					draw_colored_polygon(PackedVector2Array([Vector2(x, y), Vector2(x + 10, y), Vector2(x + 2, y + 9), Vector2(x - 8, y + 9)]), accent)
		"city":
			for i in 46:
				var lit := 0.25 + 0.2 * sin(clock * (0.5 + scatter(i, 3)) + i)
				# Keep the windows to the edges and the foot of the screen.
				var at := Vector2(scatter(i, 1) * 354.0, 468.0 + scatter(i, 2) * 164.0)
				if i % 2 == 0:
					at = Vector2(3.0 if i % 4 == 0 else 352.0, scatter(i, 2) * 634.0)
				draw_rect(Rect2(at, Vector2(5, 7)), Color("ffe9a0", lit))
		"speed":
			for i in 22:
				var x := fposmod(scatter(i, 1) * 460.0 + clock * (90.0 + 160.0 * scatter(i, 3)), 460.0) - 60.0
				draw_line(Vector2(x, scatter(i, 2) * 640.0), Vector2(x + 36, scatter(i, 2) * 640.0), Color(accent, 0.2), 2.0)
		"clouds":
			for i in 7:
				var at := Vector2(fposmod(scatter(i, 1) * 480.0 + clock * (5.0 + 6.0 * scatter(i, 3)), 480.0) - 60.0, scatter(i, 2) * 620.0)
				for k in 3:
					draw_circle(at + Vector2(k * 18.0, -7.0 if k == 1 else 0.0), 15.0, Color(1, 1, 1, 0.07))
		"sparkle":
			for i in 40:
				var at := Vector2(scatter(i, 1) * 360.0, scatter(i, 2) * 640.0)
				var size := 4.0 * maxf(0.0, sin(clock * (1.0 + scatter(i, 3)) + i * 2.0))
				draw_line(at - Vector2(size, 0), at + Vector2(size, 0), Color("ffe08a", 0.7), 1.5)
				draw_line(at - Vector2(0, size), at + Vector2(0, size), Color("ffe08a", 0.7), 1.5)
		"sunset":
			draw_circle(Vector2(316, 92), 38.0, Color("ff9a52", 0.55))
			for i in 4:
				draw_rect(Rect2(274, 94 + i * 9, 84, 2 + i), Color(l[0], 0.9))
		"dark":
			# A tired strip light that flickers now and then.
			var glow := 0.3 if fmod(clock, 3.7) > 0.12 else 0.08
			draw_rect(Rect2(110, 1, 140, 4), Color(accent, glow * 2.0))
			draw_colored_polygon(PackedVector2Array([Vector2(110, 5), Vector2(250, 5), Vector2(330, 140), Vector2(30, 140)]), Color(accent, glow * 0.25))
		"neon":
			var pulse := 0.6 + 0.4 * sin(clock * 3.0)
			for x in [3.0, 357.0]:
				draw_line(Vector2(x, 10), Vector2(x, 630), Color("ff3fb4", pulse), 3.0)
		"rain":
			for i in 70:
				var at := Vector2(scatter(i, 1) * 380.0, fposmod(scatter(i, 2) * 660.0 + clock * (260.0 + 120.0 * scatter(i, 3)), 660.0) - 10.0)
				draw_line(at, at + Vector2(-3, 11), Color(accent, 0.28), 1.0)
	words(18, "F%d %s%s" % [n + 1, FLOOR_NAMES[n], " - BOSS" if boss() >= 0 else ""], 10, accent)

# Effects that sit on the lot itself, over the parked cars.
func draw_floor_fx() -> void:
	var fx: String = look()[5]
	if fx == "neon":
		var pulse := 0.55 + 0.45 * sin(clock * 3.0)
		draw_rect(Rect2(ORIGIN, Vector2(SIDE, SIDE)).grow(8), Color("5ffff0", pulse), false, 2.0)
		draw_rect(Rect2(ORIGIN, Vector2(SIDE, SIDE)).grow(12), Color("ff3fb4", 1.0 - pulse * 0.5), false, 2.0)
	elif fx == "dark":
		# The vault is dim; light follows the gold car and your finger.
		var lamps := [car_rect(board.cars[0], board.cars[0].show).get_center(), get_local_mouse_position()]
		for x in 24:
			for y in 24:
				var at := ORIGIN + Vector2(x, y) * 13.0
				var near := minf(lamps[0].distance_to(at + Vector2(6, 6)), lamps[1].distance_to(at + Vector2(6, 6)))
				var shade := clampf((near - 55.0) / 100.0, 0.0, 1.0) * 0.55
				if shade > 0.0:
					draw_rect(Rect2(at, Vector2(13, 13)), Color(0, 0, 0, shade))

# The story car at the top of each floor: name, story, body colour, trim colour.
const STORIES := [
	["THE LIMO", "LATE FOR THE GALA!", Color("22232b"), Color("c9ccd6")],
	["THE WEDDING CAR", "THE BRIDE IS WAITING!", Color("f2f0ea"), Color("ff8fb1")],
	["THE SCOOP VAN", "THE ICE CREAM IS MELTING!", Color("ffb3c7"), Color("8fe3d0")],
	["THE PROM LIMO", "THE DANCE STARTS AT EIGHT!", Color("6a3fa0"), Color("ffd166")],
	["THE TOUR BUS", "THE BAND IS ON AT NINE!", Color("c23b3b"), Color("f2f0ea")],
	["THE PARADE FLOAT", "THE PARADE HAS STARTED!", Color("2aa79b"), Color("ffd166")],
	["THE MAYOR", "A SPEECH IN FIVE MINUTES!", Color("1f2f5c"), Color("e5635b")],
	["THE MOVIE STAR", "THE PREMIERE CAN'T WAIT!", Color("d8a825"), Color("fff3c4")],
	["THE BANK VAN", "THE VAULT SHUTS SOON!", Color("3f7a4a"), Color("c9ccd6")],
	["THE PIZZA VAN", "FORTY PIES GOING COLD!", Color("e0782f"), Color("fff3c4")],
	["THE CHAMPIONS", "THE TROPHY IS ON BOARD!", Color("aab4c4"), Color("ffd166")],
]

# Which story is on screen, or -1 when this is not a boss jam.
func boss() -> int:
	if mode == "classic" and screen in ["play", "won", "replay"] and level % PER_FLOOR == PER_FLOOR - 1:
		return mini(floor_of(level), STORIES.size() - 1)
	return -1

# Three spaces long, nose at the top, drawn in code like the truck.
func draw_story_car(length: float, story: Array) -> void:
	var s := Vector2(4.4, length / 22.0)
	var part := func(x, y, w, h, color): draw_rect(Rect2(Vector2(x, y) * s, Vector2(w, h) * s), color)
	var body: Color = story[2]
	var trim: Color = story[3]
	var glass := Color("9ad9f2")
	for y in [-9.0, 5.0]:
		part.call(-5.6, y, 1.2, 4, Color("101014"))
		part.call(4.4, y, 1.2, 4, Color("101014"))
	part.call(-4, -11, 8, 22, body)
	part.call(-5, -10, 10, 20, body)
	part.call(-3.5, -6.5, 7, 2.5, glass)
	part.call(-3.5, 8, 7, 1.2, glass)
	for i in 3:
		part.call(-4.4, -2.5 + i * 3.2, 1.4, 2.2, glass)
		part.call(3.0, -2.5 + i * 3.2, 1.4, 2.2, glass)
	part.call(-0.7, -11, 1.4, 4, trim)
	part.call(-2, -2.5, 4, 8.8, trim)
	part.call(-1, -1.5, 2, 6.8, body)
	part.call(-4, -11, 2, 0.8, Color("fff2b0"))
	part.call(2, -11, 2, 0.8, Color("fff2b0"))
	part.call(-4, 10.2, 2, 0.8, Color("e5635b"))
	part.call(2, 10.2, 2, 0.8, Color("e5635b"))

# The open road ahead of the gold car lights up, brighter once it can leave.
func draw_route() -> void:
	var car: Dictionary = board.cars[0]
	var front: int = car.pos + car.len
	var open: int = board.slide_range(0).y
	var clear := front + open == Board.SIZE
	for i in open:
		var glow := 0.32 + 0.12 * sin(clock * 5.0 - i * 1.2)
		if clear:
			glow += 0.18
		var at := ORIGIN + Vector2(front + i, Board.EXIT_ROW) * CELL
		draw_rect(Rect2(at, Vector2(CELL, CELL)).grow(-3), Color(GOLD, glow))

const LESSONS := {
	"key": ["DRIVE ANY CAR OVER THE KEY", "TO UNLOCK THE PADLOCK"],
	"oneway": ["ARROW LANES ARE ONE WAY", "NO BACKING UP IN THERE"],
	"once": ["A CAR MARKED 1", "ONLY MOVES ONCE"],
}

# The special piece to explain right now, or "" once the player knows it.
func lesson() -> String:
	if screen != "play" or mode == "valet" or not history.is_empty() or exit_time >= 0.0:
		return ""
	if board.key >= 0 and not board.has_key and not taught.has("key"):
		return "key"
	if not board.oneway.is_empty() and not taught.has("oneway"):
		return "oneway"
	if board.cars.any(func(c): return c.kind == Board.ONCE) and not taught.has("once"):
		return "once"
	return ""

# Where the finger starts and ends. It only drags cars that can slide straight
# back, so copying it never spoils the puzzle.
func lesson_path(what: String) -> Array:
	if what == "key":
		var best := [key_point(), key_point()]
		var short := Board.SIZE
		for i in board.cars.size():
			var car: Dictionary = board.cars[i]
			if car.kind != Board.PLAIN or board.lane_dir(car) != 0:
				continue
			var r: Vector2i = board.slide_range(i)
			for amount in range(r.x, r.y + 1):
				if amount == 0 or absi(amount) >= short:
					continue
				for p in range(mini(car.pos, car.pos + amount), maxi(car.pos, car.pos + amount) + car.len):
					var cell: Vector2i = Board._cell(car, p)
					if cell.y * Board.SIZE + cell.x == board.key:
						short = absi(amount)
						best = [car_rect(car, car.pos).get_center(), car_rect(car, car.pos + amount).get_center()]
		return best
	if what == "oneway":
		var l: Array = board.oneway[0]
		var from := 0.5 if l[2] > 0 else Board.SIZE - 0.5
		var to: float = Board.SIZE - from
		if l[0] == 1:
			return [ORIGIN + Vector2(from, l[1] + 0.5) * CELL, ORIGIN + Vector2(to, l[1] + 0.5) * CELL]
		return [ORIGIN + Vector2(l[1] + 0.5, from) * CELL, ORIGIN + Vector2(l[1] + 0.5, to) * CELL]
	for car in board.cars:
		if car.kind == Board.ONCE:
			var at := car_rect(car, car.pos).get_center()
			return [at, at]
	return [key_point(), key_point()]

func draw_lesson() -> void:
	var what := lesson()
	if what == "" or drag >= 0 or not hint.is_empty():
		return
	var path := lesson_path(what)
	var t := fmod(clock, 2.0) / 2.0
	var at: Vector2 = path[0].lerp(path[1], smoothstep(0.2, 0.75, t))
	if path[0] == path[1]:
		draw_arc(at, 14.0 + 12.0 * t, 0, TAU, 32, Color(1, 1, 1, 1.0 - t), 3.0)
		at.y += 8.0 * absf(sin(t * TAU))
	else:
		draw_line(path[0], at, Color(1, 1, 1, 0.55), 5.0)
	draw_finger(at)
	words(494 + shift_b.y, LESSONS[what][0], 12, GOLD, shift_b.x)
	words(514 + shift_b.y, LESSONS[what][1], 12, GOLD, shift_b.x)

# A pointing hand, drawn twice so the white has a dark edge.
func draw_finger(tip: Vector2) -> void:
	var knuckle := tip + Vector2(8, 18)
	var palm := tip + Vector2(13, 29)
	for layer in [[BG, 3.0], [Color.WHITE, 0.0]]:
		var grow: float = layer[1]
		draw_circle(tip, 6.0 + grow, layer[0])
		draw_line(tip, knuckle, layer[0], 12.0 + grow * 2.0)
		draw_circle(knuckle, 6.0 + grow, layer[0])
		draw_circle(palm, 12.0 + grow, layer[0])

# Two small arrows at the ends of a car: the only ways it can go.
func draw_arrows(car: Dictionary) -> void:
	var rect := car_rect(car, car.pos)
	var way := Vector2.RIGHT if car.flat else Vector2.DOWN
	var reach: float = (rect.size.x if car.flat else rect.size.y) / 2.0
	for dir in [-1.0, 1.0]:
		var out: Vector2 = way * dir
		var tip: Vector2 = rect.get_center() + out * (reach + 10.0)
		var base: Vector2 = tip - out * 12.0
		draw_colored_polygon(PackedVector2Array([tip, base + out.orthogonal() * 9, base - out.orthogonal() * 9]), Color.WHITE)

func draw_hint() -> void:
	var car: Dictionary = board.cars[hint[0]]
	var amount: int = hint[1]
	var blink := 0.55 + 0.45 * sin(clock * 8.0)
	if hint.size() > 2 and hint[2]:
		draw_arc(key_point(), 22.0, 0, TAU, 24, Color(GREEN, blink), 4.0)
		if amount == 0:
			draw_rect(car_rect(car, car.pos).grow(-3), Color(GREEN, blink), false, 3.0)
			draw_line(car_rect(car, car.pos).get_center(), key_point(), Color(GREEN, blink), 4.0)
			return
	var from := car_rect(car, car.pos)
	var to := car_rect(car, car.pos + (amount if amount != 0 else car.len))
	draw_rect(from.grow(-3), Color(GREEN, blink), false, 3.0)
	if amount != 0:
		draw_rect(to.grow(-5), Color(GREEN, 0.25))
	var a := from.get_center()
	var b := to.get_center()
	var way := (b - a).normalized()
	draw_line(a, b, Color(GREEN, blink), 4.0)
	draw_colored_polygon(PackedVector2Array([b + way * 12, b + way.orthogonal() * 9, b - way.orthogonal() * 9]), Color(GREEN, blink))

func draw_menu() -> void:
	words(100 + shift_a.y, "UNJAM", 40, Color(0, 0, 0, 0.5), 4 + shift_a.x)
	words(96 + shift_a.y, "UNJAM", 40, GOLD, shift_a.x)
	words(128 + shift_a.y, "VALET PARKING PUZZLE", 10, DIM, shift_a.x)
	# A little parade of the eight cars.
	for i in CARS.size():
		var region: Rect2 = CARS[i].rect
		var x := fposmod(i * 52.0 + clock * 30.0, 416.0) - 40.0
		draw_set_transform(Vector2(x, 175) + shift_a, PI / 2)
		draw_car_art(i, Rect2(-region.size * 2, region.size * 4))
		draw_set_transform(Vector2.ZERO)
	if stars[0] == 0:
		button(moved(70, 214, 220, 46, shift_b), "PLAY", "level:0", BLUE)
	else:
		button(moved(70, 214, 220, 46, shift_b), "LEVELS  %d/%d" % [total_stars(), stars.size() * 3], "levels", BLUE)
	button(moved(70, 270, 106, 46, shift_b), "DAILY DONE" if daily_day == today() else "DAILY", "daily", Color("5b7f45"))
	button(moved(184, 270, 106, 46, shift_b), "PRACTICE", "pick", Color("5b7f45"))
	button(moved(70, 326, 220, 46, shift_b), "VALET RUSH", "valet", ORANGE)
	button(moved(70, 382, 220, 34, shift_b), "SHOP  $%d" % wallet, "shop", ORANGE.darkened(0.25))
	button(moved(70, 426, 106, 40, shift_b), "BUILD", "editor", Color("6b4d8a"))
	button(moved(184, 426, 106, 40, shift_b), "USE CODE", "code", Color("6b4d8a"))
	button(moved(56, 476, 76, 34, shift_b), "HELP", "howto")
	button(moved(140, 476, 80, 34, shift_b), "GARAGE", "garage")
	button(moved(228, 476, 76, 34, shift_b), "STATS", "stats")
	button(moved(70, 518, 106, 32, shift_b), "SFX ON" if sfx_on else "SFX OFF", "sfx")
	button(moved(184, 518, 106, 32, shift_b), "MUSIC ON" if music_on else "MUSIC OFF", "music")
	words(570 + shift_c.y, "DAILY STREAK %d" % current_streak(), 10, GOLD if current_streak() > 0 else DIM, shift_c.x)
	draw_week(578 + shift_c.y)
	words(612 + shift_c.y, "%s  %d SERVED" % [RANKS[rank()][1], lifetime], 9, GOLD, shift_c.x)
	words(630 + shift_c.y, "BEST SHIFT $%d" % best_tips, 9, DIM, shift_c.x)

# The last seven daily jams, today on the right.
func draw_week(y: float) -> void:
	var now := today()
	for i in 7:
		var day := now - 6 + i
		var at := Rect2(105 + i * 22, y, 18, 18)
		var earned: int = daily_log.get(day, 0)
		draw_rect(at, GREEN if earned == 3 else (GOLD if earned > 0 else GREY))
		if day == now:
			draw_rect(at.grow(2), Color.WHITE, false, 1.0)

func draw_garage() -> void:
	use_block(shift_a)
	words(52, "GARAGE", 18, GOLD)
	words(80, "YOUR CAR IN LEVELS AND DAILY", 9, DIM)
	words(98, "%d STARS" % total_stars(), 9, DIM)
	button(Rect2(90, 112, 180, 40), "ANY CAR", "car:-1", BLUE if car_choice < 0 else GREY)
	use_block(shift_b)
	for i in CARS.size():
		var rect := Rect2(24 + (i % 2) * 162, 170 + floorf(i / 2.0) * 92, 150, 80)
		var open := car_unlocked(i)
		button(rect, "", "car:%d" % i, BLUE if car_choice == i else GREY, open)
		var size: Vector2 = CARS[i].rect.size * 5
		draw_car_art(i, Rect2(rect.position + Vector2(14, 10), size), Color.WHITE if open else Color(0.2, 0.2, 0.2))
		words(rect.position.y + 36, CARS[i].name, 9, Color.WHITE if open else DIM, rect.position.x + 60, 88)
		if not open:
			words(rect.position.y + 58, "%d STARS" % UNLOCK[i], 8, DIM, rect.position.x + 60, 88)
	use_block(shift_c)
	button(Rect2(24, 560, 150, 44), "BACK", "menu")
	button(Rect2(186, 560, 150, 44), "COLLECTION", "collection", Color("6b4d8a"))

func draw_pick() -> void:
	use_block(shift_a)
	words(100, "PRACTICE", 22, GOLD)
	words(140, "NO CLOCK. FRESH JAMS.", 10, DIM)
	use_block(shift_b)
	for t in TIERS.size():
		var moves_needed: String = ["2-4", "5-7", "8-10", "11-13"][t]
		button(Rect2(70, 180 + t * 70, 220, 52), "%s  %s MOVES" % [TIERS[t], moves_needed], "practice:%d" % t, [GREEN.darkened(0.35), BLUE, ORANGE, RED.darkened(0.35)][t])
	use_block(shift_c)
	button(Rect2(90, 560, 180, 44), "BACK", "menu")

func draw_stats() -> void:
	words(70, "STATS", 22, GOLD)
	var rows := [
		["STARS", "%d/%d" % [total_stars(), stars.size() * 3]],
		["PUZZLES SOLVED", str(solved_total)],
		["MOVES MADE", str(moves_total)],
		["HINTS USED", str(hints_total)],
		["BEST STREAK", str(best_streak)],
		["CARS SERVED", str(lifetime)],
		["BEST SHIFT", "$%d" % best_tips],
		["MOST IN A SHIFT", str(best_served)],
	]
	for i in rows.size():
		words(130 + i * 34, rows[i][0], 10, DIM, 36, 200, HORIZONTAL_ALIGNMENT_LEFT)
		words(130 + i * 34, rows[i][1], 10, Color.WHITE, 124, 200, HORIZONTAL_ALIGNMENT_RIGHT)
	use_block(shift_b)
	button(Rect2(70, 420, 220, 44), "SCREEN SHAKE ON" if shake_on else "SCREEN SHAKE OFF", "shake")
	button(Rect2(70, 478, 220, 44), "TAP AGAIN TO ERASE" if confirm_reset else "RESET PROGRESS", "reset", RED.darkened(0.3) if confirm_reset else GREY)
	button(Rect2(90, 560, 180, 44), "BACK", "menu")

func draw_howto() -> void:
	words(50, "HOW TO PLAY", 18, GOLD)
	var lines := [
		["THE BASICS", true],
		["DRAG CARS THE WAY THEY", false], ["FACE. CLEAR THE ROW OF THE", false], ["CAR IN THE GOLD BOX AND", false], ["DRIVE IT OUT.", false],
		["", false],
		["CLASSIC AND DAILY", true],
		["FEWER MOVES, MORE STARS.", false], ["A HINT CAPS YOU AT 2.", false],
		["", false],
		["VALET RUSH", true],
		["BEAT THE CLOCK WHILE NEW", false], ["CARS PULL IN. QUICK EXITS", false], ["MULTIPLY YOUR TIPS.", false], ["3 MISSES ENDS THE SHIFT.", false],
	]
	if not DisplayServer.is_touchscreen_available():
		lines += [["", false], ["KEYS", true], ["ARROWS MOVE, TAB PICKS", false], ["H HINT Z UNDO R RESET P PAUSE", false]]
	if page == 1:
		lines = [
			["SPECIAL PIECES", true],
			["PADLOCK: DRIVE ANY CAR", false], ["OVER THE KEY TO FREE IT.", false],
			["", false],
			["BLUE ARROWS: CARS IN THAT", false], ["LANE ONLY GO THAT WAY.", false],
			["", false],
			["NUMBER 1: THAT CAR GETS", false], ["ONE MOVE, THEN IT STAYS.", false],
			["", false],
			["MORE TO DO", true],
			["VIP CARS PAY TRIPLE TIPS.", false], ["SPEND TIPS ON UPGRADES.", false], ["BUILD A JAM AND SEND", false], ["FRIENDS ITS CODE.", false],
		]
	for i in lines.size():
		words(84 + i * 23, lines[i][0], 11, GOLD if lines[i][1] else Color.WHITE)
	button(Rect2(70, 506, 220, 40), "BASICS" if page == 1 else "MORE", "page:0" if page == 1 else "page:1", BLUE)
	button(Rect2(90, 560, 180, 44), "BACK", "menu")

# Floors are numbered from 0 at the bottom of the garage.
func floor_of(index: int) -> int:
	return int(index / float(PER_FLOOR))

func floor_top(n: int) -> float:
	return 430.0 - (n % 4) * 112.0

# The level map is a parking garage: you climb it one floor at a time, and the
# ramps zigzag so the road runs left to right, then back again.
func draw_levels() -> void:
	use_block(shift_b)
	var tabs := ["FLOORS 1-4", "FLOORS 5-8", "FLOORS 9-11"]
	for t in 3:
		button(Rect2(12 + t * 113, 14, 110, 34), tabs[t], "page:%d" % t, [BLUE, ORANGE, Color("6b4d8a")][t] if page == t else GREY)
	words(68, "%d/%d STARS" % [total_stars(), stars.size() * 3], 9, DIM)
	use_block(shift_a)
	var next := next_level()
	var floors := int(book.size() / float(PER_FLOOR))
	for n in range(page * 4, mini(page * 4 + 4, floors)):
		var top := floor_top(n)
		var first := n * PER_FLOOR
		var open := unlocked(first)
		var backwards := n % 2 == 1
		# Concrete deck, floor number and name.
		draw_rect(Rect2(12, top, 336, 98), FLOOR_LOOKS[n][0])
		draw_rect(Rect2(12, top + 92, 336, 6), FLOOR_LOOKS[n][3])
		words(top + 17, "F%d %s" % [n + 1, FLOOR_NAMES[n]], 9, GOLD if open else DIM, 20, 250, HORIZONTAL_ALIGNMENT_LEFT)
		var earned := 0
		for b in PER_FLOOR:
			earned += stars[first + b]
		words(top + 17, "%d/%d" % [earned, PER_FLOOR * 3], 9, DIM, 240, 100, HORIZONTAL_ALIGNMENT_RIGHT)
		for b in PER_FLOOR:
			var i := first + b
			var x := 24.0 + (PER_FLOOR - 1 - b if backwards else b) * 52.0
			var rect := Rect2(x + 2, top + 24, 48, 66)
			var can := unlocked(i)
			button(rect, "", "level:%d" % i, GREY, can)
			# Painted bay lines.
			draw_line(Vector2(x, top + 24), Vector2(x, top + 90), Color(1, 1, 1, 0.25), 2.0)
			words(rect.position.y + 16, str(b + 1), 11, Color.WHITE if can else Color("5c6370"), rect.position.x, rect.size.x)
			if b == PER_FLOOR - 1 and i != next:
				words(rect.position.y + 36, "BOSS", 10, GOLD if freed.has(n) else PURPLE, rect.position.x, rect.size.x)
			if i == next:
				draw_rect(rect, GOLD, false, 3.0)
				var skin := car_choice if car_choice >= 0 else i % CARS.size()
				var size: Vector2 = CARS[skin].rect.size * 2.6
				draw_set_transform(block + rect.get_center() + Vector2(0, 2 + sin(clock * 5.0)), -PI / 2 if backwards else PI / 2)
				draw_car_art(skin, Rect2(-size / 2, size))
				draw_set_transform(block)
			elif stars[i] == 3:
				draw_rect(rect, Color(GOLD, 0.5), false, 2.0)
			for k in 3:
				draw_star(Vector2(rect.position.x + 10 + k * 14, rect.position.y + 55), 6, stars[i] > k)
		if not open:
			# A striped barrier arm across the whole floor.
			draw_rect(Rect2(12, top + 22, 336, 72), Color(0, 0, 0, 0.55))
			for s in 14:
				draw_rect(Rect2(12 + s * 24, top + 46, 24, 12), RED if s % 2 == 0 else Color.WHITE)
			var deck := n - floor_of(first_special())
			var need := ""
			if deck >= 0:
				need = "%d STARS TO OPEN" % DECK_GATES[deck]
			elif first == Levels.CLASSIC.size() and total_stars() < EXPERT_GATE:
				need = "%d STARS TO OPEN" % EXPERT_GATE
			else:
				need = "CLEAR FLOOR %d FIRST" % n
			draw_rect(Rect2(60, top + 62, 240, 20), Color(0, 0, 0, 0.85))
			words(top + 77, need, 9)
		# The ramp up to the floor above, on the side where this floor ends.
		if n % 4 < 3 and n + 1 < floors:
			var x := 30.0 if backwards else 300.0
			draw_colored_polygon(PackedVector2Array([Vector2(x, top), Vector2(x + 30, top), Vector2(x + 24, top - 14), Vector2(x + 6, top - 14)]), Color("5b6270"))
			for k in 2:
				draw_polyline(PackedVector2Array([Vector2(x + 9, top - 3 - k * 6), Vector2(x + 15, top - 8 - k * 6), Vector2(x + 21, top - 3 - k * 6)]), GOLD, 2.0)
	use_block(shift_c)
	words(548, "NEXT: %s  %d MOVES" % [level_name(next), book[next].par] if next >= 0 else "EVERY OPEN FLOOR CLEARED!", 9, DIM)
	button(Rect2(90, 560, 180, 44), "BACK", "menu")

func draw_shop() -> void:
	words(70, "VALET SHOP", 16, GOLD)
	words(104, "TIP JAR $%d" % wallet, 14, GREEN)
	words(128, "EARNED IN VALET RUSH", 9, DIM)
	var maxed := perk_time >= TIME_COSTS.size()
	words(186, "EXTRA SECOND  %d/%d" % [perk_time, TIME_COSTS.size()], 12)
	words(208, "+1S FOR EVERY CUSTOMER", 9, DIM)
	button(Rect2(70, 222, 220, 46), "MAXED OUT" if maxed else "BUY  $%d" % TIME_COSTS[perk_time], "buy:time", ORANGE, not maxed and wallet >= TIME_COSTS[perk_time])
	words(316, "FREE HINT  x%d" % free_hints, 12)
	words(338, "NO TIME PENALTY", 9, DIM)
	button(Rect2(70, 352, 220, 46), "BUY  $%d" % HINT_COST, "buy:hint", ORANGE, free_hints < MAX_FREE_HINTS and wallet >= HINT_COST)
	use_block(shift_b)
	draw_star(Vector2(180, 446), 16, true)
	words(484, "VIP CUSTOMERS PAY x%d" % VIP_PAY, 10, PURPLE)
	words(504, "BUT THEY WON'T WAIT AS LONG", 9, DIM)
	button(Rect2(60, 518, 240, 34), "PAINT, HORNS, EXITS", "style", Color("6b4d8a"))
	button(Rect2(90, 560, 180, 44), "BACK", "menu")

func draw_editor() -> void:
	use_block(shift_a)
	words(34, "BUILD A JAM", 18, GOLD)
	var good := verdict.begins_with("SOLVABLE")
	words(70, verdict if verdict != "" else "TAP THE LOT TO PLACE", 10, GREEN if good else (DIM if verdict == "" or checker != null else RED))
	var note := ""
	if draft.cars.any(func(c): return c[4] == Board.LOCKED) and draft.key < 0:
		note = "LOCKED CAR NEEDS A KEY"
	elif tool == "oneway":
		note = "TAP A LANE: > < OFF"
	words(94, note if note != "" else "%d/%d CARS" % [draft.cars.size(), Board.MAX_VEHICLES], 9, DIM)
	use_block(Vector2.ZERO)
	# Borrow the lot drawing for the draft.
	var lot = Board.new()
	lot.load_cars(draft.cars, draft.oneway, draft.key)
	var playing = board
	board = lot
	for i in board.cars.size():
		var car: Dictionary = board.cars[i]
		car.skin = 0 if i == 0 else 1 + (i - 1) % (CARS.size() - 1)
		car.born = 1.0
		car.show = float(car.pos)
		car.cab = i
	var held := [hint, exit_time, wiggle_time, puffs, mode]
	hint = []
	exit_time = -1.0
	wiggle_time = 0.0
	puffs = []
	mode = "custom"
	draw_lot()
	hint = held[0]
	exit_time = held[1]
	wiggle_time = held[2]
	puffs = held[3]
	mode = held[4]
	board = playing
	use_block(shift_b)
	var on := Color("6b4d8a")
	var way := "DOWN" if tool_down else "ACROSS"
	var kind: String = ["PLAIN", "LOCKED", "1-MOVE"][tool_kind]
	var row := [["CAR", "ed:car"], ["TRUCK", "ed:truck"], [way, "ed:down"], [kind, "ed:kind"]]
	for i in 4:
		button(Rect2(12 + i * 85, 476, 81, 34), row[i][0], row[i][1], on if row[i][1] == "ed:" + tool else GREY)
	row = [["GOLD", "ed:gold"], ["KEY", "ed:key"], ["1-WAY", "ed:oneway"], ["ERASE", "ed:erase"]]
	for i in 4:
		button(Rect2(12 + i * 85, 516, 81, 34), row[i][0], row[i][1], on if row[i][1] == "ed:" + tool else GREY)
	button(Rect2(12, 558, 108, 36), "CHECK", "ed:check", BLUE)
	button(Rect2(126, 558, 108, 36), "PLAY", "ed:play", Color("5b7f45"))
	button(Rect2(240, 558, 108, 36), "SHARE", "ed:share", ORANGE)
	button(Rect2(12, 600, 108, 32), "CLEAR", "ed:clear")
	button(Rect2(126, 600, 108, 32), "USE CODE", "code")
	button(Rect2(240, 600, 108, 32), "MENU", "menu")

func draw_code() -> void:
	use_block(shift_a)
	words(60, "SHARE CODES", 18, GOLD)
	if share_code != "":
		words(104, "SEND THE LINK OR THIS CODE", 9, DIM)
		# Long codes wrap onto more lines, two groups to a line.
		var groups := share_code.split("-")
		var y := 128
		for i in range(0, groups.size(), 3):
			words(y, "-".join(groups.slice(i, i + 3)), 12, Color.WHITE)
			y += 20
		button(Rect2(110, 240, 140, 36), "COPY LINK", "copy", ORANGE)
	use_block(shift_b)
	code_box.position = Vector2(24, 330) + shift_b
	words(314, "GOT A CODE OR LINK? ENTER IT", 9, DIM)
	button(Rect2(70, 380, 106, 44), "PASTE", "paste", BLUE)
	button(Rect2(184, 380, 106, 44), "PLAY IT", "load", Color("5b7f45"))
	words(456, code_note, 9, GREEN if code_note.begins_with("COPIED") else GOLD)
	button(Rect2(70, 500, 220, 44), "BUILD YOUR OWN", "editor", Color("6b4d8a"))
	button(Rect2(90, 560, 180, 44), "BACK", "menu")

func draw_play() -> void:
	draw_backdrop()
	if mode == "valet":
		words(40 + shift_a.y, "TIPS $%d" % tips, 14, GOLD, 24 + shift_a.x, 220, HORIZONTAL_ALIGNMENT_LEFT)
		words(40 + shift_a.y, "SERVED %d" % served, 10, DIM, 200 + shift_a.x, 136, HORIZONTAL_ALIGNMENT_RIGHT)
		words(74 + shift_a.y, "MISSES", 10, DIM, 100 + shift_a.x, 80, HORIZONTAL_ALIGNMENT_LEFT)
		for i in MAX_STRIKES:
			draw_circle(Vector2(34 + i * 24, 70) + shift_a, 8, RED if i < strikes else GREY)
		if combo > 1:
			words(75 + shift_a.y, "x%d" % combo, 14, GREEN, 200 + shift_a.x, 136, HORIZONTAL_ALIGNMENT_RIGHT)
		words(108 + shift_a.y, "%s%s IS WAITING  %d" % ["VIP " if vip else "", CARS[board.cars[0].skin].name, int(ceil(time_left))], 10, PURPLE if vip else Color.WHITE, shift_a.x)
		var frac := clampf(time_left / time_total, 0.0, 1.0)
		draw_rect(Rect2(Vector2(24, 120) + shift_a, Vector2(SIDE, 10)), GREY)
		var bar := GREEN if frac > 0.5 else (GOLD if frac > 0.25 else RED)
		if time_left <= 5.0:
			bar = bar.lightened(0.4 * absf(sin(clock * 9.0)))
		draw_rect(Rect2(Vector2(24, 120) + shift_a, Vector2(SIDE * frac, 10)), bar)
	else:
		var title := "CUSTOM JAM"
		if mode == "classic":
			title = level_name(level)
		elif mode == "daily":
			title = DAYS[weekday(level)] + " JAM"
		elif mode == "practice":
			title = TIERS[practice_tier] + " JAM"
		words(50 + shift_a.y, title, 18, GOLD, shift_a.x)
		var sub: String = "%s NEEDS OUT" % CARS[board.cars[0].skin].name
		if boss() >= 0:
			sub = STORIES[boss()][1]
		words(84 + shift_a.y, sub, 10, DIM, shift_a.x)
		var best := "   YOUR BEST %d" % best_moves[level] if mode == "classic" and best_moves[level] > 0 else ""
		words(112 + shift_a.y, "MOVES %d%s" % [moves, best], 11, Color.WHITE, shift_a.x)
		var left := 3 if moves <= par else (2 if moves <= par + 3 else 1)
		for i in 3:
			draw_star(Vector2(88 + i * 18, 128) + shift_a, 7, i < left)
		words(133 + shift_a.y, "3 STARS: %d" % par, 10, DIM, 150 + shift_a.x, 180, HORIZONTAL_ALIGNMENT_LEFT)
	if resuming:
		words(300, "GET READY", 20, GOLD)
	else:
		draw_set_transform(Vector2(sin(clock * 60.0) * (shake * 12.0 if shake_on else 0.0), 0))
		draw_lot()
		draw_set_transform(Vector2.ZERO)
	if flash > 0.0 and not resuming:
		draw_rect(Rect2(ORIGIN, Vector2(SIDE, SIDE)), Color(RED, flash * 0.6))
	var hint_label := "..." if hinter != null else "HINT"
	if hinter == null and mode == "valet":
		hint_label = "HINT x%d" % free_hints if free_hints > 0 else "HINT -%dS" % int(HINT_PENALTY)
	elif hinter == null and mode != "practice" and not used_hint and moves <= par:
		hint_label = "HINT (-1 STAR)"
	if mode == "valet":
		button(moved(24, 540, 100, 44, shift_b), hint_label, "hint", Color("4a6b4d"))
		var tow_label := "CANCEL" if towing else "TOW x%d" % tows
		button(moved(130, 540, 100, 44, shift_b), tow_label, "tow", ORANGE, towing or tows > 0)
		button(moved(236, 540, 100, 44, shift_b), "PAUSE", "pause")
		if rush:
			var pulse := 0.6 + 0.4 * absf(sin(clock * 5.0))
			words(92 + shift_a.y, "RUSH HOUR  TIPS x2", 10, Color(RED.lightened(0.2), pulse), shift_a.x)
		if towing:
			words(492 + shift_b.y, "TAP A CAR TO TOW IT", 11, GOLD, shift_b.x)
		if ready_time > 0.0 and not resuming:
			words(492 + shift_b.y, "GET READY", 14, GOLD, shift_b.x)
		if banner_time > 0.0:
			words(522 + shift_b.y, banner, 12, Color(1, 1, 1, minf(1.0, banner_time)), shift_b.x)
		if intro:
			draw_rect(Rect2(20, 170, 320, 290), Color(0, 0, 0, 0.92))
			var rules := ["VALET RUSH", "", "DRIVE THE GOLD-BOXED", "CAR OUT BEFORE THE", "TIME RUNS OUT.", "", "MORE CARS WILL PARK.", "TOW ONE IF STUCK.", "MISS 3 AND YOUR", "SHIFT ENDS.", "", "TAP TO START"]
			for i in rules.size():
				words(200 + i * 22, rules[i], 14 if i == 0 else 11, GOLD if i in [0, 11] else Color.WHITE)
		for f in floats:
			words(f[0].y, f[1], 14, Color(GOLD, minf(1.0, f[2] * 2.0)), f[0].x - 40, 140)
	else:
		if mode == "classic" and level < 2 and stars[level] == 0:
			words(494 + shift_b.y, "CLEAR THE WAY, THEN" if level == 0 else "CARS ONLY MOVE THE", 12, Color.WHITE, shift_b.x)
			words(514 + shift_b.y, "DRIVE THE BOXED CAR OUT" if level == 0 else "WAY THEY ARE POINTING", 12, Color.WHITE, shift_b.x)
		button(moved(24, 530, 150, 40, shift_b), "UNDO", "undo", GREY, not history.is_empty())
		button(moved(186, 530, 150, 40, shift_b), "SURE?" if sure == "restart" else "RESTART", "restart", RED.darkened(0.3) if sure == "restart" else GREY)
		button(moved(24, 580, 150, 40, shift_b), hint_label, "hint", Color("4a6b4d"))
		var out := leave_action()
		if banner_time > 0.0:
			words((496 if level >= 2 or mode != "classic" else 484) + shift_b.y, banner, 11, Color(GOLD, minf(1.0, banner_time)), shift_b.x)
		button(moved(186, 580, 150, 40, shift_b), "SURE?" if sure == out else ("EDIT" if out == "editor" else out.to_upper()), out, RED.darkened(0.3) if sure == out else GREY)

func draw_won() -> void:
	draw_backdrop()
	if boss() >= 0 and boss_bonus > 0:
		words(212, "BOSS FREED!  +$%d" % boss_bonus, 12, GREEN)
	words(130, "DAILY CLEARED!" if mode == "daily" else ("LEVEL CLEAR!" if mode == "classic" else "JAM CLEARED!"), 20, GOLD)
	words(156, "YOU", 10, DIM, 60, 120)
	words(188, str(moves), 24, GREEN if moves <= par else Color.WHITE, 60, 120)
	words(156, "BEST", 10, DIM, 180, 120)
	words(188, str(par), 24, GOLD, 180, 120)
	draw_line(Vector2(180, 146), Vector2(180, 190), GREY, 2.0)
	for s in 3:
		draw_star(Vector2(120 + s * 60, 250), 26, stars_shown > s)
	if mode == "daily":
		if new_car < 0:
			draw_star_grid(522 + shift_c.y)
		var clock_now := Time.get_time_dict_from_system()
		var minutes: int = 24 * 60 - int(clock_now.hour) * 60 - int(clock_now.minute)
		words(596 + shift_c.y, "NEXT JAM IN %dH %02dM" % [int(minutes / 60.0), minutes % 60], 9, DIM, shift_c.x)
	if moves > par:
		words(298, "%d OVER THE BEST" % (moves - par), 10, DIM)
	elif used_hint:
		words(298, "SOLVE WITHOUT HINTS FOR 3", 9, DIM)
	else:
		words(298, "PERFECT! YOU MATCHED IT", 10, GREEN)
	if mode == "classic":
		button(moved(70, 312, 220, 42, shift_b), "NEXT LEVEL" if level + 1 < book.size() and unlocked(level + 1) else "ALL LEVELS", "next", BLUE)
	elif mode == "practice":
		button(moved(70, 312, 220, 42, shift_b), "ANOTHER JAM", "another", BLUE)
	elif mode == "custom":
		button(moved(70, 312, 220, 42, shift_b), "COPIED!" if copied else "COPY LINK", "copy", BLUE)
	else:
		words(212, "STREAK %d" % streak, 12, GREEN)
		button(moved(70, 312, 220, 42, shift_b), "COPIED!" if copied else "COPY RESULT", "share", BLUE)
	if new_car >= 0:
		words(522 + shift_c.y, "NEW CAR: %s!" % CARS[new_car].name, 14, GREEN, shift_c.x)
		var drive := minf(1.0, won_time / 0.8)
		draw_set_transform(Vector2(lerpf(-60.0, 180.0, drive), 556) + shift_c, PI / 2)
		var size: Vector2 = CARS[new_car].rect.size * 5
		draw_car_art(new_car, Rect2(-size / 2, size))
		draw_set_transform(Vector2.ZERO)
		button(moved(110, 588, 140, 36, shift_c), "USE IT" if car_choice != new_car else "PICKED!", "car:%d" % new_car, BLUE)
	button(moved(70, 362, 220, 42, shift_b), "REPLAY FOR 3 STARS" if won_stars < 3 else "REPLAY", "restart", ORANGE if won_stars < 3 else GREY)
	button(moved(70, 412, 220, 42, shift_b), "WATCH BEST SOLUTION", "watch", Color("4a6b4d"))
	if mode == "custom" and custom_from == "editor":
		button(moved(70, 462, 220, 42, shift_b), "BACK TO BUILDING", "editor")
	else:
		button(moved(70, 462, 220, 42, shift_b), "MENU", "menu")

# A week of daily results as a little grid of stars, today on the right.
func draw_star_grid(y: float) -> void:
	var week := week_stars(level)
	week[6] = won_stars
	for i in 7:
		for row in 3:
			draw_star(Vector2(108 + i * 24, y + row * 18), 8, week[i] >= 3 - row)

func _draw() -> void:
	buttons.clear()
	code_box.visible = screen == "code"
	match screen:
		"menu": draw_menu()
		"howto": draw_howto()
		"garage": draw_garage()
		"stats": draw_stats()
		"pick": draw_pick()
		"levels": draw_levels()
		"play": draw_play()
		"won": draw_won()
		"replay": draw_replay()
		"shop": draw_shop()
		"style": draw_style()
		"collection": draw_collection()
		"editor": draw_editor()
		"code": draw_code()
		"pause":
			# The lot stays hidden so pausing is not free thinking time.
			words(220, "PAUSED", 24, GOLD)
			words(260, "TIPS $%d" % tips, 11)
			button(Rect2(70, 310, 220, 48), "RESUME", "resume", BLUE)
			button(Rect2(70, 374, 220, 48), "END SHIFT", "end")
		"over":
			words(150, "SHIFT OVER", 22, RED)
			words(220, "TIPS $%d" % tips, 16, GOLD)
			words(255, "%d CUSTOMERS SERVED" % served, 10)
			words(285, "NEW BEST!" if new_best else "BEST $%d" % best_tips, 12 if new_best else 10, GREEN if new_best else DIM)
			if not new_best and best_tips > tips:
				words(312, "$%d SHORT OF YOUR BEST" % (best_tips - tips), 9, DIM)
			var r := rank()
			use_block(shift_b)
			words(486, RANKS[r][1], 14, GOLD)
			if r + 1 < RANKS.size():
				var done: float = float(lifetime - RANKS[r][0]) / (RANKS[r + 1][0] - RANKS[r][0])
				draw_rect(Rect2(80, 498, 200, 8), GREY)
				draw_rect(Rect2(80, 498, 200 * done, 8), GREEN)
				words(528, "%d MORE FOR %s" % [RANKS[r + 1][0] - lifetime, RANKS[r + 1][1]], 9, DIM)
			use_block(shift_c)
			button(Rect2(70, 340, 220, 48), "PLAY AGAIN", "valet", ORANGE)
			button(Rect2(70, 404, 220, 48), "MENU", "menu")
	use_block(Vector2.ZERO)
	if fade > 0.0:
		draw_rect(screen_rect(), Color(BG, fade))
	draw_trail()
	for s in sparks:
		draw_rect(Rect2(s[0], Vector2(5, 5)), Color(s[2], minf(1.0, s[3])))
