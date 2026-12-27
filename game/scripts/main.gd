extends Node3D
## Runs one level: loads the world it names, plays its timeline, decides win or lose.
## Worlds (worlds/<id>/world.json) and levels (levels/*.json) are data; nothing here knows it is "neon".

const LEVELS := ["res://levels/blast.json", "res://levels/hold.json", "res://levels/merge.json", "res://levels/bridge_trial.json", "res://levels/road_1.json"]     # as the title screen offers them
var cam_down := 24.0                    # degrees; the far pictures are painted for this angle
const CAM_FOV := 60.0
var cam_one := Vector3(0, 6.3, 7.6)     # behind a lone hero
var cam_many := Vector3(0, 9.0, 11.2)   # behind a whole army

var level: Dictionary
var world: Dictionary
var rng := RandomNumberGenerator.new()
var time := 0.0            # pauses with the game; every shader follows it
var clock := 0.0           # seconds since the round began
var walked := 0.0          # metres of road since the round began; the level is laid out along it
var state := "title"       # title, play, won, lost
var pace := 0.0
var _spots: Array = []     # what still waits further up the road
var _wide := 0.0
var _slow := 0.0
var speed_now := 1.0
var coins := 0
var kills := 0
var best := 0
var charge := 0.0
var shot_color := Color.WHITE

var cam: Camera3D
var _cam_base: Transform3D
var cam_fov := CAM_FOV
var backdrop: ShaderMaterial
var ground: CrowdMesh
var horde: Horde
var squad: Squad
var shots: Shots
var _plain: Shots
var props: Props
var gates: Gates
var street: Street
var boss: Boss
var trial: Trial
var arcade: Arcade         # one of the three small games, when that is what is played
var _halt := 0.0           # a breath in which everything stands still
var fx: Fx
var audio: GameAudio
var hud: Hud
var perf: Perf
var pilot: Pilot
var zap_z := 99.0
var arcade_gait := 0.25    # they stand and fight, with a little life in it
var _punch := 0.0
var _drag := false
var _length := 1.0
var _warm := 10
var clocked: Array[ShaderMaterial] = []     # everything whose shader follows the game's own time

## (One shared engine-wide value would be simpler, but some Android drivers refuse shaders that use those.)
func follow_time(m: ShaderMaterial) -> ShaderMaterial:
	clocked.push_back(m)
	m.set_shader_parameter("game_time", time)
	return m

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Packs.setup(get_tree()); Packs.node.ahead()
	level = _json(LEVELS[1]); level.world = _here()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--level="): level = _json("res://levels/%s.json" % a.trim_prefix("--level="))
	if level.get("game", "") == "hold": level.world = _here()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--mark="): mark = float(a.trim_prefix("--mark="))
		if a.begins_with("--stop="): stop_at = float(a.trim_prefix("--stop="))
		if a.begins_with("--world="): level.world = a.trim_prefix("--world=")
		if a.begins_with("--rank="): level.start_rank = int(a.trim_prefix("--rank="))
		if a.begins_with("--crew="): level.start_crew = int(a.trim_prefix("--crew="))
	world = _json("res://worlds/%s/world.json" % level.world)
	Creatures.fill(world)
	if world.has("camera"):
		var c: Dictionary = world.camera
		cam_down = c.down; cam_fov = float(c.get("fov", CAM_FOV)); cam_one = Vector3(0, c.one[0], c.one[1]); cam_many = Vector3(0, c.many[0], c.many[1])
	rng.seed = int(level.seed)
	RenderingServer.set_default_clear_color(Color(world.fog_color).darkened(0.6))
	cam = Camera3D.new()
	cam.fov = cam_fov; cam.near = 0.5; cam.far = 1500.0; cam.keep_aspect = Camera3D.KEEP_HEIGHT
	add_child(cam)
	cam.transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-cam_down)), cam_one)
	_cam_base = cam.transform
	cam.make_current()
	if not world.has("square"): _build_backdrop()          # there the street is in the picture too
	var gm := ShaderMaterial.new()
	gm.shader = load("res://shaders/ground.gdshader")
	gm.render_priority = -3
	var gq := QuadMesh.new(); gq.orientation = PlaneMesh.FACE_Y
	if world.has("baked"):
		gm.shader = load("res://shaders/shade.gdshader")
		gm.set_shader_parameter("shape", load(world.baked.shadow))
		gq.size = Vector2(1.36, 1.36)
		if world.baked.has("cast"): gm.set_shader_parameter("cast", Vector2(world.baked.cast[0], world.baked.cast[1]))
	ground = CrowdMesh.make(self, gq, gm, 260)
	street = Street.new(); add_child(street); street.setup(self, world, _sheet("prop"))
	horde = Horde.new(); add_child(horde); horde.setup(self, world, _sheet("monster"))
	squad = Squad.new(); add_child(squad); squad.setup(self, world, _sheet("crew"))
	shots = Shots.new(); add_child(shots); shots.setup(self); _plain = shots
	props = Props.new(); add_child(props); props.setup(self, _sheet("prop"), world.prize)
	gates = Gates.new(); add_child(gates); gates.setup(self, world.get("screens", {"good": "#1f86ff", "bad": "#ff2f3d"}))
	boss = Boss.new(); add_child(boss); boss.setup(self, world, _sheet("monster"))
	trial = Trial.new(); add_child(trial); trial.setup(self)
	fx = Fx.new(); add_child(fx); fx.setup(self, _sheet("burst"))
	audio = GameAudio.new(); add_child(audio)
	perf = Perf.new(); perf.game = self; add_child(perf)
	Steel.boot()
	hud = Hud.new(); add_child(hud); hud.setup(self, world)
	horde.died.connect(_on_died)
	horde.touched.connect(_on_touched)
	squad.fired.connect(_on_fired)
	hud.play_pressed.connect(start)

	hud.power_pressed.connect(zap)
	hud.pause_pressed.connect(func(on): hud.menus.pause() if on else hud.menus.resume())
	audio.setup(self)
	_length = level.length
	_choose_game()
	reset()
	hud.show_title()
	if Countries.travels:
		Countries.travels = false; hud.menus.leave(Countries.of(Stages.now()))
		while _warm > 0: await get_tree().process_frame
		for k in 2: await get_tree().process_frame
		start()
	if Pilot.wanted():
		pilot = Pilot.new(); add_child(pilot); pilot.setup(self)

