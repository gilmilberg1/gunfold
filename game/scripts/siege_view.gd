class_name SiegeView
extends RefCounted
## What the player sees of the plan: the waves on offer, the one that is coming, the prices, Ironhorn's strength.

const TOP := 214.0
var siege
var game
var _page: Control
var _plates: Array = []          # the two sides of the fork
var _next: Dictionary            # the wave that was chosen
var _at := Vector2.ZERO
var _side := 0
var _boss: Control
var _fill: NinePatchRect
var _count: Label

func setup(s) -> void:
	siege = s; game = s.game
	_page = Steel.page(s.hold.ui)
	for k in 2: _plates.push_back(_plate(Vector2(2 + 350 * k, TOP)))
	_next = _plate(Vector2(176, TOP))
	_boss = Control.new(); _boss.size = Vector2(720, 100); _boss.mouse_filter = Control.MOUSE_FILTER_IGNORE; _page.add_child(_boss)
	Steel.word(_boss, Words.say(game.world.words + ".boss"), 34, Rect2(160, 150, 400, 50), Color("#ff9a4a"))
	var under := ColorRect.new(); under.color = Color(0.03, 0.035, 0.04, 0.85); under.position = Vector2(118, 204); under.size = Vector2(484, 26); under.mouse_filter = Control.MOUSE_FILTER_IGNORE; _boss.add_child(under)
	_fill = NinePatchRect.new(); _fill.texture = Steel.tex("fill"); _fill.patch_margin_left = 9; _fill.patch_margin_right = 9; _fill.position = Vector2(121, 206); _fill.size = Vector2(478, 22); _fill.modulate = Color(1.0, 0.42, 0.3); _fill.mouse_filter = Control.MOUSE_FILTER_IGNORE; _boss.add_child(_fill)
	for w in ["iron", "giant", "boss"]: _foe(w)
	clear()

func _plate(at: Vector2) -> Dictionary:
	var c := Control.new(); c.size = Vector2(368, 168); c.position = at; c.pivot_offset = Vector2(184, 84); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; _page.add_child(c)
	var o := {"all": c}
	o.back = Steel.lay(c, Steel.tex("plate_wave"), 0, 0)
	o.pic = Steel.lay(c, _foe("swarm"), 38, 36, 92, 92); o.pic.clip_contents = true
	o.n = Steel.word(c, "", 50, Rect2(148, 26, 186, 64), Steel.CREAM, HORIZONTAL_ALIGNMENT_LEFT)
	o.name = Steel.word(c, "", 25, Rect2(148, 88, 186, 40), Steel.AMBER, HORIZONTAL_ALIGNMENT_LEFT)
	return o

## the country's own picture of its creatures, or the common one
func _foe(what: String) -> Texture2D:
	var own := "res://worlds/%s/cards/foe_%s.webp" % [game.world.id, what]
	if not _faces.has(what): _faces[what] = load(own) if ResourceLoader.exists(own) else Steel.pic("foe_" + what)
	return _faces[what]
var _faces := {}

func _show(o: Dictionary, p: Dictionary) -> void:
	o.pic.texture = _foe(p.what)
	Steel.write(o.n, str(p.n) if p.what != "boss" else Words.say("arcade.foe.last")); Steel.write(o.name, Words.say(game.world.words + ".foe." + p.what))
	o.back.texture = Steel.tex("plate_wave"); o.all.show(); o.all.modulate = Color.WHITE

func clear() -> void:
	for p in _plates: p.all.hide()
	_next.all.hide(); _boss.hide()

## two waves, one over each side of the road; the one the squad stands under leans forward
func fork(s: Array) -> void:
	_next.all.hide(); _side = 0
	for k in 2:
		_show(_plates[k], s[k])
		var c: Control = _plates[k].all
		c.position.y = TOP - 60.0; c.modulate.a = 0.0
		var tw := c.create_tween().set_parallel(); tw.tween_property(c, "position:y", TOP, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); tw.tween_property(c, "modulate:a", 1.0, 0.15)
	game.audio.play("ready", 0.9, -2.0)

