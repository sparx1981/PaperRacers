// A sky of cut paper: washes of colour, three layers of card hills on the horizon, clouds cut from sheets that hang one before the
// other and throw a soft shadow on the one behind, and pinpricks for stars after dark. Drawn on a drum round the camera.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 high : source_color = vec3(0.33, 0.62, 0.74);
uniform vec3 low : source_color = vec3(0.86, 0.91, 0.85);
uniform vec3 land : source_color = vec3(0.45, 0.55, 0.50);
uniform vec3 cloud : source_color = vec3(1.0, 0.98, 0.93);
uniform float dark = 0.0;       // 1 at night
uniform float murk = 0.0;       // 1 in fog, rain and snow: nothing but the wash
uniform float cover = 1.0;
uniform float hills = 1.0;      // 0 where the land ends in open sea
varying vec3 way;

void vertex() {
	way = VERTEX;
}

float pick(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// How far inside a cloud, in the cloud's own size: a row of discs standing on a flat foot.
float puffs(vec2 p, float seed) {
	float d = -1.0;
	for (int k = 0; k < 5; k++) {
		float f = float(k);
		vec2 c = vec2((f - 2.0) * 0.40 + pick(vec2(seed, f)) * 0.16, 0.0);
		float r = (0.52 - abs(f - 2.0) * 0.13) * (0.8 + 0.4 * pick(vec2(f, seed)));
		d = max(d, r - length(p - c));
	}
	return min(d, p.y + 0.10);
}

// The one cloud this layer has in this stretch of sky.
float layer(float turn, float up, float many, float height, float size, float n) {
	float t = turn * many + TIME * 0.0012 * n + n * 0.37;
	float cell = mod(floor(t), many);
	float s = size * (0.7 + 0.6 * pick(vec2(cell, n)));
	vec2 p = vec2((fract(t) - 0.5 + (pick(vec2(n, cell)) - 0.5) * 0.3) / many * 6.2832, up - height * (0.75 + 0.6 * pick(vec2(cell + 7.0, n))));
	return puffs(p / s, cell + n * 13.0) * s;
}

float ridge(float turn, float n) {
	float a = turn * 6.2832;
	return sin(a * 5.0 + n * 2.1) * 0.45 + sin(a * 11.0 + n * 5.3) * 0.3 + sin(a * 23.0 + n) * 0.18 + abs(sin(a * 17.0 + n * 3.0)) * 0.25;
}

void fragment() {
	vec3 d = normalize(way);
	float up = asin(clamp(d.y, -1.0, 1.0));
	float turn = atan(d.x, d.z) / 6.2832 + 0.5;
	// The wash is laid in five sheets, each edge a little uneven, as if torn.
	float wave = sin(turn * 44.0) * 0.012 + sin(turn * 107.0) * 0.006;
	float h = clamp((up + wave) / 0.95, 0.0, 1.0);
	float sheet = floor(h * 5.0) / 5.0;
	float inside = fract(h * 5.0);
	vec3 col = mix(low, high, pow(mix(sheet, h, 0.45), 0.75));
	col *= 1.0 - 0.05 * smoothstep(0.86, 1.0, inside) * step(sheet, 0.7);
	if (dark > 0.05) {
		vec2 g = vec2(turn * 150.0, up * 24.0);
		vec2 c = floor(g);
		float star = step(0.90, pick(c)) * (1.0 - smoothstep(0.05, 0.13, length(fract(g) - 0.5)));
		col += star * dark * vec3(1.0, 0.95, 0.8) * (0.5 + 0.5 * pick(c.yx)) * smoothstep(0.08, 0.3, up);
	}
	float clear = (1.0 - murk) * cover;
	for (int k = 0; k < 3; k++) {
		float n = float(k);
		float many = 7.0 - n * 1.0;
		float height = 0.52 - n * 0.15;
		float size = 0.20 + n * 0.035;
		float in_it = layer(turn, up, many, height, size, n + 1.0);
		float below = layer(turn + 0.0035, up + 0.022, many, height, size, n + 1.0);
		col *= 1.0 - 0.16 * smoothstep(-0.025, 0.012, below) * clear;
		vec3 tint = mix(cloud, mix(low, high, 0.35), 0.42 - n * 0.19);
		tint *= 0.93 + 0.07 * smoothstep(0.0, 0.05, in_it);      // the cut edge
		col = mix(col, tint, smoothstep(0.0, 0.0022, in_it) * clear);
	}
	for (int k = 0; k < 3; k++) {
		float n = float(k);
		float top = 0.095 - n * 0.032 + ridge(turn, n) * (0.030 - n * 0.006);
		float in_it = top - up;
		col *= 1.0 - 0.10 * smoothstep(-0.018, 0.0, in_it) * (1.0 - murk) * hills;
		col = mix(col, mix(low, land, 0.35 + n * 0.25) * (0.96 + 0.04 * smoothstep(0.0, 0.008, in_it)), smoothstep(0.0, 0.0018, in_it) * (1.0 - murk) * hills);
	}
	ALBEDO = mix(col, low, murk * (1.0 - smoothstep(0.1, 0.9, up) * 0.4));
}
