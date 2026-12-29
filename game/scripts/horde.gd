class_name Horde
extends Node3D
## The advancing crowd. Plain arrays instead of nodes, so hundreds stay cheap.

signal died(x: float, y: float, z: float, kind: int, size: float)
signal touched(i: int)

const CAP := 260
var dead: Array = []         # [x, z, size, phase, step, age, side]: thrown back and burning away
var card: CrowdMesh
var iron: CrowdMesh           # those in armour, in a picture of their own
var great: CrowdMesh         # giants, where a country has a picture of theirs
var fall: CrowdMesh          # his drawn fall, for the nearest dead; the rest are simply thrown back
var wrecks: Wrecks            # the strong ones coming apart
const FALLS := 22
var falling := 0
const GW := 9
const GH := 74
const CX := 1.1
const X0 := -4.95
const Z0 := -68.0
const LANE := 3.2
const LOD_Z := -11.0
const FAR_Z := -27.0

var game
var n := 0
var px := PackedFloat32Array()
var pz := PackedFloat32Array()
var home := PackedFloat32Array()
var hp := PackedFloat32Array()
var hit := PackedFloat32Array()
var phase := PackedFloat32Array()
var size := PackedFloat32Array()
var speed := PackedFloat32Array()
var kind := PackedInt32Array()
var head := PackedInt32Array()
var link := PackedInt32Array()
var burn := PackedFloat32Array()       # seconds left on fire, and in frost
var cold := PackedFloat32Array()
var armour := PackedFloat32Array()     # what every plain bullet loses on this one's hide
const BOUGHT := ["tank", "golem", "heli", "plane", "rocket"]          # what is paid for hardly dents iron: that takes better soldiers
const BULLETS := ["gun", "pierce", "bounce", "split", "shatter"]
var rush := 1.0                        # everyone's speed at once
var hide := 1.0                         # how much of that armour still counts: better soldiers shoot through it
var big := 1.0                          # how much more a bullet does to a giant
var small := 1.0                        # and to one of a swarm
var by := "gun"                       # who gets the credit for damage done now, for games that ask
var dealt := {}
var was_cold := false                  # about the last one that fell
var was_lit := false
var last_hard := false
var bite := 2.6                        # how deep behind the front they still reach someone
var tag := PackedInt32Array()          # members of a planned wave, and the two ends of their path across the road
var from_x := PackedFloat32Array()
var to_x := PackedFloat32Array()
var stone := PackedFloat32Array()     # seconds a gargoyle still stands as stone, and how often it will turn into it again
var nerve := PackedInt32Array()
var kick := PackedFloat32Array()      # how far a hit that did not kill has thrown it, to the left or the right
var rest := PackedFloat32Array()      # when the next one may show: under steady fire it jolts again and again, and never stands still
var full := PackedFloat32Array()      # its strength before the first hit
var torn := PackedInt32Array()        # 0 whole, 1 below two thirds, 2 below one third
var sear := PackedFloat32Array()      # how brightly it still glows where the beam burnt it
var daze := PackedFloat32Array()      # seconds a giant still reels after that
var _rock := false                     # whether anybody here does
const STONE := 1.7
const BREAKS := ["tank", "golem", "heli", "plane", "rocket", "drum", "boom", "laser"]          # what stone doesn't stop
var kinds: Array = []
var kind_id := {}
var near: Array[CrowdMesh] = []
var far: Array[CrowdMesh] = []
var tiny: Array[CrowdMesh] = []      # a third, very light shape for those deep in the haze, where a world has one
var _shape := PackedInt32Array()
var _tile := PackedFloat32Array()
var _step := PackedFloat32Array()

## the step of an armoured one: each has its own, out of those the shader never turns over, so that the shield stays on the side it is painted on
func _lead(i: int) -> float: var p := phase[i] * 9.0; return (floorf(p) + 0.52 + 0.46 * (p - floorf(p))) / 9.13

