// Lake, river and sea: sheets of blue card laid one on another, pressed with small waves, their cut edges drifting with
// the swell. The bed shows through the shallows, torn foam runs in to the shore, and the sun glitters on top.
shader_type spatial;
render_mode unshaded, cull_disabled;
#include "res://shaders/weather.gdshaderinc"

uniform sampler2D relief : filter_linear_mipmap, repeat_enable;   // tools/reliefs.py: slope, foam, height
uniform sampler2D bed : filter_linear, repeat_disable;            // how high the land lies
uniform vec4 bed_rect = vec4(0.0);      // the area it covers: corner x, z and 1 / size; 0 for none
uniform float level;
uniform float sunk = 0.0;              // the bed lies this much deeper than the land there
uniform vec3 sand : source_color = vec3(0.78, 0.68, 0.46);
uniform vec2 flow = vec2(0.0);          // metres a second, for rivers
varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

// A four-pointed star that flares and dies, one per cell at most.
float glint(vec2 p, float size, float rate) {
	vec2 cell = floor(p / size);
	float h = hash(cell);
	if (h < 0.6) return 0.0;
	vec2 at = (cell + 0.25 + 0.5 * vec2(hash(cell + 1.7), hash(cell + 9.2))) * size;
	float flare = pow(max(0.0, sin(TIME * rate * (0.6 + h) + h * 40.0)), 6.0);
	vec2 d = abs(p - at);
	float star = max(1.0 - (d.x * 2.0 + d.y * 11.0), 1.0 - (d.y * 2.0 + d.x * 11.0));
	return clamp(star * 1.6, 0.0, 1.0) * flare;
}

// The height of the swell, near enough -1 to 1.
float swell(vec2 p) {
	p = vec2(p.x * 0.8 + p.y * 0.6, p.y * 0.8 - p.x * 0.6) * vec2(0.52, 1.25);      // long crests, lying across the wind
	vec2 q = p + vec2(sin(p.y * 0.23 + TIME * 0.35), sin(p.x * 0.19 - TIME * 0.3)) * 1.7;
	float h = sin(q.x * 0.42 + q.y * 0.18 + TIME * 0.9) + sin(q.y * 0.55 - q.x * 0.13 - TIME * 0.75);
	h += 0.55 * sin(q.x * 0.95 - q.y * 0.71 + TIME * 1.25) + 0.35 * sin(q.x * 0.6 + q.y * 1.45 - TIME * 1.6);
	return h * 0.36;
}

void fragment() {
	vec2 p = wp.xz - flow * TIME;
	float h = swell(p);
	vec4 a = texture(relief, p * 0.052 + vec2(0.012, 0.021) * TIME);
	vec4 b = texture(relief, vec2(p.y, -p.x) * 0.021 + a.a * 0.02 - vec2(0.007, 0.010) * TIME);
	vec2 slope = (a.rg - 0.5) * 0.42 + (b.rg - 0.5) * 0.62;
	h += (a.a - 0.5) * 0.06 + (b.a - 0.5) * 0.20;

	float level_at = h * 2.6 + 3.0;
	float soft = max(fwidth(level_at), 0.001);
	float f = fract(level_at);
	float sheet = floor(level_at) + smoothstep(0.0, soft * 1.2, f) - 1.0;      // which sheet is on top here
	vec3 c = COLOR.rgb * (0.84 + 0.07 * sheet);

	// The bed through the shallows, with bright threads of light playing over it.
	float deep = 9.0;
	if (bed_rect.z > 0.0) {
		deep = level + sunk - texture(bed, (wp.xz - bed_rect.xy) * bed_rect.zw).r;
		float clear = 1.0 - smoothstep(0.1, 1.9, deep);
		vec3 floor_c = mix(mix(sand, COLOR.rgb * 1.25 + sand * 0.18, smoothstep(0.05, 0.9, deep)), vec3(1.0, 1.0, 0.86), smoothstep(0.80, 1.0, b.b) * 0.35);
		c = mix(c, floor_c * (0.92 + 0.05 * sheet), clear * 0.8);
	}
	// Each sheet casts a soft shadow on the one below, and its cut edge catches the light.
	c *= 1.0 - 0.17 * smoothstep(0.70, 1.0, f);
	float lip = 1.0 - smoothstep(soft, soft * 1.2 + 0.05, f);
	c = mix(c, mix(c, vec3(0.84, 1.0, 0.99), 0.5), lip * smoothstep(1.6, 4.4, level_at) * 0.7);
	c *= 1.0 + dot(slope, vec2(-0.32, -0.42));        // light and shade on the pressed waves

	// The sky in it, and the sun broken up on the crests.
	vec3 n = normalize(vec3(slope.x * 0.9, 1.0, slope.y * 0.9));
	vec3 half_way = normalize(normalize(CAMERA_POSITION_WORLD - wp) + vec3(-0.36, 0.60, -0.72));
	float nh = max(dot(n, half_way), 0.0);
	float bright = (1.0 - w_wet * 0.75) * (1.0 - w_night);
	c = mix(c, vec3(0.78, 0.93, 0.98), smoothstep(0.5, 0.95, b.a) * 0.10);
	c += vec3(1.0, 0.95, 0.80) * smoothstep(0.9955, 0.9998, nh) * 0.30 * bright;
	float g = glint(p + vec2(TIME * 0.5, 0.0), 2.6, 3.1) + glint(p * 1.3 + vec2(7.0, TIME * 0.7), 2.1, 4.3);
	c = mix(c, vec3(1.0, 0.98, 0.88), clamp(g, 0.0, 1.0) * (1.0 - w_wet * 0.5));

	// Foam, torn from white paper: lines of it run in and thin out, and a lace of it lies along the edge.
	float torn = max(a.b, b.b * 0.92);
	float run = fract(deep * 0.85 + TIME * 0.17 + b.a * 0.55);
	float line = smoothstep(0.0, 0.10, run) * (1.0 - smoothstep(0.10, 0.55, run)) * (1.0 - smoothstep(0.35, 1.7, deep));
	float hem = 1.0 - smoothstep(0.02, 0.34 + 0.10 * sin(TIME * 0.8 + p.x * 0.11 + p.y * 0.13), deep);
	float cap = smoothstep(4.7, 5.6, level_at) * 0.42;
	float rush = clamp(length(flow) * 0.24, 0.0, 0.42);
	float foam = smoothstep(0.98, 1.02 + fwidth(torn), torn * 0.62 + max(max(line * 0.80, hem), max(cap, rush)));
	c = mix(c, vec3(0.95, 0.99, 0.97) * (0.90 + 0.12 * a.a), foam * 0.88);

	c = mix(c, c * vec3(0.8, 0.92, 1.05) + vec3(0.07), w_snow * 0.6);
	c *= 1.0 - w_wet * 0.22;
	if (w_night > 0.001) {
		vec3 lamp = texture(w_lamps, w_uv(wp + vec3(slope.x, 0.0, slope.y) * 2.2)).rgb;
		// Lamplight lies on the water in broken strips, brightest on the backs of the waves.
		c = mix(c, c * vec3(0.34, 0.42, 0.66) + lamp * (0.12 + 0.35 * smoothstep(-0.2, 0.7, h) + 0.8 * smoothstep(0.62, 0.95, a.a)), w_night);
	}
	ALBEDO = c;
}
