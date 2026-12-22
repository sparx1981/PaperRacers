// A frozen lake at night: dark clear ice under swept snow, white cracks, trapped bubbles, and the lights in the sky
// lying on it in long smears.
shader_type spatial;
render_mode unshaded, cull_disabled;
#include "res://shaders/weather.gdshaderinc"

varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 hash2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

// How far to the nearest crack between plates.
float crack(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	float near = 8.0;
	float next = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = g + hash2(cell + g) - f;
			float d = dot(o, o);
			if (d < near) {
				next = near;
				near = d;
			} else {
				next = min(next, d);
			}
		}
	}
	return sqrt(next) - sqrt(near);
}

void fragment() {
	vec2 p = wp.xz;
	vec2 bent = p + vec2(sin(p.y * 0.31), sin(p.x * 0.27)) * 1.3;
	float big = crack(bent * 0.085);
	float small = crack(bent * 0.34 + 7.0);
	float soft = fwidth(p.x) + fwidth(p.y);
	float line = (1.0 - smoothstep(0.012, 0.022 + soft * 0.09, big)) + (1.0 - smoothstep(0.02, 0.05 + soft * 0.34, small)) * 0.38;
	float deep = 0.5 + 0.5 * sin(p.x * 0.11 + sin(p.y * 0.09) * 2.0) * sin(p.y * 0.13);
	vec3 c = mix(vec3(0.16, 0.38, 0.46), vec3(0.40, 0.68, 0.72), deep) * COLOR.rgb;
	c = mix(c, vec3(0.80, 0.92, 0.97), clamp(line, 0.0, 1.0) * 0.8);
	// Snow blown into long tongues.
	float drift = sin(p.x * 0.16 + p.y * 0.42 + sin(p.x * 0.07) * 3.0) + 0.6 * sin(p.x * 0.43 - p.y * 0.21) + 0.4 * sin(p.y * 1.1 + p.x * 0.3);
	c = mix(c, vec3(0.86, 0.92, 0.98), smoothstep(0.75, 0.75 + 0.25 + soft, drift) * 0.85);
	if (w_night > 0.001) {
		vec3 lamp = texture(w_lamps, w_uv(wp)).rgb;
		float wave = sin(p.x * 0.045 + TIME * 0.22 + sin(p.y * 0.03) * 2.0) * 0.5 + 0.5;
		float rays = 0.65 + 0.35 * sin(p.x * 0.55 + sin(p.y * 0.08) * 2.5 + TIME * 0.7);
		vec3 sky = mix(vec3(0.05, 0.62, 0.34), vec3(0.22, 0.20, 0.62), smoothstep(0.35, 0.9, sin(p.x * 0.021 - TIME * 0.09) * 0.5 + 0.5)) * wave * rays;
		c = mix(c, c * (vec3(0.30, 0.40, 0.50) + night_light(wp) * 0.45) + sky * 0.62 + lamp * 0.05, w_night);
	}
	ALBEDO = c;
}
