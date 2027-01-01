class_name TownDress
extends RefCounted
## A person dressed for their town (the Characters sheet's starting city), in their own clothes colour (the
## sheet's "Look: clothes colour"): the town's kit from its 3D module, then the top of the outfit and the kit's
## main garment tinted to the person's colour. Crystal and the Research Station wear the cold-weather outfit.

const DRESSERS := {"Acorn": "Acorn3D", "Cotyledon": "Cotyledon3D", "Ruby": "Ruby3D", "Capital": "Capital3D",
	"Bird": "Bird3D", "Tidal": "Tidal3D", "Basket": "Basket3D", "Coldspot": "Coldspot3D", "Pirate's Cove": "Cove3D"}


## The figure for someone in data/character_looks.json, dressed for their town.
static func figure(name: String) -> Node3D:
	var p: Dictionary = people().get(name, {})
	var look: Dictionary = Appearance.default_look()
	look.merge(p.get("look", {}), true)
	# a hairstyle chosen for this round (data/character_focus.json): short hair until the town's clothes are
	# approved (owner, 28 Dec 2026)
	var st0: Dictionary = focus_states().get(name, {})
	if st0.has("hair_style"):
		look["hair_style"] = String(st0["hair_style"])
	var town := String(p.get("town", "Good Road"))
	look["outfit"] = "crystal" if town in ["Crystal", "Research Station"] else "goodroad"
	var fig := Appearance.make(look)
	var skin: Color = Appearance.SKIN[clampi(int(look.get("skin", 3)), 0, Appearance.SKIN.size() - 1)]
	var hair: Color = Appearance.HAIR[clampi(int(look.get("hair", 2)), 0, Appearance.HAIR.size() - 1)]
	var col := Appearance.distinct(Color(String(look.get("clothes_hex", "6b7d3a"))), [skin, hair])
	# states chosen for this person, so only their one new thing is new (owner, 27 Dec 2026)
	var states: Dictionary = focus_states().get(name, {})
	for st in states:
		fig.set_meta("state_" + String(st), states[st])
	dress(fig, town, name.length(), col)
	stand_apart(fig, [skin, hair])
	if fig.has_meta("legs_under"):              # legs under a long skirt or robe wear its colour, so a step never
		Appearance.paint(fig, "trouser_col", col.darkened(0.15))   # shows a different colour through it
	var ok: Dictionary = approved().get(name, {})
	if not ok.is_empty():                       # approved as final: exactly the colours the owner saw
		var body := fig.find_child("body", true, false) as MeshInstance3D
		var sm := body.get_surface_override_material(0) as ShaderMaterial if body else null
		if sm:                                   # (each only where recorded: a missing one had left no figure at all)
			if ok.has("top"):
				var t := Color(String(ok.top))
				sm.set_shader_parameter("top_col", Color(minf(t.r / 0.64, 1.0), minf(t.g / 0.64, 1.0), minf(t.b / 0.64, 1.0)))
			if ok.has("trousers"):
				sm.set_shader_parameter("trouser_col", Color(String(ok.trousers)))
			if ok.has("boots"):
				sm.set_shader_parameter("boot_col", Color(String(ok.boots)))
		# (and each sewn piece in the colour it was approved in: the colours are the owner's, 30 Dec 2026)
		var worn: Dictionary = ok.get("worn", {})
		for c in fig.find_children("*", "MeshInstance3D", true, false):
			var gk := String(c.get_meta("kit_garment", ""))
			if worn.has(gk):
				c.set_meta("kit_colour", "#" + String(worn[gk]))
	BodyWrap.bind_kit(fig)                     # everything worn follows the bone it sits on
	return fig


static var _states: Dictionary = {}


static func focus_states() -> Dictionary:
	if _states.is_empty() and FileAccess.file_exists("res://data/character_focus.json"):
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/character_focus.json"))
		_states = d.get("states", {}) if d else {}
	return _states


static var _approved: Dictionary = {}


