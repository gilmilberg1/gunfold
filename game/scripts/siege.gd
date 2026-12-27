class_name Siege
extends Node3D
## The plan of a run on the bridge: six waves and Ironhorn. Before every wave two choices, both made by where the squad stands:
##   the fork    left or right: each side shows the wave that will come and the men it brings
##   the gates   things for sale, one after the other, each at one railing, paid for in men; there is always a way round
## In the fight a barrel rolls in with something on top. It costs no men, only fire that the demons would have got.
## A swarm calls for many men, ironhides shrug off weak bullets and call for a higher rank, giants call for a tank.

const RUN := 10.5                 # how fast the screens come, metres a second
const KINDS := ["swarm", "iron", "giant"]
const HP := [0.0, 0.7, 1.1, 1.8, 2.7, 3.7, 4.8, 4.8]        # one demon of the swarm, wave by wave
var hold
var game
var stage := 1
var last := 6                     # the waves of this stage
var wave := 0                     # 1..last, then the boss
var state := "calm"               # calm, fork, market, fight, boss
var t := 0.0                      # seconds in this state
var plan := {}                    # the wave that was chosen: {what, n, hard}
var sides: Array = []             # the two waves on offer
var wares: Array = []             # the things for sale, the nearer first: {what, price, side}
var _soon := 0                    # men that are sure to join before the gates are reached
var _gate := 0                    # which of them comes next
var _early := false
var _barrel := 99.0               # when a barrel rolls in
var met: Array = []               # the kinds this run has already seen
var doubled := false
var log_: Array = []              # every decision, for the simulation
var _queue: Array = []            # who is still to come: [seconds, kind]
var _screens: Array = []
var _spit := 0.0
var _charge := 0.0
var bought := 0
var view: SiegeView
var boss := {}

func setup(h) -> void:
	hold = h; game = h.game
	view = SiegeView.new(); view.setup(self)

func begin() -> void:
	doubled = false; met.clear(); _gate = 0; _barrel = 99.0; _early = false; _later.clear()
	wave = 0; plan = {}; sides = []; wares = []; log_.clear(); _queue.clear(); _screens.clear(); bought = 0; boss = {}
	stage = Stages.now(); last = Stages.waves(stage)
	view.clear(); _go("calm")

## one fight on its own, for the simulation: --lab=wave,what,hard,men,rank,ware
var _lab: PackedStringArray = []
func _lab_begin() -> void:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--lab="): _lab = a.trim_prefix("--lab=").split(",")
	if _lab.is_empty(): return
	wave = int(_lab[0]); var hard := _lab[2] == "1"; plan = {"what": _lab[1], "n": 1 if _lab[1] == "boss" else amount(_lab[1], wave, hard), "hard": hard}
	game.squad.add(int(_lab[3]) - game.squad.total()); game.squad.promote(int(_lab[4])); hold._refit(); game.squad.x = 2.0
	if _lab[5] != "none": _buy({"what": _lab[5], "price": price(_lab[5])})
	game.squad.x = 0.0; if plan.what == "boss": _boss_comes()
	else: _fight()

func _go(s: String) -> void:
	state = s; t = 0.0
	if "--talk" in OS.get_cmdline_user_args(): print("SIEGE %.1f %s wave %d %s men %d rank %d" % [game.clock, s, wave, plan, game.squad.total(), game.squad.rank])

func hp() -> float: return HP[clampi(wave, 1, last)] * k("hp") * _tough()
## a stage starts gently, whatever its number, and shows its strength towards the end
func _tough() -> float: return pow(k("hard") if k("hard") > 0.0 else Stages.hard(stage), lerpf(0.35, 1.0, clampf((wave - 1.0) / maxf(1.0, last - 1.0), 0.0, 1.0)))
const GIANT := 80.0
const IRON := 6.0
const SWARM := 1.7                # those of a real swarm are tougher than the ones that come along with others
func giant_hp() -> float: return hp() * GIANT * (0.6 if wave <= 3 else (0.78 if wave == 4 else 0.9))          # the first ones come before there is an army to meet them

