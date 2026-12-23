// Lake, river and sea: sheets of blue card laid one on another, their cut edges drifting with the swell, and
// sunlight twinkling on top.
shader_type spatial;
render_mode unshaded, cull_disabled;
#include "res://shaders/weather.gdshaderinc"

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
	if (h < 0.55) return 0.0;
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
	vec2 p = wp.xz;
	float h = swell(p);
	float level = h * 2.6 + 3.0;
	float soft = max(fwidth(level), 0.001);
	float f = fract(level);
	float sheet = floor(level) + smoothstep(0.0, soft * 1.2, f) - 1.0;      // which sheet is on top here
	vec3 c = COLOR.rgb * (0.80 + 0.085 * sheet);
	// Each sheet casts a soft shadow on the one below, and its cut edge catches the light.
	c *= 1.0 - 0.16 * smoothstep(0.72, 1.0, f);
	float lip = 1.0 - smoothstep(soft, soft * 1.2 + 0.05, f);
	c = mix(c, vec3(0.66, 0.90, 0.92), lip * smoothstep(2.6, 4.6, level) * 0.5);
	// White horses on the very tops.
	float cap = smoothstep(4.85, 4.85 + soft + 0.03, level);
	c = mix(c, vec3(0.80, 0.95, 0.96), cap * 0.38);
	// Sunlight sparkling.
	float g = glint(p + vec2(TIME * 0.5, 0.0), 2.4, 3.1) + glint(p * 1.3 + vec2(7.0, TIME * 0.7), 1.9, 4.3);
	c = mix(c, vec3(1.0, 0.98, 0.88), clamp(g, 0.0, 1.0) * (1.0 - w_wet * 0.5));
	c = mix(c, c * vec3(0.8, 0.92, 1.05) + vec3(0.07), w_snow * 0.6);
	c *= 1.0 - w_wet * 0.22;
	if (w_night > 0.001) {
		vec3 lamp = texture(w_lamps, w_uv(wp)).rgb;
		// Lamplight lies on the water in broken strips, brightest on the backs of the waves.
		c = mix(c, c * vec3(0.34, 0.42, 0.66) + lamp * (0.16 + 0.4 * smoothstep(-0.2, 0.7, h)), w_night);
	}
	ALBEDO = c;
}