func step() -> void:
	if siege.state != "fork": return
	var k := 1 if game.squad.x > 0.0 else 0
	if _side == k + 1: return
	_side = k + 1
	for q in 2:
		var c: Control = _plates[q].all
		_plates[q].back.texture = Steel.tex("plate_wave_gold" if q == k else "plate_wave")
		var tw := c.create_tween().set_parallel(); tw.tween_property(c, "scale", Vector2.ONE * (1.0 if q == k else 0.86), 0.14); tw.tween_property(c, "modulate", Color.WHITE if q == k else Color(0.62, 0.64, 0.68), 0.14)

## the chosen one moves to the middle and stays while the squad shops and fights
func next(p: Dictionary) -> void:
	var from: Vector2 = _plates[_side - 1].all.position if _side > 0 else Vector2(176, TOP - 60.0)
	for q in _plates: q.all.hide()
	_show(_next, p); _next.back.texture = Steel.tex("plate_wave_gold")
	var c: Control = _next.all
	c.position = from; c.scale = Vector2.ONE
	c.create_tween().tween_property(c, "position", Vector2(176, TOP), 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

## the fight has begun: the plate has said what it had to say
func fight() -> void:
	var c: Control = _next.all
	var tw := c.create_tween().set_parallel(); tw.tween_property(c, "modulate:a", 0.0, 0.5).set_delay(0.9)

func done(w: int) -> void:
	game.hud.banner(Words.say("arcade.wave_done", [w, siege.last]), Color("#ffe2a8"), 0.5)

func boss(on: bool) -> void:
	_next.all.hide(); _boss.visible = on; _fill.size.x = 478.0

func boss_hp(k: float) -> void: _fill.size.x = maxf(18.0, 478.0 * clampf(k, 0.0, 1.0))

## something for sale: its picture in the light of the screen, and what it costs
func tell_price(it: Dictionary, w: Dictionary) -> void: it.label.text = Words.say("arcade.price", int(w.price))

static var _look := {}          # one surface for each thing on offer, kept, so that it is made ready only once
const GREEN := Color("#8dff6a")
## over every offer the same two things: its name, large, and in green what it does. From far away they are written larger, so that there is time to choose.
func _head(it: Dictionary, name: String, does: Array) -> void:
	var h := Node3D.new(); h.position = Vector3(-0.25 * signf(it.x), 2.62, 0.14); it.node.add_child(h)
	it["head"] = h; it["words"] = []
	for i in does.size():
		var l := _line(it, does[i][0], 0.0036, GREEN, Color("#0c2a08")); l.position = Vector3(-0.17 if does[i][1] else 0.0, 0.20 + 0.42 * (does.size() - 1 - i), 0); h.add_child(l)
		if does[i][1]: _arrows(h, l.position + Vector3(_wide(l) * 0.5 + 0.22, 0, 0))
	var n := _line(it, name, 0.0052, Color("#fff1cf"), Color("#3a1c02")); n.pixel_size = minf(n.pixel_size, 2.35 / maxf(1.0, _wide(n) / n.pixel_size)); n.position = Vector3(0, 0.36 + 0.42 * does.size(), 0); h.add_child(n)

func _wide(l: Label3D) -> float: return l.font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.font_size).x * l.pixel_size

func _line(it: Dictionary, t: String, big: float, c: Color, edge: Color) -> Label3D:
	var l := Label3D.new(); l.font = it.label.font; l.font_size = 110; l.outline_size = 34; l.pixel_size = big; l.text = t
	l.modulate = c; l.outline_modulate = edge; l.shaded = false; l.no_depth_test = true; l.render_priority = 4; l.outline_render_priority = 3
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; it.words.push_back(l); return l

