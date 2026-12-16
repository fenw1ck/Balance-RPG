class_name Comic
extends Node3D
## Sound written out, the way graphic novels letter it (owner, 16 Dec 2026): a growl's GRRRR wraps
## itself round the angry dog, a yelp pops, a howl rises. For players who can't hear the game, and a
## pleasure for those who can. Also manga marks over a head: the arced zigzag (frustration, anger, an
## attack) and the teardrop in the same place (disappointment, confusion).

const STYLE := {
	"growl_bark": {"text": ["GRRRR", "GRRRRR", "GRR RAWF!"], "colour": Color("e8452a"), "size": 72, "radius": 0.8, "shake": 0.035, "sweep": 0.16},
	"yelp": {"text": ["YIP!", "YELP!", "AIP!"], "colour": Color("ffd34a"), "size": 64, "radius": 0.6, "shake": 0.0, "sweep": 0.05},
	"whimper": {"text": ["hnnn...", "mmnn...", "hng..."], "colour": Color("a8ccff"), "size": 44, "radius": 0.55, "shake": 0.0, "sweep": -0.05},
	"howl": {"text": ["AWOOOOO", "AROOOOO"], "colour": Color("eadcff"), "size": 84, "radius": 1.6, "shake": 0.0, "sweep": 0.14},
	"screaming": {"text": ["YIP!", "YAP!", "AROO!", "WOO!", "YIP YIP!"], "colour": Color("ffb24a"), "size": 52, "radius": 0.6, "shake": 0.015, "sweep": 0.08},
	"panting": {"text": ["hah hah", "hah"], "colour": Color("ffffff"), "size": 36, "radius": 0.5, "shake": 0.0, "sweep": 0.0},
	"runner_hiss": {"text": ["shhhhhh", "sssshhh"], "colour": Color("cfe2ff"), "size": 44, "radius": 1.2, "shake": 0.0, "sweep": -0.03},
}
const LIFE := 1.3
const MAX_WORDS := 14

var words: Array = []           # {letters, anchor, offset, t, style}
var marks := {}                 # target node -> Sprite3D
var anger_tex: ImageTexture
var drop_tex: ImageTexture
var clock := 0.0
var log: Array = []             # what has been written (tests read it)


func _ready() -> void:
	anger_tex = _anger()
	drop_tex = _drop()


## Write a sound out round a target (a dog, the sled, the team).
func word(sound: String, anchor: Node3D, offset := Vector3(0, 0.6, 0)) -> void:
	if not STYLE.has(sound) or anchor == null:
		return
	var st: Dictionary = STYLE[sound]
	var text: String = st["text"][randi() % st["text"].size()]
	log.append(text)
	if words.size() >= MAX_WORDS:
		_free(words.pop_front())
	var letters: Array = []
	for k in text.length():
		var l := Label3D.new()
		l.text = text[k]
		l.font_size = int(st["size"]) + k * 3              # letters swell along the word
		l.outline_size = 18
		l.outline_modulate = Color(0.09, 0.06, 0.15)
		l.modulate = st["colour"]
		l.pixel_size = 0.009
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.render_priority = 10
		l.outline_render_priority = 9
		add_child(l)
		letters.append(l)
	words.append({"letters": letters, "anchor": anchor, "offset": offset, "t": 0.0, "style": st,
		"spin": randf_range(-0.4, 0.4)})


func _free(w: Dictionary) -> void:
	for l in w["letters"]:
		(l as Node).queue_free()


## A manga mark over a head: "anger", "drop", or "" for none.
func mark(target: Node3D, kind: String, head := Vector3(0, 1.05, -0.45)) -> void:
	if target == null:
		return
	var s: Sprite3D = marks.get(target)
	if kind == "":
		if s:
			s.visible = false
		return
	if s == null:
		s = Sprite3D.new()
		s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		s.no_depth_test = true
		s.render_priority = 10
		s.pixel_size = 0.0042
		add_child(s)
		marks[target] = s
	s.texture = anger_tex if kind == "anger" else drop_tex
	s.set_meta("kind", kind)
	s.set_meta("head", head)
	s.set_meta("target", target)
	s.visible = true


