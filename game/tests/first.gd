extends SceneTree
## What is drawn or written for the first time only in the middle of a run, after the warm-up: every line is a hitch on a phone. The pilot plays. Run:
##   xvfb-run -a godot --path game -s tests/first.gd -- --auto --level=hold --stage=24 --skill=0.9 --buy=always --own=all
var game
var seen := {}
var letters := {}
var told := false

func _initialize() -> void:
	root.size = Vector2i(720, 1600)
	game = load("res://main.tscn").instantiate(); root.add_child(game); set_deferred("current_scene", game)

func _key(n: Node, m: Material) -> String:
	if m == null: return ""
	if m is ShaderMaterial:
		var pic := ""
		for p in ["sheet", "picture", "atlas"]:
			var t = m.get_shader_parameter(p)
			if t is Texture2D: pic = t.resource_path.get_file()
		return "%s %s %s%s" % [m.shader.resource_path.get_file() if m.shader.resource_path != "" else "own" + str(m.shader.code.hash() % 10000), "many" if n is MultiMeshInstance3D else "one", pic, " BREAK" if m.shader.code.contains("#define BREAK") else ""]
	if m is BaseMaterial3D: return "standard t%d s%d c%d d%s b%d f%s %s" % [m.transparency, m.shading_mode, m.cull_mode, m.no_depth_test, m.billboard_mode, m.disable_fog, m.albedo_texture.resource_path.get_file() if m.albedo_texture else "plain"]
	return m.get_class()

func _drawn(n: Node) -> bool:
	if n is MultiMeshInstance3D: return n.multimesh != null and n.multimesh.visible_instance_count != 0
	return true

func _process(_dt: float) -> bool:
	var after: bool = game.get("_warm") <= 0 and game.state == "play"
	var o: Array = []
	for n in game.find_children("*", "", true, false):
		if n is GeometryInstance3D and n.is_visible_in_tree() and _drawn(n):
			if n is Label3D: _write(n.font.resource_path.get_file() if n.font else "-", n.font_size, n.outline_size, n.text, "3D b%d d%s" % [n.billboard, n.no_depth_test], o); continue
			var m: Material = n.material_override
			if m == null and n is MeshInstance3D and n.mesh and n.mesh.get_surface_count() > 0: m = n.mesh.surface_get_material(0)
			var k := _key(n, m)
			if k != "" and not seen.has(k): seen[k] = 1; o.push_back("DRAW " + k)
		elif n is Label and n.is_visible_in_tree():
			var s: LabelSettings = n.label_settings
			_write((s.font if s else n.get_theme_font("font")).resource_path.get_file(), s.font_size if s else n.get_theme_font_size("font_size"), s.outline_size if s else n.get_theme_constant("outline_size"), n.text, "2D", o)
		elif n is TextureRect and n.is_visible_in_tree() and n.texture:
			var k: String = "PICTURE " + n.texture.resource_path.get_file()
			if not seen.has(k): seen[k] = 1; o.push_back(k)
	if after: for l in o: print("FIRST %.1f %s %s" % [game.clock, game.arcade.siege.state if game.arcade else "", l])
	return false

func _write(font: String, size: int, edge: int, text: String, how: String, o: Array) -> void:
	var k := "%s %d %d %s" % [font, size, edge, how]
	if not letters.has(k): letters[k] = {}
	var new_ := ""
	for c in text: if not letters[k].has(c) and c != " ": letters[k][c] = 1; new_ += c
	if new_ != "": o.push_back("LETTERS %s: %s" % [k, new_])