## numbers the simulation may try out: --tune=name:value,name:value
static var _t := {"more": 2.8, "rew0": 6.0, "rew": 2.8, "easy0": 4.0, "easy": 1.8, "hp": 2.35, "car": 0.7, "tier2": 0.55, "tier3": 0.62, "boss": 0.9, "barrel": 3.0, "like": 7.0, "hard": 0.0, "bar": 1.0, "small2": 0.55, "small3": 0.33, "few": 1.0, "join2": 0.7, "join3": 0.5}
static var _read := false
static func k(name: String) -> float:
	if not _read:
		_read = true
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--tune="): for q in a.trim_prefix("--tune=").split(","): _t[q.split(":")[0]] = float(q.split(":")[1])
	return _t[name]

# ---- what comes

static func amount(what: String, w: int, hard: bool) -> int:
	match what:
		"swarm": return roundi((36.0 + 17.0 * w) * (k("more") if hard else 1.0))
		"iron": return roundi((2.4 + 1.3 * w) * (k("more") if hard else 1.0))
	return roundi((0.8 + 0.5 * w) * (k("more") if hard else 1.0) * (0.72 if w <= 3 else 1.0))
static func reward(w: int, hard: bool) -> int: return roundi(k("rew0") + k("rew") * w) if hard else roundi(k("easy0") + k("easy") * w)

func _draw_sides() -> void:
	# every run meets the whole family before the boss, whichever side the squad picks: first the swarm, then those in armour and a giant
	var a: String = KINDS[hold.rng.randi_range(0, 2)]
	var b: String = KINDS[(KINDS.find(a) + hold.rng.randi_range(1, 2)) % 3]
	var owed: Array = ["iron", "giant"].filter(func(q): return not met.has(q))
	if wave == 2: a = "swarm"; b = "swarm"                 # the first fork asks only one thing: more of them for more men?
	elif owed.size() == 2 and stage > 2: a = owed[0]; b = owed[1]
	elif not owed.is_empty(): a = owed[0]; b = owed[0]
	elif wave == last: a = "swarm"; b = "swarm"            # and at the end the flood: a handful of the best is not enough for it
	if hold.rng.randf() < 0.5: var c := a; a = b; b = c
	var left_hard: bool = hold.rng.randf() < 0.5
	sides = [{"what": a, "hard": left_hard}, {"what": b, "hard": not left_hard}]
	for s in sides: s["n"] = maxi(1, roundi(amount(s.what, wave, s.hard) * Stages.crowd(stage) * _few(s.what))); s["men"] = roundi(reward(wave, s.hard) * [1.0, mild(k("join2")), mild(k("join3"))][game.squad.rank - 1])          # good soldiers are hard to find

## what an elite gives up is felt only half in the first two stages, where the trade is being learnt
static func mild(v: float) -> float: return (1.0 + v) * 0.5 if Stages.now() < 3 else v

## the first stages only introduce them
func _few(what: String) -> float: return 1.0 if stage > 2 or what == "swarm" else 0.7

func price(what: String) -> int:
	if Extras.PAID.has(what): return roundi((Extras.COST[what] + 1.2 * (wave - 2) - (2 if stage < 3 else 0)) * k("car"))
	match what:
		"rank2": return maxi(4, roundi((game.squad.total() + _soon) * k("tier2") * (0.8 if stage < 3 else 1.0)))          # quantity for quality: a good part of the squad goes
		"rank3": return maxi(8, roundi((game.squad.total() + _soon) * k("tier3") * (0.8 if stage < 3 else 1.0)))
		"tank": return roundi((2 + wave) * k("car"))
		"heli": return roundi((2 + wave) * k("car"))
	return roundi((1 + wave) * k("car"))

func _draw_wares() -> void:
	var o: Array = []
	var r: int = game.squad.rank
	if (r == 1 and (wave > 2 or stage < 3)) or (r == 2 and wave > 3): o.push_back("rank%d" % (r + 1))
	var rest: Array = Extras.PAID.keys().filter(func(u): return hold.extras.own[u] < Extras.PAID[u] and stage >= int(Stages.GEAR[u]))
	while o.size() < 2 and not rest.is_empty(): o.push_back(rest.pop_at(hold.rng.randi_range(0, rest.size() - 1)))
	if hold.rng.randf() < 0.5: o.reverse()
	var side := 1 if hold.rng.randf() < 0.5 else -1
	wares.clear()
	for i in o.size(): wares.push_back({"what": o[i], "price": price(o[i]), "side": side * (1 if i % 2 == 0 else -1)})

