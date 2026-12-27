class_name Siege
extends Node3D
## The plan of a run on the bridge: the waves of this stage and Ironhorn. Three things ask something of the player, each of them one question:
##   the gift    a card after every wave, and when the gems are full: more men, or stronger ones? The wave that comes next stands above the cards.
##   the gate    twice in a stage: give up men for a better rank? There is always a way round.
##   the barrel  fire at it or at the aliens? A tank early on, and towards the end, hard to open, an air strike.
## The waves are the same every time a stage is tried, so that what was learnt in one try helps in the next.
## A swarm calls for many men, ironhides shrug off weak bullets and call for a higher rank, giants call for both.

const RUN := 10.5                 # how fast the screens come, metres a second
const KINDS := ["swarm", "iron", "giant"]
const HP := [0.0, 0.7, 1.1, 1.8, 2.7, 3.7, 4.8, 4.8]        # one demon of the swarm, wave by wave
var hold
var game
var stage := 1
var last := 6                     # the waves of this stage
var wave := 0                     # 1..last, then the boss
var state := "calm"               # calm, market, fight, boss
var t := 0.0                      # seconds in this state
var plan := {}                    # the wave that is here: {what, n}
var waves: Array = []             # all of this stage, the boss last
var wares: Array = []             # the ranks for sale, the nearer first: {what, price, side}
var _gate := 0                    # which of them comes next
var _early := false
var met: Array = []               # the kinds this run has already seen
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
	met.clear(); _gate = 0; _gates = 0; _early = false; _later.clear()
	wave = 0; plan = {}; wares = []; log_.clear(); _queue.clear(); _screens.clear(); bought = 0; boss = {}
	stage = Stages.now(); last = Stages.waves(stage); _draw_waves()
	view.clear(); _go("calm")

## one fight on its own, for the simulation: --lab=wave,what,how many times as large,men,rank,ware
var _lab: PackedStringArray = []
func _lab_begin() -> void:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--lab="): _lab = a.trim_prefix("--lab=").split(",")
	if _lab.is_empty(): return
	wave = int(_lab[0]); plan = {"what": _lab[1], "n": 1 if _lab[1] == "boss" else roundi(amount(_lab[1], wave) * float(_lab[2]))}
	game.squad.add(int(_lab[3]) - game.squad.total()); game.squad.promote(int(_lab[4])); hold._refit(); game.squad.x = 2.0
	for w in _lab[5].split("+"):
		if Extras.PAID.has(w): hold.extras.buy(w, 1.0)
		elif w.begins_with("roll-"): hold.allies.roll(w.trim_prefix("roll-"), 30.0)
		elif hold.UPS.has(w): hold.up[w] = 2
		elif w != "none": hold.allies.call_in(w, 2.0)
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
static var _t := {"much": 1.4, "join0": 7.0, "join": 2.2, "trickle": 0.35, "hp": 2.2, "tier2": 0.44, "tier3": 0.55, "boss": 1.15, "tank": 2.0, "strike": 5.6, "hard": 0.0, "small2": 0.55, "small3": 0.33, "few": 1.0, "join2": 0.8, "join3": 0.65, "third": 0.33}
static var _read := false
static func k(name: String) -> float:
	if not _read:
		_read = true
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--tune="): for q in a.trim_prefix("--tune=").split(","): _t[q.split(":")[0]] = float(q.split(":")[1])
	return _t[name]

# ---- what comes

static func amount(what: String, w: int) -> int:
	match what:
		"swarm": return roundi((36.0 + 17.0 * w) * k("much"))
		"iron": return roundi((2.4 + 1.3 * w) * k("much"))
	return roundi((0.8 + 0.5 * w) * k("much") * (0.72 if w <= 3 else 1.0))

## the waves of this stage. Every one shows the whole family before the boss: first the swarm, then those in armour and a giant, and at the end the flood
func _draw_waves() -> void:
	var r := RandomNumberGenerator.new(); r.seed = 977 * stage + 5
	var new_: Array = ["iron", "giant"] if r.randf() < 0.5 else ["giant", "iron"]
	waves = [{"what": "swarm", "n": 20}]
	for w in range(2, last + 1):
		var what: String
		if w == 2: what = "swarm"
		elif w < 5: what = new_[w - 3]
		elif w == last: what = "swarm"
		else: what = KINDS.filter(func(q): return q != waves[-1].what)[r.randi_range(0, 1)]
		waves.push_back({"what": what, "n": maxi(1, roundi(amount(what, w) * Stages.crowd(stage) * _few(what)))})
	waves.push_back({"what": "boss", "n": 1})

