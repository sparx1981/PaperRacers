// A shaft of sunlight: a card that leans along the light and always turns its face to the camera. See scripts/world/sunbeams.gd.
// INSTANCE_CUSTOM: x how wide, y how long, z how bright, w its own time.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 way = vec3(0.4, 0.77, 0.5);       // to the sun
uniform vec3 ink : source_color = vec3(1.0, 0.9, 0.7);
uniform float power = 0.0;
varying float k;

void vertex() {
	vec3 foot = MODEL_MATRIX[3].xyz;
	vec3 eye = INV_VIEW_MATRIX[3].xyz;
	vec3 to_eye = normalize(eye - foot);
	vec3 side = normalize(cross(way, to_eye));
	vec3 at = foot + way * (UV.y * INSTANCE_CUSTOM.y - 0.5) + side * ((UV.x - 0.5) * INSTANCE_CUSTOM.x);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz;
	// Seen end on it is no shaft at all, and right in front of the lens it would be a curtain.
	float along = abs(dot(way, to_eye));
	k = INSTANCE_CUSTOM.z * power * (1.0 - smoothstep(0.80, 0.97, along)) * smoothstep(9.0, 20.0, distance(eye, foot + way * INSTANCE_CUSTOM.y * 0.5));
	k *= 1.0 - smoothstep(48.0, 92.0, distance(eye, foot));          // against a pale sky far off it would be a white stick
	k *= 0.72 + 0.28 * sin(TIME * 0.45 + INSTANCE_CUSTOM.w * 6.28);
}

void fragment() {
	float u = UV.x * 2.0 - 1.0;
	float across = 1.0 - u * u;
	float strands = 0.75 + 0.25 * sin(UV.x * 17.0 + 3.0);
	ALBEDO = ink * across * across * strands * smoothstep(0.0, 0.30, UV.y) * (1.0 - smoothstep(0.25, 0.95, UV.y)) * k;
}