func _json(path: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(path))

func _sheet(name: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	if world.has("baked"): name = {"monster": "beast", "crew": "soldier", "prop": "object", "burst": "chunks"}[name]
	m.shader = load("res://shaders/%s.gdshader" % name)
	if name == "chunks":
		var p := PackedColorArray()
		for c in world.baked.palette: p.push_back(Color(c))
		m.set_shader_parameter("palette", p)
	if world.has("sheet"): m.set_shader_parameter("sheet", load(world.sheet))
	m.set_shader_parameter("fog_color", Color(world.fog_color))
	m.set_shader_parameter("fog_max", world.fog_max)
	if name == "object" and world.has("prize_grade"): m.set_shader_parameter("grade", tone(world.prize_grade))
	return follow_time(m)

static func tone(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])

func _build_backdrop() -> void:
	var far := 1400.0
	var h := 2.0 * far * tan(deg_to_rad(float(world.backdrop_fov)) * 0.5)
	var q := QuadMesh.new()
	q.size = Vector2(h * float(world.backdrop_aspect), h)
	backdrop = ShaderMaterial.new()
	backdrop.shader = load("res://shaders/backdrop.gdshader")
	backdrop.set_shader_parameter("picture", load(world.backdrop))
	backdrop.set_shader_parameter("part", float(world.get("backdrop_part", 1.0)))
	var m := MeshInstance3D.new()
	m.mesh = q
	m.material_override = backdrop
	m.position = Vector3(0, 0, -far)
	cam.add_child(m)
	if world.has("skybeam"): _skybeam(m, q.size)

