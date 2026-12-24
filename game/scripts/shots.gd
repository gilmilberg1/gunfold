class_name Shots
extends Node3D
## Everything the robots fire.

const CAP := 230
const REACH := -34.0     # shots fade here, so the crowd always gets close enough to be scary
var game
var n := 0
var sx := PackedFloat32Array()
var sy := PackedFloat32Array()
var sz := PackedFloat32Array()
var vx := PackedFloat32Array()
var dmg := PackedFloat32Array()
var pierce := PackedInt32Array()
var last := PackedInt32Array()
var mesh: CrowdMesh
var mat: ShaderMaterial

func setup(g) -> void:
	game = g
	sx.resize(CAP); sy.resize(CAP); sz.resize(CAP); vx.resize(CAP); dmg.resize(CAP); pierce.resize(CAP); last.resize(CAP)
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/shot.gdshader")
	mat.render_priority = 2
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	q.orientation = PlaneMesh.FACE_Y
	mesh = CrowdMesh.make(self, q, mat, CAP)

func clear() -> void:
	n = 0

func fire(x: float, y: float, z: float, drift: float, damage: float) -> void:
	if n >= CAP:
		return
	sx[n] = x; sy[n] = y; sz[n] = z; vx[n] = drift; dmg[n] = damage; pierce[n] = int(game.squad.weapon.pierce); last[n] = -1
	n += 1

func step(dt: float) -> void:
	var h: Horde = game.horde
	var speed: float = game.squad.weapon.speed
	var blast := float(game.squad.weapon.get("blast", 0.0))
	_booms = 0
	var wide := 0.16 if int(game.squad.weapon.pierce) > 0 else 0.0
	var i := 0
	while i < n:
		var z0 := sz[i]
		var z := z0 - speed * dt
		var x := sx[i] + vx[i] * speed * dt
		var gone := z < REACH
		if not gone and game.props.shot(x, z0, z, dmg[i]):
			game.fx.spark(x, sy[i], z, game.shot_color)
			gone = true
		if not gone and game.boss.shot(x, z, dmg[i]):
			game.fx.spark(x + game.rng.randf_range(-0.2, 0.2), sy[i] + game.rng.randf_range(0.0, 1.4), game.boss.z + 1.3, game.shot_color)
			gone = true
		if not gone:
			var c := int((x - Horde.X0) / Horde.CX)
			var r := int(z - Horde.Z0)
			for rr in range(r, r + 2):
				for cc in range(maxi(0, c - 1), mini(Horde.GW, c + 2)):
					var j := h.head[cc + Horde.GW * rr]
					while j >= 0:
						if j != last[i] and h.hp[j] > 0.0 and absf(h.px[j] - x) < 0.46 * h.size[j] + wide and h.pz[j] >= z - 0.35 and h.pz[j] <= z0 + 0.45:
							last[i] = j
							var dead := h.damage(j, dmg[i])
							if not dead: game.fx.spark(x, sy[i] * 0.8, h.pz[j] + 0.5, game.shot_color)
							pierce[i] -= 1
							if pierce[i] < 0:
								gone = true
								break
						j = h.link[j]
					if gone: break
				if gone: break
		if absf(x) > 3.6: gone = true
		if gone:
			if blast > 0.0 and z > REACH and absf(x) < 3.6: _boom(x, z, blast, dmg[i])
			n -= 1
			sx[i] = sx[n]; sy[i] = sy[n]; sz[i] = sz[n]; vx[i] = vx[n]; dmg[i] = dmg[n]; pierce[i] = pierce[n]; last[i] = last[n]
			continue
		sx[i] = x; sz[i] = z
		i += 1

var _booms := 0
## A shell went off: everyone close by feels it too.
func _boom(x: float, z: float, r: float, damage: float) -> void:
	var h: Horde = game.horde
	for j in h.n:
		var dz := h.pz[j] - z
		if dz < r and dz > -r:
			var dx := h.px[j] - x
			if dx * dx + dz * dz < r * r: h.damage(j, damage * 0.7)
	if _booms < 2:
		_booms += 1
		game.fx.quad(Vector3(x, 0.07, z), r * 1.15, 0.32, 2, game.shot_color)
		game.fx.quad(Vector3(x, 0.8, z + 0.3), r * 1.0, 0.2, 0, game.shot_color)
		game.audio.play("boom", 1.0, -6.0)

func draw() -> void:
	mesh.begin()
	for i in n:
		mesh.put(sx[i], sy[i], sz[i], 1.0, 1.0, vx[i], 0.0, 0.0, 0.0, 0.0)
	mesh.finish()