func _arrows(h: Node3D, at: Vector3) -> void:
	var v := PackedVector3Array()
	for c in 2:
		var o := at + Vector3(0, -0.15 + 0.15 * c, 0.01)
		for t in [[-0.17, 0.0, 0.0, 0.14, 0.0, 0.24], [-0.17, 0.0, 0.0, 0.24, -0.17, 0.10], [0.17, 0.0, 0.0, 0.24, 0.0, 0.14], [0.17, 0.0, 0.17, 0.10, 0.0, 0.24]]:
			for q in 3: v.push_back(o + Vector3(t[q * 2], t[q * 2 + 1], 0))
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	if not _look.has("arrows"):
		var s_ := StandardMaterial3D.new(); s_.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; s_.albedo_color = GREEN; s_.cull_mode = BaseMaterial3D.CULL_DISABLED; s_.disable_fog = true; s_.no_depth_test = true; s_.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s_.render_priority = 4
		_look["arrows"] = s_
	var s: StandardMaterial3D = _look.arrows
	var p := MeshInstance3D.new(); p.mesh = m; p.material_override = s; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; h.add_child(p)

func _object(it: Dictionary, what: String, x: float, y: float, big: float) -> void:
	var q := QuadMesh.new(); q.size = Vector2.ONE * big
	if not _look.has(what):
		var m_ := StandardMaterial3D.new(); m_.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m_.albedo_texture = Steel.offer(what); m_.disable_fog = true; m_.render_priority = 2; m_.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_look[what] = m_
	var c: StandardMaterial3D = _look[what]
	var p := MeshInstance3D.new(); p.mesh = q; p.material_override = c; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.position = Vector3(x, y, 0.12); p.rotation_degrees.x = -18.0; it.node.add_child(p)

func dress(it: Dictionary, w: Dictionary) -> void:
	var tint := Color("#ffa51f")
	it.mat.set_shader_parameter("tint", tint)
	var p: MeshInstance3D
	if w.what.begins_with("rank"):
		var r := int(w.what.right(1))
		for s in [-0.42, 0.42, 0.0]:
			p = game.props._filmed(r); p.scale = Vector3.ONE * (1.02 if s == 0.0 else 0.84); p.position = Vector3(s, 0.98 if s == 0.0 else 1.12, 0.1 + (0.05 if s == 0.0 else 0.0)); it.node.add_child(p)
	elif Extras.PAID.has(w.what):
		_object(it, w.what, 0.0, 1.66, 1.95)
	else:
		var info: Array = HoldAllies.WHAT[w.what]
		var big: float = {"tank": 0.56, "heli": 0.60, "rocket": 0.62}[w.what]
		var m: ShaderMaterial = game.props._sheet(1.2, 2)
		p = game.props._picture([info[0], info[1], info[2]], m); p.scale = Vector3.ONE * big; p.position = Vector3(0, 2.05, 0.1)
		if w.what == "rocket": m.set_shader_parameter("spin", 0.2)
		if w.what == "heli":              # banked, and under its turning rotor, as it flies
			m.set_shader_parameter("spin", 0.3)
			var r := ShaderMaterial.new(); r.shader = load("res://shaders/rotor.gdshader"); r.render_priority = 3
			var q := QuadMesh.new(); q.size = Vector2(2.35, 2.35); q.orientation = PlaneMesh.FACE_Y
			var d := MeshInstance3D.new(); d.mesh = q; d.material_override = r; d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			d.position = p.position + HoldAllies.on_heli(HoldAllies.HUB, big, 0.3, 0.0) + Vector3(0, 0.08, 0.25); d.rotation_degrees.x = 24.0; it.node.add_child(d)
		it.node.add_child(p)
	var l: Label3D = it.label
	tell_price(it, w); l.pixel_size = 0.0043; l.outline_modulate = Color("#3a1c02"); it["price"] = true
	it["low"] = 0.55
	if w.what.begins_with("rank"): _head(it, Words.say("%s.%s" % [game.world.words, w.what]), [["RATE", true], ["RANGE", true]])
	elif Extras.PAID.has(w.what): _head(it, Words.say("arcade.names." + w.what), [[Words.say("arcade.does." + w.what) if w.what != "shield" else Words.say("arcade.does.shield", 4 + 2 * int(siege.hold.extras.own.shield)), false]])