# ---- the run

func step(dt: float) -> void:
	t += dt
	view.step()
	if not _later.is_empty(): var o: Array = _later.pop_front(); _set_up(o[0], o[1])
	for it in _screens.duplicate():
		it.z += RUN * dt
		if it.used and it.z > 5.0: _screens.erase(it)
	match state:
		"calm":
			if t > (0.4 if wave == 0 else 0.9):
				if wave == 0: _lab_begin()
				if not _lab.is_empty(): return
				wave += 1
				if wave == 1: plan = {"what": "swarm", "n": 20, "hard": false}; view.next(plan); _fight()
				elif wave > last: plan = {"what": "boss", "n": 1, "hard": true}; view.next(plan); _market(-52.0); _go("market")
				else: _draw_sides(); _soon = mini(sides[0].men, sides[1].men); _market(-70.0); _soon = 0; _fork(); _go("fork")
		"market":
			if wares.is_empty() and t > 1.2: _fight() if plan.what != "boss" else _boss_comes()       # nothing is for sale at this stage
			elif plan.what != "boss" and not _early and not _screens.is_empty() and _screens[-1].z > -2.6 * RUN: _early = true; _roll_in()          # it sets out while the last offer comes by, so that it is in reach when the wave is
		"fight":
			while not _queue.is_empty() and _queue[0][0] <= t: _bring(_queue.pop_front()[1])
			_trouble(dt)
			if t > _barrel: _barrel = 999.0; _roll_in()
			if _queue.is_empty() and game.horde.n == 0 and hold._brutes.is_empty() and hold._balls.is_empty(): _won_wave()
		"boss": _step_boss(dt)

func _won_wave() -> void:
	if not _lab.is_empty(): hold.over = "held"; game.win(); return
	log_.push_back({"wave": wave, "left": game.squad.total(), "took": snappedf(t, 0.1)})
	view.done(wave)
	_go("calm")
	hold.after_wave()

func _fork() -> void:
	view.fork(sides)
	for k in 2:
		var it: Dictionary = game.gates.gate(int(sides[k].men), 0.0, -1.62 + 3.24 * k, 1.56, -44.0)
		it["siege"] = "fork"; it["k"] = k; _screens.push_back(it)

func _market(z: float) -> void:
	_draw_wares(); _gate = 0
	_later.clear()
	for k in wares.size(): _later.push_back([k, z - 17.0 * k])          # each in a frame of its own

func _set_up(k: int, z: float) -> void:
	game.perf.mark("offer")
	var it: Dictionary = game.gates.gate(0, 0.0, 2.15 * wares[k].side, 1.05, z)
	it["siege"] = "market"; it["k"] = k; it["ware"] = wares[k]; view.dress(it, wares[k]); _screens.push_back(it)
var _later: Array = []

## a screen has reached the squad; its middle says which side was meant
func passed(it: Dictionary) -> bool:
	var x: float = game.squad.x
	if it.siege == "fork":
		if (x > 0.0) != (it.k == 1): return false
		plan = sides[it.k]
		log_.push_back({"wave": wave, "fork": plan.what, "hard": plan.hard, "over": sides[1 - it.k].what, "men": game.squad.total()})
		view.next(plan)
		game.gate_passed(int(plan.men), it.x, 1.0 if it.k == 1 else -1.0)
		for m in _screens: if m.siege == "market" and m.ware.what.begins_with("rank"): m.ware.price = price(m.ware.what); view.tell_price(m, m.ware)          # it follows the size of the squad
		_go("market")
		return true
	var mine: bool = signf(x) == signf(it.x) and absf(x) > 1.05
	if "--talk" in OS.get_cmdline_user_args(): print("GATE %.1f %s %s" % [game.clock, it.ware.what, "through" if mine else "round it"])
	_gate = it.k + 1
	var got: bool = _buy(it.ware) if mine else false
	if _gate >= wares.size(): _fight() if plan.what != "boss" else _boss_comes()          # that was the last one
	return got

