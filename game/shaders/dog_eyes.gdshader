// A sled dog's eyes: blue, brown, or one of each (Art-Assets engine/animals). The model's +X is the
// dog's left. Status (15 Dec 2026): written with the block-out; not yet run in Godot.
shader_type spatial;

uniform vec3 left_eye : source_color = vec3(0.42, 0.26, 0.15);
uniform vec3 right_eye : source_color = vec3(0.42, 0.26, 0.15);

varying float side;

void vertex() {
	side = VERTEX.x;
}

void fragment() {
	ALBEDO = side > 0.0 ? left_eye : right_eye;
	ROUGHNESS = 0.2;
}