func _process(delta: float) -> void:
	clock += delta
	var cam := get_viewport().get_camera_3d()
	for w in words.duplicate():
		w["t"] = float(w["t"]) + delta
		var t: float = w["t"]
		var anchor: Node3D = w["anchor"]
		if t > LIFE or not is_instance_valid(anchor):
			_free(w)
			words.erase(w)
			continue
		var st: Dictionary = w["style"]
		var c: Vector3 = anchor.global_position + w["offset"]
		var face := 0.0                      # the arc is centred on the side facing the camera
		if cam:
			var to := cam.global_position - c
			face = atan2(to.z, to.x)
		var letters: Array = w["letters"]
		var n := letters.size()
		var r: float = st["radius"] * (0.9 + 0.25 * t)
		var span := minf(PI * 1.25, 0.32 * n)  # wraps round the dog's sides
		var pop := clampf(t / 0.12, 0.0, 1.0)
		var fade := clampf((LIFE - t) / 0.4, 0.0, 1.0)
		for k in n:
			var u := (float(k) - (n - 1) / 2.0) / maxf(1.0, n - 1)
			var a := face - u * span + float(w["spin"]) * t
			var p := c + Vector3(cos(a) * r, u * float(st["sweep"]) * n + 0.25 * t, sin(a) * r)
			var sh: float = st["shake"]
			if sh > 0.0:
				p += Vector3(randf_range(-sh, sh), randf_range(-sh, sh), randf_range(-sh, sh))
			var l: Label3D = letters[k]
			l.global_position = p
			var near := 1.0
			if cam:               # close up, the lettering shrinks so it never covers what you are working on
				near = clampf(cam.global_position.distance_to(p) / 9.0, 0.22, 1.0)
			l.scale = Vector3.ONE * (0.5 + 0.5 * pop) * near
			l.modulate.a = fade
			l.outline_modulate.a = fade
	for target in marks.keys():
		var s: Sprite3D = marks[target]
		if not is_instance_valid(target):
			s.queue_free()
			marks.erase(target)
			continue
		if not s.visible:
			continue
		var head: Vector3 = s.get_meta("head")
		var b: Basis = target.global_basis
		var p: Vector3 = target.global_position + b * head + b.x * 0.12   # a little to one side, diagonal on the head
		if s.get_meta("kind") == "anger":
			s.scale = Vector3.ONE * (1.0 + 0.18 * absf(sin(clock * 7.0)))   # it throbs
		else:
			p.y -= fmod(clock * 0.25, 0.12)                                   # the drop slides
			s.scale = Vector3.ONE
		s.global_position = p


func visible_marks() -> Dictionary:
	var out := {}
	for t in marks:
		if (marks[t] as Sprite3D).visible:
			out[t] = (marks[t] as Sprite3D).get_meta("kind")
	return out


# ---- the two marks, drawn once ----

static func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return p.distance_to(a + ab * t)


static func _anger() -> ImageTexture:
	# an arced zigzag, drawn diagonally: red with a dark edge
	var n := 96
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var pts: Array = []
	for k in 9:
		var u := float(k) / 8.0
		var a := lerpf(-2.4, -0.7, u)                       # along an arc
		var r := 34.0 + (9.0 if k % 2 == 0 else -9.0)       # in and out: the zigzag
		pts.append(Vector2(58, 64) + Vector2(cos(a), sin(a)) * r)
	for y in n:
		for x in n:
			var p := Vector2(x, y)
			var d := 99.0
			for k in pts.size() - 1:
				d = minf(d, _seg_dist(p, pts[k], pts[k + 1]))
			if d <= 3.6:
				img.set_pixel(x, y, Color("e8302a"))
			elif d <= 6.0:
				img.set_pixel(x, y, Color(0.12, 0.03, 0.05))
	return ImageTexture.create_from_image(img)


static func _drop() -> ImageTexture:
	# a teardrop: pale blue, a dark edge, a white glint
	var n := 96
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := Vector2(48, 60)
	var r := 22.0
	var tip := Vector2(48, 10)
	for y in n:
		for x in n:
			var p := Vector2(x, y)
			var inside := p.distance_to(c) <= r
			if not inside and y >= tip.y and y < c.y:
				var w := r * (float(y) - tip.y) / (c.y - tip.y)
				inside = absf(x - c.x) <= w * 0.95
			var edge := p.distance_to(c) <= r + 3.0
			if not edge and y >= tip.y - 3 and y < c.y:
				var w2 := (r + 3.0) * (float(y) - tip.y + 3.0) / (c.y - tip.y + 3.0)
				edge = absf(x - c.x) <= w2
			if inside:
				img.set_pixel(x, y, Color("8fc7ff") if p.distance_to(Vector2(40, 58)) > 6.0 else Color.WHITE)
			elif edge:
				img.set_pixel(x, y, Color(0.08, 0.12, 0.25))
	return ImageTexture.create_from_image(img)