## The people the owner approved as final (data/character_approved.json).
static func approved() -> Dictionary:
	if _approved.is_empty() and FileAccess.file_exists("res://data/character_approved.json"):
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/character_approved.json"))
		_approved = d.people if d else {}
	return _approved


## Every garment and accessory stands apart from the skin and hair (owner, 26 Dec 2026): the painted layers and
## each piece of the town's kit.
static func stand_apart(fig: Node3D, avoid: Array) -> void:
	var body := fig.find_child("body", true, false) as MeshInstance3D
	var sm := body.get_surface_override_material(0) as ShaderMaterial if body else null
	if sm:
		for part in ["top_col", "trouser_col", "boot_col"]:
			var v = sm.get_shader_parameter(part)
			if v is Color:
				var lift := 0.64 if part == "top_col" else 1.0     # the top's tint multiplies its knit (a 0.64 grey)
				var seen := Color(v.r * lift, v.g * lift, v.b * lift)
				# and from what it touches (owner, 26 Dec 2026: shoes and trousers too close to tell apart): the
				# trousers from the top above them, the boots from the trousers
				var touching: Array = avoid.duplicate()
				if part == "trouser_col":
					touching.append(seen_col(sm, "top_col"))
				elif part == "boot_col":
					touching.append(seen_col(sm, "trouser_col"))
				var fixed := Appearance.distinct(seen, touching)
				if fixed != seen:
					sm.set_shader_parameter(part, Color(minf(fixed.r / lift, 1.0), minf(fixed.g / lift, 1.0), minf(fixed.b / lift, 1.0)))
	for kit in fig.get_children():
		if not String(kit.name).ends_with("Kit"):
			continue
		for c in kit.find_children("*", "MeshInstance3D", true, false):
			var mi := c as MeshInstance3D
			if mi.material_override is BaseMaterial3D:
				var m := mi.material_override as BaseMaterial3D
				var near: Array = avoid.duplicate()
				# a garment of its own colour on the body (a coat's skirts) apart from the top and trousers it meets
				if (mi.name == &"fitted" or mi.has_meta("coat")) and not mi.has_meta("garment") and not mi.has_meta("garment_shade") and sm:
					near.append_array([seen_col(sm, "top_col"), seen_col(sm, "trouser_col")])
				var fixed := Appearance.distinct(m.albedo_color, near)
				if mi.has_meta("choices"):            # the first of its own choices that stands apart, else the furthest
					var far := -1.0
					for h in mi.get_meta("choices"):
						var cc := Color(String(h))
						var dmin := INF
						for a in near:
							dmin = minf(dmin, Appearance.oklab(cc).distance_to(Appearance.oklab(a)))
						if dmin >= 0.13:
							fixed = cc
							break
						if dmin > far:
							far = dmin
							fixed = cc
				if mi.has_meta("coat") and sm:           # the coat's painted body and sleeves in the same colour
					sm.set_shader_parameter("coat_col", fixed)
				if fixed != m.albedo_color:
					m = m.duplicate() as BaseMaterial3D
					m.albedo_color = fixed
					mi.material_override = m


