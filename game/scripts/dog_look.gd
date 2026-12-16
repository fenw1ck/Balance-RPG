class_name DogLook
extends RefCounted
## A husky's look from data/alaskan_husky.json: the coat shader, eyes, nose, pads and the details
## material; on the trail the X-back harness shows (team colour) and the collar hides, in a yard the
## reverse. Shared by the sled tutorial and Ken's yard.

const STROKES := preload("res://assets/animals/alaskan_husky-strokes.png")
const COAT := preload("res://shaders/dog_coat.gdshader")
const EYES := preload("res://shaders/dog_eyes.gdshader")
const DETAILS := preload("res://shaders/dog_details.gdshader")
const HARNESS_COLOUR := Color(0.75, 0.1, 0.1)
const COLLAR_COLOUR := Color(0.85, 0.55, 0.12)


static func dress(dog: Node, v: Dictionary, colours: Dictionary, seed: float, trail := true) -> void:
	for c in dog.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		for s in mi.mesh.get_surface_count():
			var base := mi.mesh.surface_get_material(s)
			var nm := base.resource_name if base else ""
			if nm.begins_with("coat"):
				var m := ShaderMaterial.new()
				m.shader = COAT
				m.set_shader_parameter("coat_colour", Color(colours[v["coat"]]))
				for k in ["points", "socks", "tail_tip", "patches", "heart"]:
					if v.has(k):
						m.set_shader_parameter("use_" + k, true)
						m.set_shader_parameter(k + "_colour", Color(colours[v[k]]))
				if v.has("socks_height"):
					m.set_shader_parameter("socks_height", float(v["socks_height"]))
				m.set_shader_parameter("patch_seed", seed)
				m.set_shader_parameter("use_strokes", true)
				m.set_shader_parameter("strokes", STROKES)
				mi.set_surface_override_material(s, m)
			elif nm.begins_with("details"):
				var dm := ShaderMaterial.new()
				dm.shader = DETAILS
				dm.set_shader_parameter("left_eye", Color(colours[v["eyes"][0]]))
				dm.set_shader_parameter("right_eye", Color(colours[v["eyes"][1]]))
				dm.set_shader_parameter("nose_colour", Color(colours[v["nose"]]))
				dm.set_shader_parameter("pads_colour", Color(colours[v["pads"]]))
				mi.set_surface_override_material(s, dm)
			elif nm.begins_with("eyes"):
				var e := ShaderMaterial.new()
				e.shader = EYES
				e.set_shader_parameter("left_eye", Color(colours[v["eyes"][0]]))
				e.set_shader_parameter("right_eye", Color(colours[v["eyes"][1]]))
				mi.set_surface_override_material(s, e)
			elif nm.begins_with("nose"):
				mi.set_surface_override_material(s, _flat(Color(colours[v["nose"]])))
			elif nm.begins_with("pads"):
				mi.set_surface_override_material(s, _flat(Color(colours[v["pads"]])))
			elif nm.begins_with("collar"):      # the collar is for the yard and the chain, not the trail
				if trail:
					mi.visible = false
				else:
					mi.set_surface_override_material(s, _flat(COLLAR_COLOUR))
			elif nm.begins_with("harness"):     # the X-back harness: the team colour, on the trail only
				if trail:
					mi.set_surface_override_material(s, _flat(HARNESS_COLOUR))
				else:
					mi.visible = false


static func _flat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.85
	return m
