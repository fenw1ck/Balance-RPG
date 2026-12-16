// One sled dog's coat (Art-Assets engine/animals). Every dog shares one model; this shader colours it
// from the model's "coat" vertex colours (engine/animals/coat.py) and per-dog uniforms, so a team of 8
// in different coats costs one mesh. Same rules as engine/animals/coats.py (the review renders).
//
//   COLOR.r  points: where a two-tone dog is light (mask, bib, belly, inner and lower legs, under the tail)
//   COLOR.g  height above the ground, 0 to 0.35 m as 0 to 1 (socks)
//   COLOR.b  tail tip
//   the heart on the rear is drawn per pixel from the model's own coordinates (crisp on big triangles)
//
// Status (15 Dec 2026): first used in Balance-RPG's Crystal sledding tutorial. COLOR is glTF COLOR_0
// (linear data, not a colour to convert).
shader_type spatial;

uniform vec3 coat_colour : source_color = vec3(0.12, 0.11, 0.105);
uniform bool use_points = false;
uniform vec3 points_colour : source_color = vec3(0.95, 0.94, 0.91);
uniform bool use_socks = false;
uniform vec3 socks_colour : source_color = vec3(0.95, 0.94, 0.91);
uniform float socks_height = 0.1;            // metres
uniform bool use_tail_tip = false;
uniform vec3 tail_tip_colour : source_color = vec3(0.95, 0.94, 0.91);
uniform bool use_patches = false;            // piebald
uniform vec3 patches_colour : source_color = vec3(0.12, 0.11, 0.105);
uniform float patch_seed = 0.0;
// fur option 1 (owner, 15 Dec 2026): the painted stroke map (art/animals/<id>/run/<id>-strokes.png),
// dark strokes between clumps and light ones on their tops, strongest toward the outline
uniform bool use_strokes = false;
uniform sampler2D strokes : filter_linear_mipmap, repeat_disable;
uniform float stroke_strength = 0.55;
uniform bool use_heart = false;
uniform vec3 heart_colour : source_color = vec3(0.95, 0.94, 0.91);
// the heart's place, from coat_params.json beside the model (Blender axes: x left, y forward, z up)
uniform float heart_centre_z = 0.455;
uniform float heart_size = 0.066;
uniform float heart_rear_y = -0.241;
uniform float heart_stem_width = 0.018;
uniform float heart_stem_bottom_z = 0.26;

varying vec3 dog_pos;   // Blender axes, metres
varying vec3 dog_nrm;

void vertex() {
	// glTF to Godot turned Blender's (x, y, z) into (x, z, -y)
	dog_pos = vec3(VERTEX.x, -VERTEX.z, VERTEX.y);
	dog_nrm = vec3(NORMAL.x, -NORMAL.z, NORMAL.y);
}

float hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3) + patch_seed);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float value_noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x),
	               mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
	           mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x),
	               mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float heart(vec3 p, vec3 n) {
	float u = p.x / heart_size;
	float w = (p.z - heart_centre_z) / heart_size;
	float a = u * u + w * w - 1.0;
	float f = a * a * a - u * u * w * w * w;
	float inside = smoothstep(0.04, -0.04, f);
	float back = smoothstep(-0.05, -0.35, n.y);
	float rear = smoothstep(heart_rear_y, heart_rear_y - 0.06, p.y);
	float stem = smoothstep(heart_stem_width, heart_stem_width * 0.6, abs(p.x))
		* smoothstep(heart_centre_z - heart_size * 0.7, heart_centre_z - heart_size * 0.9, p.z)
		* smoothstep(heart_stem_bottom_z - 0.01, heart_stem_bottom_z, p.z)
		* smoothstep(heart_rear_y + 0.14, heart_rear_y + 0.1, p.y);
	return max(inside * back * rear, stem);
}

void fragment() {
	vec3 col = coat_colour;
	if (use_patches) {
		col = mix(col, patches_colour, smoothstep(0.52, 0.56, value_noise(dog_pos * 9.0)));
	}
	if (use_points) {
		col = mix(col, points_colour, smoothstep(0.35, 0.6, COLOR.r));
	}
	if (use_heart) {
		col = mix(col, heart_colour, heart(dog_pos, normalize(dog_nrm)));
	}
	if (use_socks) {
		float h = socks_height / 0.35;
		col = mix(col, socks_colour, smoothstep(h, h - 0.04, COLOR.g));
	}
	if (use_tail_tip) {
		col = mix(col, tail_tip_colour, smoothstep(0.3, 0.55, COLOR.b));
	}
	if (use_strokes) {
		float v = texture(strokes, UV).r;
		float edge = 1.0 - abs(dot(NORMAL, VIEW));
		col *= 1.0 + (v - 0.5) * 2.0 * stroke_strength * (0.45 + 0.55 * edge);
	}
	ALBEDO = col;
	ROUGHNESS = 0.85;
}