static func dress(fig: Node3D, town: String, k: int, col: Color) -> void:
	fig.set_meta("wear", "kuspuk with its trim; trousers; boots" if town in ["Crystal", "Research Station"] else "knit turtleneck sweater; trousers; boots")
	# (an outfit chosen for the round: Basket's shirt and chaps, so a new hairstyle shows clear of the hat)
	if String(fig.get_meta("state_basket_outfit", "")) == "shirt":
		k = k | 1
	if fig.has_meta("state_k"):                  # (any town's outfit chosen for the round by its number)
		k = int(fig.get_meta("state_k"))
	match town:
		"Acorn":
			Acorn3D.dress(fig, k)
		"Cotyledon":
			Cotyledon3D.dress(fig, k)
		"Ruby":
			Ruby3D.dress(fig, k)
		"Capital":
			Capital3D.dress(fig, k)
		"Bird":
			Bird3D.dress(fig, k)
		"Tidal":
			Tidal3D.dress(fig, k)
		"Basket":
			Basket3D.dress(fig, k)
		"Coldspot":
			Coldspot3D.dress(fig, k)
		"Pirate's Cove":
			Cove3D.dress(fig, k)
	for mi in fig.find_children("*", "MeshInstance3D", true, false):    # their own colour on the outfit's top
		var n := String(mi.name)
		if n.begins_with("outfit_") and not "boot" in n and not "trousers" in n and not "_trim" in n:
			# the kit's knit is a mid grey (0.64): lift the colour to match, keeping its hue (an orange stays orange)
			var k2 := minf(1.0 / 0.64, 1.0 / maxf(maxf(col.r, col.g), maxf(col.b, 0.01)))
			Appearance._tint(mi, Color(col.r * k2, col.g * k2, col.b * k2))
	if town in ["Crystal", "Research Station"]:
		# the kuspuk as one sewn piece (owner, 29 Dec 2026): its body and sleeves, its skirt to mid-thigh with the
		# trim at its hem; the trousers
		# its hood up (over short hair only) or down on the back (owner, 26 Dec 2026: two states each)
		var hood_up := (k / 2) % 2 == 0
		if fig.has_meta("state_hood"):
			hood_up = String(fig.get_meta("state_hood")) == "up"
		hood_up = hood_up and String(fig.get_meta("hair_style", "")) in ["pixie", "spiked", "curly_short", "bald"]
		# (the kit's old kuspuk shapes put away: the sewn kuspuk replaces them; owner, 30 Dec 2026, its skirt
		# showed through the new one)
		for om in fig.find_children("outfit_crystal_*", "MeshInstance3D", true, false):
			if not "boot" in String(om.name):
				(om as MeshInstance3D).visible = false
		TownDress.sewn(fig, [["trousers", "trouser_col"], ["kuspuk_hoodup" if hood_up else "kuspuk_hooddown", "top_col"], ["kuspukskirt", "top_col"],
			["kuspuktrim", "top_col:dark"]])
		if not hood_up:
			TownDress.sewn_hair(fig)
		fig.set_meta("wear", "kuspuk with its trim, hood %s; trousers; boots" % ("up" if hood_up else "down"))
	if town == "Good Road" or not town in ["Acorn", "Cotyledon", "Ruby", "Capital", "Bird", "Tidal", "Basket", "Coldspot", "Pirate's Cove", "Crystal", "Research Station"]:
		# Good Road's sweater and boots as single sewn pieces (owner, 28 Dec 2026): the turtleneck is the sweater's
		# own, sewn on; stand-ins coloured by the colour rule, put on when the figure is bound
		var gk := Node3D.new()
		gk.name = "GoodRoadKit"
		fig.add_child(gk)
		var gl: Array = [["sweater", "top_col"], ["boots", "boot_col"]]
		var hst := String(fig.get_meta("hair_style", ""))
		if hst in Appearance.LAYER_HAIR:                                  # (a hairstyle as its own layer, laid
			var hk := "hair_%s_sweater" % hst                             # over the sweater where it lies on it)
			if not ResourceLoader.exists("res://assets/people/kit/garment_%s_%s.json" % [hk, String(fig.get_meta("body", ""))]) \
					and not FileAccess.file_exists("res://assets/people/kit/garment_%s_%s.json" % [hk, String(fig.get_meta("body", ""))]):
				hk = "hair_" + hst
			gl.append([hk, "hair"])
		for g in gl:
			var st := MeshInstance3D.new()
			st.name = String(g[0])
			st.material_override = StandardMaterial3D.new()
			st.set_meta("kit_garment", String(g[0]))
			st.set_meta("kit_colour", String(g[1]))
			gk.add_child(st)
	# (not over the sewn sweater, whose turtleneck is its own: owner, 30 Dec 2026, Carla DeWilde's old red collar
	# stood at her jaw over it with no purpose)
	elif "turtleneck" in String(fig.get_meta("wear", "")) and not (fig.find_child("SewnKit", false, false) != null
			and fig.find_child("SewnKit", false, false).find_child("sweater", false, false) != null):   # a turtleneck's thick collar, taller behind
		var holder: Node3D = null
		for c in fig.get_children():
			if String(c.name).ends_with("Kit"):
				holder = c
		if holder == null:
			holder = Node3D.new()
			holder.name = "SweaterKit"
			fig.add_child(holder)
		holder.add_child(BodyWrap.turtleneck(fig, col))
	for kit in fig.get_children():                                       # and on the kit's main garment (a coat's
		if not String(kit.name).ends_with("Kit"):                       # skirt, a robe: marked "garment")
			continue
		for c in kit.find_children("*", "MeshInstance3D", true, false):
			var mi := c as MeshInstance3D
			if mi and (mi.has_meta("garment") or mi.has_meta("garment_shade")) and mi.material_override is BaseMaterial3D:
				var m := (mi.material_override as BaseMaterial3D).duplicate() as BaseMaterial3D
				var sh := float(mi.get_meta("garment_shade", 0.0))
				m.albedo_color = col.lightened(sh) if sh >= 0.0 else col.darkened(-sh)
				mi.material_override = m


