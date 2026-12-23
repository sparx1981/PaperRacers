// City buildings: painted card with printed windows that light up one by one as night comes, neon signs and big
// screens. UV2.x says what a face is: 0 plain card, 1 windows (UV counts panes and floors, UV2.y is the pattern),
// 2 a picture off the sign sheet, 3 a screen that changes (UV2.y: how dark it is when it switches on).
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
#include "res://shaders/weather.gdshaderinc"

uniform vec3 leak : source_color = vec3(0.627, 0.376, 0.172);
uniform float wrap = 0.3;
uniform float number = -1.0;    // for something that moves: its own pattern, or its lights would change as it goes
uniform sampler2D neon : source_color, filter_linear_mipmap, repeat_disable;

varying vec3 wpos;
varying flat float seed;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	seed = number >= 0.0 ? number : fract(sin(dot(MODEL_MATRIX[3].xz, vec2(1.2989, 7.8233))) * 437.58);
}

void fragment() {
	vec3 c = COLOR.rgb;
	vec3 shine = vec3(0.0);
	if (UV2.x > 1.5) {
		vec2 uv = UV;
		if (UV2.x > 2.5) {
			uv.x = fract(uv.x + 0.5 * step(0.5, fract(TIME * 0.11 + seed)));
		}
		vec4 t = texture(neon, uv);
		float on = smoothstep(UV2.y * 0.6, UV2.y * 0.6 + 0.05, w_night);
		float buzz = 1.0 - 0.55 * step(0.86, seed) * step(0.72, hash(vec2(floor(TIME * 11.0), seed)));
		c = mix(vec3(0.03), t.rgb, t.a);
		shine = c * mix(0.12, 1.25, on) * buzz;
		c *= 0.55;
	} else if (UV2.x > 0.5) {
		vec2 f = fract(UV);
		vec2 cell = floor(UV);
		vec2 aa = fwidth(UV) * 0.7 + 0.002;
		vec4 box = vec4(0.17, 0.30, 0.83, 0.84);
		if (UV2.y > 2.5) {
			box = vec4(0.05, 0.10, 0.95, 0.80);
		} else if (UV2.y > 1.5) {
			box = vec4(0.27, 0.14, 0.73, 0.88);
		} else if (UV2.y > 0.5) {
			box = vec4(0.04, 0.34, 0.96, 0.86);
		}
		vec2 lo = smoothstep(box.xy - aa, box.xy + aa, f);
		vec2 hi = 1.0 - smoothstep(box.zw - aa, box.zw + aa, f);
		float pane = lo.x * lo.y * hi.x * hi.y;
		float h1 = hash(cell + seed * 61.0);
		float h2 = hash(cell * 1.7 + seed * 23.0 + 5.0);
		float shop = step(2.5, UV2.y);
		float on = step(h2, mix(0.60, 0.94, shop)) * smoothstep(h1 * 0.72 + 0.03, h1 * 0.72 + 0.09, w_night);
		vec3 lamp = h1 < 0.5 ? vec3(1.0, 0.63, 0.24) : (h1 < 0.8 ? vec3(1.0, 0.86, 0.58) : (h2 < 0.3 ? vec3(0.55, 0.85, 1.0) : vec3(1.0, 0.74, 0.42)));
		float up = (f.y - box.y) / (box.w - box.y);
		// Drawn blinds, and somebody's plants on the sill.
		float blind = step(0.72, h2 / 0.60) * step(0.55, up);
		vec3 lit = lamp * (0.55 + 0.6 * up) * (1.0 - 0.55 * blind) * (1.0 - 0.6 * step(up, 0.22) * step(0.5, fract(h1 * 7.0)));
		// Unlit glass: dusk blue, or the low sun caught in it on the side that faces it.
		vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
		float gold = clamp(wn.x, 0.0, 1.0) * (0.5 + 0.5 * h1) * clamp(1.0 - w_night * 1.7, 0.0, 1.0) * (1.0 - w_wet);
		vec3 glass = mix(vec3(0.10, 0.15, 0.21) * (1.0 + up * 0.8), vec3(0.95, 0.42, 0.13), gold);
		c *= 1.0 - 0.16 * smoothstep(0.93 - aa.y, 0.96, f.y);
		c = mix(c, glass, pane);
		shine = (lit * on * mix(0.72, 0.95, shop) + glass * gold * 0.5) * pane;
	}
	vec3 ink = pow(max(c, vec3(0.0)), vec3(0.58));
	ALBEDO = ink * (1.0 - 0.17 * ink * ink);   // as paper.gdshader
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	if (w_night > 0.001) {     // the light of the street reaches a little way up the walls
		shine += ALBEDO * night_light(wpos) * w_night * exp(-max(wpos.y, 0.0) * 0.16) * 0.7;
	}
	EMISSION = shine;
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	float front = clamp((nl + wrap) / (1.0 + wrap), 0.0, 1.0);
	DIFFUSE_LIGHT += front * LIGHT_COLOR * mix(leak, vec3(1.0), ATTENUATION) / PI;
}