func _buy(w: Dictionary) -> bool:
	var s: Squad = game.squad
	if s.total() <= w.price: hold.game.hud.banner(Words.say("arcade.poor"), Color("#ff8a72"), 0.5); return false
	log_.push_back({"wave": wave, "buy": w.what, "price": w.price, "men": s.total(), "for": plan.what})
	bought += 1
	hold.spent += int(w.price)
	game.gate_passed(-int(w.price), s.x, 0.0, true)
	if w.what.begins_with("rank"): game._promoted(int(w.what.right(1))); hold._refit()
	elif Extras.PAID.has(w.what): hold.extras.buy(w.what, signf(s.x)); game.hud.banner(Words.say("arcade.up.%s.0" % w.what) + "!", Color("#ffcf5c"), 0.7); game.audio.play("weapon", 0.8, 2.0)
	else: hold.allies.give(w.what, signf(s.x))
	return true

func _fight() -> void:
	view.fight(); _go("fight"); _queue.clear(); _spit = 0.0; _charge = 0.0; _barrel = 999.0 if _early else 0.1; _early = false; hold.extras.new_wave()
	var n: int = plan.n
	var span := 1.0
	var new_: bool = plan.what != "swarm" and not met.has(plan.what)          # the first of a kind walks in alone, so that it is seen
	var after := 3.0 if new_ else 0.0
	if not met.has(plan.what): met.push_back(plan.what)
	match plan.what:
		"swarm":
			span = 3.0 + n * 0.03
			for i in n: _queue.push_back([span * i / n, "small" if hold.rng.randf() > 0.12 or wave < 3 else "fast"])
		"iron":
			for i in n: _queue.push_back([i * 1.15, "iron"])
			for i in 6 + 2 * wave: _queue.push_back([after + hold.rng.randf_range(0.0, 6.0), "small"])
		"giant":
			for i in n: _queue.push_back([i * 2.4, "big"])
			for i in 6 + 2 * wave: _queue.push_back([after + hold.rng.randf_range(0.0, 6.0), "small"])
	if wave > 1: for q in _queue: q[0] += 1.0          # a breath in which the barrel is the only thing to shoot at
	_queue.sort_custom(func(a, b): return a[0] < b[0])
	if plan.what != "swarm": game.audio.play("roar", 1.1, -3.0)
	if new_: game.hud.banner(Words.say(game.world.words + ".foe." + plan.what), Color("#ff9a4a"), 0.9)

func _thick() -> float: return (SWARM * (0.72 if hold.quirk == "shatter" else 1.0)) if plan.get("what", "") == "swarm" and wave > 2 else 1.0

func _bring(kind: String) -> void:
	var h: Horde = game.horde
	if h.n >= Horde.CAP - 2: return
	var x: float = hold.rng.randf_range(-3.0, 3.0)
	var z: float = -30.0 - hold.rng.randf_range(0.0, 3.0)
	var i := h.n
	h.spawn(kind, x, z)
	h.hp[i] = {"small": hp() * _thick(), "fast": hp() * 0.7 * _thick(), "iron": hp() * IRON, "big": giant_hp()}[kind]
	if hold.quirk == "stone" and wave > 1: h.nerve[i] = {"iron": 1, "big": 2}.get(kind, 1 if hold.rng.randf() < 0.45 else 0)
	if kind == "iron": h.armour[i] = 0.5 * _tough(); h.home[i] = lerpf(x, game.squad.x, 0.4)

## a barrel, one a wave: help for a while, or, once in a run, as many men again. It takes a good part of the squad's fire.
func _roll_in() -> void:
	var kinds := ["tank", "rocket", "heli"]
	if wave == 1: kinds = ["rocket"]
	elif not doubled and wave >= 3 and game.squad.total() <= 30 and hold.rng.randf() < 0.45: kinds = ["double"]; doubled = true
	hold.allies.roll(kinds[hold.rng.randi_range(0, kinds.size() - 1)], k("barrel") * k("bar") * (1.55 if kinds[0] == "double" else (0.5 if wave == 1 else 1.0)))

## may the game stop here for a choice? not while something is about to strike, nor among the gates
func quiet() -> bool:
	if not state in ["fight", "boss"] or t < 2.0 or not hold._balls.is_empty(): return false
	if state == "fight" and _queue.is_empty() and game.horde.n < 25: return false          # the wave is nearly over and brings its own
	for b in hold._brutes: if b.state != "come": return false
	return true

