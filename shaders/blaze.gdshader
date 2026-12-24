// Fires that burn all the time, of the same stuff as the jets of the stadium (flame.gdshader), all in one mesh. Every flame
// is a card turned to the camera. VERTEX is its foot, UV its corner, UV2 its width and height, COLOR.r its own seed.
// Half of the light is laid over what is behind it and half added to it, so that it shows by day as well as by night.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform float power = 1.0;
varying float own;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	own = COLOR.r;
	vec3 right = normalize(INV_VIEW_MATRIX[0].xyz);
	vec3 up = normalize(vec3(0.0, 0.8, 0.0) + INV_VIEW_MATRIX[1].xyz * 0.75);
	float tall = UV2.y * power * 1.25 * (0.88 + 0.12 * sin(TIME * (5.0 + own * 4.0) + own * 40.0));
	vec3 out_ = right * (UV.x - 0.5) * UV2.x * 1.45 + up * (UV.y - 0.04) * tall;
	// Turned back into the space of its node, so that it grows and folds away with whatever it stands on.
	mat3 m = mat3(MODEL_MATRIX);
	VERTEX += vec3(dot(out_, m[0]) / max(length(m[0]), 0.001), dot(out_, m[1]) / max(length(m[1]), 0.001), dot(out_, m[2]) / max(length(m[2]), 0.001));
}

void fragment() {
	float up = UV.y;
	float t = TIME * (0.9 + own * 0.3) + own * 31.0;
	float lick = soft(vec2(UV.x * 3.5 + own * 17.0, up * 3.6 - t * 4.2)) * 0.6 + soft(vec2(UV.x * 8.0 + own * 5.0, up * 8.0 - t * 7.0)) * 0.4;
	float x = (UV.x - 0.5) * 2.0 + (soft(vec2(own * 23.0, up * 1.8 - t * 2.0)) - 0.5) * up * 0.9;
	float wide = (1.0 - up) * (0.42 + 0.58 * smoothstep(0.0, 0.22, up));
	float body = 1.0 - smoothstep(wide * 0.35, wide, abs(x) + (lick - 0.5) * 0.95 * (0.25 + up));
	float k = body * smoothstep(up * 0.95, up * 0.95 + 0.3, 0.52 + lick * 0.8) * smoothstep(0.0, 0.07, up) * step(0.02, power);
	vec3 c = mix(vec3(0.86, 0.10, 0.01), vec3(1.0, 0.36, 0.03), smoothstep(0.1, 0.5, k));
	c = mix(c, vec3(1.0, 0.86, 0.38), clamp(k * 1.5 - up * 0.95 - 0.25, 0.0, 1.0));
	ALBEDO = c * k * 1.1;
	ALPHA = k * 0.6;
}
