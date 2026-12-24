extends Node3D
## Runs one level: loads the world it names, plays its timeline, decides win or lose.
## Worlds (worlds/<id>/world.json) and levels (levels/*.json) are data; nothing here knows it is "neon".

const LEVEL := "res://levels/neon_1.json"
const CAM_POS := Vector3(0, 8.1, 9.9)
const CAM_AT := Vector3(0, 0.55, -8.0)
const CAM_FOV := 54.0

var level: Dictionary
var world: Dictionary
var rng := RandomNumberGenerator.new()
var time := 0.0            # pauses with the game; every shader follows it
var clock := 0.0           # seconds since the round began
var state := "title"       # title, play, won, lost
var next_event := 0
var speed_now := 1.0
var coins := 0
var kills := 0
var best := 0
var charge := 0.0
var shot_color := Color.WHITE

var cam: Camera3D
var _cam_base: Transform3D
var backdrop: ShaderMaterial
var ground: CrowdMesh
var horde: Horde
var squad: Squad
var shots: Shots
var props: Props
var boss: Boss
var fx: Fx
var audio: GameAudio
var hud: Hud
var perf: Perf
var pilot: Pilot
var zap_z := 99.0
var _punch := 0.0
var _drag := false
var _length := 1.0
var _warm := 4
var clocked: Array[ShaderMaterial] = []     # everything whose shader follows the game's own time

## (One shared engine-wide value would be simpler, but some Android drivers refuse shaders that use those.)
func follow_time(m: ShaderMaterial) -> ShaderMaterial:
	clocked.push_back(m)
	m.set_shader_parameter("game_time", time)
	return m

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	level = _json(LEVEL)
	world = _json("res://worlds/%s/world.json" % level.world)
	rng.seed = int(level.seed)
	RenderingServer.set_default_clear_color(Color(world.fog_color).darkened(0.6))
	cam = Camera3D.new()
	cam.fov = CAM_FOV; cam.near = 0.5; cam.far = 600.0; cam.keep_aspect = Camera3D.KEEP_HEIGHT
	add_child(cam)
	cam.look_at_from_position(CAM_POS, CAM_AT)
	_cam_base = cam.transform
	cam.make_current()
	_build_backdrop()
	var gm := ShaderMaterial.new()
	gm.shader = load("res://shaders/ground.gdshader")
	gm.render_priority = -1
	var gq := QuadMesh.new(); gq.orientation = PlaneMesh.FACE_Y
	ground = CrowdMesh.make(self, gq, gm, 200)
	horde = Horde.new(); add_child(horde); horde.setup(self, world, _sheet("monster"))
	squad = Squad.new(); add_child(squad); squad.setup(self, world, _sheet("crew"))
	shots = Shots.new(); add_child(shots); shots.setup(self)
	props = Props.new(); add_child(props); props.setup(self, _sheet("prop"))
	boss = Boss.new(); add_child(boss); boss.setup(self, world, _sheet("monster"))
	fx = Fx.new(); add_child(fx); fx.setup(self, _sheet("burst"))
	audio = GameAudio.new(); add_child(audio)
	perf = Perf.new(); add_child(perf)
	hud = Hud.new(); add_child(hud); hud.setup(self, world)
	horde.died.connect(_on_died)
	horde.touched.connect(_on_touched)
	squad.fired.connect(_on_fired)
	hud.play_pressed.connect(start)
	hud.power_pressed.connect(zap)
	hud.pause_pressed.connect(func(on): get_tree().paused = on)
	audio.start_music(world.music)
	_length = level.events[-1].t
	reset()
	hud.show_title()
	if Pilot.wanted():
		pilot = Pilot.new(); add_child(pilot); pilot.setup(self)

func _json(path: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(path))

func _sheet(name: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % name)
	m.set_shader_parameter("sheet", load(world.sheet))
	m.set_shader_parameter("fog_color", Color(world.fog_color))
	m.set_shader_parameter("fog_max", world.fog_max)
	return follow_time(m)

