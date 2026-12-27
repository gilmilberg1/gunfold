class_name Packs
extends Node
## The countries that don't come with the game. Each is one file, fetched once when the fight comes near it and kept on the phone; from then on it plays
## without a connection. packs.json, which is part of the game, names every file and its fingerprint (tools/packs.py): a file that isn't exactly the one
## this version was made with is never opened. Where there is no packs.json, everything is in the game.
## Only the file itself is asked for: nothing about the player or the phone is sent.

signal changed(world: String)

const DIR := "user://countries/"
const BITE := 1048576               # asked for at a time; what has come is on the disk, so a broken line loses no more than this
const SPARE := 24 * 1048576         # what must stay free on the phone
const TRIES := [1.5, 4.0, 9.0]
static var node: Packs
static var list := {}               # world -> {file, size, sha256: as it is sent; full, full256: unpacked}
static var _from := ""
static var _in := {}                # opened in this run
var state := {}                     # world -> {what: wait, get, fail; got: bytes; why}
var _http: HTTPRequest
var _now := ""                      # the one that is coming
var _tried := 0
var _spoilt := 0                    # how often the whole of it came and wasn't right
var _pause := 0.0
var _began := 0
var _all := false                   # the last piece is on the disk
var busy := false                   # a fight is on: nothing that could make it stutter

static func setup(tree: SceneTree) -> Packs:
	if node: return node
	node = Packs.new(); node.name = "Packs"; node.process_mode = Node.PROCESS_MODE_ALWAYS
	if FileAccess.file_exists("res://packs.json"):
		var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://packs.json")); list = j.packs; _from = j.from
	for a in OS.get_cmdline_user_args(): if a.begins_with("--packs="): _from = a.trim_prefix("--packs=")          # for tests
	DirAccess.make_dir_recursive_absolute(DIR); node._tidy()
	tree.root.add_child.call_deferred(node)
	return node

## files of another version of a country, and pieces of them
func _tidy() -> void:
	var mine := []
	for w in list: mine.push_back(list[w].file); mine.push_back(list[w].file + ".gz.part")
	for f in DirAccess.get_files_at(DIR): if not f in mine: DirAccess.remove_absolute(DIR + f)

static func apart(w: String) -> bool: return list.has(w)                          # is it one that is fetched at all?
static func _path(w: String) -> String: return DIR + str(list[w].file)
## it is on the phone
static func here(w: String) -> bool: return not apart(w) or FileAccess.file_exists(_path(w))
static func mb(w: String) -> int: return maxi(1, roundi(float(list[w].size) / 1e6)) if apart(w) else 0

## opened, so that its pictures can be loaded. false: it isn't here, or not what it should be
static func open(w: String) -> bool:
	if not apart(w) or _in.has(w): return true
	if not here(w): return false
	if not _whole(_path(w), int(list[w].full), list[w].full256): DirAccess.remove_absolute(_path(w)); return false
	if not ProjectSettings.load_resource_pack(_path(w), true): return false
	_in[w] = true; return true
static func _whole(path: String, size: int, print_: String) -> bool:
	var f := FileAccess.open(path, FileAccess.READ)
	if not f or f.get_length() != size: return false
	f.close(); return FileAccess.get_sha256(path) == print_

## what stands beside its name
func say(w: String) -> String:
	var s: Dictionary = state.get(w, {})
	match s.get("what", ""):
		"get": return "DOWNLOADING %d%%" % int(100.0 * part(w))
		"wait": return "WAITING"
		"fail": return str(s.why)
	return "IN THE GAME" if not apart(w) else ("%d MB ON THIS PHONE" if here(w) else "%d MB, NOT DOWNLOADED") % mb(w)
func part(w: String) -> float:
	var s: Dictionary = state.get(w, {}); var more := maxi(0, _http.get_downloaded_bytes()) if w == _now and _http and s.get("what", "") == "get" and _pause <= 0.0 else 0
	return clampf(float(int(s.get("got", 0)) + more) / float(list[w].size), 0.0, 0.99)
func coming(w: String) -> bool: return state.get(w, {}).get("what", "") in ["get", "wait"]
func failed(w: String) -> bool: return state.get(w, {}).get("what", "") == "fail"

## bring it. by_hand: the player asked; otherwise a country he deleted is left alone
func fetch(w: String, by_hand := false) -> void:
	if not apart(w) or here(w) or coming(w): return
	if by_hand: _keep(w, 0)
	elif Arcade.saved("deleted", w) > 0 or failed(w) and state[w].why != "NO CONNECTION": return
	state[w] = {"what": "wait", "got": 0, "why": ""}; changed.emit(w)

func retry(w: String) -> void:
	if failed(w): state.erase(w)
	fetch(w, true)

## the country the fight is in, and the next one a few stages before it is reached
func ahead() -> void:
	if Pilot.wanted() and not "--fetch" in OS.get_cmdline_user_args(): return
	var n := Countries.stage(); fetch(str(Countries.of(n).world))
	if Countries.local(n) >= 6 and n + 10 <= Countries.last(): fetch(str(Countries.of(n + 10).world))