func setup(g, world: Dictionary, mat: Material) -> void:
	game = g
	px.resize(CAP); pz.resize(CAP); home.resize(CAP); hp.resize(CAP); hit.resize(CAP)
	phase.resize(CAP); size.resize(CAP); speed.resize(CAP); kind.resize(CAP); link.resize(CAP); burn.resize(CAP); cold.resize(CAP); armour.resize(CAP); kick.resize(CAP); rest.resize(CAP); full.resize(CAP); torn.resize(CAP); daze.resize(CAP); sear.resize(CAP); stone.resize(CAP); nerve.resize(CAP); tag.resize(CAP); cord.resize(CAP); held.resize(CAP); drop.resize(CAP); fallen.resize(CAP); from_x.resize(CAP); to_x.resize(CAP)
	head.resize(GW * GH)
	for name in world.monsters:
		kind_id[name] = kinds.size()
		var k: Dictionary = world.monsters[name]
		kinds.push_back(k)
		_shape.push_back(int(k.shape)); _tile.push_back(k.tile); _step.push_back(k.step)
	var shapes := 0
	for s in _shape:
		shapes = maxi(shapes, s + 1)
	wrecks = Wrecks.new(); add_child(wrecks); wrecks.setup(game)
	if world.has("monster_cards"):
		card = Cards.make(game, self, world.monster_cards.merged({"strung": 1} if world.has("threads") else {}), CAP, -2)
		if world.has("trial"): iron = Cards.make(game, self, world.trial.brute, 40, -2)
		if world.has("giant_cards"): great = Cards.make(game, self, world.giant_cards, 40, -2)
		if world.has("threads"): strings = Strings.new(); add_child(strings); strings.setup(game, self, world)
		if world.has("monster_fall"): fall = Cards.make(game, self, world.monster_fall, FALLS + (30 if strings else 0), -3)
		return
	if world.has("monster_people"):       # with hide, muscle and a charge of their own (tools/crowdify.py)
		var all := [near, far, tiny]
		for s in shapes:
			for lod in 3:
				var path: String = world.monster_people + "foe_%d_%d.vmesh" % [s, lod]
				all[lod].push_back(CrowdMesh.make(self, VMesh.load_mesh(path).mesh, VMesh.skin(game, path, world.monster_people + "foe_%d.webp" % s, "charger"), [90, CAP, CAP][lod]))
		return
	for s in shapes:
		near.push_back(CrowdMesh.make(self, GMesh.load_mesh(world.monster_mesh % [s, 0]), mat, 90))
		far.push_back(CrowdMesh.make(self, GMesh.load_mesh(world.monster_mesh % [s, 1]), mat, CAP))
		if FileAccess.file_exists(world.monster_mesh % [s, 2]): tiny.push_back(CrowdMesh.make(self, GMesh.load_mesh(world.monster_mesh % [s, 2]), mat, CAP))

var strings: Strings            # where the creatures are puppets
var cord := PackedInt32Array()       # on which of the ship's lines; which puppeteer holds it (his phase); seconds until it runs, and how long it comes down
var held := PackedFloat32Array()
var drop := PackedFloat32Array()
var fallen := PackedFloat32Array()
var last_phase := 0.0

func clear() -> void:
	if wrecks: wrecks.clear()
	if strings: strings.fresh()
	n = 0; dead.clear(); falling = 0; dealt.clear(); by = "gun"; rush = 1.0; bite = 2.6

func spawn(kind_name: String, x: float, z: float, hp_scale := 1.0) -> void:
	if n >= CAP:
		return
	var k: int = kind_id[kind_name]
	var d: Dictionary = kinds[k]
	var i := n
	n += 1
	px[i] = x; pz[i] = z; home[i] = x; tag[i] = 0; burn[i] = 0.0; cold[i] = 0.0; armour[i] = 0.0; stone[i] = 0.0; nerve[i] = 0; kick[i] = 0.0; rest[i] = 0.0; full[i] = 0.0; torn[i] = 0; daze[i] = 0.0; sear[i] = 0.0; cord[i] = -1; held[i] = -1.0; drop[i] = 0.0; fallen[i] = 1.0
	hp[i] = d.hp * hp_scale; hit[i] = 0.0
	phase[i] = game.rng.randf(); size[i] = d.size * game.rng.randf_range(0.9, 1.12)
	speed[i] = d.speed * game.rng.randf_range(0.9, 1.1); kind[i] = k