## now and then somebody throws fire, and later one of the chargers comes along
func _trouble(dt: float) -> void:
	_spit += dt; _charge += dt
	if hold.cinders and hold.cinders.burning(): return          # one danger at a time
	if wave >= 3 and _spit > 4.5 and not _queue.is_empty(): _spit = 0.0; hold._throw()
	if wave >= 4 and _charge > 5.0 and _charge < 90.0: _charge = 99.0; hold._bring_brute()

# ---- Ironhorn

func _boss_comes() -> void:
	_go("boss")
	var full: float = hp() * 520.0 * k("boss") * Stages.boss(stage)
	boss = {"x": 0.0, "z": -46.0, "hp": full, "max": full, "hit": 0.0, "angry": false, "throw": 0.0, "call": 2.0, "stomp": 0.0, "sound": 0.0, "kick": 0.0, "rest": 0.0, "torn": 0, "daze": 0.0}
	game.audio.play("roar", 0.75, 3.0); game.fx.shake(0.6); view.boss(true)
	game.hud.banner(Words.say(game.world.words + ".boss"), Color("#ff8a3a"), 1.1)

var _tread := 0.0
func _step_boss(dt: float) -> void:
	if boss.is_empty(): return
	var s: Squad = game.squad
	hold.recover(boss, dt)
	_tread += dt * (2.0 if boss.z < -17.0 else 1.0)
	if _tread > 0.95 and boss.daze <= 0.0: _tread = 0.0; game.audio.play("stomp", 1.0, -4.0)          # one hears it come
	if boss.daze > 0.0: boss.z -= dt * 1.2          # it reels, and does nothing else for a moment
	elif boss.z < -17.0: boss.z += dt * 7.0
	else:
		boss.z = minf(s.front - 1.4, boss.z + dt * (0.62 if boss.angry else 0.42))
		boss.x = move_toward(boss.x, clampf(s.x * 0.6 + sin(t * 0.7), -1.7, 1.7), dt * 1.1)
		boss.throw += dt; boss.call += dt
		if boss.throw > (2.4 if boss.angry else 3.4): boss.throw = 0.0; for k in (3 if boss.angry else 2): hold._throw(Vector3(boss.x + (k - 1) * 0.8, 4.0, boss.z), k)
		if boss.call > 6.5: boss.call = 0.0; for i in 12: _bring("small")
		if boss.z > s.front - 1.8:
			boss.stomp += dt
			if boss.stomp > 0.9: boss.stomp = 0.0; game.audio.play("stomp", 0.8, 2.0); hold.crushed(maxi(2, roundi(s.total() * 0.16)))
	if not boss.angry and boss.hp < boss.max * 0.5:
		boss.angry = true; game.audio.play("roar", 1.1, 3.0); game.fx.shake(0.6); game.hud.banner(Words.say("angry"), Color("#ff8a3a"), 0.8)
	view.boss_hp(boss.hp / boss.max)
	if boss.hp <= 0.0:
		var p := Vector3(boss.x, 1.8, boss.z); boss = {}
		view.boss(false); hold.won(p)

func hurt_boss(d: float, plain := true, x := 99.0) -> void:
	if boss.is_empty(): return
	if plain: d *= game.horde.big; d = maxf(d * 0.2, d - 0.2 * game.horde.hide * _tough())
	boss.hp -= d; hold.react(boss, 2.6, x if x < 50.0 else boss.x)
	game.horde.dealt[game.horde.by] = float(game.horde.dealt.get(game.horde.by, 0.0)) + d

func shot(x: float, a: float, b: float, damage: float) -> bool:
	if boss.is_empty() or absf(x - boss.x) > 1.35 or a > boss.z + 1.0 or b < boss.z - 1.0: return false
	hurt_boss(damage, true, x)
	if game.time > boss.sound: boss.sound = game.time + 0.1; game.audio.play("clank", 0.8, -8.0)
	return true

# ---- the test pilot: --fork=easy|hard|random|fit  --buy=always|never|wave|random|tier|cars

var _mind := {}
func _word(key: String, or_: String) -> String:
	if not _mind.has(key):
		_mind[key] = or_
		for a in OS.get_cmdline_user_args(): if a.begins_with("--%s=" % key): _mind[key] = a.split("=")[1]
	return _mind[key]
var _pick := -9
var _for := ""
## where the pilot wants to stand while screens are coming, or 99
func wish() -> float:
	if not state in ["fork", "market"]: return 99.0
	if state == "market" and _gate >= wares.size(): return 99.0
	var key := "%d %s %d" % [wave, state, _gate]
	if _for != key: _for = key; _pick = _decide()
	return _pick * (1.0 if state == "fork" else 1.95)

