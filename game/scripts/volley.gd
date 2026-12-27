class_name Volley
extends Shots
## Shots that can do more than fly straight: go through, jump on, break up, burn, freeze, push and burst.
## Used by HOLD THE LINE (upgrades) and MERGE (each soldier has its own gun).

var dx := PackedFloat32Array()        # direction, a unit vector on the road
var dz := PackedFloat32Array()
var jump := PackedInt32Array()        # how often it may still leap to another demon
var part := PackedInt32Array()        # how many pieces a hit makes
var burst := PackedFloat32Array()     # radius of its own explosion, or 0
var life := PackedFloat32Array()
var thick := PackedFloat32Array()     # how big it is drawn
var flown := PackedFloat32Array()     # metres since it left the barrel or last changed its way: its trail is no longer than that
var pace := 40.0
var far := 21.0                       # how many metres a plain shot flies
# what upgrades give every shot
var more_pierce := 0
var more_jump := 0
var more_part := 0
var burn := 0.0                       # seconds
var cold := 0.0
var push := 0.0
# fusions
var rail := false                     # every demon it goes through makes a shot stronger
var seek := false                     # pieces fly at somebody instead of anywhere
var frail := 1.0                      # how much more the frozen feel
var on_jump: Callable                 # (x, z, j): a shot leapt to demon j
var who := PackedStringArray()        # what the damage of each shot is credited to
var on_shot: Callable                 # asked first: did something else on the road stop it? (x, z0, z1, damage) -> bool

func setup(g) -> void:
	super(g)
	for a in [dx, dz, burst, life, thick, flown]: a.resize(CAP)
	jump.resize(CAP); part.resize(CAP); who.resize(CAP)

func clear() -> void:
	super()
	more_pierce = 0; more_jump = 0; more_part = 0; burn = 0.0; cold = 0.0; push = 0.0; rail = false; seek = false; frail = 1.0

func quick() -> float: return pace

func fire(x: float, y: float, z: float, drift: float, damage: float, back := 0.0) -> void:
	if n >= CAP: return
	shoot(x - drift * back, y, z + back, drift, -1.0, damage, more_pierce, more_jump, more_part, 0.0, far + back)
	flown[n - 1] = -back

func shoot(x: float, y: float, z: float, gx: float, gz: float, damage: float, through: int, jumps: int, parts: int, boom: float, far: float, size := 1.0) -> void:
	if n >= CAP: return
	var l := sqrt(gx * gx + gz * gz)
	sx[n] = x; sy[n] = y; sz[n] = z; dx[n] = gx / l; dz[n] = gz / l; dmg[n] = damage; pierce[n] = through; jump[n] = jumps; part[n] = parts; burst[n] = boom; life[n] = far; thick[n] = size; last[n] = -1; who[n] = "gun"; flown[n] = 0.0
	n += 1

func _next(h: Horde, x: float, z: float, not_: int, reach_: float) -> int:
	var best := -1
	var bd := reach_ * reach_
	var row0 := maxi(0, int(z - reach_ - Horde.Z0)); var row1 := mini(Horde.GH - 1, int(z + reach_ - Horde.Z0))
	for row in range(row0, row1 + 1):
		for cc in Horde.GW:
			var j := h.head[cc + Horde.GW * row]
			while j >= 0:
				if j != not_ and h.hp[j] > 0.0:
					var d := (h.px[j] - x) * (h.px[j] - x) + (h.pz[j] - z) * (h.pz[j] - z)
					if d < bd and d > 0.09: bd = d; best = j
				j = h.link[j]
	return best