func _build_backdrop() -> void:
	var far := 420.0
	var h := 2.0 * far * tan(deg_to_rad(float(world.backdrop_fov)) * 0.5)
	var q := QuadMesh.new()
	q.size = Vector2(h * float(world.backdrop_aspect), h)
	backdrop = ShaderMaterial.new()
	backdrop.shader = load("res://shaders/backdrop.gdshader")
	follow_time(backdrop)
	backdrop.set_shader_parameter("picture", load(world.backdrop))
	var m := MeshInstance3D.new()
	m.mesh = q
	m.material_override = backdrop
	m.transform = _cam_base * Transform3D(Basis(), Vector3(0, 0, -far))
	add_child(m)

func reset() -> void:
	rng.seed = int(level.seed)
	horde.clear(); shots.clear(); props.clear(); boss.clear()
	clock = 0.0; next_event = 0; coins = 0; kills = 0; best = 0; charge = 0.0; speed_now = 1.0; zap_z = 99.0
	squad.reset(int(level.start_crew), level.start_weapon)
	_weapon_look()
	hud.boss_box.hide(); hud.hint.show()
	_show_counts()

func start() -> void:
	_warm = 0
	reset()
	state = "play"
	get_tree().paused = false
	hud.close_cover()
	audio.duck(-9.0)
	perf.start_round()

func _process(real: float) -> void:
	if get_tree().paused:
		_show_perf()
		return
	var dt := minf(real, 0.05) * speed_now
	time += dt
	for m in clocked: m.set_shader_parameter("game_time", time)
	fx.new_frame()
	if state == "play":
		clock += dt
		_run_events()
	ground.begin()
	squad.firing = state == "play"
	if state == "title": squad.want_x = sin(time * 0.8) * 0.5
	squad.step(dt)
	horde.step(dt, squad.x, squad.front, squad.half)
	props.step(dt)
	boss.step(dt)
	shots.step(dt)
	_step_zap(dt)
	horde.draw(); squad.draw(); boss.draw(); shots.draw()
	ground.finish()
	_camera(real)
	perf.most_monsters = maxi(perf.most_monsters, horde.n)
	best = maxi(best, squad.total())
	if state == "play" and next_event >= level.events.size() and not boss.alive and horde.n == 0 and not _has_boss():
		win()
	if _warm > 0: _warm_up()
	_show_perf()

func _has_boss() -> bool:
	return level.events[-1].do == "boss"

func _run_events() -> void:
	while next_event < level.events.size() and float(level.events[next_event].t) <= clock:
		var e: Dictionary = level.events[next_event]
		next_event += 1
		match e.do:
			"wave":
				hud.wave.text = "גל %d" % e.n
				if int(e.n) > 1: hud.banner("גל %d" % e.n, Color(world.ui.line), 0.5)
			"horde":
				horde.spawn_group(e.kind, int(e.count), int(e.rows), float(e.get("z", -46.0)), float(e.get("half", 3.0)), float(e.get("x", 0.0)), float(e.get("hp", 1.0)))
			"gate": props.gate(e.side, int(e.times), float(e.need))
			"crate": props.crate(e.side, e.weapon, float(e.need))
			"boss":
				boss.enter(float(e.hp))
				hud.boss_box.show(); hud.boss_bar.value = 1.0
				hud.banner(world.boss.name, Color(world.boss.color), 1.0)
	hud.bar.value = clampf(clock / _length, 0.0, 1.0)
	if boss.alive: hud.boss_bar.value = boss.hp / boss.hp_max
	hud.power.charge = charge
	if clock > 6.0 and hud.hint.visible: hud.hint.hide()

# ---- what happens when things meet

func _on_fired(x: float, y: float, z: float) -> void:
	fx.muzzle(x, y, z - 0.1, shot_color)
	audio.play(squad.weapon.sound)

func _on_died(x: float, y: float, z: float, k: int, size: float) -> void:
	var d: Dictionary = horde.kinds[k]
	fx.splash(Vector3(x, y, z), size, d.tile, Color(d.color))
	audio.play("pop", rng.randf_range(0.85, 1.25))
	kills += 1
	coins += int(d.coins)
	charge = minf(1.0, charge + 1.0 / 45.0)
	hud.coins.text = str(coins)

