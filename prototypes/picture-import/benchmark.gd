extends Node
## PROTOTYPE - NOT FOR PRODUCTION (story 028). Benchmark and one-shot reader.
## Self-contained: needs only recognizer.gd, assets/ and the pictures. Args after "--":
##   --manifest=<path>   samples manifest (default samples/manifest.json next to this script)
##   --method=template|classifier|both   (default both)
##   --split=all|tune|holdout   (default all)
##   --out=<path>        also write the report here (default user://results.txt on Android)
##   --image=<path>      read one picture and print the puzzle and unsure mask instead
##   --verbose           print each wrong cell

const Recognizer: GDScript = preload("recognizer.gd")

var _lines: PackedStringArray = PackedStringArray()


func _ready() -> void:
	var base: String = (get_script() as Script).resource_path.get_base_dir()
	var args: Dictionary = {"manifest": base.path_join("samples/manifest.json"), "method": "both", "split": "all", "out": "", "image": ""}
	var verbose: bool = false
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--verbose":
			verbose = true
		elif arg.begins_with("--") and arg.contains("="):
			args[arg.get_slice("=", 0).trim_prefix("--")] = arg.get_slice("=", 1)
	if OS.has_feature("android"):
		args["out"] = "user://results.txt"
	var t0: int = Time.get_ticks_usec()
	var recognizer: RefCounted = Recognizer.new()
	recognizer.load_assets(base.path_join("assets"))
	_say("platform %s | %s | assets loaded in %d ms" % [OS.get_name(), Engine.get_version_info()["string"], (Time.get_ticks_usec() - t0) / 1000])
	if args["image"] != "":
		_read_one(recognizer, args["image"], "template" if args["method"] == "both" else args["method"])
		get_tree().quit()
		return
	var methods: Array = ["template", "classifier"] if args["method"] == "both" else [args["method"]]
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(args["manifest"]))
	var samples: Array = manifest["samples"]
	_say("manifest %s: %d pictures" % [args["manifest"], samples.size()])
	for method: String in methods:
		await _run_method(recognizer, method, samples, args["manifest"].get_base_dir(), args["split"], verbose)
	if args["out"] != "":
		var f: FileAccess = FileAccess.open(args["out"], FileAccess.WRITE)
		f.store_string("\n".join(_lines) + "\n")
		f.close()
	_say("BENCH_DONE")
	get_tree().quit()


func _say(line: String) -> void:
	print(line)
	_lines.append(line)


func _read_one(recognizer: RefCounted, path: String, method: String) -> void:
	var r: Dictionary = recognizer.read_picture(Recognizer.read_bytes(path), method)
	_say("grid_found: %s %s" % [r["grid_found"], r.get("reason", "")])
	_say("puzzle: " + r["puzzle"])
	_say("unsure: " + r["unsure_mask"])
	_say("corners: %s" % [r["corners"]])
	_say("time_ms: %d" % (r["usec"]["total"] / 1000))


func _run_method(recognizer: RefCounted, method: String, samples: Array, dir: String, split: String, verbose: bool) -> void:
	_say("")
	_say("## Method: %s (split: %s)" % [method, split])
	_say("| picture | category | split | cells | all 81 | ms | wrong flagged | wrong UNFLAGGED | right but flagged | printed digits read |")
	_say("|---|---|---|---:|---|---:|---:|---:|---:|---:|")
	var groups: Dictionary = {}
	for s: Dictionary in samples:
		if split != "all" and s["split"] != split:
			continue
		var bytes: PackedByteArray = Recognizer.read_bytes(dir.path_join(s["file"]))
		var r: Dictionary = recognizer.read_picture(bytes, method)
		var answer: String = s["answer"]
		var correct: int = 0
		var flagged_wrong: int = 0
		var unflagged_wrong: int = 0
		var flagged_right: int = 0
		var digits_total: int = 0
		var digits_read: int = 0
		for i: int in 81:
			var right: bool = r["grid_found"] and r["puzzle"][i] == answer[i].replace("0", ".")
			var flagged: bool = r["unsure_mask"][i] == "?"
			if answer[i] != "." and answer[i] != "0":
				digits_total += 1
				digits_read += 1 if right else 0
			if right:
				correct += 1
				flagged_right += 1 if flagged else 0
			else:
				flagged_wrong += 1 if flagged else 0
				unflagged_wrong += 0 if flagged else 1
				if verbose:
					print("   wrong r%dc%d: read %s, answer %s, flagged %s" % [i / 9 + 1, i % 9 + 1, r["puzzle"][i], answer[i], flagged])
		var ms: float = r["usec"]["total"] / 1000.0
		_say("| %s | %s | %s | %d/81 | %s | %.0f | %d | %d | %d | %d/%d |" % [s["file"], s["category"], s["split"], correct,
			"yes" if correct == 81 else ("NO GRID" if not r["grid_found"] else "no"), ms, flagged_wrong, unflagged_wrong, flagged_right, digits_read, digits_total])
		var keys: Array[String] = ["TOTAL", s["category"]]
		keys.append("all clean" if s["category"] == "clean" else ("all photos" if s["category"].begins_with("photo") else "all synthetic"))
		keys.append("%s / %s" % [keys[2], s["split"]])
		for key: String in keys:
			var g: Dictionary = groups.get_or_add(key, {"pictures": 0, "correct": 0, "perfect": 0, "ms": 0.0, "max_ms": 0.0, "fw": 0, "uw": 0, "fr": 0, "no_grid": 0, "dr": 0, "dt": 0})
			g["pictures"] += 1
			g["correct"] += correct
			g["perfect"] += 1 if correct == 81 else 0
			g["ms"] += ms
			g["max_ms"] = maxf(g["max_ms"], ms)
			g["fw"] += flagged_wrong
			g["uw"] += unflagged_wrong
			g["fr"] += flagged_right
			g["no_grid"] += 0 if r["grid_found"] else 1
			g["dr"] += digits_read
			g["dt"] += digits_total
		await get_tree().process_frame
	_say("")
	_say("| group (%s) | pictures | cells correct | %% | pictures all correct | no grid | mean ms | max ms | total ms | wrong flagged | wrong UNFLAGGED | right but flagged | printed digits read | digits % |" % method)
	_say("|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|")
	var keys: Array = groups.keys()
	keys.sort()
	for key: String in keys:
		var g: Dictionary = groups[key]
		_say("| %s | %d | %d/%d | %.2f | %d | %d | %.0f | %.0f | %.0f | %d | %d | %d | %d/%d | %.2f |" % [key, g["pictures"], g["correct"], g["pictures"] * 81,
			100.0 * g["correct"] / (g["pictures"] * 81), g["perfect"], g["no_grid"], g["ms"] / g["pictures"], g["max_ms"], g["ms"], g["fw"], g["uw"], g["fr"],
			g["dr"], g["dt"], 100.0 * g["dr"] / g["dt"]])
	if not groups.has("all photos"):
		_say("real photos in this manifest: 0")
