class_name FlatteringLight
## Balance's flattering light (owner, 16-17 Dec 2026; docs/characters.md): a warm key (the sun), a cool soft
## fill from the other side so faces never fall into dark shadow, a rim from behind to lift the silhouette,
## soft shadow edges, filmic tone mapping (AgX), a gentle glow and light colour grading. Shared by the 3D
## scenes so people look their best everywhere.

const FILL := Color(0.80, 0.87, 1.0)
const RIM := Color(0.93, 0.96, 1.0)


static func apply(root: Node3D, env: Environment, sun: DirectionalLight3D, strength := 1.0, own_glow := false) -> void:
	if env:
		env.tonemap_mode = Environment.TONE_MAPPER_AGX
		env.tonemap_exposure = 1.05
	if env and not own_glow:
		env.glow_enabled = true
		env.glow_intensity = 0.35
		env.glow_bloom = 0.04
		env.glow_hdr_threshold = 1.1
	if env:
		env.adjustment_enabled = true
		env.adjustment_saturation = 1.08
		env.adjustment_contrast = 1.03
	if sun:
		sun.light_color = sun.light_color.lerp(Color(1.0, 0.94, 0.86), 0.5)    # warm
		sun.shadow_blur = 1.6                                                  # soft edges
		var yaw := sun.rotation.y
		var fill := DirectionalLight3D.new()
		fill.name = "FillLight"
		fill.light_color = FILL
		fill.light_energy = 0.28 * strength
		fill.shadow_enabled = false
		fill.rotation = Vector3(deg_to_rad(-20.0), yaw + PI * 0.75, 0.0)
		root.add_child(fill)
		var rim := DirectionalLight3D.new()
		rim.name = "RimLight"
		rim.light_color = RIM
		rim.light_energy = 0.4 * strength
		rim.shadow_enabled = false
		rim.rotation = Vector3(deg_to_rad(-25.0), yaw + PI, 0.0)
		root.add_child(rim)