## a ship's beam that strikes a landmark in the far picture: it flickers, and sparks and pieces fly. Places are in the picture's own pixels
func _skybeam(on: Node3D, size: Vector2) -> void:
	var b: Dictionary = world.skybeam; var pic: Texture2D = load(world.backdrop); var part := float(world.get("backdrop_part", 1.0)); var unit := size.x / pic.get_width()
	var at := func(p: Array) -> Vector2: return Vector2((p[0] / pic.get_width() - 0.5) * size.x, (0.5 - p[1] / pic.get_height() * part) * size.y)
	var hit: Vector2 = at.call(b.hit); var eye: Vector2 = at.call(b.eye); var way := (eye - hit).normalized(); var side := Vector2(-way.y, way.x) * 26.0 * unit
	var v := PackedVector3Array(); var uv := PackedVector2Array(); var what := PackedVector2Array(); var idx := PackedInt32Array()
	var quad := func(c: Array, kind: float, seed_: float) -> void:
		var i := v.size(); for k in 4: v.push_back(Vector3(c[k].x, c[k].y, 6.0)); uv.push_back([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)][k]); what.push_back(Vector2(kind, seed_))
		idx.append_array([i, i + 1, i + 2, i, i + 2, i + 3])
	quad.call([hit - side, eye - side, eye + side, hit + side], 0.0, 0.0)
	for g in [[hit, 74.0], [eye, 50.0]]: var r: float = g[1] * unit; quad.call([g[0] + Vector2(-r, r), g[0] + Vector2(r, r), g[0] + Vector2(r, -r), g[0] + Vector2(-r, -r)], 1.0, 0.0 if g[1] > 60.0 else 0.4)
	for k in 22: quad.call([hit, hit, hit, hit], 2.0 if k % 2 == 0 else 3.0, float(k) * 0.6180339 + 0.013)
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_TEX_UV2] = what; a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); m.custom_aabb = AABB(Vector3(-size.x, -size.y, -10), Vector3(size.x * 2.0, size.y * 2.0, 40))
	var s := ShaderMaterial.new(); s.shader = load("res://shaders/skybeam.gdshader"); s.render_priority = -8; s.set_shader_parameter("unit", unit)
	for key in ["color", "hot", "chunk"]: s.set_shader_parameter(key, Color(b[key]))
	follow_time(s); var i := MeshInstance3D.new(); i.mesh = m; i.material_override = s; on.add_child(i)

## the small game this level asks for, or none
func _choose_game() -> void:
	if arcade and arcade.id == level.get("game", ""): return      # already built
	if arcade:
		if shots != _plain: shots = _plain
		arcade.queue_free(); arcade = null
	if level.has("game"):
		arcade = Arcade.open(level.game); add_child(arcade); arcade.setup(self, level.game)
		if arcade.volley: shots = arcade.volley
	hud.for_arcade(arcade != null)

func reset() -> void:
	rng.seed = int(level.seed)
	horde.clear(); shots.clear(); props.clear(); gates.clear(); boss.clear(); trial.clear()
	clock = 0.0; walked = mark; _wide = 0.0; _slow = 0.0; _lay_out(); coins = 0; kills = 0; best = 0; charge = 0.0; speed_now = 1.0; zap_z = 99.0
	hud.wave.text = Words.say(level.get("name", "level_1"))
	squad.reset(int(level.start_crew), level.start_weapon, int(level.get("start_rank", 1)))
	_weapon_look()
	hud.boss_box.hide(); hud.hint.show()
	_run_road()
	_show_counts()
	if arcade: hud.hint.hide(); arcade.begin()

## the world of the stage that comes next; the first country's as long as that one isn't on the phone
func _here() -> String:
	var w: String = Countries.of(Stages.now()).world
	return w if Packs.open(w) else str(Countries.open()[0].world)

## back to the title screen
func menu() -> void:
	state = "title"
	level = _json(LEVELS[1]); level.world = world.id; _length = level.length; _choose_game()
	reset()
	hud.show_title()

## a level chosen on the title screen
func pick(i: int) -> void:
	level = _json(LEVELS[i])
	level.world = world.id           # both are played in the look that is being built
	_length = level.length
	_choose_game()
	start()

func start() -> void:
	if level.get("game", "") == "hold" and not Pilot.wanted() and world.id != Countries.of(Stages.now()).world:
		if not Packs.open(Countries.of(Stages.now()).world): get_tree().paused = false; hud.menus.wanting(); return          # it has to be fetched first
		Countries.travels = true; get_tree().paused = false; hud.menus.leave(Countries.of(Stages.now()))
		for k in 3: await get_tree().process_frame
		get_tree().reload_current_scene(); return
	if _warm > 0: _warm = 0; _cooled()
	state = "play"
	reset()
	get_tree().paused = false
	hud.menus.close(); hud.close_cover()
	audio.duck(-9.0)
	perf.start_round(); perf.mark("start")