func _on_touched(i: int) -> void:
	var u := squad.nearest(horde.px[i], horde.pz[i])
	if u < 0: return
	if absf(squad.ux[u] - horde.px[i]) + absf(squad.uz[u] - horde.pz[i]) > 1.25: return
	horde.damage(i, 9999.0)
	_lose_robot(u)

func _lose_robot(u: int) -> void:
	var p := Vector3(squad.ux[u], 0.9, squad.uz[u])
	fx.quad(p, 1.0, 0.25, 0, Color("#ffd27a"))
	fx.quad(p, 1.5, 0.35, 3, Color("#35d5ff"))
	fx.shake(0.22)
	audio.play("crew_down")
	Input.vibrate_handheld(35)
	squad.lose_at(u)
	_show_counts()
	if squad.n <= 0: lose()

func crew_blast(x: float, z: float, r: float, most := 3) -> void:
	var i := squad.n - 1
	var lost := 0
	while i >= 0 and lost < most:
		if Vector2(squad.ux[i] - x, squad.uz[i] - z).length() < r:
			_lose_robot(i); lost += 1
		i -= 1

func crew_wiped() -> void:
	while squad.n > 0 and state == "play":
		_lose_robot(squad.n - 1)

func gate_won(it: Dictionary) -> void:
	squad.add(squad.total() * (int(it.times) - 1))
	hud.banner(it.node.get_child(2).text + "!", Color(world.ui.line))
	audio.play("double")
	Input.vibrate_handheld(60)
	_punch = 1.0
	_show_counts()
	hud.bump(hud.crew)

func weapon_taken(id: String) -> void:
	squad.arm(id)
	for i in squad.n: squad.glow[i] = 0.8
	_weapon_look()
	hud.banner(squad.weapon.name + "!", Color(squad.weapon.color))
	hud.bump(hud.gun_name)
	audio.play("weapon")
	Input.vibrate_handheld(60)
	_punch = 1.0

func prop_missed(_it: Dictionary) -> void:
	pass

func zap() -> void:
	if state != "play" or charge < 1.0: return
	charge = 0.0
	zap_z = squad.front
	audio.play("zap")
	fx.shake(0.7)
	_punch = 1.0
	for k in 3:
		fx.quad(Vector3(squad.x, 0.06, squad.front), 9.0 + k * 5.0, 0.5 + 0.14 * k, 2, Color("#ffe27a"))

func _step_zap(dt: float) -> void:
	if zap_z > 50.0: return
	var from := zap_z
	zap_z -= dt * 42.0
	for i in horde.n:
		if horde.pz[i] <= from and horde.pz[i] > zap_z:
			horde.damage(i, 12.0)
	if boss.alive and boss.z <= from and boss.z > zap_z:
		boss.hurt(boss.hp_max * 0.05)
	for k in 2:
		fx.quad(Vector3(rng.randf_range(-3.2, 3.2), rng.randf_range(0.3, 1.6), zap_z), 1.1, 0.16, 0, Color("#ffe27a"))
	if zap_z < -30.0: zap_z = 99.0

func boss_down(p: Vector3) -> void:
	coins += 100
	for k in 9:
		var o := Vector3(rng.randf_range(-2.0, 2.0), rng.randf_range(-1.0, 2.0), rng.randf_range(-0.5, 1.5))
		fx.burst(p + o, 2.3, world.boss.tile, 0.8)
		fx.quad(p + o, 2.4, 0.4, 0, Color(world.boss.color))
	fx.quad(Vector3(p.x, 0.04, p.z + 0.5), 4.5, 2.5, 1, Color(world.boss.color))
	fx.quad(Vector3(p.x, 0.06, p.z), 9.0, 0.8, 2, Color("#ffd27a"))
	fx.shake(1.0)
	audio.play("splat", 0.7, 3.0)
	for i in horde.n: horde.damage(i, 9999.0)
	hud.boss_box.hide()
	win()

