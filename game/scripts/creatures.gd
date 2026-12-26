class_name Creatures
## The creatures of a country, each a sheet of poses in its folder: run, fall, giant, armour, boss, described under "creatures" in world.json.
## Whatever sheet isn't there yet is stood in for: giants by the running ones, larger; armour and boss by the running ones, darker, or by a
## sheet named under "until". A new picture only has to be put in the folder.

static func fill(w: Dictionary) -> void:
	if not w.has("creatures"): return
	var c: Dictionary = w.creatures
	var run := _one(w, c, "run")
	w["monster_cards"] = run
	var fall := _one(w, c, "fall")
	if fall.is_empty(): w.erase("monster_fall"); run["loose"] = 1          # no drawn fall yet: they break where they stand
	else: fall["once"] = 1; w["monster_fall"] = fall
	var giant := _one(w, c, "giant")
	if not giant.is_empty(): w["giant_cards"] = giant
	var armour := _one(w, c, "armour")
	if armour.is_empty(): armour = run.duplicate(); armour["grade"] = [run.grade[0] * 0.62, run.grade[1] * 0.68, run.grade[2] * 0.8]
	w.trial["brute"] = armour
	var boss := _one(w, c, "boss")
	w["boss_cards"] = boss if not boss.is_empty() else armour
	w.boss["cards"] = giant if not giant.is_empty() else run
	w["breaks"] = {}
	for k in ["armour", "giant", "boss"]:          # the same one coming apart, in the light and with the ways of the whole one
		var b := _one(w, c, k + "_break")
		if b.is_empty(): continue
		for key in ["grade", "lift", "sway", "hover"]: if c.get(k, {}).has(key): b[key] = c[k][key]
		b.erase("both"); w.breaks[k] = b

static func _one(w: Dictionary, c: Dictionary, what: String) -> Dictionary:
	if not c.has(what): return {}
	var d: Dictionary = c.get("light", {}).duplicate()
	d.merge(c[what], true)
	var own := "res://worlds/%s/%s.png" % [w.id, what]
	if ResourceLoader.exists(own): d["sheet"] = own
	elif d.has("until"): d.merge(d.until, true)
	else: return {}
	d["beast"] = 1; d.erase("until")
	return d