## Everything the level puts on the road, sorted by where it stands.
func _lay_out() -> void:
	_spots.clear(); _calls.clear()
	for e in level.road:
		if float(e.at) >= mark: _spots.push_back(trial.planned(e) if trial.on else e)
	_spots.sort_custom(func(a, b): return float(a.at) < float(b.at))

func _process(real: float) -> void:
	Packs.node.busy = state == "play"
	if get_tree().paused:
		_show_perf()
		return
	_slow = maxf(0.0, _slow - real)
	_halt = maxf(0.0, _halt - real)
	var dt := minf(real, 0.05) * speed_now * (0.35 if _slow > 0.0 else 1.0) * (0.04 if _halt > 0.0 else 1.0)
	if arcade and arcade.busy: dt = 0.0
	time += dt
	for m in clocked: m.set_shader_parameter("game_time", time)
	fx.new_frame()
	var walking := state == "play" and not arcade and not (boss.alive and boss.z >= Boss.HOLD) and not trial.holding
	pace = move_toward(pace, float(level.pace) if walking else 0.0, dt * 9.0)
	var moved := pace * dt
	fx.ride(pace)
	squad.hand = minf(real, 0.05) if not (arcade and arcade.busy) else 0.0       # the finger is never slowed down with the scene
	if state == "play":
		clock += dt
		walked += moved
		_run_road()
		hud.bar.value = clampf(walked / _length, 0.0, 1.0)
		if boss.alive: hud.boss_bar.value = boss.hp / boss.hp_max
		hud.power.charge = charge
		if clock > 5.0 and hud.hint.visible: hud.hint.hide()
	ground.begin()
	street.step(moved, dt)
	squad.firing = state == "play" and not (arcade and arcade.ceasefire)
	squad.march(pace / float(level.pace) if not arcade else arcade_gait)
	if state == "title": squad.want_x = sin(time * 0.8) * 0.5
	var t0 := Time.get_ticks_usec()
	squad.step(dt)
	var t1 := Time.get_ticks_usec()
	var line: Array = arcade.line() if arcade else [squad.x, squad.front, squad.half]
	horde.step(dt, moved, line[0], line[1], line[2])
	props.step(dt, moved)
	gates.step(dt, moved)
	trial.step(dt, moved)
	boss.step(dt)
	var t2 := Time.get_ticks_usec()
	shots.step(dt)
	_step_zap(dt)
	var t3 := Time.get_ticks_usec()
	if arcade and state != "title": arcade.step(dt); arcade._step_pops(dt)
	horde.draw(); squad.draw(); boss.draw(); trial.draw(); shots.draw()
	if arcade: arcade.draw()
	ground.finish()
	var t4 := Time.get_ticks_usec()
	if pilot: pilot.note([t1 - t0, t2 - t1, t3 - t2, t4 - t3])
	_camera(real)
	perf.most_monsters = maxi(perf.most_monsters, horde.n)
	best = maxi(best, squad.total())
	if state == "play" and trial.on and stop_at > 0.0 and walked > stop_at: win()
	if state == "play" and trial.on:
		if trial.done and walked >= _length: win()
	elif state == "play" and not arcade and _spots.is_empty() and not boss.alive and horde.n == 0 and not _has_boss():
		win()
	if _warm > 0: _warm_up()
	_show_perf()

const SEE := 62.0        # metres ahead at which things appear, deep in the haze

func _has_boss() -> bool:
	return level.has("boss")