func win() -> void:
	if state != "play": return
	state = "won"
	_finish(true)

func lose() -> void:
	if state != "play": return
	state = "lost"
	_finish(false)

func _finish(won: bool) -> void:
	perf.recording = false
	speed_now = 0.35
	audio.duck(-18.0)
	audio.play("win" if won else "lose")
	hud.coins.text = str(coins)
	var s := {"kills": kills, "coins": coins, "best": best, "perf": perf.summary(), "time": clock}
	print("ROUND ", JSON.stringify({"won": won, "crew": squad.total(), "clock": clock, "kills": kills, "best": best, "perf": s.perf}))
	await get_tree().create_timer(1.3).timeout
	speed_now = 1.0
	hud.show_end(won, s)
	if pilot: pilot.round_over()

# ---- view

func _camera(dt: float) -> void:
	fx.trauma = maxf(0.0, fx.trauma - dt * 1.9)
	_punch = maxf(0.0, _punch - dt * 3.2)
	var k := fx.trauma * fx.trauma
	var a := deg_to_rad(0.62) * k
	var t := Time.get_ticks_msec() * 0.001
	cam.transform = _cam_base * Transform3D(Basis.from_euler(Vector3(sin(t * 71.0) * a, sin(t * 57.0 + 2.0) * a, sin(t * 43.0) * a * 1.3)), Vector3.ZERO)
	cam.fov = CAM_FOV - 0.9 * _punch * _punch

func _weapon_look() -> void:
	var w := squad.weapon
	shot_color = Color(w.color)
	shots.mat.set_shader_parameter("color", shot_color)
	shots.mat.set_shader_parameter("extent", Vector2(w.size[0], w.size[1]))
	hud.gun_name.text = w.name
	hud.gun_dots.level = {"blaster": 1, "rapid": 3, "plasma": 5}.get(squad.weapon_id, 2)

func _show_counts() -> void:
	hud.crew.text = str(squad.total())
	hud.coins.text = str(coins)
	hud.power.charge = charge

func _show_perf() -> void:
	hud.fps.text = "%d FPS · %.0f ms · %d · %d%%" % [roundi(perf.fps_now), perf.worst_now, horde.n, roundi(Perf.STEPS[perf.step] * 100)]

## Draws every effect once behind the title, so nothing has to be prepared mid-fight.
func _warm_up() -> void:
	_warm -= 1
	for k in 5: fx.quad(Vector3(0, 0.1, -30), 0.3, 0.1, k, Color.BLACK)
	fx.burst(Vector3(0, 0.3, -30), 0.1, 0.0, 0.1)
	if _warm == 3:
		props.gate("left", 2, 10); props.crate("right", "rapid", 10); boss.alive = true
		horde.spawn_group("pink", 3, 1, -30.0); horde.spawn_group("purple", 3, 1, -31.0); horde.spawn_group("cyclops", 3, 1, -32.0)
		shots.fire(0, 1, -10, 0, 1)
	elif _warm == 0 and state == "title":
		props.clear(); boss.clear(); horde.clear(); shots.clear()
		_title_scene()

## The two sides facing each other behind the game's name.
func _title_scene() -> void:
	var names: Array = world.monsters.keys()
	for r in 5:
		for c in 5:
			horde.spawn(names[(r * 2 + c * 3) % names.size()], (c - 2) * 1.25 + (0.6 if r % 2 else 0.0) - 0.3, -10.5 - r * 1.5)
	for i in horde.n: horde.speed[i] = 0.0

# ---- touch

func _unhandled_input(e: InputEvent) -> void:
	if state != "play" or get_tree().paused: return
	if e is InputEventScreenDrag or (e is InputEventMouseMotion and e.button_mask & 1 and not DisplayServer.is_touchscreen_available()):
		squad.want_x = clampf(squad.want_x + e.relative.x * 0.0105, -squad.limit(), squad.limit())

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and state == "play" and not get_tree().paused:
		pass
