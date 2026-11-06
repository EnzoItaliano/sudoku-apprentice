extends SceneTree
## PROTOTYPE - NOT FOR PRODUCTION (story 028). Trains the softmax classifier on the glyph
## atlas only (never on samples/), with shift, scale, blur, weight and noise augmentation,
## and writes assets/classifier_weights.json. Fixed seed.
##   godot --headless --path . -s res://prototypes/picture-import/train_classifier.gd

const Recognizer: GDScript = preload("recognizer.gd")
const VARIANTS: int = 60
const EPOCHS: int = 12


func _initialize() -> void:
	var base: String = (get_script() as Script).resource_path.get_base_dir()
	var atlas: Image = Recognizer.decode(Recognizer.read_bytes(base.path_join("assets/glyphs.png")))
	atlas.convert(Image.FORMAT_L8)
	var side: int = atlas.get_width() / 9
	var rng := RandomNumberGenerator.new()
	rng.seed = 28
	var xs: Array[PackedFloat32Array] = []
	var ys: PackedInt32Array = PackedInt32Array()
	var t0: int = Time.get_ticks_msec()
	for row: int in atlas.get_height() / side:
		for d: int in 9:
			var glyph: Image = atlas.get_region(Rect2i(d * side, row * side, side, side))
			for k: int in VARIANTS:
				var v: PackedFloat32Array = Recognizer.digit_vector(_augment(glyph, rng))
				if not v.is_empty():
					xs.append(Recognizer.downsample(v))
					ys.append(d)
	print("samples ", xs.size(), " built in ", Time.get_ticks_msec() - t0, " ms")
	var dim: int = Recognizer.CLS * Recognizer.CLS
	var weights: Array[PackedFloat32Array] = []
	for c: int in 9:
		var w: PackedFloat32Array = PackedFloat32Array()
		w.resize(dim + 1)
		weights.append(w)
	var order: PackedInt32Array = PackedInt32Array()
	order.resize(xs.size())
	for i: int in xs.size():
		order[i] = i
	var logits: PackedFloat32Array = PackedFloat32Array()
	logits.resize(9)
	for epoch: int in EPOCHS:
		for i: int in range(xs.size() - 1, 0, -1):
			var j: int = rng.randi_range(0, i)
			var tmp: int = order[i]
			order[i] = order[j]
			order[j] = tmp
		var rate: float = 0.5 / (1.0 + epoch * 0.5)
		var right: int = 0
		for index: int in order:
			var x: PackedFloat32Array = xs[index]
			var top: float = -INF
			var best: int = 0
			for c: int in 9:
				var w: PackedFloat32Array = weights[c]
				var s: float = w[dim]
				for i: int in dim:
					s += w[i] * x[i]
				logits[c] = s
				if s > top:
					top = s
					best = c
			right += 1 if best == ys[index] else 0
			var total: float = 0.0
			for c: int in 9:
				total += exp(logits[c] - top)
			for c: int in 9:
				var p: float = exp(logits[c] - top) / total
				var err: float = ((1.0 if c == ys[index] else 0.0) - p) * rate
				var w: PackedFloat32Array = weights[c]
				for i: int in dim:
					w[i] += err * x[i]
				w[dim] += err
				weights[c] = w
		print("epoch ", epoch, " train accuracy ", snappedf(100.0 * right / xs.size(), 0.01), "%")
	var out: Array = []
	for w: PackedFloat32Array in weights:
		var row: Array = []
		for value: float in w:
			row.append(snappedf(value, 0.0001))
		out.append(row)
	var f: FileAccess = FileAccess.open(base.path_join("assets/classifier_weights.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"weights": out, "note": "softmax, %dx%d input + bias; see train_classifier.gd" % [Recognizer.CLS, Recognizer.CLS]}))
	f.close()
	print("wrote weights, total ", Time.get_ticks_msec() - t0, " ms")
	quit()


func _augment(glyph: Image, rng: RandomNumberGenerator) -> PackedByteArray:
	var cell: int = Recognizer.CELL
	var size: int = roundi(cell * rng.randf_range(0.8, 1.1))
	var scaled: Image = glyph.duplicate()
	scaled.resize(size, size, Image.INTERPOLATE_LANCZOS)
	if rng.randf() < 0.4:
		var low: int = roundi(size * rng.randf_range(0.5, 0.8))
		scaled.resize(low, low, Image.INTERPOLATE_BILINEAR)
		scaled.resize(size, size, Image.INTERPOLATE_BILINEAR)
	var canvas: Image = Image.create_empty(cell, cell, false, Image.FORMAT_L8)
	canvas.fill(Color.WHITE)
	var dx: int = (cell - size) / 2 + rng.randi_range(-2, 2)
	var dy: int = (cell - size) / 2 + rng.randi_range(-2, 2)
	canvas.blit_rect(scaled, Rect2i(0, 0, size, size), Vector2i(dx, dy))
	var data: PackedByteArray = canvas.get_data()
	var gamma: float = rng.randf_range(0.6, 1.6)  # thinner or heavier strokes
	var sigma: float = rng.randf_range(0.0, 0.05)
	var paper: float = rng.randf_range(0.6, 1.0)
	for i: int in data.size():
		var v: float = pow(data[i] / 255.0, gamma)
		data[i] = clampi(int((v * paper + rng.randfn(0.0, sigma)) * 255.0), 0, 255)
	return data
