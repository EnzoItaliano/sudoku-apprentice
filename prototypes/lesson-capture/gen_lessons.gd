extends SceneTree
## Throwaway: derives the 10 lesson positions from the shipped puzzles and writes
## src/data/lessons/<id>.json, merging hand-written text from lesson_texts.json.
## Run: godot --headless --path . -s res://prototypes/lesson-capture/gen_lessons.gd -- [--write]

# technique id -> source puzzle and which digits to highlight in the pattern cells (empty = all candidates)
const CHOICES: Dictionary = {
	"naked_single": {"puzzle": "naked_single-002", "digits": []},
	"hidden_single": {"puzzle": "hidden_single-003", "digits": []},
	"naked_pair": {"puzzle": "naked_pair-004", "digits": []},
	"hidden_pair": {"puzzle": "hidden_pair-001", "digits": []},
	"pointing_pair": {"puzzle": "pointing_pair-004", "digits": []},
	"naked_triple": {"puzzle": "naked_triple-001", "digits": []},
	"x_wing": {"puzzle": "x_wing-004", "digits": []},
	"xy_wing": {"puzzle": "xy_wing-002", "digits": []},
	"swordfish": {"puzzle": "swordfish-001", "digits": []},
	"simple_chains": {"puzzle": "simple_chains-002", "digits": []},
}


func _digits_of(mask: int) -> String:
	var s: String = ""
	for d: int in range(1, 10):
		if mask & (1 << (d - 1)):
			s += str(d)
	return s


func _initialize() -> void:
	var write: bool = OS.get_cmdline_user_args().has("--write")
	var overrides: Dictionary = {}
	var tf: FileAccess = FileAccess.open("res://prototypes/lesson-capture/lesson_choices.json", FileAccess.READ)
	if tf != null:
		overrides = JSON.parse_string(tf.get_as_text())
	var texts: Dictionary = {}
	var xf: FileAccess = FileAccess.open("res://prototypes/lesson-capture/lesson_texts.json", FileAccess.READ)
	if xf != null:
		texts = JSON.parse_string(xf.get_as_text())
	var detector: TechniqueDetector = TechniqueDetector.from_file()
	var library: PuzzleLibrary = PuzzleLibrary.from_directory()
	for t: Dictionary in detector.techniques:
		var id: String = t["id"]
		var level: int = int(t["level"])
		var choice: Dictionary = CHOICES[id]
		if overrides.has(id):
			choice = overrides[id]
		var puzzle: Dictionary = {}
		for p: Dictionary in library.puzzles_for(id):
			if p["id"] == choice["puzzle"]:
				puzzle = p
		var board: BoardState = BoardState.from_string(puzzle["givens"])
		if choice.has("advance"):
			for _i: int in int(choice["advance"]):
				detector.apply_step(board, detector.next_step(board, level))
		else:
			while not board.is_solved():
				var low: Dictionary = detector.next_step(board, level - 1)
				if low["stuck"]:
					break
				detector.apply_step(board, low)
		var step: Dictionary = detector.next_step(board, level)
		# keep one elimination: pre-apply the rest (all are true consequences)
		var answer_elim: Dictionary = {}
		if step["eliminations"].size() > 0:
			var keep: int = int(choice.get("keep", 0))
			answer_elim = step["eliminations"][keep]
			for i: int in step["eliminations"].size():
				if i != keep:
					board.eliminate(step["eliminations"][i]["cell"], step["eliminations"][i]["digit"])
			step = detector.next_step(board, level)
			if step["technique"] != id or step["eliminations"].size() != 1:
				print("!! ", id, " step changed after pre-elimination: ", step)
		var answer: Dictionary
		if step["placements"].size() > 0:
			answer = {"type": "place", "cell": step["placements"][0]["cell"], "digit": step["placements"][0]["digit"]}
		else:
			answer = {"type": "eliminate", "cell": step["eliminations"][0]["cell"], "digit": step["eliminations"][0]["digit"]}
		var digits: Array = []
		for dv: Variant in choice.get("digits", []):
			digits.append(int(dv))
		if answer["type"] == "place":
			digits = [answer["digit"]]
		var pat_cells: Array = step["cells"]
		var pat_cands: Array = []
		for cell: int in pat_cells:
			for d: int in range(1, 10):
				if board.has_candidate(cell, d) and (digits.is_empty() or digits.has(d)):
					if not (answer["type"] == "eliminate" and cell == answer["cell"] and d == answer["digit"]):
						pat_cands.append({"cell": cell, "digit": d})
		var basic: BoardState = BoardState.from_string(board.to_string_81())
		var cand_list: Array = []
		for c: int in 81:
			cand_list.append(_digits_of(board.candidates[c]))
		print("== ", id, " ", puzzle["id"], " answer=", answer, " cells=", pat_cells)
		for cell: int in pat_cells:
			print("   cell ", cell, " r", cell / 9 + 1, "c", cell % 9 + 1, " cands ", _digits_of(board.candidates[cell]))
		var ac: int = answer["cell"]
		print("   answer cell r", ac / 9 + 1, "c", ac % 9 + 1, " cands ", _digits_of(board.candidates[ac]))
		if write:
			var lesson: Dictionary = texts.get(id, {})
			var out: String = "{\n"
			out += "\t\"technique\": \"%s\",\n" % id
			for key: String in ["title"]:
				out += "\t%s: %s,\n" % [JSON.stringify(key), JSON.stringify(lesson.get(key, "TODO"))]
			out += "\t\"explain\": [\n"
			var ex: Array = lesson.get("explain", ["TODO"])
			for i: int in ex.size():
				out += "\t\t%s%s\n" % [JSON.stringify(ex[i]), "," if i < ex.size() - 1 else ""]
			out += "\t],\n"
			for key: String in ["pattern_caption", "prompt", "success", "wrong_cell", "wrong_digit", "wrong_generic"]:
				out += "\t%s: %s,\n" % [JSON.stringify(key), JSON.stringify(lesson.get(key, "TODO"))]
			out += "\t\"board\": %s,\n" % JSON.stringify(board.to_string_81())
			if basic.candidates != board.candidates:
				out += "\t\"candidates\": %s,\n" % JSON.stringify(cand_list)
			out += "\t\"pattern\": %s,\n" % JSON.stringify({"cells": pat_cells, "candidates": pat_cands})
			out += "\t\"answer\": %s\n}\n" % JSON.stringify(answer)
			var f: FileAccess = FileAccess.open("res://src/data/lessons/%s.json" % id, FileAccess.WRITE)
			f.store_string(out)
	quit()