func spawn_group(kind_name: String, count: int, rows: int, z := -46.0, half := 3.0, cx := 0.0, hp_scale := 1.0) -> void:
	var per := ceili(float(count) / rows)
	for i in count:
		var r := i / per
		var c := i % per
		var x: float = cx + (-half + 2.0 * half * (c + 0.5) / per) + game.rng.randf_range(-0.25, 0.25)
		spawn(kind_name, clampf(x, -3.25, 3.25), z - r * 1.15 + game.rng.randf_range(-0.35, 0.35), hp_scale)

func damage(i: int, amount: float) -> bool:
	if hp[i] <= 0.0 or drop[i] > Strings.JERK and amount < 9000.0:          # nothing reaches one that still hangs in the air
		return false
	if by in BULLETS and armour[i] <= 0.0: amount *= big if size[i] > 1.5 else small
	if armour[i] > 0.0:
		if by in BULLETS: amount = maxf(amount * 0.15, amount - armour[i] * hide)
		elif by in BOUGHT: amount *= 0.12
	if full[i] <= 0.0: full[i] = hp[i]
	if stone[i] > 0.0 and amount < 9000.0 and not by in BREAKS: hit[i] = 0.25; _react(i); return false
	if nerve[i] > 0 and amount < 9000.0 and not by in BREAKS:
		nerve[i] -= 1; stone[i] = STONE * game.rng.randf_range(0.85, 1.15); _rock = true; amount = minf(amount, hp[i] * 0.45)
		game.audio.play("clank", 1.35, -13.0)
	if game.arcade: dealt[by] = float(dealt.get(by, 0.0)) + minf(amount, hp[i])
	hp[i] -= amount
	hit[i] = 1.0
	if hp[i] > 0.0 and not by in STEADY: game.audio.play("hit_giant" if size[i] > 1.5 else ("hit_plate" if armour[i] > 0.0 else "hit"))
	if hp[i] <= 0.0:
		var what := "armour" if armour[i] > 0.0 else ("giant" if size[i] > 1.5 else "")
		if what != "" and pz[i] > -40.0 and wrecks.fall(what, px[i], pz[i], size[i] * (1.22 if what == "giant" else 1.0), _lead(i) if what == "armour" else phase[i]): pass
		elif card and dead.size() < 48 and armour[i] <= 0.0: _fell(i)
		last_hard = armour[i] > 0.0; was_cold = cold[i] > 0.0; was_lit = burn[i] > 0.0; last_phase = phase[i]
		died.emit(px[i], 0.5 * size[i], pz[i], kind[i], size[i])
		return true
	_react(i)
	return false

static func glowing(k: float) -> Color: return Color(1.0 + 0.9 * k, 1.0 - 0.15 * k, 1.0 - 0.55 * k)

const STEADY := ["fire", "acid", "frost"]          # what eats away at them without a blow
## it was hit and still stands: it jolts, splinters fly, and the big ones crack and reel as they weaken
func _react(i: int) -> void:
	if by in STEADY: return
	var giant := size[i] > 1.5
	var heavy := giant or armour[i] > 0.0
	var side := 1.0 if game.rng.randf() < 0.5 else -1.0
	var p := Vector3(px[i] + game.rng.randf_range(-0.22, 0.22) * size[i], size[i] * game.rng.randf_range(0.7, 1.25), pz[i] + 0.5)
	if heavy:
		var t := 0 if hp[i] > full[i] * 0.66 else (1 if hp[i] > full[i] * 0.33 else 2)
		if t > torn[i]:
			torn[i] = t; kick[i] = side * (1.7 if giant else 1.3); rest[i] = game.time + 0.45
			if giant: daze[i] = 0.55
			game.audio.play("growl" if giant else "plate_break")
			game.fx.chip(p, size[i] * 0.8, giant); game.fx.struck(p, size[i] * 1.5)
			return
	if game.time < rest[i]: return
	kick[i] = side * (0.85 if heavy else 1.0); rest[i] = game.time + (0.3 if heavy else 0.2)
	if heavy: game.fx.struck(p, size[i] * 0.95)
	if heavy or game.rng.randf() < 0.4: game.fx.chip(p, size[i] * (0.62 if heavy else 0.5))

