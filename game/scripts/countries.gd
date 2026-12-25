class_name Countries
## The road round the world, out of campaign.json: continents, their countries in the order in which they are fought for, ten stages each.
## A country can be played as soon as it names a world (worlds/<world>); until then it stands on the globe and is closed.
## What the player has reached is kept country by country, so that a new one can be put in between without anybody losing anything.

const STAGES := 10
static var chosen := 0               # an earlier stage that is played once more
static var travels := false          # the scene is being built anew, because the fight goes on in another country
static var _all: Array = []          # continents
static var _open: Array = []         # the countries that can be played, in order

static func continents() -> Array:
	if _all.is_empty():
		_all = JSON.parse_string(FileAccess.get_file_as_string("res://campaign.json")).continents
		for c in _all: for l in c.countries: if l.has("world"): _open.push_back(l)
	return _all
static func open() -> Array: continents(); return _open
## the country a stage belongs to, the stage counted through all of them
static func of(n: int) -> Dictionary: return open()[clampi((n - 1) / STAGES, 0, _open.size() - 1)]
static func last() -> int: return open().size() * STAGES
static func first(id: String) -> int:
	for i in open().size(): if _open[i].id == id: return i * STAGES + 1
	return 1
static func local(n: int) -> int: return clampi(n - 1 - ((n - 1) / STAGES) * STAGES + 1, 1, STAGES) if n <= last() else STAGES

static func _file() -> ConfigFile:
	var c := ConfigFile.new(); c.load(Arcade.SAVE)
	if not c.has_section("land"):                     # from the time when stages were only counted through
		var s := int(c.get_value("stage", "hold", 1))
		for i in open().size(): c.set_value("land", _open[i].id, clampi(s - 1 - i * STAGES, 0, STAGES))
		c.set_value("land", "at", of(s).id)
	return c
## how many stages of a country are won
static func held(id: String) -> int: return int(_file().get_value("land", id, 0))
static func here() -> String:
	var id := str(_file().get_value("land", "at", open()[0].id))
	return id if open().any(func(l): return l.id == id) else str(open()[0].id)
## may it be fought for? the first one, and each one after a country that is won
static func unlocked(id: String) -> bool:
	var before := true
	for l in open():
		if l.id == id: return before or held(id) > 0
		before = held(l.id) >= STAGES
	return false
static func go(id: String) -> void: var c := _file(); c.set_value("land", "at", id); c.save(Arcade.SAVE)
static func stage() -> int: return first(here()) + mini(held(here()), STAGES - 1)
## a stage is won: the next one, or the next country
static func won(n: int) -> void:
	var c := _file(); var id: String = of(n).id
	chosen = n + 1 if chosen > 0 and local(n) < int(c.get_value("land", id, 0)) else 0
	c.set_value("land", id, maxi(int(c.get_value("land", id, 0)), local(n)))
	c.set_value("land", "at", id)
	if local(n) == STAGES and n < last(): c.set_value("land", "at", of(n + 1).id)
	c.save(Arcade.SAVE)
## for tests: as if stage n were the next one
static func put(n: int) -> void:
	var c := _file()
	for i in open().size(): c.set_value("land", _open[i].id, clampi(n - 1 - i * STAGES, 0, STAGES))
	c.set_value("land", "at", of(n).id); c.save(Arcade.SAVE)