## the wave after this one, as the card screen shows it
func coming() -> Dictionary: return waves[mini(wave, waves.size() - 1)]

## a few men follow after every wave, whatever was chosen; in the first two stages, where there are no gifts yet, as many as a gift would bring
func followers() -> int: return joiners() if stage < 3 else maxi(2, roundi(joiners() * k("trickle")))
## how many men a gift brings
func joiners() -> int: return maxi(3, roundi((k("join0") + k("join") * maxi(1, wave)) * [1.0, mild(k("join2")), mild(k("join3"))][game.squad.rank - 1]))          # good soldiers are hard to find

## what an elite gives up is felt only half in the first two stages, where the trade is being learnt
static func mild(v: float) -> float: return (1.0 + v) * 0.5 if Stages.now() < 3 else v

## the first stages only introduce them
func _few(what: String) -> float: return 1.0 if stage > 2 or what == "swarm" else 0.7

func price(what: String) -> int:
	return maxi(4, roundi(game.squad.total() * k("tier2") * (0.8 if stage < 3 else 1.0))) if what == "rank2" else maxi(8, roundi(game.squad.total() * k("tier3") * (0.8 if stage < 3 else 1.0)))          # quantity for quality: a good part of the squad goes

## twice in a stage, and only when there is a rank to rise to and men enough to pay for it; if there are not, the gate comes a wave later
const GATES := 2
var _gates := 0
func _due() -> bool:
	if _gates >= GATES or game.squad.rank > 2: return false
	if wave < ([2, 4] if last < 5 else [3, 5])[_gates]: return false
	return game.squad.total() >= price("rank%d" % (game.squad.rank + 1)) + 3

func _draw_wares() -> void:
	var what := "rank%d" % (game.squad.rank + 1)
	wares = [{"what": what, "price": price(what), "side": 1 if hold.rng.randf() < 0.5 else -1}]; _gates += 1

# ---- the run

func step(dt: float) -> void:
	t += dt
	if not _later.is_empty(): var o: Array = _later.pop_front(); _set_up(o[0], o[1])
	for it in _screens.duplicate():
		it.z += RUN * dt
		if it.used and it.z > 5.0: _screens.erase(it)
	match state:
		"calm":
			if t > (0.4 if wave == 0 else 0.9):
				if wave == 0: _lab_begin()
				if not _lab.is_empty(): return
				if wave > 0: hold._join(followers())
				plan = waves[mini(wave, last)]; wave += 1; view.next(plan)
				if _due(): _market(-52.0); _go("market")
				elif wave == 1: _fight()
				else: wares.clear(); _go("market")
		"market":
			if wares.is_empty() and t > 1.1: _fight() if plan.what != "boss" else _boss_comes()          # nothing is for sale this time
			elif not _early and rolls() and (wares.is_empty() and t > 0.4 or not _screens.is_empty() and _screens[-1].z > -2.2 * RUN): _early = true; _roll_in()          # it sets out while the gate comes by, so that it is in reach when the wave is
		"fight":
			if hold.ceasefire: t -= dt; return          # nobody else sets foot on the bridge while the sky fires at it
			while not _queue.is_empty() and _queue[0][0] <= t: _bring(_queue.pop_front()[1])
			_trouble(dt)
			if _queue.is_empty() and game.horde.n == 0 and hold._brutes.is_empty() and hold._balls.is_empty(): _won_wave()
		"boss": _step_boss(dt)

func _won_wave() -> void:
	if not _lab.is_empty(): hold.over = "held"; game.win(); return
	log_.push_back({"wave": wave, "left": game.squad.total(), "took": snappedf(t, 0.1)})
	view.done(wave)
	_go("calm")
	hold.after_wave()

func _market(z: float) -> void:
	_draw_wares(); _gate = 0
	_later.clear()
	for k in wares.size(): _later.push_back([k, z - 17.0 * k])          # each in a frame of its own

func _set_up(k: int, z: float) -> void:
	game.perf.mark("offer")
	var it: Dictionary = game.gates.gate(0, 0.0, 2.15 * wares[k].side, 1.05, z)
	it["siege"] = "market"; it["k"] = k; it["ware"] = wares[k]; view.dress(it, wares[k]); _screens.push_back(it)
var _later: Array = []

## the gate has reached the squad
func passed(it: Dictionary) -> bool:
	var x: float = game.squad.x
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
	game._promoted(int(w.what.right(1))); hold._refit()
	return true