var mark := 0.0            # comparison runs may begin further up the road (--mark=metres)
var stop_at := 0.0         # ... and end early (--stop=metres)
var _calls: Array = []
func _run_road() -> void:
	while not _calls.is_empty() and _calls[0][0] <= walked: hud.banner(_calls.pop_front()[1], Color("#ffd9a0"), 0.9)
	while not _spots.is_empty() and float(_spots[0].at) - walked < SEE:
		var e: Dictionary = _spots.pop_front()
		var z := walked - float(e.at)
		if trial.on and trial.place(e, z): continue
		var side := -1.0 if e.get("side", "left") == "left" else 1.0
		if e.has("say"):
			_calls.push_back([walked + maxf(0.0, -z - float(e.get("ahead", 26.0))), Words.say(e.say)])
		if e.has("gates"):
			# one screen, or two side by side that fill the road
			var both: Array = e.gates
			for k in both.size():
				if both[k] == null: continue
				gates.gate(int(both[k][0]), float(both[k][1]), -1.62 if k == 0 else 1.62, 1.56, z)
		elif e.has("prize"):
			if e.prize == "rank" and int(e.n) <= squad.rank: continue
			props.prize(e.prize, int(e.get("n", 1)), float(e.need), 1.72 * side, z)
		elif e.has("crowd"):
			# long stretches arrive in short pieces, so a new one always starts out of sight
			var long := float(e.long)
			var piece := minf(long, 6.0)
			var whole: bool = e.get("wide", false)
			var tough := float(e.get("hp", 1.0))
			if e.has("press"):       # half from the plan, half from how strong this player has become
				var arrive := float(e.per_m) * (float(level.pace) + float(world.monsters[e.crowd].speed)) * float(world.monsters[e.crowd].hp)
				tough = maxf(1.0, sqrt(tough * float(e.press) * squad.power() / arrive))
			horde.fill(e.crowd, z, z - piece, float(e.per_m), 0.0 if whole else 1.72 * side, 2.95 if whole else 1.32, tough)
			if long > piece + 0.1:
				var rest := e.duplicate()
				rest.at = float(e.at) + piece; rest.long = long - piece
				var i := 0
				while i < _spots.size() and float(_spots[i].at) < rest.at: i += 1
				_spots.insert(i, rest)
		elif e.has("boss"):
			boss.enter(maxf(1500.0, sqrt(float(e.hp) * squad.power() * float(e.seconds))))
			hud.boss_box.show(); hud.boss_bar.value = 1.0
			hud.banner(Words.say(world.words + ".boss"), Color(world.boss.color), 1.0)

# ---- what happens when things meet

func _on_fired(x: float, y: float, z: float) -> void:
	if not squad._fire: fx.muzzle(x, y, z - 0.1, shot_color)

func _on_died(x: float, y: float, z: float, k: int, size: float) -> void:
	var d: Dictionary = horde.kinds[k]
	if arcade:
		fx.burst(Vector3(x, y, z), size * 0.9, d.tile)
		audio.play("pop", rng.randf_range(0.85, 1.25)); kills += 1
		arcade.killed(x, z, size)
		return
	fx.splash(Vector3(x, y, z), size, d.tile, Color(d.get("stain", d.color)))
	audio.play("pop", rng.randf_range(0.85, 1.25))
	kills += 1
	coins += int(d.coins)
	hud.coin_from(Vector3(x, y + 0.4, z), int(d.coins))
	if int(d.coins) > 2: _slow = maxf(_slow, 0.05); fx.shake(0.14)
	charge = minf(1.0, charge + 1.0 / 45.0)
	hud.coins.text = str(coins)

func _on_touched(i: int) -> void:
	if arcade: arcade.touched(i); return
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
	trial.stats.lost += 1
	squad.lose_at(u)
	_show_counts()
	if squad.n <= 0:
		if arcade: arcade.end("overrun")
		else: lose()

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

## a prize has reached the squad: more people, many more people, or a better weapon
func prize_landed(what: String, n: int) -> void:
	if state != "play": return
	if what == "rank":
		_promoted(n)
	elif what == "times":
		var more: int = squad.total() * (n - 1)
		squad.add(more)
		squad.pop = 1.0
		hud.grow(more)
		audio.play("double", 1.0 + minf(0.35, squad.total() * 0.006))
		hud.banner(Props.times_word(n) + "!", Color(world.ui.good), 0.35)
		_slow = 0.16
		fx.quad(Vector3(squad.x, 0.06, 0.4), 7.5, 0.6, 2, Color(world.ui.good))
	else:
		squad.arm(what)
		squad.pop = 0.6
		for i in squad.n: squad.glow[i] = 0.8
		_weapon_look()
		hud.banner(Words.say("%s.%s.0" % [world.words, what]) + "!", Color(squad.weapon.color), 0.45)
		audio.play("weapon")
		fx.quad(Vector3(squad.x, 0.06, 0.4), 6.0, 0.5, 2, Color(squad.weapon.color))
	fx.shake(0.25)
	Input.vibrate_handheld(50)
	_punch = 1.0
	_show_counts()

