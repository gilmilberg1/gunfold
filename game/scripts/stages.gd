class_name Stages
## How the game opens up, in numbers that are easy to change.
## No power-up before stage 3. One simple card opens at stage 3, one at 5, one at 8. At stage 10 the shop opens with all the others,
## which are bought once with the coins that every run brings, and from then on turn up among the choices.

const FIRST := {3: "fan", 5: "pierce", 8: "boom"}
const SHOP_AT := 10
const WAVES := [4, 4, 4, 5, 5, 5, 5, 6, 6, 6]                      # before Ironhorn comes, stage by stage
const HARD := [0.7, 0.6, 1.8, 2.0, 2.2, 2.1, 1.8, 1.9, 1.8, 2.0]  # how much the demons take
const CROWD := [0.6, 0.65, 0.9, 1.0]                                   # how many come
const BOSS := [0.2, 0.25, 0.5, 0.5, 0.65, 0.65, 0.7, 0.75, 0.75, 0.8]     # how much of Ironhorn there is
const GEAR := ["laser", "sentry", "shield"]                          # these are among the choices from the stage of the shop on, and cost nothing there
const PRICES := {"fire": 250, "fast": 250, "heavy": 250, "bounce": 300, "split": 300, "frost": 300, "bolt": 350, "drum": 350, "mine": 350,
	"acid": 400, "haunt": 400, "slug": 450, "wall": 450, "saw": 500, "wind": 500}
static var visit := 0             # a stage that is only looked at, from MORE: nothing of it is kept
static var _purse := 0            # and what is spent there is play money
static var _trying: Array = []

static func _at(list: Array, n: int) -> float: return float(list[clampi(n, 1, list.size()) - 1])
## a country may bring numbers of its own; the first one uses those above, and later ones their last
static func _of(key: String, list: Array, n: int) -> float:
	var l := Countries.of(n)
	return _at(l[key], Countries.local(n)) if l.has(key) and l[key] is Array else _at(list, n)
static func waves(n: int) -> int: return int(_of("waves", WAVES, n))
static func crowd(n: int) -> float: return _at(CROWD, n) * (float(Countries.of(n).get("crowd", 1.0)) if quirk(n) != "" else 1.0)
static func boss(n: int) -> float: return _of("boss", BOSS, n)
static func hard(n: int) -> float: return _of("hard", HARD, n)
## what the creatures of this country do that no others do, from the third stage of the campaign on
static func quirk(n: int) -> String: return str(Countries.of(n).get("trait", "")) if n >= 3 else ""

static func _arg(name: String) -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--%s=" % name): return a.split("=")[1]
	return ""
static func reached() -> int: return Countries.stage()
static func now() -> int:
	if Pilot.wanted(): return int(_arg("stage")) if _arg("stage") != "" else 1
	return visit if visit > 0 else (Countries.chosen if Countries.chosen > 0 else reached())
static func jump(n: int) -> void: visit = n; Countries.chosen = 0; _purse = 3000; _trying.clear()
static func home() -> void: visit = 0; Countries.chosen = 0

static func shop() -> bool: return now() >= SHOP_AT
static func owned() -> Array:
	if Pilot.wanted(): return Array(_arg("own").split(",", false)) if _arg("own") != "all" else PRICES.keys()
	if visit > 0: return _trying
	var c := ConfigFile.new(); c.load(Arcade.SAVE)
	return Array(c.get_section_keys("own")) if c.has_section("own") else []
## the cards a run may offer at this stage
static func cards() -> Array:
	var o: Array = []
	var n := now()
	for s in FIRST: if n >= s: o.push_back(FIRST[s])
	return o + GEAR + owned() if n >= SHOP_AT else o
static func gift() -> String: return FIRST.get(now(), "")         # the card that opens here: every try of this stage starts with it
static func next_gift() -> int:                                  # the next stage that opens something, or 0
	for s in FIRST: if s > now(): return s
	return SHOP_AT if now() < SHOP_AT else 0

static func coins() -> int: return _purse if visit > 0 else Arcade.saved("coins", "hold")
static func earn(n: int) -> void:
	if Pilot.wanted() or n <= 0: return
	if visit > 0: return
	Arcade._keep("coins", "hold", coins() + n)
static func buy(u: String) -> bool:
	if owned().has(u) or coins() < int(PRICES[u]): return false
	if visit > 0: _purse -= int(PRICES[u]); _trying.push_back(u); return true
	Arcade._keep("coins", "hold", coins() - int(PRICES[u])); Arcade._keep("own", u, 1)
	return true