func _fight() -> void:
	view.fight(); _go("fight"); _queue.clear(); _spit = 0.0; _charge = 0.0; _early = false; hold.extras.new_wave()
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
	if game.horde.strings:          # the ship lowers them by groups; the first of a stage close by, so that nobody misses what they are
		var c := 0; var at := 0.0
		for q in _queue: if q[1] in ["small", "fast"]: at = q[0] if c % Strings.GROUP == 0 else at; q[0] = at; c += 1
		if wave == 1:
			for q in _queue: q[0] += 2.6
			_first = true; for i in Strings.GROUP - 1: _bring("small")
			_first = false
		game.horde.strings._load = -1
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
	if h.strings: h.strings.lower(i, kind in ["iron", "big"], -17.0 if _first else -30.0, 1.75 if _first else 0.95)
	if hold.quirk == "stone" and wave > 1: h.nerve[i] = {"iron": 1, "big": 2}.get(kind, 1 if hold.rng.randf() < 0.45 else 0)
	if kind == "iron": h.armour[i] = 0.5 * _tough(); h.home[i] = lerpf(x, game.squad.x, 0.4)

## two barrels in a stage. The tank comes with the second wave and gives way soon; the air strike comes towards the end, in one stage with the last
## wave and in the next with the boss, and takes nearly all the fire there is
func rolls() -> String:
	if wave == 2: return "golem" if game.world.creatures.has("golem") else "tank"
	if wave == last + (stage + 1) % 2: return HoldAllies.striker(stage)
	return ""

func _roll_in() -> void:
	var what := rolls()
	hold.allies.roll(what, k("tank" if what in ["tank", "golem"] else "strike"))

## may the game stop here for a choice? not while something is about to strike, nor among the gates
func quiet() -> bool:
	if not state in ["fight", "boss"] or t < 2.0 or hold.ceasefire or not hold._balls.is_empty(): return false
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
	_early = false
	var full: float = hp() * 520.0 * k("boss") * Stages.boss(stage)
	boss = {"x": 0.0, "z": -46.0, "hp": full, "max": full, "hit": 0.0, "angry": false, "throw": 0.0, "call": 2.0, "stomp": 0.0, "sound": 0.0, "kick": 0.0, "rest": 0.0, "torn": 0, "daze": 0.0}
	game.audio.play("roar", 0.75, 3.0); game.fx.shake(0.6); view.boss(true)
	game.hud.banner(Words.say(game.world.words + ".boss"), Color("#ff8a3a"), 1.1)

var _tread := 0.0
var _first := false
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
	if game.time > boss.sound: boss.sound = game.time + 0.1; game.audio.play("hit_boss")
	return true

# ---- the test pilot: --buy=always|never|wave|random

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
	if state != "market" or _gate >= wares.size(): return 99.0
	var key := "%d %s %d" % [wave, state, _gate]
	if _for != key: _for = key; _pick = _decide()
	return _pick * 1.95

func _decide() -> int:
	var s: Squad = game.squad
	var w: Dictionary = wares[_gate]
	var away: int = 0
	if s.total() <= int(w.price) + 1: return away
	var yes := false
	match _word("buy", "random"):
		"always": yes = true
		"random": yes = hold.rng.randf() < 0.4
		"wave": yes = _use(w, s.total()) > 0.0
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

## what a purchase is worth against the wave that is coming, less the men it costs
func _use(w: Dictionary, men: int) -> float:
	var r: int = game.squad.rank
	var now := maxf(0.0, _secs(plan.what, plan.n, men, r) - 10.0) * 2.5
	var left := men - int(w.price)
	var thin := maxf(0.0, 10.0 - left) * k("few")          # too few to stand in the way of a wave
	now -= thin
	return now - maxf(0.0, _secs(plan.what, plan.n, left, r + 1) - 10.0) * 2.5 - int(w.price) + (20.0 if r == 1 else 24.0)          # a rank stays, and Ironhorn is known to come

## what a card is worth to one who looks at the wave that comes next
func likes(u: String) -> float:
	var c := coming(); var men: int = game.squad.total(); var r: int = game.squad.rank
	if u == "men": return 9.0 * clampf((_secs(c.what, c.n, men, r) - 6.0) / 8.0, 0.0, 1.0) + 14.0 * exp(-men / 12.0)
	return 6.0 * float({"laser": {"iron": 1.5, "giant": 1.4, "boss": 1.2}, "sentry": {"swarm": 1.4}, "shield": {"boss": 1.3, "swarm": 0.5}, "pierce": {"swarm": 1.5}, "boom": {"swarm": 1.5}, "heavy": {"iron": 1.5, "boss": 1.4}}.get(u, {}).get(c.what, 1.0))
