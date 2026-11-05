extends SceneTree
## PROTOTYPE - NOT FOR PRODUCTION
## Headless check for story 007 (ProgressState rewards/streak + ProgressStore). Exit 1 on failure.

const PATH := "user://progress_verify_test.json"
var _fails: int = 0
var _day: int = 100
var _ids: Array[String] = []
var _rewards := {"xp_per_lesson": 10, "xp_per_practice": 20}


func _check(name: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL "), name)
	if not ok:
		_fails += 1


func _new() -> ProgressState:
	return ProgressState.new(_ids, _rewards, func() -> int: return _day)


func _write(text: String) -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _good(over: Dictionary) -> String:
	var d := {"version": 1, "lessons_completed": [], "practices_completed": [], "xp": 0, "streak": 0, "last_played_day": -1}
	d.merge(over, true)
	return JSON.stringify(d)


func _initialize() -> void:
	for e: Dictionary in TechniqueDetector.from_file().techniques:
		_ids.append(e["id"])
	var store := ProgressStore.new(PATH)
	store.delete()

	# XP
	var p := _new()
	p.mark_lesson_completed(_ids[0])
	_check("xp 10 on first lesson", p.xp == 10)
	p.mark_lesson_completed(_ids[0])
	_check("no xp on lesson replay", p.xp == 10)
	p.mark_practice_completed(_ids[0])
	_check("xp 20 on first practice (total 30)", p.xp == 30)
	p.mark_practice_completed(_ids[0])
	_check("no xp on practice replay", p.xp == 30)
	var ret: bool = p.mark_lesson_completed(_ids[5])
	_check("rejected locked mark awards nothing", not ret and p.xp == 30 and p.streak == 1)
	_check("no rewards given -> xp stays 0", ProgressState.new(_ids).mark_lesson_completed(_ids[0]))

	# Streak
	_day = 100
	var s := _new()
	s.mark_lesson_completed(_ids[0])
	_check("first lesson ever -> streak 1", s.streak == 1 and s.last_played_day == 100)
	s.mark_practice_completed(_ids[0])
	s.mark_lesson_completed(_ids[1])
	_check("second lesson same day unchanged", s.streak == 1)
	_day = 101
	s.mark_lesson_completed(_ids[2] if false else _ids[1])
	_check("next day -> streak 2", s.streak == 2 and s.current_streak(101) == 2)
	_check("practice alone does not touch streak", (func() -> bool:
		var before := s.streak
		s.mark_practice_completed(_ids[1])
		return s.streak == before).call())
	_day = 99
	var changes: Array[int] = [0]
	s.progress_changed.connect(func() -> void: changes[0] += 1)
	s.mark_lesson_completed(_ids[1])
	_check("clock backwards -> unchanged, no signal", s.streak == 2 and s.last_played_day == 101 and changes[0] == 0)
	_day = 103
	_check("skipped a day: current_streak is 0", s.current_streak(103) == 0)
	s.mark_lesson_completed(_ids[1])
	_check("next lesson after a gap -> streak 1", s.streak == 1 and s.last_played_day == 103)

	# Round trip
	_check("save returns true", store.save(s))
	var loaded := store.load_progress(_ids, _rewards, func() -> int: return _day)
	_check("round trip identical (to_dict)", loaded.to_dict() == s.to_dict())
	print("  ", loaded.to_dict())
	_check("no temp file left", not FileAccess.file_exists(PATH + ".tmp"))
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	_check("file holds version", raw.get("version") == 1.0 and ProgressStore.SAVE_VERSION == 1)
	_check("DEFAULT_SAVE_PATH is user://", ProgressStore.DEFAULT_SAVE_PATH.begins_with("user://"))

	# Bad files -> fresh
	var fresh := _new().to_dict()
	store.delete()
	_check("missing file -> fresh", store.load_progress(_ids, _rewards).to_dict() == fresh)
	var bad := {
		"empty file": "", "garbage text": "not json {{{", "JSON array": "[1,2]",
		"wrong field type (xp string)": _good({"xp": "5"}),
		"wrong list type": _good({"lessons_completed": "naked_single"}),
		"non-string list item": _good({"lessons_completed": [1]}),
		"fractional xp": _good({"xp": 1.5}),
		"negative xp": _good({"xp": -5}), "negative streak": _good({"streak": -1}),
		"last_played_day below -1": _good({"last_played_day": -2}),
		"unknown version": _good({"version": 2}),
	}
	for name: String in bad:
		_write(bad[name])
		_check("%s -> fresh" % name, store.load_progress(_ids, _rewards).to_dict() == fresh)
	_write(_good({"lessons_completed": ["naked_single", "bogus_tech"], "practices_completed": ["nope"], "xp": 7}))
	var d := store.load_progress(_ids, _rewards).to_dict()
	_check("unknown ids dropped, valid kept", d["lessons_completed"] == ["naked_single"] and d["practices_completed"] == [] and d["xp"] == 7)
	# Hardening (story 012)
	_write(_good({"xp": ProgressState.MAX_XP}))
	_check("xp at bound accepted", store.load_progress(_ids, _rewards, func() -> int: return _day).xp == ProgressState.MAX_XP)
	var hard := {
		"xp above bound": _good({"xp": ProgressState.MAX_XP + 1}),
		"streak above bound": _good({"streak": ProgressState.MAX_STREAK + 1}),
		"day above bound": _good({"last_played_day": ProgressState.MAX_DAY + 1}),
		"last_played_day 2 days ahead": _good({"last_played_day": _day + 2}),
	}
	for name: String in hard:
		_write(hard[name])
		_check("%s -> fresh" % name, store.load_progress(_ids, _rewards, func() -> int: return _day).to_dict() == fresh)
	_write(_good({"last_played_day": _day + 1}))
	_check("last_played_day tomorrow accepted", store.load_progress(_ids, _rewards, func() -> int: return _day).last_played_day == _day + 1)
	var today: int = ProgressState.default_clock()
	var bias: int = int(Time.get_time_zone_from_system().get("bias", 0))
	_check("default_clock equals bias-based local day", today == floori((Time.get_unix_time_from_system() + bias * 60) / 86400.0))

	# Failed temp write keeps the old save
	_write(_good({"xp": 42}))
	var failing := FailingTempStore.new(PATH)
	var keep := _new()
	keep.xp = 7
	_check("save returns false when temp write fails", not failing.save(keep))
	_check("old save intact after failed save", store.load_progress(_ids, _rewards, func() -> int: return _day).xp == 42)

	store.delete()
	_check("test save deleted", not store.exists())

	# No network
	var hits: int = 0
	for dir: String in ["res://src/features/progress/", "res://src/app/"]:
		for f: String in DirAccess.get_files_at(dir):
			if f.ends_with(".gd"):
				var text := FileAccess.get_file_as_string(dir + f)
				for word in ["HTTPRequest", "HTTPClient", "WebSocket", "PacketPeer", "ENet", "JavaScriptBridge"]:
					if text.contains(word):
						hits += 1
	print("network hits: ", hits)
	_check("no network API usage", hits == 0)

	print("FAILURES: ", _fails)
	quit(1 if _fails > 0 else 0)


## Store whose temporary file cannot be created (folder does not exist).
class FailingTempStore extends ProgressStore:
	func _temp_path() -> String:
		return "user://no_such_folder_012/progress.tmp"
