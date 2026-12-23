// The craft table: oiled planks, the green cutting mat with its printed grid, and on anything steep the edges of
// books: pages between two covers. COLOR.a below 1 leaves the vertex colour plain (a cover, a sheet of paper).
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
#include "res://shaders/weather.gdshaderinc"

uniform vec3 leak : source_color = vec3(0.627, 0.376, 0.172);
uniform vec4 mat_area = vec4(0.0);      // corner x, z and size
varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = NORMAL;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float ruled(float x, float every, float wide, float soft) {
	float d = abs(fract(x / every + 0.5) - 0.5) * every;
	return (1.0 - smoothstep(wide, wide + soft, d)) * clamp(wide * 2.0 / soft, 0.25, 1.0);
}

void fragment() {
	vec2 p = wp.xz;
	float soft = max(fwidth(p.x), fwidth(p.y)) + 0.001;
	vec3 c = COLOR.rgb;
	vec2 in_mat = (p - mat_area.xy) / max(mat_area.zw, vec2(0.001));
	if (wn.y < 0.55 || (wn.y < 0.975 && wp.y > 0.25)) {
		// Books on their sides: 1.5 m thick, a cover above and below the pages.
		float book = wp.y / 1.5;
		float id = floor(book);
		float f = fract(book);
		float cover = step(f, 0.10) + step(0.90, f);
		float leaf = 0.86 + 0.14 * step(0.5, fract(f * 11.0 + noise(vec2(p.x + p.y, id) * 0.4) * 0.6));
		vec3 cloth = mix(mix(vec3(0.42, 0.07, 0.05), vec3(0.05, 0.16, 0.30), step(0.33, hash(vec2(id, 3.0)))), vec3(0.10, 0.24, 0.12), step(0.66, hash(vec2(id, 3.0))));
		c = mix(vec3(0.72, 0.60, 0.42) * leaf * (0.75 + 0.25 * smoothstep(0.10, 0.2, f)), cloth, clamp(cover, 0.0, 1.0));
	} else if (COLOR.a > 0.95 || wp.y < 0.25 && wp.y > -5.0) {
		c = COLOR.a > 0.95 ? c : vec3(0.42, 0.23, 0.095);
		if (in_mat.x > 0.0 && in_mat.x < 1.0 && in_mat.y > 0.0 && in_mat.y < 1.0) {
			c = vec3(0.045, 0.21, 0.15) * (0.94 + 0.12 * noise(p * 3.0));
			vec2 q = p - mat_area.xy;
			vec2 rim = min(q, mat_area.zw - q);
			float edge = min(rim.x, rim.y);
			float grid = max(ruled(q.x, 1.0, 0.012, soft), ruled(q.y, 1.0, 0.012, soft)) * 0.35;
			grid = max(grid, max(ruled(q.x, 5.0, 0.04, soft), ruled(q.y, 5.0, 0.04, soft)) * 0.85);
			grid *= step(2.0, edge);
			grid = max(grid, (1.0 - smoothstep(0.05, 0.05 + soft, abs(edge - 1.9))));
			grid = max(grid, step(edge, 1.9) * step(1.25, edge) * (rim.x < rim.y ? ruled(q.y, 1.0, 0.04, soft) : ruled(q.x, 1.0, 0.04, soft)));
			c = mix(c, vec3(0.62, 0.72, 0.40), grid * 0.75);
			c = mix(c, vec3(0.03, 0.10, 0.08), 1.0 - smoothstep(0.0, 0.3, edge));
			// Old knife cuts.
			float cut = noise(vec2(p.x * 0.12 + p.y * 0.05, p.y * 5.0 - p.x * 2.1));
			c *= 1.0 - 0.22 * smoothstep(0.90, 0.94, cut);
		} else {
			float row = floor(p.y / 7.0);
			float along = p.x + hash(vec2(row, 1.0)) * 90.0;
			float plank = floor(along / 64.0);
			float tone = hash(vec2(row, plank));
			vec2 g = vec2(along * 0.05, p.y * 1.5 + tone * 40.0);
			float swirl = noise(g * vec2(0.8, 0.35)) * 5.0 + g.y;
			float ring = abs(fract(swirl * 0.55) - 0.5) * 2.0;
			float fibre = noise(vec2(along * 0.55, p.y * 16.0));
			c *= 0.82 + 0.26 * tone + 0.13 * smoothstep(0.2, 0.9, ring) - 0.10 * smoothstep(0.62, 0.8, fibre);
			// A knot here and there.
			vec2 k = vec2(fract(along / 64.0) * 64.0 - 14.0 - tone * 34.0, fract(p.y / 7.0) * 7.0 - 2.0 - tone * 3.0) * vec2(0.55, 1.0);
			float r = length(k);
			c *= 1.0 - (1.0 - smoothstep(0.45, 0.6 + soft, r)) * 0.55 - (1.0 - smoothstep(0.6, 1.5, r)) * 0.2 * (0.5 + 0.5 * sin(r * 14.0));
			float seam = max(ruled(p.y, 7.0, 0.06, soft), ruled(along, 64.0, 0.05, soft));
			c *= 1.0 - seam * 0.62;
			c *= 1.0 + 0.10 * ruled(p.y - 0.14, 7.0, 0.07, soft);      // the light on its bevel
		}
	}
	vec3 ink = pow(max(c, vec3(0.0)), vec3(0.58));      // as paper.gdshader
	ALBEDO = ink * (1.0 - 0.17 * ink * ink);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	if (w_night > 0.001) {
		EMISSION = ALBEDO * night_light(wp) * w_night;
	}
}

void light() {
	float front = clamp((dot(NORMAL, LIGHT) + 0.3) / 1.3, 0.0, 1.0);
	DIFFUSE_LIGHT += front * LIGHT_COLOR * mix(leak, vec3(1.0), ATTENUATION) / PI;
}