## the big moment: for a breath the whole squad is light and dust, and out of it steps something stronger
func _promoted(r: int) -> void:
	squad.promote(r)
	squad.pop = 1.0
	for i in squad.n:
		squad.glow[i] = 2.2
		if i % maxi(1, squad.n / 14) == 0: fx.quad(Vector3(squad.ux[i], 0.7, squad.uz[i] + 0.4), 1.9, 0.55, 5, Color("#d9cfbd"))
	for k in 3: fx.quad(Vector3(squad.x, 0.06 + k * 0.02, 0.4), 5.0 + 3.0 * k, 0.45 + 0.2 * k, 2, Color(world.ui.good))
	_weapon_look()
	_slow = 0.42
	hud.banner(Words.say("%s.rank%d" % [world.words, r]) + "!", Color(world.ui.good), 0.9)
	audio.play("double", 0.75, 2.0); audio.play("weapon", 0.8)
	fx.shake(0.55)

## walked through a screen
func gate_passed(k: int, x: float, from := 0.0, paid := false) -> void:
	if state != "play": return
	var c := Color(gates.look.good) if k > 0 else (Color("#ffb02e") if paid else Color(gates.look.bad))
	fx.quad(Vector3(x, 0.06, squad.front + 0.6), 5.5, 0.45, 2, c)
	if k > 0:
		squad.add(k, from)
		squad.pop = 0.8
		hud.grow(k)
		audio.play("double", 1.0 + minf(0.3, k * 0.01))
		_punch = 0.7
	elif k < 0:
		var was := squad.n
		var gone := squad.shrink(-k)
		if gone > 0: hud.grow(-gone, paid)
		for i in range(squad.n, mini(was, squad.n + 12)): fx.quad(Vector3(squad.ux[i], 0.7, squad.uz[i]), 1.3, 0.4, 5, Color("#d9cfbd"))
		audio.play("double" if paid else "crew_down", 0.8 if paid else 1.0)
		if not paid: fx.shake(0.3)
	Input.vibrate_handheld(40)
	_show_counts()

func prop_missed(_it: Dictionary) -> void:
	pass

func zap() -> void:
	if state != "play" or charge < 1.0: return
	charge = 0.0
	zap_z = squad.front
	audio.play("zap")
	fx.shake(0.7)
	_punch = 1.0
	fx.quad(Vector3(squad.x, 0.06, squad.front), 8.0, 0.5, 2, Color("#ffe27a"))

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

## the march ends this many metres from here
func end_after(metres: float) -> void:
	_length = walked + metres

## everything goes quiet and slow for a moment
func hush(seconds: float) -> void:
	_slow = maxf(_slow, 0.16)
	audio.duck(-20.0)
	get_tree().create_timer(seconds).timeout.connect(func(): if state == "play": audio.duck(-9.0))

func boss_down(p: Vector3) -> void:
	coins += 100
	for k in 9:
		var o := Vector3(rng.randf_range(-2.0, 2.0), rng.randf_range(-1.0, 2.0), rng.randf_range(-0.5, 1.5))
		fx.burst(p + o, 2.3, world.boss.tile, 0.8)
		fx.quad(p + o, 2.4, 0.4, 0, Color(world.boss.color))
	if not world.has("baked"): fx.quad(Vector3(p.x, 0.04, p.z + 0.5), 4.5, 2.5, 1, Color(world.boss.color))
	else:
		for k in 6: fx.quad(p + Vector3(rng.randf_range(-1.8, 1.8), rng.randf_range(-1.0, 1.6), 0.8), 4.0, 1.4, 5, Color("#b5aa9c"))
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
	perf.recording = false; if perf.auto_quality: Arcade._keep("set", "step", perf.step)
	speed_now = 0.35
	audio.duck(-18.0)
	audio.play("win" if won else "lose")
	var s := {"kills": kills, "coins": coins, "crew": squad.total(), "story": trial.story() if trial.on else [], "way": clampf(walked / _length, 0.0, 1.0), "best": best, "perf": perf.summary(), "time": clock}
	print("ROUND ", JSON.stringify({"won": won, "crew": squad.total(), "clock": clock, "kills": kills, "best": best, "perf": s.perf, "trial": trial.stats, "arcade": [arcade.id, arcade.score, arcade.over, arcade.story() if arcade.has_method("story") else arcade.rows()] if arcade else []}))
	await get_tree().create_timer(0.9 + arcade.linger if arcade else 1.3).timeout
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
	_wide = lerpf(_wide, pow(clampf((squad.n - 1) / 55.0, 0.0, 1.0), 0.4), 1.0 - exp(-dt * 2.2))
	_cam_base = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-cam_down)), arcade.eye if arcade else cam_one.lerp(cam_many, _wide) + Vector3(squad.x * lerpf(0.55, 0.15, _wide), 0, 0))
	cam.transform = _cam_base * Transform3D(Basis.from_euler(Vector3(sin(t * 71.0) * a, sin(t * 57.0 + 2.0) * a, sin(t * 43.0) * a * 1.3)), Vector3.ZERO)
	cam.fov = cam_fov - 1.6 * _punch * _punch
	hud.follow(cam.unproject_position(Vector3(squad.x, 0.0, squad.back + 0.35)))