## the nearest get the whole drawn fall, those far off or beyond the limit the quick one
func _fell(i: int) -> void:
	var full: bool = fall != null and falling < ([FALLS, 14, 9, 6][mini(game.perf.step, 3)]) and pz[i] > -31.0
	if full: falling += 1
	dead.push_back([px[i], pz[i], size[i], phase[i], _step[kind[i]], 0.0, full])

## a stretch of crowd filling one lane, `per_m` monsters for every metre of road
func fill(kind_name: String, z_near: float, z_far: float, per_m: float, cx: float, half: float, hp_scale: float) -> void:
	var count := int((z_near - z_far) * per_m)
	for i in count:
		var z: float = z_near - (i + game.rng.randf()) / per_m
		var seat := fmod(i * 0.618034, 1.0) * 2.0 - 1.0          # spreads neighbours apart instead of clumping
		spawn(kind_name, clampf(cx + seat * half + game.rng.randf_range(-0.12, 0.12), -LANE, LANE), z, hp_scale)

func step(dt: float, moved: float, crew_x: float, crew_front: float, crew_half: float) -> void:
	wrecks.step(dt, moved)
	for k in range(dead.size() - 1, -1, -1):
		var d: Array = dead[k]
		var full: bool = d.size() > 6 and d[6]
		d[5] += dt / (0.78 if full else 0.42)
		d[1] += moved - dt * (4.2 * maxf(0.0, 1.0 - 1.6 * d[5]) if full else 5.0 * (1.0 - d[5]))
		if d[5] >= 1.0:
			if full: falling -= 1
			dead.remove_at(k)
	# drop the dead, move the rest, and file everyone by place for the shots
	var i := 0
	while i < n:
		if hp[i] <= 0.0 or pz[i] > 4.5:
			n -= 1
			px[i] = px[n]; pz[i] = pz[n]; home[i] = home[n]; hp[i] = hp[n]; hit[i] = hit[n]
			phase[i] = phase[n]; size[i] = size[n]; speed[i] = speed[n]; kind[i] = kind[n]; tag[i] = tag[n]; burn[i] = burn[n]; cold[i] = cold[n]; armour[i] = armour[n]; stone[i] = stone[n]; nerve[i] = nerve[n]; kick[i] = kick[n]; rest[i] = rest[n]; full[i] = full[n]; torn[i] = torn[n]; daze[i] = daze[n]; sear[i] = sear[n]; cord[i] = cord[n]; held[i] = held[n]; drop[i] = drop[n]; fallen[i] = fallen[n]; from_x[i] = from_x[n]; to_x[i] = to_x[n]
			continue
		i += 1
	head.fill(-1)
	var fade := dt * 7.0
	if strings and dt > 0.0: strings.step(dt)
	for j in n:
		var h := hit[j]
		if drop[j] > 0.0: drop[j] -= dt; pz[j] += moved; hit[j] = 0.0; continue
		if kick[j] != 0.0: kick[j] = move_toward(kick[j], 0.0, dt * (4.0 if size[j] > 1.5 else 5.5))
		if stone[j] > 0.0:
			stone[j] -= dt
			var c0 := int((px[j] - X0) / CX) + GW * int(pz[j] - Z0)
			if c0 >= 0 and c0 < GW * GH: link[j] = head[c0]; head[c0] = j
			hit[j] = maxf(0.0, h - fade); pz[j] += moved
			if pz[j] > crew_front and pz[j] < crew_front + bite and absf(px[j] - crew_x) < crew_half + 0.45: touched.emit(j)
			continue
		var z := pz[j] + (moved + speed[j] * dt * rush * (0.45 if cold[j] > 0.0 else 1.0)) * (1.0 - (0.72 if armour[j] <= 0.0 and size[j] < 1.5 else 0.2) * h)          # the heavy ones hardly slow down under fire
		if sear[j] > 0.0: sear[j] = maxf(0.0, sear[j] - dt * 0.9)
		if daze[j] > 0.0: daze[j] -= dt; z = pz[j] + moved - dt * 1.3
		var x := px[j]
		var want := home[j]
		if z > -9.0 and tag[j] == 0:            # close enough to go for the squad wherever it stands
			var pull := clampf((z + 9.0) / 6.0, 0.0, 1.0)
			want = lerpf(want, crew_x + (home[j] - crew_x) * 0.3, pull)
		x += clampf(want - x, -1.0, 1.0) * dt * 3.0
		var c := int((x - X0) / CX) + GW * int(z - Z0)
		if c >= 0 and c < GW * GH:
			var o := head[c]
			if o >= 0:       # step away from whoever already stands here
				var dx := x - px[o]
				if absf(dx) < 0.6 and absf(z - pz[o]) < 0.7:
					x += (0.9 if dx >= 0.0 else -0.9) * dt
					z -= dt * 0.7
			link[j] = o
			head[c] = j
		x = clampf(x, -3.2, 3.2)
		px[j] = x; pz[j] = z
		hit[j] = maxf(0.0, h - fade)
		if z > crew_front and z < crew_front + bite and absf(x - crew_x) < crew_half + 0.45:
			touched.emit(j)