## A painted layer's colour as it is seen (the top's tint multiplies its 0.64 knit).
static func seen_col(sm: ShaderMaterial, part: String) -> Color:
	var v = sm.get_shader_parameter(part)
	if not (v is Color):
		return Color(0.5, 0.5, 0.5)
	var lift := 0.64 if part == "top_col" else 1.0
	return Color(v.r * lift, v.g * lift, v.b * lift)


static var _people: Dictionary = {}


static func people() -> Dictionary:
	if _people.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/character_looks.json"))
		_people = d.people if d else {}
	return _people


## Sewn garments put on a figure (owner, 29 Dec 2026: every town's clothes as single sewn pieces, Art-Assets
## sewn.py): each [kit garment's name, its colour: a part of the colour rule ("top_col", "trouser_col",
## "boot_col"), or a colour of its own], as stand-ins the binding puts on. "trousers" marks the sewn trousers worn.
## Something to fit once the hair and clothes are on (an eye patch's strings, a headlamp): called after the kit.
static func after_kit(fig: Node3D, cb: Callable) -> void:
	var lst: Array = fig.get_meta("after_kit", [])
	lst.append(cb)
	fig.set_meta("after_kit", lst)


static func sewn(fig: Node3D, items: Array) -> void:
	var holder := fig.find_child("SewnKit", false, false) as Node3D
	if holder == null:
		holder = Node3D.new()
		holder.name = "SewnKit"
		fig.add_child(holder)
	for it in items:
		var st := MeshInstance3D.new()
		st.name = String(it[0])
		st.material_override = StandardMaterial3D.new()
		st.set_meta("kit_garment", String(it[0]))
		var c = it[1]
		# (a colour the owner chose for this person's piece this round: data/character_focus.json, "worn")
		var sw: Dictionary = fig.get_meta("state_worn", {})
		if sw.has(String(it[0])):
			c = Color(String(sw[String(it[0])]))
		st.set_meta("kit_colour", ("#" + (c as Color).to_html(false)) if c is Color else String(c))
		holder.add_child(st)
		if String(it[0]) == "trousers":
			fig.set_meta("sewn_trousers", true)
	fig.set_meta("layers", [])


## The hairstyle as its own layer, for any town (owner, 28 Dec 2026), over a garment if one is named.
static func sewn_hair(fig: Node3D, under: String = "") -> void:
	var hst := String(fig.get_meta("hair_style", ""))
	if not hst in Appearance.LAYER_HAIR:
		return
	var hk := "hair_%s_%s" % [hst, under] if under != "" else "hair_" + hst
	if under != "" and not FileAccess.file_exists("res://assets/people/kit/garment_%s_%s.json" % [hk, String(fig.get_meta("body", ""))]):
		hk = "hair_" + hst
	sewn(fig, [[hk, "hair"]])
