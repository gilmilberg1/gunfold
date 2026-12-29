extends SceneTree
## Is every picture of every sheet of figures really shown, also on a graphics chip that divides a hair too low or too high? (0.19.0: 3.0 / 3.0 came out under 1 on a phone,
## and one picture in six was gone.) Needs a screen: xvfb-run godot --rendering-driver opengl3 --path game -s tests/pictures.gd [-- --old=FILE, a card.gdshader to try instead]
const OFF := {"as it is": 0.0, "low": -3e-7, "high": 3e-7, "very low": -1e-4, "very high": 1e-4}

func _init() -> void: _run()

func _run() -> void:
	var code := FileAccess.get_file_as_string("res://shaders/card.gdshader")
	for a in OS.get_cmdline_user_args(): if a.begins_with("--old="): code = FileAccess.get_file_as_string(a.trim_prefix("--old="))
	var v := SubViewport.new(); v.size = Vector2i(96, 96); v.transparent_bg = true; v.own_world_3d = true; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(v)
	var cam := Camera3D.new(); cam.position = Vector3(0, 0.5, 10); cam.fov = 7.0; v.add_child(cam)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = QuadMesh.new(); mm.instance_count = 1; mm.set_instance_transform(0, Transform3D())
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.custom_aabb = AABB(Vector3(-5, -5, -5), Vector3(10, 10, 10)); v.add_child(mi)
	var bad := 0; var seen := 0
	for how in OFF:
		var gone := {}
		# every division of a picture's number goes through over_(), which is off by as much as we like
		var c := code.replace("floor((n + 0.5) / wide)", "floor(over_(n + 0.5, wide))").replace("vec2(mod(f, grid.x), floor(f / grid.x))", "vec2(f - grid.x * floor(over_(f, grid.x)), floor(over_(f, grid.x)))")
		if c == code: print("PICTURES the shader divides in some other way now: mend this test"); quit(1); return
		c = c.replace("//BREAK", "").replace("varying vec3 k;", "varying vec3 k;\nfloat over_(float a, float b) { return a / b * (1.0 + %.9f); }" % OFF[how])
		var sh := Shader.new(); sh.code = c
		for w in ["london", "paris", "rome", "prague"]:
			var o: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://worlds/%s/world.json" % w)); var all := {}
			for k in o.get("creatures", {}): if o.creatures[k] is Dictionary and o.creatures[k].has("grid"): all[k] = o.creatures[k]
			for k in o.get("breaks", {}): if o.breaks[k] is Dictionary and o.breaks[k].has("grid"): all[k + " breaking"] = o.breaks[k]
			for k in all:
				var i: Dictionary = all[k]; var file: String = i.get("sheet", "")
				if file == "": file = "res://worlds/%s/%s.png" % [w, k.replace(" breaking", "_break")]
				if not ResourceLoader.exists(file): print("no ", file); bad += 1; continue
				var m := ShaderMaterial.new(); m.shader = sh; m.set_shader_parameter("sheet", load(file)); m.set_shader_parameter("grid", Vector2(i.grid[0], i.grid[1])); m.set_shader_parameter("count", float(i.count))
				m.set_shader_parameter("beast", 1.0); m.set_shader_parameter("extent", Vector2(1, 1)); m.set_shader_parameter("foot", 1.0); m.set_shader_parameter("fog_max", 0.0)
				for key in ["once", "both", "first", "last", "broken"]: if i.has(key): m.set_shader_parameter(key, float(i[key]))
				if i.has("once"): m.set_shader_parameter("rate", 1.0)
				mi.material_override = m
				var broken: bool = i.has("broken"); var steps := 20 if broken else (int(i.last) + 1 if i.has("once") else int(i.count) * (2 if i.has("both") else 1))
				for n in steps:
					var col := Color.WHITE; var cu := Color(0, 0, 0, 6.2832)
					if i.has("once"): cu.r = n + 0.01; m.set_shader_parameter("brittle", 0.0); m.set_shader_parameter("rate", 1000.0); cu.r = (n + 0.5) / 1000.0
					elif broken and n >= 12: col.a = 0.25; cu.r = 0.1 if n == 12 else 0.17 + (n - 12.5) * 0.062
					elif broken: col.a = 0.75 if n < 6 else 0.5; m.set_shader_parameter("game_time", (n % 6 + 0.5) / 6.0)
					else: m.set_shader_parameter("game_time", (n + 0.5) / steps)
					mm.set_instance_color(0, col); mm.set_instance_custom_data(0, cu)
					await process_frame; await RenderingServer.frame_post_draw
					var im := v.get_texture().get_image(); var there := 0
					for y in range(0, 96, 4): for x in range(0, 96, 4): if im.get_pixel(x, y).a > 0.3: there += 1
					seen += 1
					if there < 12: gone.get_or_add("%s %s" % [w, k], []).push_back(n); bad += 1
		print("PICTURES divided %s: %s" % [how, "all there" if gone.is_empty() else "GONE " + str(gone)])
	print("PICTURES %d looked at, %d missing" % [seen, bad]); quit(0 if bad == 0 else 1)