func step(dt: float) -> void:
	var h: Horde = game.horde
	var head := h.head
	var go := pace * dt
	var i := 0
	while i < n:
		var x := sx[i] + dx[i] * go
		var z0 := sz[i]
		var z := z0 + dz[i] * go
		life[i] -= go; flown[i] += go
		var gone := life[i] <= 0.0 or absf(x) > 3.7 or z > 3.0
		if not gone and on_shot.is_valid() and on_shot.call(x, z0, z, dmg[i]):
			game.fx.spark(x, 1.0, z, game.shot_color); gone = true
		if not gone:
			var za := minf(z, z0) - 0.4
			var zb := maxf(z, z0) + 0.4
			var c0 := maxi(0, int((x - 0.62 - Horde.X0) / Horde.CX))
			var c1 := mini(Horde.GW - 1, int((x + 0.62 - Horde.X0) / Horde.CX))
			for row in range(maxi(0, int(za - Horde.Z0)), mini(Horde.GH - 1, int(zb - Horde.Z0)) + 1):
				for cc in range(c0, c1 + 1):
					var j := head[cc + row * Horde.GW]
					while j >= 0:
						if j != last[i] and h.hp[j] > 0.0 and h.pz[j] >= za and h.pz[j] <= zb and absf(h.px[j] - x) < 0.46 * h.size[j]:
							gone = _hit(h, i, j, x, z)
							if gone: break
						j = h.link[j]
					if gone: break
				if gone: break
		if gone:
			n -= 1
			sx[i] = sx[n]; sy[i] = sy[n]; sz[i] = sz[n]; dx[i] = dx[n]; dz[i] = dz[n]; dmg[i] = dmg[n]; pierce[i] = pierce[n]; jump[i] = jump[n]; part[i] = part[n]; burst[i] = burst[n]; life[i] = life[n]; thick[i] = thick[n]; flown[i] = flown[n]; last[i] = last[n]; who[i] = who[n]
			continue
		sx[i] = x; sz[i] = z
		if sy[i] > 0.95: sy[i] = maxf(0.95, sy[i] - dt * 9.0)
		i += 1

## shot i met demon j; true when that was the end of the shot
func _hit(h: Horde, i: int, j: int, x: float, z: float) -> bool:
	last[i] = j
	h.by = who[i]
	if burn > 0.0: h.burn[j] = burn
	if cold > 0.0: h.cold[j] = cold
	if push > 0.0: h.pz[j] -= push / h.size[j]
	if burst[i] > 0.0:
		game.arcade.strike(x, z, burst[i], dmg[i])
		game.fx.quad(Vector3(x, 0.9, z + 0.4), burst[i] * 1.5, 0.4, 6, Color.WHITE)
		game.audio.play("boom", 1.3, -6.0)
		return true
	if not h.damage(j, dmg[i] * (frail if h.cold[j] > 0.0 else 1.0)): game.fx.spark(x, 0.9, h.pz[j] + 0.5, game.shot_color)
	if part[i] > 0:
		var k := part[i]
		part[i] = 0
		for p in k * 2:
			var a: float = (0.45 + 0.3 * (p / 2)) * (1.0 if p % 2 == 0 else -1.0)
			var gx := dx[i] * cos(a) - dz[i] * sin(a)
			var gz := dx[i] * sin(a) + dz[i] * cos(a)
			if seek:
				var t := _next(h, x + gx * 2.0, z + gz * 2.0, j, 4.5)
				if t >= 0: gx = h.px[t] - x; gz = h.pz[t] - z + 0.01
			if n >= CAP: break
			shoot(x, 0.95, z, gx, gz, dmg[i] * (1.25 if seek else 0.6), 0, 1 if seek else 0, 0, 0.0, 9.0, 0.8)
			last[n - 1] = j; who[n - 1] = "split"
	if jump[i] > 0:
		var t := _next(h, x, z, j, 6.0)
		if t >= 0:
			jump[i] -= 1
			var ex := h.px[t] - x
			var ez := h.pz[t] - z
			var l := sqrt(ex * ex + ez * ez)
			dx[i] = ex / l; dz[i] = ez / l; sx[i] = x; sz[i] = z; life[i] = maxf(life[i], l + 1.5); flown[i] = 0.0; who[i] = "bounce"
			if on_jump.is_valid(): on_jump.call(x, z, t)
			return false
	pierce[i] -= 1
	if pierce[i] >= 0:
		who[i] = "pierce"
		if not rail: dmg[i] *= 0.75          # what goes on behind the first one is no longer the whole bullet
	if rail: dmg[i] *= 1.25; thick[i] = minf(2.2, thick[i] * 1.08)
	return pierce[i] < 0

func draw() -> void:
	mesh.begin()
	var line: float = game.squad.front
	for i in n:          # faint while it passes the men in front, and burning out at the end of its reach
		mesh.put(sx[i], sy[i], sz[i], thick[i], -dz[i], dx[i], maxf(0.0, flown[i]), clampf(life[i] * 0.45, 0.0, 1.0) * clampf(0.12 + (line + 0.5 - sz[i]) * 0.9, 0.12, 1.0), 0.0, 0.0)
	mesh.finish()
