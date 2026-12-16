// A sled dog's small parts in one material (Art-Assets engine/animals/game_export.py, 16 Dec 2026):
// eyes, mouth, tongue, lips and eyelids, nose, pads, pupils, glints and teeth, told apart by the part
// number in UV2.x, so they cost one draw instead of nine. The eyes (left and right, by the side of the
// head), nose and pads are set per dog; the rest are fixed. Part numbers are the Blender material slots.
shader_type spatial;

uniform vec3 left_eye : source_color = vec3(0.35, 0.2, 0.1);
uniform vec3 right_eye : source_color = vec3(0.35, 0.2, 0.1);
uniform vec3 nose_colour : source_color = vec3(0.03, 0.03, 0.03);
uniform vec3 pads_colour : source_color = vec3(0.05, 0.04, 0.04);

varying float side;

void vertex() {
	side = VERTEX.x;
}

void fragment() {
	int part = int(UV2.x + 0.5);
	vec3 col = vec3(0.05, 0.04, 0.04);                 // 4: lips and eyelids
	float rough = 0.6;
	if (part == 1) { col = side >= 0.0 ? left_eye : right_eye; rough = 0.3; }   // iris
	else if (part == 2) { col = vec3(0.25, 0.08, 0.09); }                         // mouth
	else if (part == 3) { col = vec3(0.85, 0.42, 0.48); rough = 0.4; }           // tongue
	else if (part == 5) { col = nose_colour; rough = 0.3; }
	else if (part == 6) { col = pads_colour; rough = 0.7; }
	else if (part == 7) { col = vec3(0.0); rough = 0.2; }                         // pupil
	else if (part == 8) { col = vec3(1.0); rough = 0.1; }                         // glint
	else if (part == 11) { col = vec3(0.95, 0.93, 0.86); rough = 0.35; }         // teeth
	ALBEDO = col;
	ROUGHNESS = rough;
}