func _weapon_look() -> void:
	var w := squad.weapon
	shot_color = Color(w.color)
	shots.mat.set_shader_parameter("color", shot_color)
	shots.mat.set_shader_parameter("core", Color(w.get("core", "#ffffff")))
	var big := float(squad.me.get("shot", 1.0))
	shots.mat.set_shader_parameter("extent", Vector2(w.size[0] * big, w.size[1] * lerpf(1.0, big, 0.5)))
	shots.mat.set_shader_parameter("ball", float(w.get("ball", 0.0)))
	shots.mat.set_shader_parameter("solid", float(world.get("bright", 0.0)))

func _show_counts() -> void:
	hud.crew.text = str(squad.total())
	hud.coins.text = str(coins)
	hud.power.charge = charge

var _told_ := -1
func _show_perf() -> void:
	if perf.told == _told_: return              # twice a second: laying out words anew in every frame costs more than drawing them
	_told_ = perf.told
	hud.fps.text = "%d FPS · %.0f ms · %d · %d%%" % [roundi(perf.fps_now), perf.worst_now, horde.n, roundi(Perf.STEPS[perf.step] * 100)]

## Draws every effect once behind the title, so nothing has to be prepared mid-fight.
var _warmer: Warm
func _warm_up() -> void:
	_warm -= 1
	if world.has("baked") and arcade:
		if not _warmer: _warmer = Warm.new(); _warmer.setup(self)
		_warmer.step(_warm)
	for k in 5: fx.quad(Vector3(0, 0.1, -30), 0.3, 0.1, k, Color.BLACK)
	fx.burst(Vector3(0, 0.3, -30), 0.1, 0.0, 0.1)
	if _warm == 9:
		if arcade: arcade.warm(true)
		props.prize("times", 2, 10, -1.7, -30.0); props.prize("rapid", 1, 10, 1.7, -30.0); gates.gate(5, 5, 0.0, 1.5, -31.0); squad.arm("plasma"); boss.alive = true
		var row := -30.0
		for k in world.monsters: horde.spawn_group(k, 3, 1, row); row -= 1.0
		shots.fire(0, 1, -10, 0, 1)
	elif _warm == 0 and state == "title":
		_cooled(); reset()

## the warm-up is over: what it put behind the title is taken away, and the painting on the title needs no scene behind it
func _cooled() -> void:
	if arcade: arcade.warm(false)
	if _warmer: _warmer.done(); _warmer = null; gates.clear()
	hud.menus.settle()

## The two sides facing each other behind the game's name.
func _title_scene() -> void:
	var names: Array = world.monsters.keys()
	for r in 5:
		for c in 5:
			horde.spawn(names[(r * 2 + c * 3) % names.size()], (c - 2) * 1.25 + (0.6 if r % 2 else 0.0) - 0.3, -10.5 - r * 1.5)
	for i in horde.n: horde.speed[i] = 0.0

# ---- touch

var many_fingers := -9999       # when a second finger last touched: a screenshot gesture, not a tap
func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch and e.index > 0: many_fingers = Time.get_ticks_msec()

func _unhandled_input(e: InputEvent) -> void:
	if state != "play" or get_tree().paused: return
	if arcade: arcade.input(e); return
	if e is InputEventScreenDrag or (e is InputEventMouseMotion and e.button_mask & 1 and not DisplayServer.is_touchscreen_available()):
		squad.want_x = clampf(squad.want_x + e.relative.x * 0.0104, -squad.limit(), squad.limit())

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and state == "play" and not get_tree().paused:
		pass