func draw() -> void:
	for m in near: m.begin()
	for m in tiny: m.begin()
	for m in far: m.begin()
	var sh: CrowdMesh = game.ground
	if card:
		card.begin(); if iron: iron.begin()
		if great: great.begin()
		var all := pz
		var quick: Array = dead
		if fall:
			fall.begin()
			var slow: Array = dead.filter(func(d): return d.size() > 6 and d[6])
			quick = dead.filter(func(d): return not (d.size() > 6 and d[6]))
			var zs := PackedFloat32Array(); for d in slow: zs.push_back(d[1])
			for j in Cards.far_first(zs, slow.size()):
				var d: Array = slow[j]
				fall.put(d[0], 0.0, d[1], d[2], 1.0, 0.0, maxf(0.01, d[5]), 0.15 * maxf(0.0, 1.0 - 3.0 * d[5]), d[3], 0.0)
				if d[5] < 0.7 and d[1] > -34.0: sh.put(d[0], 0.025, d[1], d[2] * 1.3, 1.0, 0.0, 0.0, 0.0, 0.0, 0.5 * (1.0 - d[5]))
			if strings:          # those who still hang, limp, and those who are just being jerked awake
				for j in n:
					if drop[j] <= 0.0 or armour[j] > 0.0 or size[j] > 1.5: continue
					var at := strings.place(j); var limp := drop[j] > Strings.JERK; var swing := 0.5 * sin(game.time * 3.4 + phase[j] * 6.0) if limp else 0.0
					var hop: float = 0.0 if limp else 0.35 * sin(3.14 * drop[j] / Strings.JERK)
					fall.put(at.x, at.y + hop - (0.19 if limp else 0.05) * size[j], at.z, size[j], 1.0, 0.0, Strings.LIMP if limp else Strings.TUG, swing, phase[j], 0.0)
					if at.y < 3.0: sh.put(at.x, 0.025, pz[j], size[j] * 1.35, 1.0, 0.0, 0.0, 0.0, 0.0, 0.6 * (1.0 - at.y / 3.0))
			fall.finish()
		if not quick.is_empty():
			all = pz.slice(0, n)
			for d in quick: all.push_back(d[1])
		for j in Cards.far_first(all, n + quick.size()):
			if j >= n:
				var d: Array = quick[j - n]
				card.put(d[0], 0.0, d[1], d[2], 1.0, 0.0, maxf(0.01, d[5]), 0.35, d[3], d[4])
				card.dye(Color.WHITE)
				continue
			if drop[j] > 0.0:
				if armour[j] <= 0.0 and size[j] < 1.5: continue
				var at := strings.place(j)
				if armour[j] > 0.0: iron.put(at.x, at.y, at.z, size[j], 1.0, 0.0, 0.0, 0.4 * sin(game.time * 3.0), _lead(j), 0.02); iron.dye(Color.WHITE)
				else: great.put(at.x, at.y, at.z, size[j] * 1.22, 1.0, 0.0, 0.0, 0.2 * sin(game.time * 2.0), phase[j], 0.02); great.dye(Color.WHITE)
				continue
			if torn[j] > 0:
				var what := "armour" if armour[j] > 0.0 else ("giant" if size[j] > 1.5 else "")
				if wrecks.has(what):
					var tone := glowing(sear[j]) if sear[j] > 0.0 else Color(1.0, 0.7, 0.45) if burn[j] > 0.0 else (Color(0.6, 0.85, 1.0) if cold[j] > 0.0 else Color.WHITE)
					var pace: float = (5.0 if what == "armour" else _step[kind[j]]) * (0.45 if cold[j] > 0.0 or daze[j] > 0.0 else 1.0)
					wrecks.hurt(what, px[j], pz[j], size[j] * (1.22 if what == "giant" else 1.0), kick[j], _lead(j) if what == "armour" else phase[j], 0.0 if stone[j] > 0.0 else pace, torn[j], tone)
					if pz[j] > -34.0: sh.put(px[j], 0.025, pz[j], size[j] * 1.6, 1.0, 0.0, 0.0, 0.0, 0.0, 0.62)
					continue
			if armour[j] > 0.0 and iron:
				iron.put(px[j], 0.0, pz[j], size[j], 1.0, 0.0, 0.0, kick[j], _lead(j), 0.0 if stone[j] > 0.0 else 5.0 * (0.45 if cold[j] > 0.0 else 1.0))
				iron.maim(0.45 * torn[j])
				iron.dye(glowing(sear[j]) if sear[j] > 0.0 else Color(1.0, 0.7, 0.45) if burn[j] > 0.0 else (Color(0.6, 0.85, 1.0) if cold[j] > 0.0 else Color.WHITE))
				if pz[j] > -34.0: sh.put(px[j], 0.025, pz[j], size[j] * 1.7, 1.0, 0.0, 0.0, 0.0, 0.0, 0.65)
				continue
			var who: CrowdMesh = great if great and size[j] > 1.5 else card
			who.put(px[j], 0.0, pz[j], size[j] * (1.22 if size[j] > 1.5 else 1.0), 1.0, 0.0, 0.0, kick[j], phase[j], 0.0 if stone[j] > 0.0 else _step[kind[j]] * (0.45 if cold[j] > 0.0 or daze[j] > 0.0 else 1.0))
			if torn[j] > 0: who.maim(0.5 * torn[j])
			who.dye(glowing(sear[j]) if sear[j] > 0.0 else Color(1.0, 0.62, 0.30) if burn[j] > 0.0 else (Color(0.50, 0.80, 1.0) if cold[j] > 0.0 else Color.WHITE))
			if pz[j] > -34.0: sh.put(px[j], 0.025, pz[j], size[j] * 1.35, 1.0, 0.0, 0.0, 0.0, 0.0, 0.6)
		card.finish(); if iron: iron.finish()
		if strings: strings.draw()
		if great: great.finish()
		return
	var light: bool = game.perf.step > 0
	var near_to := LOD_Z if n < 60 and not light else (-5.0 if n < 90 and not light else -1.0)          # the bigger the crowd, the fewer get the finest shape
	var far_to := FAR_Z if n < 60 and not light else (-18.0 if n < 90 and not light else -12.0)
	for j in n:
		var k := kind[j]
		var z := pz[j]
		var x := px[j]
		var s := size[j]
		var yaw := x * 0.05
		if z > near_to:
			near[_shape[k]].put(x, 0.02, z, s, 1.0, -yaw, _tile[k], hit[j], phase[j], _step[k])
			sh.put(x, 0.025, z, s * 1.35, 1.0, 0.0, 0.0, 0.0, 0.0, 0.6)
		elif z < far_to and not tiny.is_empty():
			tiny[_shape[k]].put(x, 0.02, z, s, 1.0, -yaw, _tile[k], hit[j], phase[j], _step[k])
		else:
			far[_shape[k]].put(x, 0.02, z, s, 1.0, -yaw, _tile[k], hit[j], phase[j], _step[k])
	for m in near: m.finish()
	for m in tiny: m.finish()
	for m in far: m.finish()
