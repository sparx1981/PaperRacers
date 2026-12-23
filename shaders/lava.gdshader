// Magma: sheets of cut paper from white-hot to black crust, sliding over one another as they drift downstream,
// each throwing a thin shadow on the one below. The crust is split by glowing cracks, and bubbles swell and burst.
// COLOR.a is how much crust there is (cooler by the banks); UV is metres across and along the flow.
shader_type spatial;
render_mode unshaded, cull_disabled;

uniform float w_night;
uniform float speed = 0.5;
varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// One sheet of card laid on what is there: its shadow first, then its own colour.
vec3 sheet(vec3 below, vec3 col, float heat, float edge, float soften) {
	below *= 1.0 - 0.34 * smoothstep(edge - 0.045, edge, heat);
	return mix(below, col, smoothstep(edge - soften, edge + soften, heat));
}

void fragment() {
	vec2 p = vec2(UV.x * 0.15, UV.y * 0.085 - TIME * speed * 0.16);
	vec2 bend = vec2(soft(p * 1.6 + vec2(TIME * 0.05, 3.1)), soft(p * 1.6 + vec2(8.7, -TIME * 0.06)));
	float big = soft(p * 1.5 + bend * 2.4);
	float mid = soft(p * 4.2 + bend * 3.4 + 5.0);
	float fine = soft(p * 11.0 + bend * 4.0);
	float heat = big * 0.62 + mid * 0.28 + fine * 0.10;
	heat += (0.50 - COLOR.a) * 0.42 + 0.02 * sin(TIME * 0.9 + wp.x * 0.11 + wp.z * 0.07);

	// Bubbles: each square of the flow has one, swelling and bursting in its own time.
	vec2 g = UV / 9.0;
	vec2 cell = floor(g);
	float own = hash(cell + 3.7);
	float age = fract(TIME * (0.16 + 0.1 * own) + own * 7.0);
	vec2 off = (g - cell - 0.5 - 0.22 * (vec2(hash(cell), hash(cell + 9.1)) * 2.0 - 1.0)) * 9.0;
	float r = length(off);
	float swell = smoothstep(0.0, 0.55, age) * step(age, 0.62) * (0.45 + own * 0.6);
	float ring = smoothstep(0.62, 0.64, age) * (1.0 - smoothstep(0.64, 0.95, age));
	float wide = 0.6 + (age - 0.62) * 7.0 + (fine - 0.5) * 1.1 + (mid - 0.5) * 0.9;
	heat += ring * 0.20 * (1.0 - smoothstep(0.0, 0.45, abs(r - wide)));

	float s = fwidth(heat) * 0.7 + 0.002;
	float split = abs(mid - 0.5);
	float cracks = (1.0 - smoothstep(0.02, 0.085, split)) * smoothstep(0.12, 0.34, heat);
	vec3 crust = mix(vec3(0.105, 0.066, 0.070), vec3(0.20, 0.128, 0.125), step(0.52, fine)) * (0.75 + 0.5 * mid);
	crust = mix(crust, vec3(0.95, 0.20, 0.03), cracks * (0.55 + 0.45 * sin(TIME * 1.7 + big * 20.0)));
	vec3 c = crust;
	c = sheet(c, vec3(0.34, 0.035, 0.015), heat, 0.385, s);
	c = sheet(c, vec3(0.74, 0.085, 0.012), heat, 0.425, s);
	c = sheet(c, vec3(1.00, 0.215, 0.020), heat, 0.475, s);
	c = sheet(c, vec3(1.00, 0.400, 0.045), heat, 0.545, s);
	c = sheet(c, vec3(1.00, 0.640, 0.130), heat, 0.625, s);
	c = sheet(c, vec3(1.00, 0.880, 0.420), heat, 0.705, s);
	if (r < swell) {
		float up = off.y / max(swell, 0.01);
		c = mix(vec3(0.62, 0.07, 0.01), vec3(1.0, 0.46, 0.06), smoothstep(0.3, -0.25, up + r / swell * 0.4));
		c = mix(c, vec3(1.0, 0.9, 0.5), 1.0 - smoothstep(0.16, 0.2, length(off / swell + vec2(0.3, 0.35))));
	}
	ALBEDO = c;
}