func _decide() -> int:
	var s: Squad = game.squad
	if state == "fork":
		var hard := 0 if sides[0].hard else 1
		var k := hard
		match _word("fork", "random"):
			"easy": k = 1 - hard
			"random": k = hold.rng.randi_range(0, 1)
			"fit": k = 0 if _suits(sides[0]) >= _suits(sides[1]) else 1
		return 1 if k == 1 else -1
	var w: Dictionary = wares[_gate]
	var away: int = 0
	if s.total() <= int(w.price) + 1: return away
	var yes := false
	match _word("buy", "random"):
		"always": yes = true
		"random": yes = hold.rng.randf() < 0.4
		"tier": yes = w.what.begins_with("rank")
		"gear": yes = not w.what.begins_with("rank")
		"wave":
			yes = _use(w, s.total()) > 0.0
			if yes and _gate + 1 < wares.size() and s.total() - int(w.price) <= int(wares[_gate + 1].price) + 1: yes = _use(w, s.total()) >= _use(wares[_gate + 1], s.total())
	return w.side if yes else away

## how many seconds this many men of this rank need for that wave
func _secs(what: String, n: int, men: float, r: int) -> float:
	var hard: float = 0.56 * float(Hold.RANKS[r - 1][2]) * pow(1.75, hold.up.heavy)
	var shots: float = maxf(1.0, men) * 3.4 * float(Hold.RANKS[r - 1][1]) * 0.7 * pow(1.45, hold.up.fast)
	match what:
		"swarm": return n * ceilf(hp() * SWARM / (hard * Hold.against_small(r))) / shots / 1.7
		"iron": return n * hp() * IRON / maxf(hard * 0.15, hard - 0.5 * float(Hold.PIERCE[r - 1])) / shots
		"giant": return n * giant_hp() / (hard * float(Hold.AGAINST_BIG[r - 1])) / shots
	return hp() * 520.0 * Stages.boss(stage) / maxf(hard * 0.2, hard * float(Hold.AGAINST_BIG[r - 1]) - 0.2 * float(Hold.PIERCE[r - 1])) / shots * 0.45

func _suits(o: Dictionary) -> float:
	return int(o.men) - maxf(0.0, _secs(o.what, o.n, game.squad.total() + int(o.men), game.squad.rank) - 10.0) * 2.5

## what a purchase is worth against the wave that is coming, less the men it costs
func _use(w: Dictionary, men: int) -> float:
	var r: int = game.squad.rank
	var now := maxf(0.0, _secs(plan.what, plan.n, men, r) - 10.0) * 2.5
	var left := men - int(w.price)
	var thin := maxf(0.0, 10.0 - left) * k("few")          # too few to stand in the way of a wave
	now -= thin
	if w.what.begins_with("rank"):
		return now - maxf(0.0, _secs(plan.what, plan.n, left, r + 1) - 10.0) * 2.5 - int(w.price) + (12.0 if r == 1 else 20.0)          # a rank stays, and Ironhorn is known to come
	if Extras.PAID.has(w.what):          # it stays for the rest of the run, and some waves need it more than others
		var lasts: float = clampf((8.0 - wave) / 5.0, 0.35, 1.0)
		var fits: float = {"laser": {"swarm": 2.0, "iron": 9.0, "giant": 6.0, "boss": 4.0}, "sentry": {"swarm": 6.0, "iron": 0.0, "giant": 3.0, "boss": 4.0}, "shield": {"swarm": 1.0, "iron": 3.0, "giant": 3.0, "boss": 6.0}}[w.what][plan.what]
		return k("like") * lasts + fits - int(w.price) - thin
	var ease_: float = {"tank": {"swarm": 0.85, "iron": 0.75, "giant": 0.3, "boss": 0.7}, "rocket": {"swarm": 0.5, "iron": 0.95, "giant": 0.9, "boss": 0.95}, "heli": {"swarm": 0.45, "iron": 0.85, "giant": 0.85, "boss": 0.9}}[w.what][plan.what]
	return now - maxf(0.0, _secs(plan.what, plan.n, left, r) * ease_ - 10.0) * 2.5 - int(w.price)