func delete(w: String) -> void:
	if w == _now: _stop()
	state.erase(w); DirAccess.remove_absolute(_path(w)); DirAccess.remove_absolute(_path(w) + ".gz.part")
	_in.erase(w)          # what the engine still remembers of it leads nowhere until it is here again
	_keep(w, 1); changed.emit(w)
static func _keep(w: String, how: int) -> void: Arcade._keep("deleted", w, how)

func _stop() -> void:
	if _http: _http.cancel_request()
	_now = ""; _pause = 0.0; _tried = 0; _all = false

func _process(dt: float) -> void:
	if _now == "":
		for w in state: if state[w].what == "wait": _begin(w); break
		return
	if _all:
		if not busy: _all = false; _done()
		return
	if _pause > 0.0:
		_pause -= dt
		if _pause <= 0.0: _ask()

func _begin(w: String) -> void:
	_now = w; _tried = 0; _spoilt = 0; _began = Time.get_ticks_msec()
	if not _http: _http = HTTPRequest.new(); _http.use_threads = true; _http.timeout = 60.0; _http.max_redirects = 8; add_child(_http); _http.request_completed.connect(_came)
	var part_ := _path(w) + ".gz.part"; var f := FileAccess.open(part_, FileAccess.READ); var got := f.get_length() if f else 0
	if got > int(list[w].size): DirAccess.remove_absolute(part_); got = 0
	var room := DirAccess.open(DIR).get_space_left()
	state[w] = {"what": "get", "got": got, "why": ""}
	if room > 0 and room < int(list[w].size) - got + int(list[w].full) + SPARE: _fail("NOT ENOUGH SPACE ON THE PHONE"); return
	if got == int(list[w].size): _done(); return
	_ask()

func _ask() -> void:
	var got: int = state[_now].got; var to := mini(got + BITE, int(list[_now].size)) - 1
	if _http.request(_from + str(list[_now].file) + ".gz", ["Range: bytes=%d-%d" % [got, to]]) != OK: _again("NO CONNECTION")

func _came(result: int, code: int, _heads: PackedStringArray, body: PackedByteArray) -> void:
	if _now == "": return
	var got: int = state[_now].got; var size: int = int(list[_now].size)
	if result != HTTPRequest.RESULT_SUCCESS: _again("NO CONNECTION"); return
	if not code in [200, 206] or body.is_empty(): _again("NOT AVAILABLE RIGHT NOW"); return
	if code == 200: got = 0          # it sent everything from the start
	if got + body.size() > size: DirAccess.remove_absolute(_path(_now) + ".gz.part"); state[_now].got = 0; _again("NOT AVAILABLE RIGHT NOW"); return
	var f := FileAccess.open(_path(_now) + ".gz.part", FileAccess.READ_WRITE if got > 0 else FileAccess.WRITE)
	if not f: _fail("CANNOT WRITE TO THE PHONE"); return
	f.seek(got); var ok := f.store_buffer(body); f.flush(); ok = ok and f.get_error() == OK; f.close()
	if not ok: _fail("NOT ENOUGH SPACE ON THE PHONE"); return
	state[_now].got = got + body.size(); _tried = 0; changed.emit(_now)
	if state[_now].got >= size: _all = true
	else: _ask()

func _done() -> void:
	var w := _now; var p := _path(w); var came := p + ".gz.part"
	if not _whole(came, int(list[w].size), list[w].sha256):          # not what it should be: nothing of it is used
		DirAccess.remove_absolute(came); state[w].got = 0; _spoilt += 1          # once more, and then not again by itself: it costs him data
		if _spoilt > 1: _fail("THE FILE CAME DAMAGED")
		else: _again("THE FILE CAME DAMAGED")
		return
	var all := FileAccess.get_file_as_bytes(came).decompress(int(list[w].full), FileAccess.COMPRESSION_GZIP)
	var f := FileAccess.open(p + ".new", FileAccess.WRITE); var ok := f != null and f.store_buffer(all)
	if f: f.flush(); f.close()
	if not ok or not _whole(p + ".new", int(list[w].full), list[w].full256): DirAccess.remove_absolute(p + ".new"); _fail("NOT ENOUGH SPACE ON THE PHONE"); return
	if DirAccess.rename_absolute(p + ".new", p) != OK: _fail("CANNOT WRITE TO THE PHONE"); return
	DirAccess.remove_absolute(came)
	print("PACK %s here after %.1f s" % [w, (Time.get_ticks_msec() - _began) * 0.001])
	state.erase(w); _stop(); changed.emit(w)

func _again(why: String) -> void:
	if _tried >= TRIES.size(): _fail(why); return
	_pause = TRIES[_tried]; _tried += 1
func _fail(why: String) -> void:
	var w := _now; state[w].what = "fail"; state[w].why = why; print("PACK %s failed: %s" % [w, why]); _stop(); changed.emit(w)

## back from another app, perhaps with a connection: what had failed for want of one is tried again
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED:
		for w in state: if state[w].what == "fail" and state[w].why == "NO CONNECTION": state[w].what = "wait"
