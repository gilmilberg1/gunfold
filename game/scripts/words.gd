class_name Words
## Every word the player reads lives in text/<language>.json. The game is in English whatever the phone is set to.

const LANGUAGE := "en"
static var _all := {}

static func say(key: String, args = null) -> String:
	if _all.is_empty(): _all = JSON.parse_string(FileAccess.get_file_as_string("res://text/%s.json" % LANGUAGE))
	var v: Variant = _all
	for k in key.split("."):
		if v is Dictionary and not v.has(k): return say("bridge." + key.split(".", true, 1)[1], args)       # what a country has no word of its own for
		v = v[int(k)] if v is Array else v[k]
	return str(v) if args == null else str(v) % args
