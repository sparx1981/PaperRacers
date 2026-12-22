// Lake and river: layered blue card with rolling swell lines and twinkling paper glints.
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

void fragment() {
	vec2 p = wp.xz;
	// The surface itself heaves: two crossing swells shift the colour.
	float a = sin(p.x * 0.55 + p.y * 0.25 + TIME * 1.7 + sin(p.y * 0.3 - TIME * 0.8) * 1.6);
	float b = sin(p.y * 0.75 - p.x * 0.2 - TIME * 1.3 + sin(p.x * 0.34 + TIME * 0.6) * 1.8);
	vec3 c = COLOR.rgb * (1.0 + 0.11 * a + 0.08 * b);
	// Crests: thin pale strips of card riding the swell.
	float crest = smoothstep(0.90, 0.99, a) * smoothstep(-0.2, 0.6, b);
	float crest2 = smoothstep(0.93, 0.995, b) * smoothstep(0.0, 0.7, a);
	c = mix(c, vec3(0.66, 0.90, 0.90), crest * 0.45 + crest2 * 0.3);
	// Sunlight sparkling.
	float g = glint(p + vec2(TIME * 0.5, 0.0), 2.4, 3.1) + glint(p * 1.3 + vec2(7.0, TIME * 0.7), 1.9, 4.3);
	c = mix(c, vec3(1.0, 0.98, 0.88), clamp(g, 0.0, 1.0));
#ifndef NO_WATER_FX
	c = mix(c, c * vec3(0.8, 0.92, 1.05) + vec3(0.07), w_snow * 0.6);
	c *= 1.0 - w_wet * 0.22;
	if (w_night > 0.001) {
		vec3 lamp = vec3(0.0);
#ifndef NO_LAMPS
		lamp = texture(w_lamps, w_uv(wp)).rgb * 0.3;
#endif
		c = mix(c, c * vec3(0.26, 0.32, 0.55) + lamp, w_night);
	}
#endif
	ALBEDO = c;
}
